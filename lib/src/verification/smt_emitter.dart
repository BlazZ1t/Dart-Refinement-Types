import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/nullability_suffix.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:dart_refinement_types/src/predicate_parser/predicate_ast/predicate_ast.dart';
import 'package:dart_refinement_types/src/predicate_parser/predicate_ast/predicate_ast_visitor.dart';
import 'package:dart_refinement_types/src/refinement_visitor/refinement_predicate.dart';
import 'package:dart_refinement_types/src/verification/verification_condition.dart';

typedef _Line = ({String text, VerificationSource source});
typedef _Symbol = ({
  String name,
  String sort,
  bool isLength,
  VerificationSource source,
});

final class SmtScript {
  SmtScript._(List<_Line> lines)
    : text = '${lines.map((line) => line.text).join('\n')}\n',
      _sources = [for (final line in lines) line.source];

  final String text;
  final List<VerificationSource> _sources;

  /// Each emitted line has one source, regardless of the solver's column.
  VerificationSource? sourceAtLine(int line) =>
      line > 0 && line <= _sources.length ? _sources[line - 1] : null;
}

/// Emits a complete counterexample query for one verification condition.
final class SmtEmitter {
  static SmtScript emit(VerificationCondition condition) {
    if (condition.issue case final issue?) throw issue;
    return SmtEmitter._(condition)._emit();
  }

  SmtEmitter._(this._condition);

  final VerificationCondition _condition;
  final _symbols = <Element, _Symbol>{};
  final _definitions =
      <(PredicateExpression, String), ({String name, _Line line})>{};

  SmtScript _emit() {
    final assumptions = [
      for (final predicate in _condition.assumptions) _call(predicate),
    ];
    final requirements = [
      for (final predicate in _condition.goal) _call(predicate),
    ];
    final source = (
      origin: _condition.location,
      checkLocation: _condition.location,
    );
    final lines = <_Line>[
      for (final symbol in _symbols.values)
        (
          text: '(declare-const ${symbol.name} ${symbol.sort})',
          source: symbol.source,
        ),
      for (final definition in _definitions.values) definition.line,
      for (final symbol in _symbols.values)
        if (symbol.isLength)
          (text: '(assert (>= ${symbol.name} 0))', source: symbol.source),
      for (final assumption in assumptions)
        (text: '(assert ${assumption.text})', source: assumption.source),
    ];
    if (requirements.isEmpty) {
      lines.add((text: '(assert false)', source: source));
    } else if (requirements case [final requirement]) {
      lines.add((
        text: '(assert (not ${requirement.text}))',
        source: requirement.source,
      ));
    } else {
      lines.addAll([
        (text: '(assert (not (and', source: source),
        ...requirements,
        (text: ')))', source: source),
      ]);
    }
    lines.add((text: '(check-sat)', source: source));
    return SmtScript._(lines);
  }

  _Line _call(RefinementPredicate predicate) {
    final source = (
      origin: predicate.origin,
      checkLocation: predicate.checkLocation,
    );
    final arguments = <String, ({String formal, _Symbol actual})>{};
    final body = _PredicateTerms(source, (identifier, isLength) {
      return arguments.putIfAbsent(identifier, () {
        final element = predicate.bindings[identifier]!.element.baseElement;
        final actual = _symbols.putIfAbsent(element, () {
          final binding = _condition.bindings[element]!;
          return (
            name: 'v${_symbols.length}',
            sort: _sort(binding.type, isLength, source),
            isLength: isLength,
            source: (
              origin: binding.location,
              checkLocation: _condition.location,
            ),
          );
        });
        return (formal: 'a${arguments.length}', actual: actual);
      }).formal;
    }).visit(predicate.ast);
    final formals = arguments.values
        .map((arg) => '(${arg.formal} ${arg.actual.sort})')
        .join(' ');
    final key = (predicate.ast, formals);
    final name = _definitions.putIfAbsent(key, () {
      final name = 'p${_definitions.length}';
      return (
        name: name,
        line: (
          text: '(define-fun $name ($formals) Bool $body)',
          source: source,
        ),
      );
    }).name;
    final actuals = arguments.values.map((arg) => arg.actual.name).join(' ');
    return (
      text: arguments.isEmpty ? name : '($name $actuals)',
      source: source,
    );
  }

  String _sort(DartType type, bool isLength, VerificationSource source) {
    if (type.nullabilitySuffix == NullabilitySuffix.none) {
      if (isLength && type.isDartCoreList || !isLength && type.isDartCoreInt) {
        return 'Int';
      }
      if (!isLength && type.isDartCoreBool) return 'Bool';
    }
    throw UnverifiableExpression(
      'Unsupported binding type: ${type.getDisplayString()}',
      source,
    );
  }
}

final class _PredicateTerms extends PredicateAstVisitor<String> {
  const _PredicateTerms(this.source, this.symbolFor);

  final VerificationSource source;
  final String Function(String identifier, bool isLength) symbolFor;

  @override
  String visitIntegerLiteral(IntegerLiteral expression) {
    final number = expression.value.toString();
    return number.startsWith('-') ? '(- ${number.substring(1)})' : number;
  }

  @override
  String visitBooleanLiteral(BooleanLiteral expression) =>
      expression.value.toString();

  @override
  String visitIdentifierExpression(IdentifierExpression expression) =>
      symbolFor(expression.name, false);

  @override
  String visitLengthExpression(LengthExpression expression) =>
      symbolFor(expression.identifier.name, true);

  @override
  String visitUnaryExpression(UnaryExpression expression) {
    final operand = visit(expression.operand);
    return switch (expression.operator) {
      UnaryOperator.logicalNot => '(not $operand)',
      UnaryOperator.positive => operand,
      UnaryOperator.negate => '(- $operand)',
    };
  }

  @override
  String visitBinaryExpression(BinaryExpression expression) {
    final operator = expression.operator;
    if ((operator == BinaryOperator.divide ||
            operator == BinaryOperator.remainder) &&
        !_isNonzeroLiteral(expression.right)) {
      throw UnverifiableExpression(
        'Divisor is not a known nonzero literal in `$expression`.',
        source,
      );
    }
    final left = visit(expression.left);
    final right = visit(expression.right);
    final prefix = switch (operator) {
      BinaryOperator.logicalOr => 'or',
      BinaryOperator.logicalAnd => 'and',
      BinaryOperator.equal => '=',
      BinaryOperator.notEqual => 'distinct',
      BinaryOperator.divide => 'div',
      BinaryOperator.remainder => 'mod',
      _ => operator.symbol,
    };
    return '($prefix $left $right)';
  }

  // Signed literals are enough to establish a nonzero divisor without asking
  // the solver to prove definedness or relying on its division-by-zero model.
  bool _isNonzeroLiteral(PredicateExpression expression) =>
      switch (expression) {
        IntegerLiteral(:final value) => value != 0,
        UnaryExpression(
          operator: UnaryOperator.positive || UnaryOperator.negate,
          :final operand,
        ) =>
          _isNonzeroLiteral(operand),
        _ => false,
      };
}
