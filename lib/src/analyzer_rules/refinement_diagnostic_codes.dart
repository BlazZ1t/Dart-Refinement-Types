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

  static const all = [
    wrongRefinement,
    interpolationNotAllowed,
    invalidPredicate,
    predicateMustBeBoolean,
  ];
}
