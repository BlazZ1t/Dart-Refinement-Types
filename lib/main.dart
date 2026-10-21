import 'dart:async';

import 'package:analysis_server_plugin/plugin.dart';
import 'package:analysis_server_plugin/registry.dart';
import 'package:dart_refinement_types/src/analyzer_rules/interpolations_not_allowed_rule.dart';
import 'package:dart_refinement_types/src/analyzer_rules/wrong_refinement_applied_rule.dart';

final plugin = RefinementTypesPlugin();

class RefinementTypesPlugin extends Plugin {
  @override
  String get name => 'Refinement Types';

  @override
  FutureOr<void> register(PluginRegistry registry) {
    registry.registerWarningRule(WrongRefinementAppliedRule());
    registry.registerWarningRule(InterpolationsNotAllowedRule());
  }
}
