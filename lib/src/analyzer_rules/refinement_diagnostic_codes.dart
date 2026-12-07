import 'package:analyzer/error/error.dart';

abstract final class RefinementDiagnosticCodes {
  static const wrongRefinement = LintCode(
    'wrong_refinement',
    'This refinement annotation cannot be applied to this declaration.',
    severity: DiagnosticSeverity.WARNING,
  );

  static const interpolationNotAllowed = LintCode(
    'interpolations_not_allowed',
    'Refinement predicates cannot contain string interpolation.',
    severity: DiagnosticSeverity.WARNING,
  );

  static const invalidPredicate = LintCode(
    'invalid_refinement_predicate',
    'Invalid refinement predicate: {0}',
    severity: DiagnosticSeverity.WARNING,
  );

  static const predicateMustBeBoolean = LintCode(
    'predicate_must_be_boolean',
    'A refinement predicate must evaluate to a boolean value.',
    severity: DiagnosticSeverity.WARNING,
  );

  static const positionalParameterCountMismatch = LintCode(
    'function_refinement_positional_count_mismatch',
    'Expected: {0} positional parameters. Recieved: {1}',
    severity: DiagnosticSeverity.WARNING,
  );

  static const namedParameterNotDefined = LintCode(
    'function_refinement_unknown_named_parameter',
    'Undefined named parameter: {0}',
    severity: DiagnosticSeverity.WARNING,
  );

  static const duplicateIdentifier = LintCode(
    'function_refinement_duplicate_identifier',
    'Function refinement contains duplicate identifier: {0}',
    severity: DiagnosticSeverity.WARNING,
  );

  static const all = [
    wrongRefinement,
    interpolationNotAllowed,
    invalidPredicate,
    predicateMustBeBoolean,
    positionalParameterCountMismatch,
    namedParameterNotDefined,
    duplicateIdentifier,
  ];
}
