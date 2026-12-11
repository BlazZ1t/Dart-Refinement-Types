import 'package:analyzer/dart/ast/ast.dart' as dart;
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/nullability_suffix.dart';
import 'package:dart_refinement_types/src/predicate_parser/predicate_ast/predicate_ast.dart';
import 'package:dart_refinement_types/src/refinement_visitor/refinement_predicate.dart';
import 'package:dart_refinement_types/src/verification/verification_condition.dart';

VerificationCondition initializerCondition({
  required dart.Expression initializer,
  required RefinementBinding destination,
  required RefinementLocation bindingLocation,
  required List<RefinementPredicate> requirements,
  required List<RefinementPredicate> Function(Element) typePredicatesFor,
}) {
  final location = requirements.first.checkLocation;
  final origin = (
    path: location.path,
    offset: initializer.offset,
    length: initializer.length,
  );
  final incoming = initializer.unParenthesized;
  final type = incoming.staticType;
  final destinationType = destination.type;
  final sameSort =
      type != null &&
      type.nullabilitySuffix == NullabilitySuffix.none &&
      destinationType.nullabilitySuffix == NullabilitySuffix.none &&
      (type.isDartCoreInt && destinationType.isDartCoreInt ||
          type.isDartCoreBool && destinationType.isDartCoreBool ||
          type.isDartCoreList && destinationType.isDartCoreList);

  final assumptions = <RefinementPredicate>[];
  final bindings = {'value': destination};
  const value = IdentifierExpression('value');
  void assume(PredicateExpression fact) {
    assumptions.add(
      RefinementPredicate(
        ast: fact,
        bindings: bindings,
        origin: origin,
        checkLocation: location,
      ),
    );
  }

  void constrainInteger(PredicateExpression observed, int known) {
    assume(
      BinaryExpression(
        left: observed,
        operator: BinaryOperator.equal,
        right: IntegerLiteral(known),
      ),
    );
  }

  UnverifiableExpression? issue;
  if (sameSort) {
    final integer = _integerValue(incoming);
    if (integer != null) {
      constrainInteger(value, integer);
    } else if (incoming case dart.BooleanLiteral(value: final boolean)) {
      assume(
        boolean
            ? value
            : UnaryExpression(
                operator: UnaryOperator.logicalNot,
                operand: value,
              ),
      );
    } else if (incoming is dart.ListLiteral &&
        incoming.elements.every((element) => element is dart.Expression)) {
      constrainInteger(LengthExpression(value), incoming.elements.length);
    } else if (incoming case dart.SimpleIdentifier(:final element?)
        when element is LocalVariableElement ||
            element is FormalParameterElement) {
      // Only immutable scalar parameters can supply trusted type facts here.
      // A local's refinement may still need proving, and a list can mutate
      // even when its binding is final.
      if (element is FormalParameterElement &&
          element.isFinal &&
          !destinationType.isDartCoreList) {
        for (final predicate in typePredicatesFor(element)) {
          assumptions.add(
            RefinementPredicate(
              ast: predicate.ast,
              bindings: {predicate.bindings.keys.single: destination},
              origin: predicate.origin,
              checkLocation: location,
            ),
          );
        }
      }
    } else {
      issue = UnverifiableExpression(
        'Unsupported Dart initializer: ${incoming.toSource()}',
        (origin: origin, checkLocation: location),
      );
    }
  } else {
    issue = UnverifiableExpression(
      'Unsupported initializer type: ${type?.getDisplayString() ?? 'unresolved'}',
      (origin: origin, checkLocation: location),
    );
  }

  return VerificationCondition(
    bindings: {
      destination.element.baseElement: (
        type: destinationType,
        location: bindingLocation,
      ),
    },
    assumptions: assumptions,
    goal: requirements,
    location: location,
    issue: issue,
  );
}

/// Signed literals in the integer range shared by Dart's native and web
/// targets. Dart runtime arithmetic is outside the predicate integer model.
int? _integerValue(dart.Expression expression) {
  final (literal, negative) = switch (expression) {
    dart.IntegerLiteral literal => (literal, false),
    dart.PrefixExpression(
      operator: final operator,
      operand: final dart.IntegerLiteral literal,
    )
        when operator.lexeme == '-' =>
      (literal, true),
    _ => (null, false),
  };
  if (literal == null) return null;
  final magnitude = BigInt.tryParse(literal.literal.lexeme.replaceAll('_', ''));
  final limit = BigInt.from(9007199254740991);
  if (magnitude == null || magnitude > limit) return null;
  return (negative ? -magnitude : magnitude).toInt();
}
