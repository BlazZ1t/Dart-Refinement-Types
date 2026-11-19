import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/error/error.dart';
import 'package:dart_refinement_types/src/analyzer_rules/refinement_diagnostic_codes.dart';
import 'package:dart_refinement_types/src/refinement_visitor/refinement_visitor.dart';

final class RefinementAnalysisRule extends MultiAnalysisRule {
  RefinementAnalysisRule()
    : super(
        name: 'refinement_analysis',
        description: 'Validates refinement annotations and predicates.',
      );

  @override
  List<DiagnosticCode> get diagnosticCodes => RefinementDiagnosticCodes.all;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    registry.addAnnotation(
      this,
      RefinementVisitor(rule: this, context: context),
    );
  }
}
