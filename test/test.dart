import 'package:dart_refinement_types/dart_refinement_types.dart';

import '../example/example.dart' show nat;

void main(List<String> args) {
  @Refinement(identifier: 'x', predicate: 'x == 10')
  nat b = 10;
  print(b);

  @Refinement(identifier: 'list', predicate: 'list == 5')
  int list = 10;

  print(list);
}
