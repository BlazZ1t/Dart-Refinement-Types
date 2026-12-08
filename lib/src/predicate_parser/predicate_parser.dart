import 'package:antlr4/antlr4.dart';
import 'package:dart_refinement_types/src/exceptions/predicate_analyzer_exception.dart';
import 'package:dart_refinement_types/src/predicate_parser/generated/RefinementPredicateBaseVisitor.dart';
import 'package:dart_refinement_types/src/predicate_parser/generated/RefinementPredicateLexer.dart';
import 'package:dart_refinement_types/src/predicate_parser/generated/RefinementPredicateParser.dart';
import 'package:dart_refinement_types/src/predicate_parser/generated/RefinementPredicateVisitor.dart';
import 'package:dart_refinement_types/src/predicate_parser/predicate_ast/predicate_ast.dart';

final class PredicateParser {
  static PredicateExpression parsePredicateString(String predicate) {
    final errors = _PredicateSyntaxErrorListener();
    final lexer = RefinementPredicateLexer(InputStream.fromString(predicate))
      ..removeErrorListeners()
      ..addErrorListener(errors);
    final tokens = CommonTokenStream(lexer);
    final parser = RefinementPredicateParser(tokens)
      ..removeErrorListeners()
      ..addErrorListener(errors);

    final tree = parser.predicate();
    if (errors.messages.isNotEmpty) {
      throw PredicateSyntaxException(errors.messages.join('\n'));
    }

    return _buildAst(tree);
  }

  static bool isIdentifier(String value) {
    final lexer = RefinementPredicateLexer(InputStream.fromString(value))
      ..removeErrorListeners();
    final token = lexer.nextToken();
    return token.type == RefinementPredicateLexer.TOKEN_IDENTIFIER &&
        token.text == value;
  }

  static PredicateExpression _buildAst(PredicateContext tree) {
    final RefinementPredicateVisitor<PredicateExpression> visitor =
        _PredicateAstVisitor();
    return visitor.visitPredicate(tree) ??
        (throw StateError('The predicate did not produce an expression.'));
  }
}

final class _PredicateSyntaxErrorListener extends BaseErrorListener {
  final messages = <String>[];

  @override
  void syntaxError(
    Recognizer<ATNSimulator> recognizer,
    Object? offendingSymbol,
    int? line,
    int charPositionInLine,
    String msg,
    RecognitionException? e,
  ) {
    messages.add('Line $line, column ${charPositionInLine + 1}: $msg');
  }
}

