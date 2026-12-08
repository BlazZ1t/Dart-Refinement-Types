import 'dart:io';

import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/constant/value.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:dart_refinement_types/src/analyzer_rules/refinement_diagnostic_codes.dart';
import 'package:dart_refinement_types/src/exceptions/predicate_analyzer_exception.dart';
import 'package:dart_refinement_types/src/predicate_analyzer/predicate_analysis_context.dart';
import 'package:dart_refinement_types/src/predicate_analyzer/predicate_analyzer.dart';
import 'package:dart_refinement_types/src/predicate_analyzer/predicate_type.dart';
import 'package:dart_refinement_types/src/predicate_parser/predicate_ast/predicate_ast.dart';
import 'package:dart_refinement_types/src/predicate_parser/predicate_parser.dart';

class RefinementVisitor extends SimpleAstVisitor<void> {
  RefinementVisitor({required this.rule, required this.context});

  static const _annotationLibrary =
      'package:dart_refinement_types/src/refinement.dart';

  final MultiAnalysisRule rule;
  final RuleContext context;

  @override
  void visitAnnotation(Annotation node) {
    final annotation = node.elementAnnotation?.computeConstantValue();
    if (annotation == null) return;
    final type = annotation.type;
    if (type is! InterfaceType ||
        type.element.library.uri.toString() != _annotationLibrary) {
      return;
    }

    final name = type.element.name;
    if (name != 'Refinement' && name != 'FunctionRefinement') return;

    // Constant evaluation can retain a constructor call with missing arguments.
    if (annotation.constructorInvocation case final invocation?) {
      final arguments = invocation.namedArguments;
      if (!arguments.containsKey('predicate') ||
          name == 'Refinement' && !arguments.containsKey('identifier')) {
        return;
      }
    }

    final target = node.parent;
    if (name == 'Refinement' &&
        (target is VariableDeclarationList || target is TypeAlias)) {
      _analyzeValueRefinement(node, target, annotation);
      return;
    }

    if (name == 'FunctionRefinement' && target is FunctionDeclaration) {
      _analyzeFunctionRefinement(node, target, annotation);
      return;
    }

    rule.reportAtNode(
      node,
      diagnosticCode: RefinementDiagnosticCodes.wrongRefinement,
    );
  }

