import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/dart/analysis/analysis_context_collection.dart';
import 'package:analyzer/dart/analysis/features.dart';
import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/error/listener.dart';
import 'package:analyzer/workspace/workspace.dart';
import 'package:dart_refinement_types/src/analyzer_rules/refinement_analysis_rule.dart';
import 'package:dart_refinement_types/src/analyzer_rules/refinement_diagnostic_codes.dart';
import 'package:dart_refinement_types/src/refinement_visitor/refinement_predicate.dart';
import 'package:dart_refinement_types/src/refinement_visitor/refinement_visitor.dart';
import 'package:test/test.dart';

void main() {
  late Directory directory;
  late AnalysisContextCollection collection;

  setUp(() async {
    directory = Directory.systemTemp.createTempSync('refinement_collection_');
    final library = await Isolate.resolvePackageUri(
      Uri.parse('package:dart_refinement_types/dart_refinement_types.dart'),
    );
    final config = File('${directory.path}/.dart_tool/package_config.json');
    config.createSync(recursive: true);
    config.writeAsStringSync(
      jsonEncode({
        'configVersion': 2,
        'packages': [
          {
            'name': 'dart_refinement_types',
            'rootUri': library!.resolve('../').toString(),
            'packageUri': 'lib/',
            'languageVersion': '3.13',
          },
        ],
      }),
    );
    collection = AnalysisContextCollection(includedPaths: [directory.path]);
  });

  tearDown(() async {
    await collection.dispose();
    directory.deleteSync(recursive: true);
  });

  Future<(_Context, RefinementVisitor)> resolve(String filename) async {
    final path = '${directory.path}/$filename';
    final session = collection.contextFor(path).currentSession;
    final result = await session.getResolvedUnit(path) as ResolvedUnitResult;
    final context = _Context(result);
    final rule = RefinementAnalysisRule()
      ..reporter = context.definingUnit.diagnosticReporter;
    return (context, RefinementVisitor(rule: rule, context: context));
  }

  test('binds imported typedef predicates to independent values', () async {
    const dependency = '''
import 'package:dart_refinement_types/dart_refinement_types.dart';

@Refinement(identifier: 'n', predicate: 'n > 0')
typedef Nat = int;

const bounded = Refinement(identifier: 'n', predicate: 'n < 10');
@bounded
typedef Bounded = Nat;

typedef Identity<T> = T;
typedef Forward = Identity<Identity<Nat>>;

@Refinement(identifier: 'xs', predicate: 'length(xs) <= 3')
typedef Short<T> = List<T>;

typedef Plain = int;
''';
    const uses = '''
import 'dependency.dart' as d;

d.Nat example(d.Nat x, d.Nat y, d.Bounded z, d.Short<d.Nat> items,
    int plain, d.Plain unannotated, d.Nat? nullable, d.Forward forwarded) {
  final inferred = x;
  final copied = inferred;
  final erased = x > 1 ? x : 0;
  final ambiguous = x > 1 ? 0 : x;
  final copiedAmbiguous = ambiguous;
  return inferred + copied + erased + ambiguous + copiedAmbiguous;
}
''';
    File('${directory.path}/dependency.dart').writeAsStringSync(dependency);
    File('${directory.path}/uses.dart').writeAsStringSync(uses);
    final (context, visitor) = await resolve('uses.dart');
    final function =
        context.definingUnit.unit.declarations.single as FunctionDeclaration;
    visitor.visitFunctionDeclaration(function);
    final parameters = function.functionExpression.parameters!;
    visitor.visitFormalParameterList(parameters);

    final facts = {
      for (final parameter in parameters.parameters)
        parameter.name!.lexeme: visitor.typePredicatesFor(
          parameter.declaredFragment!.element,
        ),
    };
    final x = facts['x']!.single;
    final y = facts['y']!.single;
    expect(x.ast.toString(), 'n > 0');
    expect(y.ast, same(x.ast));
    expect(
      x.bindings['n']!.element,
      parameters.parameters[0].declaredFragment!.element,
    );
    expect(
      y.bindings['n']!.element,
      parameters.parameters[1].declaredFragment!.element,
    );
    expect(x.bindings['n']!.element, isNot(y.bindings['n']!.element));

    expect(facts['z']!.map((predicate) => predicate.ast.toString()), [
      'n < 10',
      'n > 0',
    ]);
    expect(facts['forwarded']!.single.ast, same(x.ast));
    final list = facts['items']!.single;
    expect(list.ast.toString(), 'length(xs) <= 3');
    expect(list.bindings['xs']!.type.getDisplayString(), 'List<int>');
    for (final name in ['plain', 'unannotated', 'nullable']) {
      expect(facts[name], isEmpty, reason: name);
    }

    expect(x.origin.path, '${directory.path}/dependency.dart');
    expect(_textAt(dependency, x.origin), "'n > 0'");
    expect(_textAt(dependency, facts['z']!.first.origin), '@bounded');
    expect(x.checkLocation.path, '${directory.path}/uses.dart');
    expect(_textAt(uses, x.checkLocation), 'd.Nat');
    expect(x.checkLocation.offset, isNot(y.checkLocation.offset));
    expect(
      visitor.typePredicatesFor(function.declaredFragment!.element).single.ast,
      same(x.ast),
    );

    final body = function.functionExpression.body as BlockFunctionBody;
    final locals = body.block.statements
        .whereType<VariableDeclarationStatement>();
    final localsByName = {
      for (final declaration in locals)
        declaration.variables.variables.single.name.lexeme:
            declaration.variables.variables.single,
    };
    for (final variable in localsByName.values) {
      visitor.visitVariableDeclaration(variable);
    }
    List<RefinementPredicate> predicates(String name) => visitor
        .typePredicatesFor(localsByName[name]!.declaredFragment!.element);

    expect(predicates('inferred').single.ast, same(x.ast));
    final copied = predicates('copied').single;
    expect(copied.ast, same(x.ast));
    expect(
      copied.bindings['n']!.element,
      localsByName['copied']!.declaredFragment!.element,
    );
    expect(predicates('erased'), isEmpty);
    expect(predicates('ambiguous'), isEmpty);
    expect(predicates('copiedAmbiguous'), isEmpty);
    expect(context.listener.diagnostics, isEmpty);
  });

  test(
    'retains valid annotations and rejects invalid imported predicates',
    () async {
      const dependency = '''
import 'package:dart_refinement_types/dart_refinement_types.dart';

@Refinement(identifier: 'n', predicate: 'n >')
typedef SyntaxError = int;
@Refinement(identifier: 'n', predicate: 'length(n) > 0')
typedef TypeError = SyntaxError;
@Refinement(identifier: 'n', predicate: 'n + 1')
typedef NonBoolean = TypeError;
@Refinement(identifier: 'n')
typedef MissingPredicate = NonBoolean;
@Refinement(identifier: 'n', predicate: 'n > 2', predicate: 'n > 3')
typedef DuplicateArgument = MissingPredicate;
@Refinement(identifier: 'n', predicate: 'n > 4', extra: 0)
typedef UnknownArgument = DuplicateArgument;
const malformed = Refinement(identifier: 'n', predicate: 'n > 5', extra: 0);
const malformedReference = malformed;
@malformedReference
typedef MalformedReference = UnknownArgument;
@Refinement(identifier: 'n', predicate: 'n < 7')
typedef Valid = MalformedReference;
''';
      const uses = '''
import 'package:dart_refinement_types/dart_refinement_types.dart';
import 'dependency.dart' as d;

@FunctionRefinement(parameters: ['a'], returnIdentifier: 'r', predicate: 'r == a')
d.Valid example(d.Valid input) => input;

void declareValues() {
  @Refinement(identifier: 'n', predicate: 'n > 0')
  d.Valid first = 1, second = 2;
}
''';
      File('${directory.path}/dependency.dart').writeAsStringSync(dependency);
      File('${directory.path}/uses.dart').writeAsStringSync(uses);
      final (context, visitor) = await resolve('uses.dart');
      final [
        function as FunctionDeclaration,
        declarations as FunctionDeclaration,
      ] = context.definingUnit.unit.declarations;
      visitor.visitFormalParameterList(function.functionExpression.parameters!);
      final annotatedFunction = function.metadata.single;
      visitor.visitAnnotation(annotatedFunction);
      final functionPredicate = visitor
          .predicatesDeclaredAt(annotatedFunction)
          .single;
      final executable = function.declaredFragment!.element;
      expect(
        functionPredicate.bindings['a']!.element,
        executable.formalParameters.single,
      );
      expect(functionPredicate.bindings['r']!.element, executable);
      expect(
        visitor
            .typePredicatesFor(executable.formalParameters.single)
            .single
            .ast
            .toString(),
        'n < 7',
      );

      final body = declarations.functionExpression.body as BlockFunctionBody;
      final statement =
          body.block.statements.single as VariableDeclarationStatement;
      final variables = statement.variables;
      final annotatedVariables = variables.metadata.single;
      visitor.visitAnnotation(annotatedVariables);
      final predicates = visitor.predicatesDeclaredAt(annotatedVariables);
      expect(
        predicates.map((predicate) => predicate.bindings['n']!.element),
        variables.variables.map(
          (variable) => variable.declaredFragment!.element,
        ),
      );
      expect(_textAt(uses, predicates.first.origin), "'n > 0'");
      expect(context.listener.diagnostics, isEmpty);

      final (importContext, importVisitor) = await resolve('dependency.dart');
      for (final declaration
          in importContext.definingUnit.unit.declarations
              .whereType<TypeAlias>()) {
        final annotation = declaration.metadata.single;
        importVisitor.visitAnnotation(annotation);
        expect(
          importVisitor.predicatesDeclaredAt(annotation),
          hasLength(
            declaration.declaredFragment!.element.name == 'Valid' ? 1 : 0,
          ),
        );
      }
      expect(
        importContext.listener.diagnostics.map(
          (diagnostic) => diagnostic.diagnosticCode,
        ),
        unorderedEquals([
          RefinementDiagnosticCodes.invalidPredicate,
          RefinementDiagnosticCodes.invalidPredicate,
          RefinementDiagnosticCodes.predicateMustBeBoolean,
        ]),
      );
    },
  );
}

String _textAt(String source, RefinementLocation location) =>
    source.substring(location.offset, location.offset + location.length);

final class _Context implements RuleContext {
  _Context(this.result) {
    definingUnit = RuleContextUnit(
      file: result.session.resourceProvider.getFile(result.path),
      content: result.content,
      diagnosticReporter: DiagnosticReporter(
        listener,
        result.libraryFragment.source,
      ),
      unit: result.unit,
    );
  }

  final ResolvedUnitResult result;
  final listener = RecordingDiagnosticListener();

  @override
  late final RuleContextUnit definingUnit;
  @override
  RuleContextUnit get currentUnit => definingUnit;
  @override
  List<RuleContextUnit> get allUnits => [definingUnit];
  @override
  WorkspacePackage? get package => null;
  @override
  bool get isInLibDir => false;
  @override
  bool get isInTestDirectory => false;
  @override
  bool isFeatureEnabled(Feature feature) =>
      result.unit.featureSet.isEnabled(feature);
  @override
  get libraryElement => result.libraryElement;
  @override
  get typeProvider => result.typeProvider;
  @override
  get typeSystem => result.typeSystem;
}
