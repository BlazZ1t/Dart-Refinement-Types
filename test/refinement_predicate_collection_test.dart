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
import 'package:dart_refinement_types/src/verification/smt_emitter.dart';
import 'package:dart_refinement_types/src/verification/verification_condition.dart';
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

  test('builds separate initializer checks with only incoming facts', () async {
    const source = '''
import 'package:dart_refinement_types/dart_refinement_types.dart';
import 'dependency.dart';

@Refinement(identifier: 'n', predicate: 'n < 2')
Nat positive = 1, negative = -1;

void check(final Nat input) {
  @Refinement(identifier: 'x', predicate: 'x >= 1')
  int safe = input;
  @Refinement(identifier: 'x', predicate: 'x > 1')
  int unsafe = input;
  @Refinement(identifier: 'x', predicate: 'x < 0')
  Nat pending;
  @Refinement(identifier: 'x', predicate: 'x < 0')
  int unsupported = input + 1;
}
''';
    File('${directory.path}/dependency.dart').writeAsStringSync('''
import 'package:dart_refinement_types/dart_refinement_types.dart';
@Refinement(identifier: 'n', predicate: 'n > 0')
typedef Nat = int;
''');
    File('${directory.path}/conditions.dart').writeAsStringSync(source);
    final (context, visitor) = await resolve('conditions.dart');
    final [
      top as TopLevelVariableDeclaration,
      function as FunctionDeclaration,
    ] = context.definingUnit.unit.declarations;
    visitor.visitFormalParameterList(function.functionExpression.parameters!);
    final body = function.functionExpression.body as BlockFunctionBody;
    final locals = [
      for (final statement
          in body.block.statements.whereType<VariableDeclarationStatement>())
        ...statement.variables.variables,
    ];
    for (final variable in [...top.variables.variables, ...locals]) {
      visitor.visitVariableDeclaration(variable);
    }
    visitor.visitAnnotation(top.metadata.single);
    expect(visitor.predicatesDeclaredAt(top.metadata.single), hasLength(2));
    final [positive, negative, safe, unsafe, unsupported] =
        visitor.verificationConditions;
    expect(context.listener.diagnostics, isEmpty);
    expect(negative.assumptions.single.ast.toString(), 'value == -1');
    expect(negative.goal.map((predicate) => predicate.ast.toString()), [
      'n < 2',
      'n > 0',
    ]);
    expect(
      visitor.requirementsFor(locals[2].declaredFragment!.element),
      hasLength(2),
    );
    expect(safe.assumptions.single.ast.toString(), 'n > 0');
    expect(unsafe.goal.single.ast.toString(), 'x > 1');
    expect(_textAt(source, safe.location), "'x >= 1'");

    final script = SmtEmitter.emit(safe);
    expect(script.text, '''
(declare-const v0 Int)
(define-fun p0 ((a0 Int)) Bool (> a0 0))
(define-fun p1 ((a0 Int)) Bool (>= a0 1))
(assert (p0 v0))
(assert (not (p1 v0)))
(check-sat)
''');
    expect(SmtEmitter.emit(safe).text, script.text);
    expect(
      script.sourceAtLine(1)?.origin,
      safe.bindings.values.single.location,
    );
    final importedSource = script.sourceAtLine(2)!;
    expect(importedSource.origin.path, '${directory.path}/dependency.dart');
    expect(importedSource.checkLocation, safe.location);
    expect(script.sourceAtLine(5)?.origin, safe.goal.single.origin);
    expect(script.sourceAtLine(7), isNull);
    expect(
      () => SmtEmitter.emit(unsupported),
      throwsA(same(unsupported.issue)),
    );

    await _expectZ3(script, 'unsat');
    await _expectZ3(SmtEmitter.emit(unsafe), 'sat');
    await _expectZ3(SmtEmitter.emit(positive), 'unsat');
    await _expectZ3(SmtEmitter.emit(negative), 'sat');
  });

  test(
    'emits one length per binding and reuses predicate definitions',
    () async {
      const source = '''
import 'package:dart_refinement_types/dart_refinement_types.dart';

@Refinement(identifier: 'xs', predicate: 'length(xs) <= 3 && length(xs) >= 1')
typedef Short = List<int>;

class Example {
  @Refinement(identifier: 'items', predicate: 'length(items) == 2')
  Short field = [1, 2];
}

void check(Short first, Short second) {}
''';
      File('${directory.path}/lists.dart').writeAsStringSync(source);
      final (context, visitor) = await resolve('lists.dart');
      final declarations = context.definingUnit.unit.declarations;
      final classDeclaration = declarations[1] as ClassDeclaration;
      final field = classDeclaration.body.members
          .whereType<FieldDeclaration>()
          .single;
      visitor.visitVariableDeclaration(field.fields.variables.single);
      final fieldScript = SmtEmitter.emit(
        visitor.verificationConditions.single,
      );
      expect(fieldScript.text, contains('(assert (>= v0 0))'));
      expect('(declare-const'.allMatches(fieldScript.text), hasLength(1));
      expect(visitor.verificationConditions.single.goal, hasLength(2));
      await _expectZ3(fieldScript, 'unsat');

      final function = declarations.last as FunctionDeclaration;
      final parameters = function.functionExpression.parameters!;
      visitor.visitFormalParameterList(parameters);
      final elements = parameters.parameters.map(
        (parameter) => parameter.declaredFragment!.element,
      );
      final [first, second] = [
        for (final element in elements)
          visitor.typePredicatesFor(element).single,
      ];
      final condition = VerificationCondition(
        bindings: {
          for (final predicate in [first, second])
            predicate.bindings.values.single.element.baseElement: (
              type: predicate.bindings.values.single.type,
              location: predicate.checkLocation,
            ),
        },
        assumptions: [first],
        goal: [second],
        location: second.checkLocation,
      );
      final script = SmtEmitter.emit(condition);
      expect(script.text, '''
(declare-const v0 Int)
(declare-const v1 Int)
(define-fun p0 ((a0 Int)) Bool (and (<= a0 3) (>= a0 1)))
(assert (>= v0 0))
(assert (>= v1 0))
(assert (p0 v0))
(assert (not (p0 v1)))
(check-sat)
''');
      await _expectZ3(script, 'sat');
    },
  );

  test(
    'keeps grouping, uses Euclidean division, and rejects unknown divisors',
    () async {
      const source = '''
import 'package:dart_refinement_types/dart_refinement_types.dart';
void check() {
  @Refinement(identifier: 'x', predicate: 'x / 3 == -3 && x / -3 == 3 && x % -3 == 2 && x - (3 - 2) == -8')
  int signed = -7;
  @Refinement(identifier: 'x', predicate: 'x / 0 == 0')
  int zero = 1;
  @Refinement(identifier: 'x', predicate: 'x % x == 0')
  int symbolic = 1;
  @Refinement(identifier: 'value', predicate: '!value')
  bool boolean = false;
}
''';
      File('${directory.path}/arithmetic.dart').writeAsStringSync(source);
      final (context, visitor) = await resolve('arithmetic.dart');
      final function =
          context.definingUnit.unit.declarations.single as FunctionDeclaration;
      final body = function.functionExpression.body as BlockFunctionBody;
      for (final statement
          in body.block.statements.whereType<VariableDeclarationStatement>()) {
        visitor.visitVariableDeclaration(statement.variables.variables.single);
      }
      final [signed, zero, symbolic, boolean] = visitor.verificationConditions;
      final script = SmtEmitter.emit(signed);
      expect(script.text, contains('(div a0 (- 3))'));
      expect(script.text, contains('(mod a0 (- 3))'));
      expect(script.text, contains('(- a0 (- 3 2))'));
      for (final condition in [zero, symbolic]) {
        expect(
          () => SmtEmitter.emit(condition),
          throwsA(
            isA<UnverifiableExpression>().having(
              (issue) => issue.source.checkLocation,
              'check location',
              condition.location,
            ),
          ),
        );
      }
      final boolScript = SmtEmitter.emit(boolean);
      expect(boolScript.text, contains('(declare-const v0 Bool)'));
      await _expectZ3(script, 'unsat');
      await _expectZ3(boolScript, 'unsat');
    },
  );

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

// Keep Dart-only tests runnable without Z3. Set Z3_PATH to check the queries
// against the real solver as well.
Future<void> _expectZ3(SmtScript script, String expected) async {
  final executable = Platform.environment['Z3_PATH'];
  if (executable == null) return;
  final process = await Process.start(executable, ['-smt2', '-in', '-T:2']);
  final output = process.stdout.transform(utf8.decoder).join();
  final errors = process.stderr.transform(utf8.decoder).join();
  process.stdin.write(script.text);
  await process.stdin.close();
  expect(await process.exitCode, 0);
  expect(await errors, isEmpty);
  expect((await output).trim(), expected);
}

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
