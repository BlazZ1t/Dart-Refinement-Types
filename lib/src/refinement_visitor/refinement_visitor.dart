import 'dart:io';

import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/constant/value.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/nullability_suffix.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:dart_refinement_types/src/analyzer_rules/refinement_diagnostic_codes.dart';
import 'package:dart_refinement_types/src/exceptions/predicate_analyzer_exception.dart';
import 'package:dart_refinement_types/src/predicate_analyzer/predicate_analysis_context.dart';
import 'package:dart_refinement_types/src/predicate_analyzer/predicate_analyzer.dart';
import 'package:dart_refinement_types/src/predicate_analyzer/predicate_type.dart';
import 'package:dart_refinement_types/src/predicate_parser/predicate_ast/predicate_ast.dart';
import 'package:dart_refinement_types/src/predicate_parser/predicate_parser.dart';
import 'package:dart_refinement_types/src/refinement_visitor/refinement_predicate.dart';
import 'package:dart_refinement_types/src/verification/initializer_condition.dart';
import 'package:dart_refinement_types/src/verification/verification_condition.dart';

class RefinementVisitor extends SimpleAstVisitor<void> {
  RefinementVisitor({required this.rule, required this.context});

  static const _annotationLibrary =
      'package:dart_refinement_types/src/refinement.dart';

  final MultiAnalysisRule rule;
  final RuleContext context;

  final _declaredPredicates = <Annotation, List<RefinementPredicate>>{};
  final _visitedAnnotations = <Annotation>{};
  final _typePredicates = <Element, List<RefinementPredicate>>{};
  final _aliasPredicates = <TypeAliasElement, List<RefinementPredicate>>{};
  final _requirements = <Element, List<RefinementPredicate>>{};
  final _verificationConditions = <Element, VerificationCondition>{};

  List<RefinementPredicate> requirementsFor(Element element) =>
      _requirements[element.baseElement] ?? const [];

  List<VerificationCondition> get verificationConditions =>
      List.unmodifiable(_verificationConditions.values);

  List<RefinementPredicate> predicatesDeclaredAt(Annotation annotation) =>
      List.unmodifiable(_declaredPredicates[annotation] ?? const []);

  /// Refinements supplied by this binding's type. The check determines whether
  /// to use them as facts about an input or requirements on a destination.
  List<RefinementPredicate> typePredicatesFor(Element element) =>
      _typePredicates[element.baseElement] ?? const [];

  @override
  void visitAnnotation(Annotation node) {
    if (!_visitedAnnotations.add(node)) return;
    final annotation = node.elementAnnotation?.computeConstantValue();
    if (annotation == null) return;
    final name = _refinementName(annotation);
    if (name == null || !_hasValidArguments(annotation, node.arguments)) return;

    final target = switch (node.parent) {
      FieldDeclaration(:final fields) => fields,
      TopLevelVariableDeclaration(:final variables) => variables,
      final parent => parent,
    };
    if (name == 'Refinement' &&
        (target is VariableDeclarationList || target is TypeAlias)) {
      _analyzeValueRefinement(node, target, annotation);
      return;
    }

    if (name == 'FunctionRefinement' && target is FunctionDeclaration) {
      _analyzeFunctionRefinement(node, target, annotation);
      return;
    }

    rule.reportAtNode(
      node,
      diagnosticCode: RefinementDiagnosticCodes.wrongRefinement,
    );
  }

  String? _refinementName(DartObject annotation) {
    final type = annotation.type;
    if (type is! InterfaceType ||
        type.element.library.uri.toString() != _annotationLibrary) {
      return null;
    }

    final name = type.element.name;
    if (name != 'Refinement' && name != 'FunctionRefinement') return null;

    // Constant evaluation can retain a constructor call with missing arguments.
    if (annotation.constructorInvocation case final invocation?) {
      final arguments = invocation.namedArguments;
      if (!arguments.containsKey('predicate') ||
          name == 'Refinement' && !arguments.containsKey('identifier')) {
        return null;
      }
    }
    return name;
  }

  bool _hasValidArguments(DartObject annotation, ArgumentList? arguments) {
    final original = arguments ?? _constantArguments(annotation.variable);
    if (original == null) return true;

    // Constant evaluation discards unknown arguments and collapses duplicates.
    final names = annotation.constructorInvocation?.namedArguments.keys.toSet();
    return names != null &&
        original.arguments.every(
          (argument) =>
              argument is NamedArgument && names.remove(argument.name.lexeme),
        );
  }

