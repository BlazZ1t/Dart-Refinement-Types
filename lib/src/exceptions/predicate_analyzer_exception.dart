sealed class PredicateAnalyzerException implements Exception {
  const PredicateAnalyzerException(this.message);
  final String message;
}

final class MissingRefinementParametersException
    extends PredicateAnalyzerException {
  const MissingRefinementParametersException(super.message);
}

final class UnexpectedAstNode extends PredicateAnalyzerException {
  const UnexpectedAstNode(super.message);
}

final class PredicateSyntaxException extends PredicateAnalyzerException {
  const PredicateSyntaxException(super.message);

  @override
  String toString() => 'PredicateSyntaxException: $message';
}
