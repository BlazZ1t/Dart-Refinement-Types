import 'dart:io';

import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/dart/analysis/analysis_context_collection.dart';
import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/type_provider.dart';
import 'package:analyzer/dart/element/type_system.dart';
import 'package:analyzer/error/listener.dart';
import 'package:analyzer/file_system/overlay_file_system.dart';
import 'package:analyzer/file_system/physical_file_system.dart';
import 'package:analyzer/workspace/workspace.dart';
import 'package:dart_refinement_types/src/analyzer_rules/refinement_analysis_rule.dart';
import 'package:dart_refinement_types/src/analyzer_rules/refinement_diagnostic_codes.dart';
import 'package:dart_refinement_types/src/refinement_visitor/refinement_visitor.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

void main() {
  test(
    'reports function refinement diagnostics on resolved annotations',
    () async {
      const source = r"""
import 'package:dart_refinement_types/dart_refinement_types.dart' as real;

const badPredicate = 'missing > 0';
const refinement = real.FunctionRefinement(predicate: badPredicate);
const aliases = ['_', ...['middle_'], '_'];

@real.FunctionRefinement(parameters: aliases, returnIdentifier: 'result',
    predicate: 'result == ' 'middle_')
int withBindings(int first, int middle, [int last = 0]) => middle;

@real.FunctionRefinement(predicate: badPredicate)
void withConstantPredicate() {}

@refinement
void withConstantAnnotation() {}

@real.FunctionRefinement(predicate: 'true @')
void lexerError() {}

@real.FunctionRefinement(predicate: '1 >')
void parserError() {}

@real.FunctionRefinement(predicate: '1')
void nonBooleanPredicate() {}

@real.FunctionRefinement(predicate: 'tr${'ue'}')
void interpolation() {}

@real.FunctionRefinement(parameters: [''], predicate: 'ignored')
void emptyAlias(int value) {}

@real.FunctionRefinement(namedParameters: {'value': 'length'}, predicate: 'ignored')
void reservedAlias({int value = 0}) {}

@real.FunctionRefinement(returnIdentifier: 'true', predicate: 'ignored')
int reservedReturnAlias() => 0;

@real.FunctionRefinement(returnIdentifier: 'result', parameters: ['result'],
    predicate: 'ignored')
int duplicateAlias(int value) => 0;

@real.FunctionRefinement(namedParameters: {'absent': 'value'}, predicate: 'ignored')
void unknownNamedParameter() {}

@real.FunctionRefinement(parameters: ['_'], predicate: '_ > 0')
void skippedParameter(int value) {}

@real.FunctionRefinement(parameters: ['tooMany'], predicate: 'true')
void wrongArity() {}

@real.FunctionRefinement()
void missingPredicate(int value) {}

@real.FunctionRefinement(parameters: ['value'], predicate: 5)
void invalidConstant(int value) {}

class FunctionRefinement {
  const FunctionRefinement({required this.predicate});
  final String predicate;
}

@FunctionRefinement(predicate: 'ignored')
void unrelatedAnnotation() {}

@real.Refinement(identifier: 'value', predicate: badPredicate)
typedef Value = int;
""";
      final root = Directory.current.path;
      final path = p.join(root, 'refinement_visitor_test_fixture.dart');
      final files = OverlayResourceProvider(PhysicalResourceProvider.INSTANCE);
      files.setOverlay(path, content: source, modificationStamp: 0);
      final collection = AnalysisContextCollection(
        includedPaths: [root],
        resourceProvider: files,
      );
      addTearDown(collection.dispose);
      final result =
          await collection.contextFor(path).currentSession.getResolvedUnit(path)
              as ResolvedUnitResult;

      final listener = RecordingDiagnosticListener();
      final rule = RefinementAnalysisRule()
        ..reporter = DiagnosticReporter(
          listener,
          result.libraryFragment.source,
        );
      result.unit.accept(
        _AnnotationVisitor(
          RefinementVisitor(rule: rule, context: _RuleContext(result)),
        ),
      );

      expect(
        listener.diagnostics.map(
          (diagnostic) => (
            diagnostic.diagnosticCode,
            source.substring(
              diagnostic.offset,
              diagnostic.offset + diagnostic.length,
            ),
          ),
        ),
        unorderedEquals([
          (RefinementDiagnosticCodes.invalidPredicate, 'badPredicate'),
          (RefinementDiagnosticCodes.invalidPredicate, '@refinement'),
          (RefinementDiagnosticCodes.invalidPredicate, "'true @'"),
          (RefinementDiagnosticCodes.invalidPredicate, "'1 >'"),
          (RefinementDiagnosticCodes.predicateMustBeBoolean, "'1'"),
          (RefinementDiagnosticCodes.interpolationNotAllowed, r"'tr${'ue'}'"),
          (RefinementDiagnosticCodes.invalidIdentifier, "''"),
          (RefinementDiagnosticCodes.invalidIdentifier, "'length'"),
          (RefinementDiagnosticCodes.invalidIdentifier, "'true'"),
          (RefinementDiagnosticCodes.duplicateIdentifier, "'result'"),
          (RefinementDiagnosticCodes.namedParameterNotDefined, "'absent'"),
          (RefinementDiagnosticCodes.invalidPredicate, "'_ > 0'"),
          (
            RefinementDiagnosticCodes.positionalParameterCountMismatch,
            "['tooMany']",
          ),
          (RefinementDiagnosticCodes.invalidPredicate, 'badPredicate'),
        ]),
      );
    },
  );
}

class _AnnotationVisitor extends RecursiveAstVisitor<void> {
  _AnnotationVisitor(this.visitor);

  final RefinementVisitor visitor;

  @override
  void visitAnnotation(Annotation node) => node.accept(visitor);
}

class _RuleContext implements RuleContext {
  _RuleContext(this.result);

  final ResolvedUnitResult result;

  @override
  WorkspacePackage? get package => null;

  @override
  TypeProvider get typeProvider => result.typeProvider;

  @override
  TypeSystem get typeSystem => result.typeSystem;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
