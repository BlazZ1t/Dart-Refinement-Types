/// Associates a predicate with a variable declaration or type alias.
///
/// ```dart
/// @Refinement(identifier: 'x', predicate: 'x > 0')
/// typedef PositiveInt = int;
/// ```
class Refinement {
  const Refinement({required this.identifier, required this.predicate});

  /// The name used to refer to the annotated value in the predicate.
  final String identifier;

  /// The predicate expression to evaluate.
  final String predicate;
}

/// Associates a predicate with a function's parameters and return value.
class FunctionRefinement extends Refinement {
  const FunctionRefinement({
    this.parameters = const [],
    this.namedParameters,
    this.returnIdentifier = '',
    required super.predicate,
  }) : super(identifier: returnIdentifier);

  /// The predicate identifiers for positional parameters, in declaration order.
  final List<String> parameters;

  /// Maps declared named parameters to their identifiers in the predicate.
  final Map<String, String>? namedParameters;

  /// The name used to refer to the return value in the predicate.
  /// An empty string leaves the return value unbound.
  final String returnIdentifier;
}