  ArgumentList? _constantArguments(VariableElement? variable) {
    final visited = <VariableElement>{};
    while (variable != null && visited.add(variable)) {
      final initializer = variable.constantInitializer?.unParenthesized;
      if (initializer is InstanceCreationExpression) {
        return initializer.argumentList;
      }
      final reference = switch (initializer) {
        Identifier(:final element) => element,
        PropertyAccess(:final propertyName) => propertyName.element,
        _ => null,
      };
      variable = reference is GetterElement ? reference.variable : null;
    }
    return null;
  }

  @override
  void visitVariableDeclaration(VariableDeclaration node) {
    final element = node.declaredFragment?.element;
    if (element == null) return;
    final parent = node.parent;
    if (parent is! VariableDeclarationList) return;
    final type = parent.type;
    final binding = (element: element, type: element.type);
    if (type != null || _hasUnambiguousInferredAlias(node, element.type)) {
      _collectTypePredicates(binding, type, node);
    }
    final explicit = <RefinementPredicate>[];
    final metadata = switch (parent.parent) {
      FieldDeclaration(:final metadata) ||
      TopLevelVariableDeclaration(:final metadata) => metadata,
      _ => parent.metadata,
    };
    for (final annotation in metadata) {
      // The two registry callbacks may visit the declaration and its metadata
      // in either order. Validate each annotation only once.
      visitAnnotation(annotation);
      explicit.addAll(
        predicatesDeclaredAt(annotation).where(
          (predicate) => predicate.bindings.values.single.element == element,
        ),
      );
    }
    final requirements = [...explicit, ...typePredicatesFor(element)];
    if (requirements.isEmpty) return;
    _requirements[element.baseElement] = List.unmodifiable(requirements);
    if (node.initializer case final initializer?) {
      _verificationConditions[element.baseElement] = initializerCondition(
        initializer: initializer,
        destination: binding,
        bindingLocation: (
          path: requirements.first.checkLocation.path,
          offset: node.name.offset,
          length: node.name.length,
        ),
        requirements: requirements,
        typePredicatesFor: typePredicatesFor,
      );
    }
  }

  @override
  void visitFormalParameterList(FormalParameterList node) {
    for (final parameter in node.parameters) {
      final element = parameter.declaredFragment?.element;
      final type = parameter.type;
      if (element == null ||
          type == null ||
          parameter.functionTypedSuffix != null) {
        continue;
      }
      _collectTypePredicates(
        (element: element, type: element.type),
        type,
        parameter,
      );
    }
  }

  @override
  void visitFunctionDeclaration(FunctionDeclaration node) {
    final element =
        node.declaredFragment?.element ??
        node.functionExpression.declaredFragment?.element;
    final type = node.returnType;
    if (element == null || type == null) return;
    _collectTypePredicates(
      (element: element, type: element.returnType),
      type,
      node,
    );
  }

  @override
  void visitMethodDeclaration(MethodDeclaration node) {
    final element = node.declaredFragment?.element;
    final type = node.returnType;
    if (element == null || type == null) return;
    _collectTypePredicates(
      (element: element, type: element.returnType),
      type,
      node,
    );
  }

  bool _hasUnambiguousInferredAlias(VariableDeclaration node, DartType type) {
    final alias = type.alias?.element;
    if (alias == null) return false;

    // A join can retain an alias even when only one branch has that alias.
    // Only inherit through a direct reference to a source with a known alias.
    final source = switch (node.initializer?.unParenthesized) {
      Identifier(:final element) => element?.baseElement,
      PropertyAccess(:final propertyName) => propertyName.element?.baseElement,
      MethodInvocation(:final methodName) => methodName.element?.baseElement,
      FunctionExpressionInvocation(:final element) => element?.baseElement,
      _ => null,
    };
    return switch (source) {
      final GetterElement getter when getter.isOriginVariable =>
        !getter.variable.hasImplicitType &&
            getter.variable.type.alias?.element == alias,
      final LocalVariableElement local =>
        local.type.alias?.element == alias &&
            (!local.hasImplicitType || _typePredicates.containsKey(local)),
      VariableElement(:final hasImplicitType, type: final sourceType) =>
        !hasImplicitType && sourceType.alias?.element == alias,
      ExecutableElement(:final hasImplicitReturnType, :final returnType) =>
        !hasImplicitReturnType && returnType.alias?.element == alias,
      _ => false,
    };
  }

