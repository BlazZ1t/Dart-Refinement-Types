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
import 'package:dart_refinement_types/src/predicate_analyzer/predicate_error.dart';
import 'package:dart_refinement_types/src/predicate_analyzer/predicate_type.dart';
import 'package:dart_refinement_types/src/predicate_parser/predicate_ast/predicate_ast.dart';
import 'package:dart_refinement_types/src/predicate_parser/predicate_parser.dart';

class RefinementVisitor extends SimpleAstVisitor<void> {
  RefinementVisitor({required this.rule, required this.context});

  final MultiAnalysisRule rule;
  final RuleContext context;

  @override
  void visitAnnotation(Annotation node) {
    bool isFunctionRefinement;
    final element = node.element;
    if (element is ConstructorElement &&
        (element.enclosingElement.name == 'Refinement' ||
            element.enclosingElement.name == 'FunctionRefinement')) {
      isFunctionRefinement =
          element.enclosingElement.name == 'FunctionRefinement';

      final annotatedNote = node.parent;

      if (annotatedNote is VariableDeclarationList ||
          annotatedNote is TypeAlias) {
        if (isFunctionRefinement) {
          rule.reportAtNode(
            node,
            diagnosticCode: RefinementDiagnosticCodes.wrongRefinement,
          );
          return;
        }
        DartType? dartType;
        if (annotatedNote is TypeAlias) {
          final element = annotatedNote.declaredFragment?.element;
          if (element is TypeAliasElement) {
            dartType = element.aliasedType;
          }
        } else if (annotatedNote is VariableDeclarationList) {
          DartType? multiVariableDeclarationType;
          final variables = annotatedNote.variables;
          for (final VariableDeclaration variable in variables) {
            final element = variable.declaredFragment?.element;

            if (multiVariableDeclarationType == null) {
              if (element != null) {
                multiVariableDeclarationType = element.type;
              }
            } else {
              if (element != null &&
                  multiVariableDeclarationType != element.type) {
                throw Exception();
              }
            }
          }
          dartType = multiVariableDeclarationType;
        } else {
          throw UnexpectedAstNode(
            'Node other than type alias or variable declaration',
          );
        }

        final arguments = node.arguments?.arguments;

        if (arguments == null) return;

        Map<String, DartType>? identifierLiteral;
        PredicateExpression? predicateAst;
        SimpleStringLiteral? predicateLiteral;

        for (final argument in arguments) {
          if (argument is NamedArgument) {
            final name = argument.name.lexeme;
            final expression = argument.argumentExpression;

            if (name == 'identifier' &&
                expression is SimpleStringLiteral &&
                dartType != null) {
              identifierLiteral = {expression.value: dartType};
            }
            if (name == 'predicate') {
              if (expression is SimpleStringLiteral) {
                predicateLiteral = expression;
                predicateAst = PredicateParser.parsePredicateString(
                  expression.value,
                );
                _writePredicateAst(predicateAst, node.offset);
              } else if (expression is StringInterpolation) {
                rule.reportAtNode(
                  expression,
                  diagnosticCode:
                      RefinementDiagnosticCodes.interpolationNotAllowed,
                );
                return;
              } else {
                return;
              }
            }
          }
        }
        if (predicateAst == null || identifierLiteral == null) {
          throw MissingRefinementParametersException(
            "Missing ${predicateAst == null ? 'predicate' : 'identifier'}",
          );
        }
        final predicateContext = PredicateAnalysisContext(
          symbols: identifierLiteral,
          typeSystem: context.typeSystem,
          typeProvider: context.typeProvider,
        );
        final predicateResult = PredicateAnalyzer.analyzePredicate(
          predicateContext,
          predicateAst,
        );
        for (final error in predicateResult.errors) {
          rule.reportAtNode(
            predicateLiteral,
            diagnosticCode: RefinementDiagnosticCodes.invalidPredicate,
            arguments: [_predicateErrorMessage(error)],
          );
        }
        if (predicateResult.isValid &&
            predicateResult.rootType != PredicateType.boolean) {
          rule.reportAtNode(
            predicateLiteral,
            diagnosticCode: RefinementDiagnosticCodes.predicateMustBeBoolean,
          );
        }
      } else if (annotatedNote is FunctionDeclaration) {
        if (!isFunctionRefinement) {
          rule.reportAtNode(
            node,
            diagnosticCode: RefinementDiagnosticCodes.wrongRefinement,
          );
        }
      } else {
        rule.reportAtNode(
          node,
          diagnosticCode: RefinementDiagnosticCodes.wrongRefinement,
        );
      }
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

  String _predicateErrorMessage(PredicateAnalysisError error) {
    final expected = error.expected?.name;
    final actual = error.actual?.name;

    return switch (error.code) {
      PredicateAnalysisErrorCode.undefinedIdentifier =>
        '`${error.expression}` is not defined.',
      PredicateAnalysisErrorCode.unsupportedIdentifierType =>
        '`${error.expression}` has an unsupported type.',
      PredicateAnalysisErrorCode.invalidUnaryOperand =>
        '`${error.expression}` expects $expected, but received $actual.',
      PredicateAnalysisErrorCode.invalidBinaryOperands =>
        '`${error.expression}` expects $expected operands, but received $actual.',
      PredicateAnalysisErrorCode.lengthRequiresList =>
        '`length` expects a list, but received $actual.',
      PredicateAnalysisErrorCode.predicateMustBeBoolean =>
        'The predicate must evaluate to a boolean value.',
    };
  }
}
