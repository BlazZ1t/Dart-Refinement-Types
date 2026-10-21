import 'dart:io';

import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:dart_refinement_types/src/predicate_parser/predicate_parser.dart';

class RefinementVisitor extends SimpleAstVisitor<void> {
  RefinementVisitor({
    this.onWrongRefinement,
    this.onInterpolationNotAllowed,
    this.predicateLogPath,
    this.sourcePath,
  });

  final void Function(AstNode node)? onWrongRefinement;
  final void Function(AstNode node)? onInterpolationNotAllowed;
  final String? predicateLogPath;
  final String? sourcePath;

  @override
  void visitAnnotation(Annotation node) {
    bool isFunctionRefinement;
    final element = node.element;
    if (element is ConstructorElement &&
        (element.enclosingElement.name == 'Refinement' ||
            element.enclosingElement.name == 'FunctionRefinement')) {
      isFunctionRefinement =
          element.enclosingElement.name == 'FunctionRefinement';

      final annotatedNote = node.parent;

      if (annotatedNote is VariableDeclarationStatement ||
          annotatedNote is TypeAlias) {
        if (isFunctionRefinement) {
          onWrongRefinement?.call(annotatedNote);
        }

        final arguments = node.arguments?.arguments;

        if (arguments == null) return;

        for (final argument in arguments) {
          if (argument is NamedArgument) {
            final name = argument.name.lexeme;
            final expression = argument.argumentExpression;

            if (name == 'identifier') {
              // TODO: Add checking identifier and adding them to the ref table
            }
            if (name == 'predicate') {
              if (expression is SimpleStringLiteral) {
                final predicateAst = PredicateParser.parsePredicateString(
                  expression.value,
                );
                _writePredicateAst(predicateAst, node.offset);
              } else if (expression is StringInterpolation) {
                onInterpolationNotAllowed?.call(expression);
                return;
              } else {
                return;
              }
            }
          }
        }
      } else if (annotatedNote is FunctionDeclaration) {
        if (!isFunctionRefinement) {
          onWrongRefinement?.call(annotatedNote);
        }
      }
    }
  }

  void _writePredicateAst(Object predicateAst, int offset) {
    final logPath = predicateLogPath;
    if (logPath == null) return;

    final location = sourcePath == null
        ? 'offset $offset'
        : '$sourcePath:$offset';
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
