import '../example.dart';

void main(List<String> args) {
  @Refinement(identifier: 'x', predicate: 'x == true')
  nat b = 10;
  print(b);

  @Refinement(identifier: 'list', predicate: 'length(list) > 0')
  int list = 10;

  print(list);
}
