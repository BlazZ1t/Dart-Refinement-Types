import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:dart_refinement_types/src/refinement_visitor/refinement_predicate.dart';

typedef VerificationBinding = ({DartType type, RefinementLocation location});
typedef VerificationSource = ({
  RefinementLocation origin,
  RefinementLocation checkLocation,
});

/// Searches for a model satisfying the assumptions and violating the goal.
/// All predicates in [goal] must hold for the incoming value.
final class VerificationCondition {
  VerificationCondition({
    required Map<Element, VerificationBinding> bindings,
    required Iterable<RefinementPredicate> assumptions,
    required Iterable<RefinementPredicate> goal,
    required this.location,
    this.issue,
  }) : bindings = Map.unmodifiable(bindings),
       assumptions = List.unmodifiable(assumptions),
       goal = List.unmodifiable(goal);

  final Map<Element, VerificationBinding> bindings;
  final List<RefinementPredicate> assumptions;
  final List<RefinementPredicate> goal;
  final RefinementLocation location;
  final UnverifiableExpression? issue;
}

/// A check contains an expression whose meaning cannot be encoded soundly.
final class UnverifiableExpression implements Exception {
  const UnverifiableExpression(this.message, this.source);

  final String message;
  final VerificationSource source;

  @override
  String toString() => message;
}