final class _PredicateAstVisitor
    extends RefinementPredicateBaseVisitor<PredicateExpression> {
  @override
  PredicateExpression visitPredicate(PredicateContext ctx) {
    return _visitRequired(ctx.expression());
  }

  @override
  PredicateExpression visitExpression(ExpressionContext ctx) {
    return _visitRequired(ctx.logicalOr());
  }

  @override
  PredicateExpression visitLogicalOr(LogicalOrContext ctx) {
    return _foldBinary(ctx.logicalAnds(), ctx);
  }

  @override
  PredicateExpression visitLogicalAnd(LogicalAndContext ctx) {
    return _foldBinary(ctx.equalitys(), ctx);
  }

  @override
  PredicateExpression visitEquality(EqualityContext ctx) {
    return _foldBinary(ctx.relationals(), ctx);
  }

  @override
  PredicateExpression visitRelational(RelationalContext ctx) {
    return _foldBinary(ctx.additives(), ctx);
  }

  @override
  PredicateExpression visitAdditive(AdditiveContext ctx) {
    return _foldBinary(ctx.multiplicatives(), ctx);
  }

  @override
  PredicateExpression visitMultiplicative(MultiplicativeContext ctx) {
    return _foldBinary(ctx.unarys(), ctx);
  }

  @override
  PredicateExpression visitUnary(UnaryContext ctx) {
    final primary = ctx.primary();
    if (primary != null) {
      return _visitRequired(primary);
    }

    final operand = _visitRequired(ctx.unary());
    final operatorNode = ctx.children?.whereType<TerminalNode>().firstOrNull;
    if (operatorNode == null) {
      throw StateError('A unary expression is missing its operator.');
    }

    return UnaryExpression(
      operator: _unaryOperator(operatorNode.symbol.type),
      operand: operand,
    );
  }

  @override
  PredicateExpression visitPrimary(PrimaryContext ctx) {
    final integer = ctx.INTEGER();
    if (integer != null) {
      final token = integer.symbol;
      final value = int.tryParse(token.text!);
      if (value == null) {
        throw PredicateSyntaxException(
          'Line ${token.line}, column ${token.charPositionInLine + 1}: '
          'Integer literal is out of range.',
        );
      }
      return IntegerLiteral(value);
    }

    final boolean = ctx.BOOLEAN();
    if (boolean != null) {
      return BooleanLiteral(boolean.symbol.text == 'true');
    }

    final identifier = ctx.IDENTIFIER();
    if (identifier != null) {
      return IdentifierExpression(identifier.symbol.text!);
    }

    final lengthExpression = ctx.lengthExpression();
    if (lengthExpression != null) {
      return _visitRequired(lengthExpression);
    }

    final parenthesizedExpression = ctx.expression();
    if (parenthesizedExpression != null) {
      return _visitRequired(parenthesizedExpression);
    }

    throw StateError('Unknown primary expression.');
  }

  @override
  PredicateExpression visitLengthExpression(LengthExpressionContext ctx) {
    final identifier = ctx.IDENTIFIER()?.symbol.text;
    if (identifier == null) {
      throw StateError('A length expression is missing its identifier.');
    }

    return LengthExpression(IdentifierExpression(identifier));
  }

  PredicateExpression _foldBinary(
    List<ParserRuleContext> operands,
    ParserRuleContext context,
  ) {
    if (operands.isEmpty) {
      throw StateError('A binary expression is missing its operands.');
    }

    final operators =
        context.children?.whereType<TerminalNode>().toList() ??
        const <TerminalNode>[];
    if (operators.length != operands.length - 1) {
      throw StateError('A binary expression is malformed.');
    }

    var expression = _visitRequired(operands.first);
    for (var index = 0; index < operators.length; index++) {
      expression = BinaryExpression(
        left: expression,
        operator: _binaryOperator(operators[index].symbol.type),
        right: _visitRequired(operands[index + 1]),
      );
    }

    return expression;
  }

  PredicateExpression _visitRequired(ParseTree? tree) {
    if (tree == null) {
      throw StateError('The parse tree is missing an expression.');
    }

    return visit(tree) ??
        (throw StateError(
          'The parse tree node did not produce an expression.',
        ));
  }

  UnaryOperator _unaryOperator(int tokenType) {
    return switch (tokenType) {
      RefinementPredicateParser.TOKEN_NOT => UnaryOperator.logicalNot,
      RefinementPredicateParser.TOKEN_PLUS => UnaryOperator.positive,
      RefinementPredicateParser.TOKEN_MINUS => UnaryOperator.negate,
      _ => throw StateError('Unknown unary operator token: $tokenType.'),
    };
  }

  BinaryOperator _binaryOperator(int tokenType) {
    return switch (tokenType) {
      RefinementPredicateParser.TOKEN_OR => BinaryOperator.logicalOr,
      RefinementPredicateParser.TOKEN_AND => BinaryOperator.logicalAnd,
      RefinementPredicateParser.TOKEN_EQ => BinaryOperator.equal,
      RefinementPredicateParser.TOKEN_NE => BinaryOperator.notEqual,
      RefinementPredicateParser.TOKEN_LT => BinaryOperator.lessThan,
      RefinementPredicateParser.TOKEN_LE => BinaryOperator.lessThanOrEqual,
      RefinementPredicateParser.TOKEN_GT => BinaryOperator.greaterThan,
      RefinementPredicateParser.TOKEN_GE => BinaryOperator.greaterThanOrEqual,
      RefinementPredicateParser.TOKEN_PLUS => BinaryOperator.add,
      RefinementPredicateParser.TOKEN_MINUS => BinaryOperator.subtract,
      RefinementPredicateParser.TOKEN_MUL => BinaryOperator.multiply,
      RefinementPredicateParser.TOKEN_DIV => BinaryOperator.divide,
      RefinementPredicateParser.TOKEN_MOD => BinaryOperator.remainder,
      _ => throw StateError('Unknown binary operator token: $tokenType.'),
    };
  }
}
