import 'dart:async';

import 'package:analysis_server_plugin/plugin.dart';
import 'package:analysis_server_plugin/registry.dart';
import 'package:dart_refinement_types/src/analyzer_rules/refinement_analysis_rule.dart';

final plugin = RefinementTypesPlugin();

class RefinementTypesPlugin extends Plugin {
  @override
  String get name => 'Refinement Types';

  @override
  FutureOr<void> register(PluginRegistry registry) {
    registry.registerWarningRule(RefinementAnalysisRule());
  }
}
