import 'package:dart_refinement_types/src/predicate_parser/predicate_ast/predicate_ast_visitor.dart';

/// The domain representation of an expression in a refinement predicate.
///
/// Parser-specific details, such as precedence rules and parentheses, are not
/// represented here. They are reflected by the shape of the expression tree.
sealed class PredicateExpression {
  const PredicateExpression();

  @override
  String toString() => const _PredicateAstStringVisitor().visit(this);
}

/// An integer literal, such as `42`.
final class IntegerLiteral extends PredicateExpression {
  const IntegerLiteral(this.value);

  final int value;
}

/// A boolean literal: either `true` or `false`.
final class BooleanLiteral extends PredicateExpression {
  const BooleanLiteral(this.value);

  final bool value;
}

/// A reference to a value by name.
final class IdentifierExpression extends PredicateExpression {
  const IdentifierExpression(this.name);

  final String name;
}

/// The length of an identified value, such as `length(items)`.
final class LengthExpression extends PredicateExpression {
  const LengthExpression(this.identifier);

  final IdentifierExpression identifier;
}

/// An operation with a single operand.
final class UnaryExpression extends PredicateExpression {
  const UnaryExpression({required this.operator, required this.operand});

  final UnaryOperator operator;
  final PredicateExpression operand;
}

/// An operation with a left and a right operand.
final class BinaryExpression extends PredicateExpression {
  const BinaryExpression({
    required this.left,
    required this.operator,
    required this.right,
  });

  final PredicateExpression left;
  final BinaryOperator operator;
  final PredicateExpression right;
}

/// Operators accepted by a [UnaryExpression].
enum UnaryOperator {
  logicalNot('!'),
  positive('+'),
  negate('-');

  const UnaryOperator(this.symbol);

  final String symbol;
}

/// Operators accepted by a [BinaryExpression].
enum BinaryOperator {
  logicalOr('||'),
  logicalAnd('&&'),
  equal('=='),
  notEqual('!='),
  lessThan('<'),
  lessThanOrEqual('<='),
  greaterThan('>'),
  greaterThanOrEqual('>='),
  add('+'),
  subtract('-'),
  multiply('*'),
  divide('/'),
  remainder('%');

  const BinaryOperator(this.symbol);

  final String symbol;
}

final class _PredicateAstStringVisitor extends PredicateAstVisitor<String> {
  const _PredicateAstStringVisitor();

  static const _unaryPrecedence = 7;

  @override
  String visitIntegerLiteral(IntegerLiteral expression) {
    return expression.value.toString();
  }

  @override
  String visitBooleanLiteral(BooleanLiteral expression) {
    return expression.value.toString();
  }

  @override
  String visitIdentifierExpression(IdentifierExpression expression) {
    return expression.name;
  }

  @override
  String visitLengthExpression(LengthExpression expression) {
    return 'length(${visit(expression.identifier)})';
  }

  @override
  String visitUnaryExpression(UnaryExpression expression) {
    final operand = _formatOperand(expression.operand, _unaryPrecedence);
    return '${expression.operator.symbol}$operand';
  }

  @override
  String visitBinaryExpression(BinaryExpression expression) {
    final precedence = _binaryPrecedence(expression.operator);
    final left = _formatOperand(expression.left, precedence);
    // Binary operators are left-associative, so an equally tight right operand
    // needs parentheses to preserve the tree's grouping.
    final right = _formatOperand(expression.right, precedence + 1);
    return '$left ${expression.operator.symbol} $right';
  }

  String _formatOperand(PredicateExpression expression, int minimumPrecedence) {
    final formatted = visit(expression);
    if (expression is BinaryExpression &&
        _binaryPrecedence(expression.operator) < minimumPrecedence) {
      return '($formatted)';
    }
    return formatted;
  }

  // Matches the operator precedence in RefinementPredicate.g4.
  int _binaryPrecedence(BinaryOperator operator) {
    return switch (operator) {
      BinaryOperator.logicalOr => 1,
      BinaryOperator.logicalAnd => 2,
      BinaryOperator.equal || BinaryOperator.notEqual => 3,
      BinaryOperator.lessThan ||
      BinaryOperator.lessThanOrEqual ||
      BinaryOperator.greaterThan ||
      BinaryOperator.greaterThanOrEqual => 4,
      BinaryOperator.add || BinaryOperator.subtract => 5,
      BinaryOperator.multiply ||
      BinaryOperator.divide ||
      BinaryOperator.remainder => 6,
    };
  }
}