  void _collectTypePredicates(
    RefinementBinding binding,
    TypeAnnotation? explicitType,
    AstNode node,
  ) {
    final type = binding.type;
    if (type.nullabilitySuffix == NullabilitySuffix.question ||
        !(type.isDartCoreInt || type.isDartCoreBool || type.isDartCoreList)) {
      return;
    }
    var instantiated = type.alias;
    // Prefer the outer alias named explicitly if the resolved type erased it.
    if (explicitType is NamedType &&
        explicitType.element is TypeAliasElement &&
        instantiated?.element != explicitType.element) {
      instantiated = explicitType.type?.alias;
    }
    var alias = switch (explicitType) {
      NamedType(element: final TypeAliasElement element) => element,
      null => instantiated?.element,
      _ => null,
    };
    if (alias == null) return;

    final location = _location(explicitType ?? node);
    final visited = <TypeAliasElement>{};
    final predicates = <RefinementPredicate>[];
    var arguments = instantiated?.element == alias
        ? instantiated?.typeArguments ?? const <DartType>[]
        : const <DartType>[];
    while (alias != null) {
      final current = alias;
      if (!visited.add(current)) return;
      for (final predicate in _aliasPredicates.putIfAbsent(
        current,
        () => _readAliasPredicates(current),
      )) {
        predicates.add(
          RefinementPredicate(
            ast: predicate.ast,
            bindings: {predicate.bindings.keys.single: binding},
            origin: predicate.origin,
            checkLocation: location,
          ),
        );
      }
      final underlying = current.aliasedType;
      final substitutions = <TypeParameterElement, DartType>{
        for (var i = 0; i < arguments.length; i++)
          current.typeParameters[i]: arguments[i],
      };
      DartType substitute(DartType type) =>
          type is TypeParameterType && type.alias == null
          ? substitutions[type.element] ?? type
          : type;
      final applied = substitute(underlying);
      // Following an actual type argument starts a new alias chain. For
      // example, Identity<Identity<Nat>> visits Identity twice.
      if (!identical(applied, underlying)) visited.clear();
      final next = applied.alias;
      alias = next?.element;
      arguments = next?.typeArguments.map(substitute).toList() ?? const [];
    }
    if (predicates.isNotEmpty) {
      _typePredicates[binding.element.baseElement] = List.unmodifiable(
        predicates,
      );
    }
  }

  List<RefinementPredicate> _readAliasPredicates(TypeAliasElement alias) {
    final fragment = alias.firstFragment;
    final metadata = fragment.metadata.annotations;
    final predicates = <RefinementPredicate>[];
    List<Annotation>? annotations;
    for (var i = 0; i < metadata.length; i++) {
      final entry = metadata[i];
      final annotation = entry.computeConstantValue();
      if (annotation == null ||
          entry.constantEvaluationErrors?.isNotEmpty == true ||
          _refinementName(annotation) != 'Refinement') {
        continue;
      }
      annotations ??= _aliasAnnotations(alias);
      final annotationNode = i < annotations.length ? annotations[i] : null;
      final arguments = annotationNode?.arguments;
      if ((arguments == null && entry.element is ConstructorElement) ||
          !_hasValidArguments(annotation, arguments)) {
        continue;
      }
      final identifier = annotation.getField('identifier')?.toStringValue();
      if (identifier == null) continue;
      final bindings = {identifier: (element: alias, type: alias.aliasedType)};
      final ast = _analyzePredicate(annotation, bindings);
      if (ast == null) continue;
      final originNode = annotationNode == null
          ? null
          : _namedArgument(annotationNode, 'predicate') ?? annotationNode;
      final origin = (
        path: entry.libraryFragment.source.fullName,
        offset: originNode?.offset ?? fragment.nameOffset ?? 0,
        length: originNode?.length ?? alias.displayName.length,
      );
      predicates.add(
        RefinementPredicate(
          ast: ast,
          bindings: bindings,
          origin: origin,
          checkLocation: origin,
        ),
      );
    }
    return predicates;
  }

  List<Annotation> _aliasAnnotations(TypeAliasElement alias) {
    final library = alias.library;
    final result = library.session.getParsedLibraryByElement(library);
    if (result is! ParsedLibraryResult) return const [];
    if (result.getFragmentDeclaration(alias.firstFragment)?.node
        case final TypeAlias declaration) {
      return declaration.metadata;
    }
    return const [];
  }

