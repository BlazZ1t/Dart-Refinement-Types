// Generated from RefinementPredicate.g4 by ANTLR 4.13.2
// ignore_for_file: unused_import, unused_local_variable, prefer_single_quotes
import 'package:antlr4/antlr4.dart';

import 'RefinementPredicateParser.dart';

/// This abstract class defines a complete generic visitor for a parse tree
/// produced by [RefinementPredicateParser].
///
/// [T] is the eturn type of the visit operation. Use `void` for
/// operations with no return type.
abstract class RefinementPredicateVisitor<T> extends ParseTreeVisitor<T> {
  /// Visit a parse tree produced by [RefinementPredicateParser.predicate].
  /// [ctx] the parse tree.
  /// Return the visitor result.
  T? visitPredicate(PredicateContext ctx);

  /// Visit a parse tree produced by [RefinementPredicateParser.expression].
  /// [ctx] the parse tree.
  /// Return the visitor result.
  T? visitExpression(ExpressionContext ctx);

  /// Visit a parse tree produced by [RefinementPredicateParser.logicalOr].
  /// [ctx] the parse tree.
  /// Return the visitor result.
  T? visitLogicalOr(LogicalOrContext ctx);

  /// Visit a parse tree produced by [RefinementPredicateParser.logicalAnd].
  /// [ctx] the parse tree.
  /// Return the visitor result.
  T? visitLogicalAnd(LogicalAndContext ctx);

  /// Visit a parse tree produced by [RefinementPredicateParser.equality].
  /// [ctx] the parse tree.
  /// Return the visitor result.
  T? visitEquality(EqualityContext ctx);

  /// Visit a parse tree produced by [RefinementPredicateParser.relational].
  /// [ctx] the parse tree.
  /// Return the visitor result.
  T? visitRelational(RelationalContext ctx);

  /// Visit a parse tree produced by [RefinementPredicateParser.additive].
  /// [ctx] the parse tree.
  /// Return the visitor result.
  T? visitAdditive(AdditiveContext ctx);

  /// Visit a parse tree produced by [RefinementPredicateParser.multiplicative].
  /// [ctx] the parse tree.
  /// Return the visitor result.
  T? visitMultiplicative(MultiplicativeContext ctx);

  /// Visit a parse tree produced by [RefinementPredicateParser.unary].
  /// [ctx] the parse tree.
  /// Return the visitor result.
  T? visitUnary(UnaryContext ctx);

  /// Visit a parse tree produced by [RefinementPredicateParser.primary].
  /// [ctx] the parse tree.
  /// Return the visitor result.
  T? visitPrimary(PrimaryContext ctx);

  /// Visit a parse tree produced by [RefinementPredicateParser.lengthExpression].
  /// [ctx] the parse tree.
  /// Return the visitor result.
  T? visitLengthExpression(LengthExpressionContext ctx);
}