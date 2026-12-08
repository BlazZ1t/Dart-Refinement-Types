import 'package:analyzer/dart/element/nullability_suffix.dart';
import 'package:dart_refinement_types/src/predicate_analyzer/predicate_analysis_context.dart';
import 'package:dart_refinement_types/src/predicate_analyzer/predicate_error.dart';
import 'package:dart_refinement_types/src/predicate_analyzer/predicate_type.dart';
import 'package:dart_refinement_types/src/predicate_parser/predicate_ast/predicate_ast.dart';
import 'package:dart_refinement_types/src/predicate_parser/predicate_ast/predicate_ast_visitor.dart';

final class PredicateAstVisitorImpl extends PredicateAstVisitor<PredicateType> {
  PredicateAstVisitorImpl(this.context);

  final PredicateAnalysisContext context;
  final List<PredicateAnalysisError> _errors = [];

  List<PredicateAnalysisError> get errors => List.unmodifiable(_errors);

  @override
  PredicateType visitBinaryExpression(BinaryExpression expression) {
    final leftOperandType = visit(expression.left);
    final rightOperandType = visit(expression.right);

    if (leftOperandType == PredicateType.invalid ||
        rightOperandType == PredicateType.invalid) {
      return PredicateType.invalid;
    }
    switch (expression.operator) {
      case BinaryOperator.logicalOr:
      case BinaryOperator.logicalAnd:
        if (leftOperandType != PredicateType.boolean ||
            rightOperandType != PredicateType.boolean) {
          final invalidType = leftOperandType == PredicateType.boolean
              ? rightOperandType
              : leftOperandType;
          _errors.add(
            PredicateAnalysisError(
              code: PredicateAnalysisErrorCode.invalidBinaryOperands,
              expression: expression,
              expected: PredicateType.boolean,
              actual: invalidType,
            ),
          );
          return PredicateType.invalid;
        } else {
          return PredicateType.boolean;
        }
      case BinaryOperator.equal:
      case BinaryOperator.notEqual:
        if (leftOperandType != PredicateType.integer ||
            rightOperandType != PredicateType.integer) {
          final invalidType = leftOperandType == PredicateType.integer
              ? rightOperandType
              : leftOperandType;
          _errors.add(
            PredicateAnalysisError(
              code: PredicateAnalysisErrorCode.invalidBinaryOperands,
              expression: expression,
              expected: PredicateType.integer,
              actual: invalidType,
            ),
          );
          return PredicateType.invalid;
        } else {
          return PredicateType.boolean;
        }
      case BinaryOperator.lessThan:
      case BinaryOperator.lessThanOrEqual:
      case BinaryOperator.greaterThan:
      case BinaryOperator.greaterThanOrEqual:
        if (leftOperandType != PredicateType.integer ||
            rightOperandType != PredicateType.integer) {
          final invalidType = leftOperandType == PredicateType.integer
              ? rightOperandType
              : leftOperandType;
          _errors.add(
            PredicateAnalysisError(
              code: PredicateAnalysisErrorCode.invalidBinaryOperands,
              expression: expression,
              expected: PredicateType.integer,
              actual: invalidType,
            ),
          );
          return PredicateType.invalid;
        } else {
          return PredicateType.boolean;
        }
      case BinaryOperator.add:
      case BinaryOperator.subtract:
      case BinaryOperator.multiply:
      case BinaryOperator.divide:
      case BinaryOperator.remainder:
        if (leftOperandType != PredicateType.integer ||
            rightOperandType != PredicateType.integer) {
          final invalidType = leftOperandType == PredicateType.integer
              ? rightOperandType
              : leftOperandType;
          _errors.add(
            PredicateAnalysisError(
              code: PredicateAnalysisErrorCode.invalidBinaryOperands,
              expression: expression,
              expected: PredicateType.integer,
              actual: invalidType,
            ),
          );
          return PredicateType.invalid;
        } else {
          return PredicateType.integer;
        }
    }
  }

  @override
  PredicateType visitBooleanLiteral(BooleanLiteral expression) {
    return PredicateType.boolean;
  }

  @override
  PredicateType visitIdentifierExpression(IdentifierExpression expression) {
    final name = expression.name;
    final identifierDartType = context.symbols[name];

    if (identifierDartType == null) {
      _errors.add(
        PredicateAnalysisError(
          code: PredicateAnalysisErrorCode.undefinedIdentifier,
          expression: expression,
        ),
      );
      return PredicateType.invalid;
    } else if (identifierDartType.nullabilitySuffix ==
        NullabilitySuffix.question) {
      _errors.add(
        PredicateAnalysisError(
          code: PredicateAnalysisErrorCode.nullableIdentifierType,
          expression: expression,
        ),
      );
      return PredicateType.invalid;
    } else if (identifierDartType.isDartCoreInt) {
      return PredicateType.integer;
    } else if (identifierDartType.isDartCoreBool) {
      return PredicateType.boolean;
    } else if (identifierDartType.isDartCoreList) {
      return PredicateType.list;
    } else {
      _errors.add(
        PredicateAnalysisError(
          code: PredicateAnalysisErrorCode.unsupportedIdentifierType,
          expression: expression,
        ),
      );
      return PredicateType.invalid;
    }
  }

  @override
  PredicateType visitIntegerLiteral(IntegerLiteral expression) {
    return PredicateType.integer;
  }

  @override
  PredicateType visitLengthExpression(LengthExpression expression) {
    final identifierType = visit(expression.identifier);
    if (identifierType == PredicateType.invalid) return PredicateType.invalid;
    if (identifierType != PredicateType.list) {
      _errors.add(
        PredicateAnalysisError(
          code: PredicateAnalysisErrorCode.lengthRequiresList,
          expression: expression,
          expected: PredicateType.list,
          actual: identifierType,
        ),
      );
      return PredicateType.invalid;
    }
    return PredicateType.integer;
  }

  @override
  PredicateType visitUnaryExpression(UnaryExpression expression) {
    final operandType = visit(expression.operand);
    if (operandType == PredicateType.invalid) return PredicateType.invalid;
    switch (expression.operator) {
      case UnaryOperator.logicalNot:
        if (operandType != PredicateType.boolean) {
          _errors.add(
            PredicateAnalysisError(
              code: PredicateAnalysisErrorCode.invalidUnaryOperand,
              expression: expression,
              expected: PredicateType.boolean,
              actual: operandType,
            ),
          );
          return PredicateType.invalid;
        } else {
          return PredicateType.boolean;
        }
      case UnaryOperator.positive:
      case UnaryOperator.negate:
        if (operandType != PredicateType.integer) {
          _errors.add(
            PredicateAnalysisError(
              code: PredicateAnalysisErrorCode.invalidUnaryOperand,
              expression: expression,
              expected: PredicateType.integer,
              actual: operandType,
            ),
          );
          return PredicateType.invalid;
        } else {
          return PredicateType.integer;
        }
    }
  }
}