  void _analyzeFunctionRefinement(
    Annotation node,
    FunctionDeclaration target,
    DartObject annotation,
  ) {
    final element =
        target.declaredFragment?.element ??
        target.functionExpression.declaredFragment?.element;
    if (element == null) return;

    final namedParameters = <String, FormalParameterElement>{};
    final positionalParameters = <FormalParameterElement>[];
    for (final parameter in element.formalParameters) {
      if (parameter.isPositional) {
        positionalParameters.add(parameter);
      } else if (parameter.name case final String name) {
        namedParameters[name] = parameter;
      }
    }

    final positional =
        annotation.getField('parameters')?.toListValue() ??
        (throw const MissingRefinementParametersException(
          'Missing parameters',
        ));
    final named = annotation.getField('namedParameters')?.toMapValue();
    final returnIdentifier =
        annotation.getField('returnIdentifier')?.toStringValue() ??
        (throw const MissingRefinementParametersException(
          'Missing return identifier',
        ));
    final positionalArgument = _namedArgument(node, 'parameters');
    if (positional.length != positionalParameters.length) {
      rule.reportAtNode(
        positionalArgument ?? node,
        diagnosticCode:
            RefinementDiagnosticCodes.positionalParameterCountMismatch,
        arguments: [positionalParameters.length, positional.length],
      );
      return;
    }

    final bindings = <String, RefinementBinding>{};
    var hasBindingErrors = false;
    void bind(String identifier, RefinementBinding binding, AstNode location) {
      final diagnosticCode = !PredicateParser.isIdentifier(identifier)
          ? RefinementDiagnosticCodes.invalidIdentifier
          : bindings.containsKey(identifier)
          ? RefinementDiagnosticCodes.duplicateIdentifier
          : null;
      if (diagnosticCode != null) {
        hasBindingErrors = true;
        rule.reportAtNode(
          location,
          diagnosticCode: diagnosticCode,
          arguments: [identifier],
        );
        return;
      }
      bindings[identifier] = binding;
    }

    if (returnIdentifier.isNotEmpty) {
      bind(returnIdentifier, (
        element: element,
        type: element.returnType,
      ), _namedArgument(node, 'returnIdentifier') ?? node);
    }

    final positionalExpressions =
        positionalArgument is ListLiteral &&
            positionalArgument.elements.length == positional.length &&
            positionalArgument.elements.every((entry) => entry is Expression)
        ? positionalArgument.elements
        : null;
    for (var i = 0; i < positional.length; i++) {
      final identifier = positional[i].toStringValue();
      if (identifier == null) return;
      if (identifier == '_') continue;
      final parameter = positionalParameters[i];
      bind(identifier, (
        element: parameter,
        type: parameter.type,
      ), positionalExpressions?[i] ?? positionalArgument ?? node);
    }

    if (named != null) {
      final namedArgument = _namedArgument(node, 'namedParameters');
      final namedEntries = <String, MapLiteralEntry>{
        if (namedArgument is SetOrMapLiteral)
          for (final entry
              in namedArgument.elements.whereType<MapLiteralEntry>())
            if (entry.key case StringLiteral(:final stringValue?))
              stringValue: entry,
      };
      for (final entry in named.entries) {
        final name = entry.key?.toStringValue();
        final identifier = entry.value?.toStringValue();
        if (name == null || identifier == null) return;

        final literalEntry = namedEntries[name];
        final parameter = namedParameters[name];
        if (parameter == null) {
          hasBindingErrors = true;
          rule.reportAtNode(
            literalEntry?.key ?? namedArgument ?? node,
            diagnosticCode: RefinementDiagnosticCodes.namedParameterNotDefined,
            arguments: [name],
          );
          continue;
        }

        bind(identifier, (
          element: parameter,
          type: parameter.type,
        ), literalEntry?.value ?? namedArgument ?? node);
      }
    }

    if (hasBindingErrors) return;
    final ast = _analyzePredicate(annotation, bindings, node: node);
    _retainPredicate(node, ast, bindings);
  }

