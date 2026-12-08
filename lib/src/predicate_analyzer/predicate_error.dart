import 'package:dart_refinement_types/src/predicate_analyzer/predicate_type.dart';
import 'package:dart_refinement_types/src/predicate_parser/predicate_ast/predicate_ast.dart';

enum PredicateAnalysisErrorCode {
  undefinedIdentifier,
  nullableIdentifierType,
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

  @override
  String toString() {
    final expected = this.expected?.name;
    final actual = this.actual?.name;

    return switch (code) {
      PredicateAnalysisErrorCode.undefinedIdentifier =>
        '`$expression` is not defined.',
      PredicateAnalysisErrorCode.nullableIdentifierType =>
        '`$expression` has a nullable type. Predicates require non-nullable values.',
      PredicateAnalysisErrorCode.unsupportedIdentifierType =>
        '`$expression` has an unsupported type.',
      PredicateAnalysisErrorCode.invalidUnaryOperand =>
        '`$expression` expects $expected, but received $actual.',
      PredicateAnalysisErrorCode.invalidBinaryOperands =>
        '`$expression` expects $expected operands, but received $actual.',
      PredicateAnalysisErrorCode.lengthRequiresList =>
        '`length` expects a list, but received $actual.',
      PredicateAnalysisErrorCode.predicateMustBeBoolean =>
        'The predicate must evaluate to a boolean value.',
    };
  }
}
