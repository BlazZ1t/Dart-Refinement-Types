import 'package:dart_refinement_types/src/predicate_analyzer/predicate_analysis_context.dart';
import 'package:dart_refinement_types/src/predicate_analyzer/predicate_analysis_result.dart';
import 'package:dart_refinement_types/src/predicate_analyzer/predicate_ast_visitor_impl.dart';
import 'package:dart_refinement_types/src/predicate_parser/predicate_ast/predicate_ast.dart';

class PredicateAnalyzer {
  static PredicateAnalysisResult analyzePredicate(
    PredicateAnalysisContext context,
    PredicateExpression predicate,
  ) {
    final visitor = PredicateAstVisitorImpl(context);
    final rootType = visitor.visit(predicate);

    return PredicateAnalysisResult(rootType: rootType, errors: visitor.errors);
  }
}