  void _analyzeValueRefinement(
    Annotation node,
    AstNode target,
    DartObject annotation,
  ) {
    final identifier =
        annotation.getField('identifier')?.toStringValue() ??
        (throw const MissingRefinementParametersException(
          'Missing identifier',
        ));
    if (target is TypeAlias) {
      final element = target.declaredFragment?.element;
      if (element is TypeAliasElement) {
        final bindings = {
          identifier: (element: element, type: element.aliasedType),
        };
        final ast = _analyzePredicate(annotation, bindings, node: node);
        _retainPredicate(node, ast, bindings);
      }
      return;
    }

    if (target is! VariableDeclarationList) {
      throw const UnexpectedAstNode(
        'Node other than type alias or variable declaration',
      );
    }

    final analyzed = <DartType, PredicateExpression?>{};
    for (final variable in target.variables) {
      final element = variable.declaredFragment?.element;
      if (element == null) continue;
      final bindings = {identifier: (element: element, type: element.type)};
      final ast = analyzed.putIfAbsent(
        element.type,
        () => _analyzePredicate(annotation, bindings, node: node),
      );
      _retainPredicate(node, ast, bindings);
    }
  }

  void _retainPredicate(
    Annotation node,
    PredicateExpression? ast,
    Map<String, RefinementBinding> bindings,
  ) {
    if (ast == null ||
        node.elementAnnotation?.constantEvaluationErrors?.isNotEmpty == true) {
      return;
    }
    final origin = _location(_namedArgument(node, 'predicate') ?? node);
    (_declaredPredicates[node] ??= []).add(
      RefinementPredicate(
        ast: ast,
        bindings: bindings,
        origin: origin,
        checkLocation: origin,
      ),
    );
  }

  RefinementLocation _location(AstNode node) => (
    path: (context.currentUnit ?? context.definingUnit).file.path,
    offset: node.offset,
    length: node.length,
  );

  Expression? _namedArgument(Annotation node, String name) {
    final arguments = node.arguments?.arguments;
    if (arguments == null) return null;

    for (final argument in arguments) {
      if (argument is NamedArgument && argument.name.lexeme == name) {
        return argument.argumentExpression;
      }
    }
    return null;
  }

  PredicateExpression? _analyzePredicate(
    DartObject annotation,
    Map<String, RefinementBinding> bindings, {
    Annotation? node,
  }) {
    // FunctionRefinement forwards the predicate to its superclass constructor.
    final value =
        annotation.getField('predicate') ??
        annotation.constructorInvocation?.namedArguments['predicate'];
    final predicateText = value?.toStringValue();
    if (predicateText == null) return null;
    final location = node == null
        ? null
        : _namedArgument(node, 'predicate') ?? node;

    final PredicateExpression predicateAst;
    try {
      predicateAst = PredicateParser.parsePredicateString(predicateText);
    } on PredicateSyntaxException catch (error) {
      if (location != null) {
        rule.reportAtNode(
          location,
          diagnosticCode: RefinementDiagnosticCodes.invalidPredicate,
          arguments: [error.message],
        );
      }
      return null;
    }
    if (node != null) _writePredicateAst(predicateAst, node.offset);

    final predicateContext = PredicateAnalysisContext(
      symbols: {
        for (final entry in bindings.entries) entry.key: entry.value.type,
      },
      typeSystem: context.typeSystem,
      typeProvider: context.typeProvider,
    );
    final predicateResult = PredicateAnalyzer.analyzePredicate(
      predicateContext,
      predicateAst,
    );
    if (!predicateResult.isValid) {
      if (location != null) {
        for (final error in predicateResult.errors) {
          rule.reportAtNode(
            location,
            diagnosticCode: RefinementDiagnosticCodes.invalidPredicate,
            arguments: [error.toString()],
          );
        }
      }
      return null;
    }
    if (predicateResult.rootType != PredicateType.boolean) {
      if (location != null) {
        rule.reportAtNode(
          location,
          diagnosticCode: RefinementDiagnosticCodes.predicateMustBeBoolean,
        );
      }
      return null;
    }
    return predicateAst;
  }

  void _writePredicateAst(Object predicateAst, int offset) {
    final logPath = context.package?.root
        .getFile('.dart_refinement_types.log')
        .path;
    if (logPath == null) return;

    final location = '${context.definingUnit.file.path}:$offset';
    final entry =
        '${DateTime.now().toIso8601String()} $location\n'
        '$predicateAst\n';

    try {
      File(logPath)
          .writeAsStringSync(entry, mode: FileMode.append, flush: true);
    } on FileSystemException {
      // Debug logging must never interrupt analysis.
    }
  }
}
