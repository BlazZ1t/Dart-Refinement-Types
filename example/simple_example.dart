import 'package:dart_refinement_types/dart_refinement_types.dart';

@Refinement(identifier: 'x', predicate: 'x > 0')
typedef Nat = int;

@Refinement(identifier: 'x', predicate: 'x < 10')
typedef NatLessThan10 = Nat;

void main() {
  @Refinement(identifier: 'x', predicate: 'x < 5')
  NatLessThan10 variable2 = 4;
  print(variable2);

  Nat variable = -1;

  @Refinement(identifier: 'xs', predicate: 'length(xs) > 0')
  List<Nat> list = [1];
}
