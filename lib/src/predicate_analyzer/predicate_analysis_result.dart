import 'package:dart_refinement_types/src/predicate_analyzer/predicate_error.dart';
import 'package:dart_refinement_types/src/predicate_analyzer/predicate_type.dart';

final class PredicateAnalysisResult {
  const PredicateAnalysisResult({required this.rootType, required this.errors});

  final PredicateType rootType;
  final List<PredicateAnalysisError> errors;

  bool get isValid => errors.isEmpty;
}
