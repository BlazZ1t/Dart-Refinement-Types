import 'dart:io';

import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:dart_refinement_types/src/analyzer_rules/refinement_diagnostic_codes.dart';
import 'package:dart_refinement_types/src/exceptions/predicate_analyzer_exception.dart';
import 'package:dart_refinement_types/src/predicate_analyzer/predicate_analysis_context.dart';
import 'package:dart_refinement_types/src/predicate_analyzer/predicate_analyzer.dart';
import 'package:dart_refinement_types/src/predicate_analyzer/predicate_type.dart';
import 'package:dart_refinement_types/src/predicate_parser/predicate_parser.dart';

class RefinementVisitor extends SimpleAstVisitor<void> {
  RefinementVisitor({required this.rule, required this.context});

  final MultiAnalysisRule rule;
  final RuleContext context;

  @override
  void visitAnnotation(Annotation node) {
    final element = node.element;
    if (element is! ConstructorElement) return;

    final name = element.enclosingElement.name;
    if (name != 'Refinement' && name != 'FunctionRefinement') return;

    final target = node.parent;
    if (name == 'Refinement' &&
        (target is VariableDeclarationList || target is TypeAlias)) {
      _analyzeValueRefinement(node, target);
      return;
    }

    if (name == 'FunctionRefinement' && target is FunctionDeclaration) {
      _analyzeFunctionRefinement(node, target);
      return;
    }

    rule.reportAtNode(
      node,
      diagnosticCode: RefinementDiagnosticCodes.wrongRefinement,
    );
  }

  void _analyzeFunctionRefinement(Annotation node, FunctionDeclaration target) {
    final element = target.declaredFragment?.element;
    final returnType = element?.returnType;

    final Map<String, DartType> astNamedParameters = {};
    final List<DartType> astPositionalParametersTypes = [];
    final astParameters = element?.formalParameters;
    if (astParameters != null) {
      for (var parameter in astParameters) {
        if (parameter.isNamed) {
          astNamedParameters[parameter.name!] = parameter.type;
        } else if (parameter.isPositional) {
          astPositionalParametersTypes.add(parameter.type);
        }
      }
    }

    final annotation = node.elementAnnotation?.computeConstantValue();
    final parameters = annotation?.getField('parameters')?.toListValue();
    final named = annotation?.getField('namedParameters')?.toMapValue();

    final positionalParameterIdentifiers = [
      for (final parameter in parameters ?? const [])
        if (parameter.toStringValue() case final String identifier) identifier,
    ];

    if (positionalParameterIdentifiers.length !=
        astPositionalParametersTypes.length) {
      rule.reportAtNode(
        node,
        diagnosticCode:
            RefinementDiagnosticCodes.positionalParameterCountMismatch,
        arguments: [
          astPositionalParametersTypes.length,
          positionalParameterIdentifiers.length,
        ],
      );
      return;
    }

    final identifiers = <String>{};

    bool registerIdentifier(String identifier) {
      if (identifiers.add(identifier)) return true;

      rule.reportAtNode(
        node,
        diagnosticCode: RefinementDiagnosticCodes.duplicateIdentifier,
        arguments: [identifier],
      );
      return false;
    }

    final Map<String, DartType> positionalParametersMap = {};

    for (int i = 0; i < astPositionalParametersTypes.length; i++) {
      final identifier = positionalParameterIdentifiers[i];
      if (identifier == '_' || !registerIdentifier(identifier)) continue;
      positionalParametersMap[identifier] = astPositionalParametersTypes[i];
    }

    final Map<String, DartType> namedParametersMap = {};
    if (named != null) {
      for (final entry in named.entries) {
        final name = entry.key?.toStringValue();
        final identifier = entry.value?.toStringValue();
        if (name == null || identifier == null) continue;

        final type = astNamedParameters[name];
        if (type == null) {
          rule.reportAtNode(
            node,
            diagnosticCode: RefinementDiagnosticCodes.namedParameterNotDefined,
            arguments: [name],
          );
          continue;
        }

        if (registerIdentifier(identifier)) {
          namedParametersMap[identifier] = type;
        }
      }
    }

    final returnIdentifier = annotation
        ?.getField('returnIdentifier')
        ?.toStringValue();
    if (returnIdentifier != null && returnIdentifier.isNotEmpty) {
      registerIdentifier(returnIdentifier);
    }

    final returnRecord =
        (returnIdentifier != null && returnIdentifier.isNotEmpty) &&
            (returnType != null)
        ? <String, DartType>{returnIdentifier: returnType}
        : <String, DartType>{};

    final symbols = <String, DartType>{}
      ..addAll(returnRecord)
      ..addAll(namedParametersMap)
      ..addAll(positionalParametersMap);

    _analyzePredicate(node, symbols);
  }

