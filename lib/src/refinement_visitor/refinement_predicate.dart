import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:dart_refinement_types/src/predicate_parser/predicate_ast/predicate_ast.dart';

typedef RefinementLocation = ({String path, int offset, int length});
typedef RefinementBinding = ({Element element, DartType type});

/// A validated predicate with its identifiers mapped to the values they name.
/// An executable element in [bindings] represents that executable's result.
final class RefinementPredicate {
  RefinementPredicate({
    required this.ast,
    required Map<String, RefinementBinding> bindings,
    required this.origin,
    required this.checkLocation,
  }) : bindings = Map.unmodifiable(bindings);

  final PredicateExpression ast;
  final Map<String, RefinementBinding> bindings;
  final RefinementLocation origin;
  final RefinementLocation checkLocation;
}
