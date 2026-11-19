import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/dart/element/type_provider.dart';
import 'package:analyzer/dart/element/type_system.dart';

final class PredicateAnalysisContext {
  final Map<String, DartType> symbols;
  final TypeSystem typeSystem;
  final TypeProvider typeProvider;

  PredicateAnalysisContext({
    required this.symbols,
    required this.typeSystem,
    required this.typeProvider,
  });
}