  void _analyzeValueRefinement(Annotation node, AstNode target) {
    final dartType = _resolveValueType(target);
    final identifier = _namedArgument(node, 'identifier');
    final symbols = identifier is SimpleStringLiteral && dartType != null
        ? {identifier.value: dartType}
        : null;

    _analyzePredicate(node, symbols);
  }

  DartType? _resolveValueType(AstNode target) {
    if (target is TypeAlias) {
      final element = target.declaredFragment?.element;
      return element is TypeAliasElement ? element.aliasedType : null;
    }

    if (target is! VariableDeclarationList) {
      throw const UnexpectedAstNode(
        'Node other than type alias or variable declaration',
      );
    }

    DartType? declarationType;
    for (final variable in target.variables) {
      final type = variable.declaredFragment?.element.type;
      if (type == null) continue;

      if (declarationType != null && declarationType != type) {
        throw Exception();
      }
      declarationType = type;
    }
    return declarationType;
  }

  Expression? _namedArgument(Annotation node, String name) {
    final arguments = node.arguments?.arguments;
    if (arguments == null) return null;

    for (final argument in arguments) {
      if (argument is NamedArgument && argument.name.lexeme == name) {
        return argument.argumentExpression;
      }
    }
    return null;
  }

  void _analyzePredicate(Annotation node, Map<String, DartType>? symbols) {
    if (node.arguments == null) return;

    final predicate = _namedArgument(node, 'predicate');
    if (predicate == null) {
      throw const MissingRefinementParametersException('Missing predicate');
    }
    if (predicate is StringInterpolation) {
      rule.reportAtNode(
        predicate,
        diagnosticCode: RefinementDiagnosticCodes.interpolationNotAllowed,
      );
      return;
    }
    if (predicate is! SimpleStringLiteral) return;

    final predicateAst = PredicateParser.parsePredicateString(predicate.value);
    _writePredicateAst(predicateAst, node.offset);
    if (symbols == null) {
      throw const MissingRefinementParametersException('Missing identifier');
    }

    final predicateContext = PredicateAnalysisContext(
      symbols: symbols,
      typeSystem: context.typeSystem,
      typeProvider: context.typeProvider,
    );
    final predicateResult = PredicateAnalyzer.analyzePredicate(
      predicateContext,
      predicateAst,
    );
    for (final error in predicateResult.errors) {
      rule.reportAtNode(
        predicate,
        diagnosticCode: RefinementDiagnosticCodes.invalidPredicate,
        arguments: [error.toString()],
      );
    }
    if (predicateResult.isValid &&
        predicateResult.rootType != PredicateType.boolean) {
      rule.reportAtNode(
        predicate,
        diagnosticCode: RefinementDiagnosticCodes.predicateMustBeBoolean,
      );
    }
  }

  void _writePredicateAst(Object predicateAst, int offset) {
    final logPath = context.package?.root
        .getFile('.dart_refinement_types.log')
        .path;
    if (logPath == null) return;

    final location = '${context.definingUnit.file.path}:$offset';
    final entry =
        '${DateTime.now().toIso8601String()} $location\n'
        '$predicateAst\n';

    try {
      File(logPath)
          .writeAsStringSync(entry, mode: FileMode.append, flush: true);
    } on FileSystemException {
      // Debug logging must never interrupt analysis.
    }
  }
}
