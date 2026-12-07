import 'package:dart_refinement_types/dart_refinement_types.dart';

import '../example/example.dart' show nat;

void main(List<String> args) {
  @Refinement(identifier: 'x', predicate: 'x == true')
  nat b = 10;
  print(b);

  @Refinement(identifier: 'list', predicate: 'length(list) > 0')
  int list = 10;

  print(list);
}
