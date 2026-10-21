import 'package:dart_refinement_types/src/predicate_parser/predicate_parser.dart';

void main() {
  final tree = PredicateParser.parsePredicateString(
    '(a && b) || ((x < 1) && false)',
  );
  print(tree.toString());
}
