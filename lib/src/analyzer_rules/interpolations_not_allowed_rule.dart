import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/error/error.dart';
import 'package:dart_refinement_types/src/refinement_visitor/refinement_visitor.dart';

class InterpolationsNotAllowedRule extends AnalysisRule {
  static const ruleName = 'interpolations_not_allowed';
  static const code = LintCode(
    ruleName,
    'Cannot use interpolation in refinement annotations',
  );

  @override
  DiagnosticCode get diagnosticCode => code;

  InterpolationsNotAllowedRule()
    : super(
        name: ruleName,
        description: 'Cannot use interpolation in refinement annotations. Use String literals instead',
      );

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    final visitor = RefinementVisitor(
      onInterpolationNotAllowed: (node) => reportAtNode(node),
    );

    registry.addAnnotation(this, visitor);
    super.registerNodeProcessors(registry, context);
  }
}