  void _analyzeFunctionRefinement(
    Annotation node,
    FunctionDeclaration target,
    DartObject annotation,
  ) {
    final element = target.declaredFragment?.element;
    if (element == null) return;

    final namedTypes = <String, DartType>{};
    final positionalTypes = <DartType>[];
    for (final parameter in element.formalParameters) {
      if (parameter.isPositional) {
        positionalTypes.add(parameter.type);
      } else if (parameter.name case final String name) {
        namedTypes[name] = parameter.type;
      }
    }

    final positional =
        annotation.getField('parameters')?.toListValue() ??
        (throw const MissingRefinementParametersException(
          'Missing parameters',
        ));
    final named = annotation.getField('namedParameters')?.toMapValue();
    final returnIdentifier =
        annotation.getField('returnIdentifier')?.toStringValue() ??
        (throw const MissingRefinementParametersException(
          'Missing return identifier',
        ));
    final positionalArgument = _namedArgument(node, 'parameters');
    if (positional.length != positionalTypes.length) {
      rule.reportAtNode(
        positionalArgument ?? node,
        diagnosticCode:
            RefinementDiagnosticCodes.positionalParameterCountMismatch,
        arguments: [positionalTypes.length, positional.length],
      );
      return;
    }

    final symbols = <String, DartType>{};
    var hasBindingErrors = false;
    void bind(String identifier, DartType type, AstNode location) {
      final diagnosticCode = !PredicateParser.isIdentifier(identifier)
          ? RefinementDiagnosticCodes.invalidIdentifier
          : symbols.containsKey(identifier)
          ? RefinementDiagnosticCodes.duplicateIdentifier
          : null;
      if (diagnosticCode != null) {
        hasBindingErrors = true;
        rule.reportAtNode(
          location,
          diagnosticCode: diagnosticCode,
          arguments: [identifier],
        );
        return;
      }
      symbols[identifier] = type;
    }

    if (returnIdentifier.isNotEmpty) {
      bind(
        returnIdentifier,
        element.returnType,
        _namedArgument(node, 'returnIdentifier') ?? node,
      );
    }

    final positionalExpressions =
        positionalArgument is ListLiteral &&
            positionalArgument.elements.length == positional.length &&
            positionalArgument.elements.every((entry) => entry is Expression)
        ? positionalArgument.elements
        : null;
    for (var i = 0; i < positional.length; i++) {
      final identifier = positional[i].toStringValue();
      if (identifier == null) return;
      if (identifier == '_') continue;
      bind(
        identifier,
        positionalTypes[i],
        positionalExpressions?[i] ?? positionalArgument ?? node,
      );
    }

    if (named != null) {
      final namedArgument = _namedArgument(node, 'namedParameters');
      final namedEntries = <String, MapLiteralEntry>{
        if (namedArgument is SetOrMapLiteral)
          for (final entry
              in namedArgument.elements.whereType<MapLiteralEntry>())
            if (entry.key case StringLiteral(:final stringValue?))
              stringValue: entry,
      };
      for (final entry in named.entries) {
        final name = entry.key?.toStringValue();
        final identifier = entry.value?.toStringValue();
        if (name == null || identifier == null) return;

        final literalEntry = namedEntries[name];
        final type = namedTypes[name];
        if (type == null) {
          hasBindingErrors = true;
          rule.reportAtNode(
            literalEntry?.key ?? namedArgument ?? node,
            diagnosticCode: RefinementDiagnosticCodes.namedParameterNotDefined,
            arguments: [name],
          );
          continue;
        }

        bind(identifier, type, literalEntry?.value ?? namedArgument ?? node);
      }
    }

    if (hasBindingErrors) return;
    _analyzePredicate(node, annotation, symbols);
  }

  void _analyzeValueRefinement(
    Annotation node,
    AstNode target,
    DartObject annotation,
  ) {
    final dartType = _resolveValueType(target);
    if (dartType == null) return;
    final identifier =
        annotation.getField('identifier')?.toStringValue() ??
        (throw const MissingRefinementParametersException(
          'Missing identifier',
        ));
    _analyzePredicate(node, annotation, {identifier: dartType});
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

  void _analyzePredicate(
    Annotation node,
    DartObject annotation,
    Map<String, DartType> symbols,
  ) {
    final predicate = _namedArgument(node, 'predicate');
    if (predicate is StringInterpolation ||
        predicate is AdjacentStrings &&
            predicate.strings.any((part) => part is StringInterpolation)) {
      rule.reportAtNode(
        predicate,
        diagnosticCode: RefinementDiagnosticCodes.interpolationNotAllowed,
      );
      return;
    }

    // FunctionRefinement forwards the predicate to its superclass constructor.
    final value =
        annotation.getField('predicate') ??
        annotation.constructorInvocation?.namedArguments['predicate'] ??
        (throw const MissingRefinementParametersException('Missing predicate'));
    final predicateText = value.toStringValue();
    if (predicateText == null) return;
    final location = predicate ?? node;

    final PredicateExpression predicateAst;
    try {
      predicateAst = PredicateParser.parsePredicateString(predicateText);
    } on PredicateSyntaxException catch (error) {
      rule.reportAtNode(
        location,
        diagnosticCode: RefinementDiagnosticCodes.invalidPredicate,
        arguments: [error.message],
      );
      return;
    }
    _writePredicateAst(predicateAst, node.offset);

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
        location,
        diagnosticCode: RefinementDiagnosticCodes.invalidPredicate,
        arguments: [error.toString()],
      );
    }
    if (predicateResult.isValid &&
        predicateResult.rootType != PredicateType.boolean) {
      rule.reportAtNode(
        location,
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
