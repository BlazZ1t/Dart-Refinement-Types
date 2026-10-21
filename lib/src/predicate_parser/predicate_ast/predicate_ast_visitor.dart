import 'package:dart_refinement_types/src/predicate_parser/predicate_ast/predicate_ast.dart';

/// A visitor over every kind of [PredicateExpression].
///
/// The [visit] method performs exhaustive dispatch over the sealed expression
/// hierarchy. Implementations only need to describe how each AST node should
/// be handled.
abstract class PredicateAstVisitor<T> {
  const PredicateAstVisitor();

  T visit(PredicateExpression expression) {
    return switch (expression) {
      IntegerLiteral() => visitIntegerLiteral(expression),
      BooleanLiteral() => visitBooleanLiteral(expression),
      IdentifierExpression() => visitIdentifierExpression(expression),
      LengthExpression() => visitLengthExpression(expression),
      UnaryExpression() => visitUnaryExpression(expression),
      BinaryExpression() => visitBinaryExpression(expression),
    };
  }

  T visitIntegerLiteral(IntegerLiteral expression);

  T visitBooleanLiteral(BooleanLiteral expression);

  T visitIdentifierExpression(IdentifierExpression expression);

  T visitLengthExpression(LengthExpression expression);

  T visitUnaryExpression(UnaryExpression expression);

  T visitBinaryExpression(BinaryExpression expression);
}
