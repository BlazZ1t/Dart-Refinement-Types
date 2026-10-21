import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/error/error.dart';
import 'package:dart_refinement_types/src/refinement_visitor/refinement_visitor.dart';

class WrongRefinementAppliedRule extends AnalysisRule {
  static const String ruleName = 'wrong_refinement';
  static const LintCode code = LintCode(
    ruleName,
    'Wrong refinement annotation applied',
  );

  WrongRefinementAppliedRule()
    : super(
        name: ruleName,
        description: 'Wrong refinement annotation applied (@Refinement on function or @FunctionRefinement on variable/typedef)',
      );

  @override
  DiagnosticCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    final packageRoot = context.package?.root;
    final visitor = RefinementVisitor(
      onWrongRefinement: (node) => reportAtNode(node),
      predicateLogPath: packageRoot?.getFile('.dart_refinement_types.log').path,
      sourcePath: context.definingUnit.file.path,
    );
    registry.addAnnotation(this, visitor);
  }
}
