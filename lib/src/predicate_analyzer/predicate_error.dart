import 'package:dart_refinement_types/src/predicate_analyzer/predicate_type.dart';
import 'package:dart_refinement_types/src/predicate_parser/predicate_ast/predicate_ast.dart';

enum PredicateAnalysisErrorCode {
  undefinedIdentifier,
  unsupportedIdentifierType,
  invalidUnaryOperand,
  invalidBinaryOperands,
  lengthRequiresList,
  predicateMustBeBoolean,
}

final class PredicateAnalysisError {
  const PredicateAnalysisError({
    required this.code,
    required this.expression,
    this.expected,
    this.actual,
  });

  final PredicateAnalysisErrorCode code;
  final PredicateExpression expression;
  final PredicateType? expected;
  final PredicateType? actual;
}
