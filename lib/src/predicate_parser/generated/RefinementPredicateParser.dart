// Generated from RefinementPredicate.g4 by ANTLR 4.13.2
// ignore_for_file: unused_import, unused_local_variable, prefer_single_quotes
import 'package:antlr4/antlr4.dart';

import 'RefinementPredicateVisitor.dart';
import 'RefinementPredicateBaseVisitor.dart';
const int RULE_predicate = 0, RULE_expression = 1, RULE_logicalOr = 2, RULE_logicalAnd = 3, 
          RULE_equality = 4, RULE_relational = 5, RULE_additive = 6, RULE_multiplicative = 7, 
          RULE_unary = 8, RULE_primary = 9, RULE_lengthExpression = 10;
class RefinementPredicateParser extends Parser {
  static final checkVersion = () => RuntimeMetaData.checkVersion('4.13.2', RuntimeMetaData.VERSION);
  static const int TOKEN_EOF = IntStream.EOF;

  static final List<DFA> _decisionToDFA = List.generate(
      _ATN.numberOfDecisions, (i) => DFA(_ATN.getDecisionState(i), i));
  static final PredictionContextCache _sharedContextCache = PredictionContextCache();
  static const int TOKEN_LENGTH = 1, TOKEN_BOOLEAN = 2, TOKEN_OR = 3, TOKEN_AND = 4, 
                   TOKEN_EQ = 5, TOKEN_NE = 6, TOKEN_LE = 7, TOKEN_GE = 8, 
                   TOKEN_LT = 9, TOKEN_GT = 10, TOKEN_PLUS = 11, TOKEN_MINUS = 12, 
                   TOKEN_MUL = 13, TOKEN_DIV = 14, TOKEN_MOD = 15, TOKEN_NOT = 16, 
                   TOKEN_LPAREN = 17, TOKEN_RPAREN = 18, TOKEN_INTEGER = 19, 
                   TOKEN_IDENTIFIER = 20, TOKEN_WS = 21;

  @override
  final List<String> ruleNames = [
    'predicate', 'expression', 'logicalOr', 'logicalAnd', 'equality', 'relational', 
    'additive', 'multiplicative', 'unary', 'primary', 'lengthExpression'
  ];

  static final List<String?> _LITERAL_NAMES = [
      null, "'length'", null, "'||'", "'&&'", "'=='", "'!='", "'<='", "'>='", 
      "'<'", "'>'", "'+'", "'-'", "'*'", "'/'", "'%'", "'!'", "'('", "')'"
  ];
  static final List<String?> _SYMBOLIC_NAMES = [
      null, "LENGTH", "BOOLEAN", "OR", "AND", "EQ", "NE", "LE", "GE", "LT", 
      "GT", "PLUS", "MINUS", "MUL", "DIV", "MOD", "NOT", "LPAREN", "RPAREN", 
      "INTEGER", "IDENTIFIER", "WS"
  ];
  static final Vocabulary VOCABULARY = VocabularyImpl(_LITERAL_NAMES, _SYMBOLIC_NAMES);

  @override
  Vocabulary get vocabulary {
    return VOCABULARY;
  }

  @override
  String get grammarFileName => 'RefinementPredicate.g4';

  @override
  List<int> get serializedATN => _serializedATN;

  @override
  ATN getATN() {
   return _ATN;
  }

  RefinementPredicateParser(TokenStream input) : super(input) {
    interpreter = ParserATNSimulator(this, _ATN, _decisionToDFA, _sharedContextCache);
  }

  PredicateContext predicate() {
    dynamic _localctx = PredicateContext(context, state);
    enterRule(_localctx, 0, RULE_predicate);
    try {
      enterOuterAlt(_localctx, 1);
      state = 22;
      expression();
      state = 23;
      match(TOKEN_EOF);
    } on RecognitionException catch (re) {
      _localctx.exception = re;
      errorHandler.reportError(this, re);
      errorHandler.recover(this, re);
    } finally {
      exitRule();
    }
    return _localctx;
  }

  ExpressionContext expression() {
    dynamic _localctx = ExpressionContext(context, state);
    enterRule(_localctx, 2, RULE_expression);
    try {
      enterOuterAlt(_localctx, 1);
      state = 25;
      logicalOr();
    } on RecognitionException catch (re) {
      _localctx.exception = re;
      errorHandler.reportError(this, re);
      errorHandler.recover(this, re);
    } finally {
      exitRule();
    }
    return _localctx;
  }

  LogicalOrContext logicalOr() {
    dynamic _localctx = LogicalOrContext(context, state);
    enterRule(_localctx, 4, RULE_logicalOr);
    int _la;
    try {
      enterOuterAlt(_localctx, 1);
      state = 27;
      logicalAnd();
      state = 32;
      errorHandler.sync(this);
      _la = tokenStream.LA(1)!;
      while (_la == TOKEN_OR) {
        state = 28;
        match(TOKEN_OR);
        state = 29;
        logicalAnd();
        state = 34;
        errorHandler.sync(this);
        _la = tokenStream.LA(1)!;
      }
    } on RecognitionException catch (re) {
      _localctx.exception = re;
      errorHandler.reportError(this, re);
      errorHandler.recover(this, re);
    } finally {
      exitRule();
    }
    return _localctx;
  }

  LogicalAndContext logicalAnd() {
    dynamic _localctx = LogicalAndContext(context, state);
    enterRule(_localctx, 6, RULE_logicalAnd);
    int _la;
    try {
      enterOuterAlt(_localctx, 1);
      state = 35;
      equality();
      state = 40;
      errorHandler.sync(this);
      _la = tokenStream.LA(1)!;
      while (_la == TOKEN_AND) {
        state = 36;
        match(TOKEN_AND);
        state = 37;
        equality();
        state = 42;
        errorHandler.sync(this);
        _la = tokenStream.LA(1)!;
      }
    } on RecognitionException catch (re) {
      _localctx.exception = re;
      errorHandler.reportError(this, re);
      errorHandler.recover(this, re);
    } finally {
      exitRule();
    }
    return _localctx;
  }

  EqualityContext equality() {
    dynamic _localctx = EqualityContext(context, state);
    enterRule(_localctx, 8, RULE_equality);
    int _la;
    try {
      enterOuterAlt(_localctx, 1);
      state = 43;
      relational();
      state = 48;
      errorHandler.sync(this);
      _la = tokenStream.LA(1)!;
      while (_la == TOKEN_EQ || _la == TOKEN_NE) {
        state = 44;
        _la = tokenStream.LA(1)!;
        if (!(_la == TOKEN_EQ || _la == TOKEN_NE)) {
        errorHandler.recoverInline(this);
        } else {
          if ( tokenStream.LA(1)! == IntStream.EOF ) matchedEOF = true;
          errorHandler.reportMatch(this);
          consume();
        }
        state = 45;
        relational();
        state = 50;
        errorHandler.sync(this);
        _la = tokenStream.LA(1)!;
      }
    } on RecognitionException catch (re) {
      _localctx.exception = re;
      errorHandler.reportError(this, re);
      errorHandler.recover(this, re);
    } finally {
      exitRule();
    }
    return _localctx;
  }

  RelationalContext relational() {
    dynamic _localctx = RelationalContext(context, state);
    enterRule(_localctx, 10, RULE_relational);
    int _la;
    try {
      enterOuterAlt(_localctx, 1);
      state = 51;
      additive();
      state = 56;
      errorHandler.sync(this);
      _la = tokenStream.LA(1)!;
      while ((((_la) & ~0x3f) == 0 && ((1 << _la) & 1920) != 0)) {
        state = 52;
        _la = tokenStream.LA(1)!;
        if (!((((_la) & ~0x3f) == 0 && ((1 << _la) & 1920) != 0))) {
        errorHandler.recoverInline(this);
        } else {
          if ( tokenStream.LA(1)! == IntStream.EOF ) matchedEOF = true;
          errorHandler.reportMatch(this);
          consume();
        }
        state = 53;
        additive();
        state = 58;
        errorHandler.sync(this);
        _la = tokenStream.LA(1)!;
      }
    } on RecognitionException catch (re) {
      _localctx.exception = re;
      errorHandler.reportError(this, re);
      errorHandler.recover(this, re);
    } finally {
      exitRule();
    }
    return _localctx;
  }

  AdditiveContext additive() {
    dynamic _localctx = AdditiveContext(context, state);
    enterRule(_localctx, 12, RULE_additive);
    int _la;
    try {
      enterOuterAlt(_localctx, 1);
      state = 59;
      multiplicative();
      state = 64;
      errorHandler.sync(this);
      _la = tokenStream.LA(1)!;
      while (_la == TOKEN_PLUS || _la == TOKEN_MINUS) {
        state = 60;
        _la = tokenStream.LA(1)!;
        if (!(_la == TOKEN_PLUS || _la == TOKEN_MINUS)) {
        errorHandler.recoverInline(this);
        } else {
          if ( tokenStream.LA(1)! == IntStream.EOF ) matchedEOF = true;
          errorHandler.reportMatch(this);
          consume();
        }
        state = 61;
        multiplicative();
        state = 66;
        errorHandler.sync(this);
        _la = tokenStream.LA(1)!;
      }
    } on RecognitionException catch (re) {
      _localctx.exception = re;
      errorHandler.reportError(this, re);
      errorHandler.recover(this, re);
    } finally {
      exitRule();
    }
    return _localctx;
  }

  MultiplicativeContext multiplicative() {
    dynamic _localctx = MultiplicativeContext(context, state);
    enterRule(_localctx, 14, RULE_multiplicative);
    int _la;
    try {
      enterOuterAlt(_localctx, 1);
      state = 67;
      unary();
      state = 72;
      errorHandler.sync(this);
      _la = tokenStream.LA(1)!;
      while ((((_la) & ~0x3f) == 0 && ((1 << _la) & 57344) != 0)) {
        state = 68;
        _la = tokenStream.LA(1)!;
        if (!((((_la) & ~0x3f) == 0 && ((1 << _la) & 57344) != 0))) {
        errorHandler.recoverInline(this);
        } else {
          if ( tokenStream.LA(1)! == IntStream.EOF ) matchedEOF = true;
          errorHandler.reportMatch(this);
          consume();
        }
        state = 69;
        unary();
        state = 74;
        errorHandler.sync(this);
        _la = tokenStream.LA(1)!;
      }
    } on RecognitionException catch (re) {
      _localctx.exception = re;
      errorHandler.reportError(this, re);
      errorHandler.recover(this, re);
    } finally {
      exitRule();
    }
    return _localctx;
  }

  UnaryContext unary() {
    dynamic _localctx = UnaryContext(context, state);
    enterRule(_localctx, 16, RULE_unary);
    int _la;
    try {
      state = 78;
      errorHandler.sync(this);
      switch (tokenStream.LA(1)!) {
      case TOKEN_PLUS:
      case TOKEN_MINUS:
      case TOKEN_NOT:
        enterOuterAlt(_localctx, 1);
        state = 75;
        _la = tokenStream.LA(1)!;
        if (!((((_la) & ~0x3f) == 0 && ((1 << _la) & 71680) != 0))) {
        errorHandler.recoverInline(this);
        } else {
          if ( tokenStream.LA(1)! == IntStream.EOF ) matchedEOF = true;
          errorHandler.reportMatch(this);
          consume();
        }
        state = 76;
        unary();
        break;
      case TOKEN_LENGTH:
      case TOKEN_BOOLEAN:
      case TOKEN_LPAREN:
      case TOKEN_INTEGER:
      case TOKEN_IDENTIFIER:
        enterOuterAlt(_localctx, 2);
        state = 77;
        primary();
        break;
      default:
        throw NoViableAltException(this);
      }
    } on RecognitionException catch (re) {
      _localctx.exception = re;
      errorHandler.reportError(this, re);
      errorHandler.recover(this, re);
    } finally {
      exitRule();
    }
    return _localctx;
  }

  PrimaryContext primary() {
    dynamic _localctx = PrimaryContext(context, state);
    enterRule(_localctx, 18, RULE_primary);
    try {
      state = 88;
      errorHandler.sync(this);
      switch (tokenStream.LA(1)!) {
      case TOKEN_INTEGER:
        enterOuterAlt(_localctx, 1);
        state = 80;
        match(TOKEN_INTEGER);
        break;
      case TOKEN_BOOLEAN:
        enterOuterAlt(_localctx, 2);
        state = 81;
        match(TOKEN_BOOLEAN);
        break;
      case TOKEN_IDENTIFIER:
        enterOuterAlt(_localctx, 3);
        state = 82;
        match(TOKEN_IDENTIFIER);
        break;
      case TOKEN_LENGTH:
        enterOuterAlt(_localctx, 4);
        state = 83;
        lengthExpression();
        break;
      case TOKEN_LPAREN:
        enterOuterAlt(_localctx, 5);
        state = 84;
        match(TOKEN_LPAREN);
        state = 85;
        expression();
        state = 86;
        match(TOKEN_RPAREN);
        break;
      default:
        throw NoViableAltException(this);
      }
    } on RecognitionException catch (re) {
      _localctx.exception = re;
      errorHandler.reportError(this, re);
      errorHandler.recover(this, re);
    } finally {
      exitRule();
    }
    return _localctx;
  }

  LengthExpressionContext lengthExpression() {
    dynamic _localctx = LengthExpressionContext(context, state);
    enterRule(_localctx, 20, RULE_lengthExpression);
    try {
      enterOuterAlt(_localctx, 1);
      state = 90;
      match(TOKEN_LENGTH);
      state = 91;
      match(TOKEN_LPAREN);
      state = 92;
      match(TOKEN_IDENTIFIER);
      state = 93;
      match(TOKEN_RPAREN);
    } on RecognitionException catch (re) {
      _localctx.exception = re;
      errorHandler.reportError(this, re);
      errorHandler.recover(this, re);
    } finally {
      exitRule();
    }
    return _localctx;
  }

  static const List<int> _serializedATN = [
      4,1,21,96,2,0,7,0,2,1,7,1,2,2,7,2,2,3,7,3,2,4,7,4,2,5,7,5,2,6,7,6,
      2,7,7,7,2,8,7,8,2,9,7,9,2,10,7,10,1,0,1,0,1,0,1,1,1,1,1,2,1,2,1,2,
      5,2,31,8,2,10,2,12,2,34,9,2,1,3,1,3,1,3,5,3,39,8,3,10,3,12,3,42,9,
      3,1,4,1,4,1,4,5,4,47,8,4,10,4,12,4,50,9,4,1,5,1,5,1,5,5,5,55,8,5,10,
      5,12,5,58,9,5,1,6,1,6,1,6,5,6,63,8,6,10,6,12,6,66,9,6,1,7,1,7,1,7,
      5,7,71,8,7,10,7,12,7,74,9,7,1,8,1,8,1,8,3,8,79,8,8,1,9,1,9,1,9,1,9,
      1,9,1,9,1,9,1,9,3,9,89,8,9,1,10,1,10,1,10,1,10,1,10,1,10,0,0,11,0,
      2,4,6,8,10,12,14,16,18,20,0,5,1,0,5,6,1,0,7,10,1,0,11,12,1,0,13,15,
      2,0,11,12,16,16,95,0,22,1,0,0,0,2,25,1,0,0,0,4,27,1,0,0,0,6,35,1,0,
      0,0,8,43,1,0,0,0,10,51,1,0,0,0,12,59,1,0,0,0,14,67,1,0,0,0,16,78,1,
      0,0,0,18,88,1,0,0,0,20,90,1,0,0,0,22,23,3,2,1,0,23,24,5,0,0,1,24,1,
      1,0,0,0,25,26,3,4,2,0,26,3,1,0,0,0,27,32,3,6,3,0,28,29,5,3,0,0,29,
      31,3,6,3,0,30,28,1,0,0,0,31,34,1,0,0,0,32,30,1,0,0,0,32,33,1,0,0,0,
      33,5,1,0,0,0,34,32,1,0,0,0,35,40,3,8,4,0,36,37,5,4,0,0,37,39,3,8,4,
      0,38,36,1,0,0,0,39,42,1,0,0,0,40,38,1,0,0,0,40,41,1,0,0,0,41,7,1,0,
      0,0,42,40,1,0,0,0,43,48,3,10,5,0,44,45,7,0,0,0,45,47,3,10,5,0,46,44,
      1,0,0,0,47,50,1,0,0,0,48,46,1,0,0,0,48,49,1,0,0,0,49,9,1,0,0,0,50,
      48,1,0,0,0,51,56,3,12,6,0,52,53,7,1,0,0,53,55,3,12,6,0,54,52,1,0,0,
      0,55,58,1,0,0,0,56,54,1,0,0,0,56,57,1,0,0,0,57,11,1,0,0,0,58,56,1,
      0,0,0,59,64,3,14,7,0,60,61,7,2,0,0,61,63,3,14,7,0,62,60,1,0,0,0,63,
      66,1,0,0,0,64,62,1,0,0,0,64,65,1,0,0,0,65,13,1,0,0,0,66,64,1,0,0,0,
      67,72,3,16,8,0,68,69,7,3,0,0,69,71,3,16,8,0,70,68,1,0,0,0,71,74,1,
      0,0,0,72,70,1,0,0,0,72,73,1,0,0,0,73,15,1,0,0,0,74,72,1,0,0,0,75,76,
      7,4,0,0,76,79,3,16,8,0,77,79,3,18,9,0,78,75,1,0,0,0,78,77,1,0,0,0,
      79,17,1,0,0,0,80,89,5,19,0,0,81,89,5,2,0,0,82,89,5,20,0,0,83,89,3,
      20,10,0,84,85,5,17,0,0,85,86,3,2,1,0,86,87,5,18,0,0,87,89,1,0,0,0,
      88,80,1,0,0,0,88,81,1,0,0,0,88,82,1,0,0,0,88,83,1,0,0,0,88,84,1,0,
      0,0,89,19,1,0,0,0,90,91,5,1,0,0,91,92,5,17,0,0,92,93,5,20,0,0,93,94,
      5,18,0,0,94,21,1,0,0,0,8,32,40,48,56,64,72,78,88
  ];

  static final ATN _ATN =
      ATNDeserializer().deserialize(_serializedATN);
}
class PredicateContext extends ParserRuleContext {
  ExpressionContext? expression() => getRuleContext<ExpressionContext>(0);
  TerminalNode? EOF() => getToken(RefinementPredicateParser.TOKEN_EOF, 0);
  PredicateContext([ParserRuleContext? parent, int? invokingState]) : super(parent, invokingState);
  @override
  int get ruleIndex => RULE_predicate;
  @override
  T? accept<T>(ParseTreeVisitor<T> visitor) {
    if (visitor is RefinementPredicateVisitor<T>) {
     return visitor.visitPredicate(this);
    } else {
    	return visitor.visitChildren(this);
    }
  }
}

class ExpressionContext extends ParserRuleContext {
  LogicalOrContext? logicalOr() => getRuleContext<LogicalOrContext>(0);
  ExpressionContext([ParserRuleContext? parent, int? invokingState]) : super(parent, invokingState);
  @override
  int get ruleIndex => RULE_expression;
  @override
  T? accept<T>(ParseTreeVisitor<T> visitor) {
    if (visitor is RefinementPredicateVisitor<T>) {
     return visitor.visitExpression(this);
    } else {
    	return visitor.visitChildren(this);
    }
  }
}

class LogicalOrContext extends ParserRuleContext {
  List<LogicalAndContext> logicalAnds() => getRuleContexts<LogicalAndContext>();
  LogicalAndContext? logicalAnd(int i) => getRuleContext<LogicalAndContext>(i);
  List<TerminalNode> ORs() => getTokens(RefinementPredicateParser.TOKEN_OR);
  TerminalNode? OR(int i) => getToken(RefinementPredicateParser.TOKEN_OR, i);
  LogicalOrContext([ParserRuleContext? parent, int? invokingState]) : super(parent, invokingState);
  @override
  int get ruleIndex => RULE_logicalOr;
  @override
  T? accept<T>(ParseTreeVisitor<T> visitor) {
    if (visitor is RefinementPredicateVisitor<T>) {
     return visitor.visitLogicalOr(this);
    } else {
    	return visitor.visitChildren(this);
    }
  }
}

class LogicalAndContext extends ParserRuleContext {
  List<EqualityContext> equalitys() => getRuleContexts<EqualityContext>();
  EqualityContext? equality(int i) => getRuleContext<EqualityContext>(i);
  List<TerminalNode> ANDs() => getTokens(RefinementPredicateParser.TOKEN_AND);
  TerminalNode? AND(int i) => getToken(RefinementPredicateParser.TOKEN_AND, i);
  LogicalAndContext([ParserRuleContext? parent, int? invokingState]) : super(parent, invokingState);
  @override
  int get ruleIndex => RULE_logicalAnd;
  @override
  T? accept<T>(ParseTreeVisitor<T> visitor) {
    if (visitor is RefinementPredicateVisitor<T>) {
     return visitor.visitLogicalAnd(this);
    } else {
    	return visitor.visitChildren(this);
    }
  }
}

class EqualityContext extends ParserRuleContext {
  List<RelationalContext> relationals() => getRuleContexts<RelationalContext>();
  RelationalContext? relational(int i) => getRuleContext<RelationalContext>(i);
  List<TerminalNode> EQs() => getTokens(RefinementPredicateParser.TOKEN_EQ);
  TerminalNode? EQ(int i) => getToken(RefinementPredicateParser.TOKEN_EQ, i);
  List<TerminalNode> NEs() => getTokens(RefinementPredicateParser.TOKEN_NE);
  TerminalNode? NE(int i) => getToken(RefinementPredicateParser.TOKEN_NE, i);
  EqualityContext([ParserRuleContext? parent, int? invokingState]) : super(parent, invokingState);
  @override
  int get ruleIndex => RULE_equality;
  @override
  T? accept<T>(ParseTreeVisitor<T> visitor) {
    if (visitor is RefinementPredicateVisitor<T>) {
     return visitor.visitEquality(this);
    } else {
    	return visitor.visitChildren(this);
    }
  }
}

class RelationalContext extends ParserRuleContext {
  List<AdditiveContext> additives() => getRuleContexts<AdditiveContext>();
  AdditiveContext? additive(int i) => getRuleContext<AdditiveContext>(i);
  List<TerminalNode> LTs() => getTokens(RefinementPredicateParser.TOKEN_LT);
  TerminalNode? LT(int i) => getToken(RefinementPredicateParser.TOKEN_LT, i);
  List<TerminalNode> LEs() => getTokens(RefinementPredicateParser.TOKEN_LE);
  TerminalNode? LE(int i) => getToken(RefinementPredicateParser.TOKEN_LE, i);
  List<TerminalNode> GTs() => getTokens(RefinementPredicateParser.TOKEN_GT);
  TerminalNode? GT(int i) => getToken(RefinementPredicateParser.TOKEN_GT, i);
  List<TerminalNode> GEs() => getTokens(RefinementPredicateParser.TOKEN_GE);
  TerminalNode? GE(int i) => getToken(RefinementPredicateParser.TOKEN_GE, i);
  RelationalContext([ParserRuleContext? parent, int? invokingState]) : super(parent, invokingState);
  @override
  int get ruleIndex => RULE_relational;
  @override
  T? accept<T>(ParseTreeVisitor<T> visitor) {
    if (visitor is RefinementPredicateVisitor<T>) {
     return visitor.visitRelational(this);
    } else {
    	return visitor.visitChildren(this);
    }
  }
}

class AdditiveContext extends ParserRuleContext {
  List<MultiplicativeContext> multiplicatives() => getRuleContexts<MultiplicativeContext>();
  MultiplicativeContext? multiplicative(int i) => getRuleContext<MultiplicativeContext>(i);
  List<TerminalNode> PLUSs() => getTokens(RefinementPredicateParser.TOKEN_PLUS);
  TerminalNode? PLUS(int i) => getToken(RefinementPredicateParser.TOKEN_PLUS, i);
  List<TerminalNode> MINUSs() => getTokens(RefinementPredicateParser.TOKEN_MINUS);
  TerminalNode? MINUS(int i) => getToken(RefinementPredicateParser.TOKEN_MINUS, i);
  AdditiveContext([ParserRuleContext? parent, int? invokingState]) : super(parent, invokingState);
  @override
  int get ruleIndex => RULE_additive;
  @override
  T? accept<T>(ParseTreeVisitor<T> visitor) {
    if (visitor is RefinementPredicateVisitor<T>) {
     return visitor.visitAdditive(this);
    } else {
    	return visitor.visitChildren(this);
    }
  }
}

class MultiplicativeContext extends ParserRuleContext {
  List<UnaryContext> unarys() => getRuleContexts<UnaryContext>();
  UnaryContext? unary(int i) => getRuleContext<UnaryContext>(i);
  List<TerminalNode> MULs() => getTokens(RefinementPredicateParser.TOKEN_MUL);
  TerminalNode? MUL(int i) => getToken(RefinementPredicateParser.TOKEN_MUL, i);
  List<TerminalNode> DIVs() => getTokens(RefinementPredicateParser.TOKEN_DIV);
  TerminalNode? DIV(int i) => getToken(RefinementPredicateParser.TOKEN_DIV, i);
  List<TerminalNode> MODs() => getTokens(RefinementPredicateParser.TOKEN_MOD);
  TerminalNode? MOD(int i) => getToken(RefinementPredicateParser.TOKEN_MOD, i);
  MultiplicativeContext([ParserRuleContext? parent, int? invokingState]) : super(parent, invokingState);
  @override
  int get ruleIndex => RULE_multiplicative;
  @override
  T? accept<T>(ParseTreeVisitor<T> visitor) {
    if (visitor is RefinementPredicateVisitor<T>) {
     return visitor.visitMultiplicative(this);
    } else {
    	return visitor.visitChildren(this);
    }
  }
}

class UnaryContext extends ParserRuleContext {
  UnaryContext? unary() => getRuleContext<UnaryContext>(0);
  TerminalNode? NOT() => getToken(RefinementPredicateParser.TOKEN_NOT, 0);
  TerminalNode? PLUS() => getToken(RefinementPredicateParser.TOKEN_PLUS, 0);
  TerminalNode? MINUS() => getToken(RefinementPredicateParser.TOKEN_MINUS, 0);
  PrimaryContext? primary() => getRuleContext<PrimaryContext>(0);
  UnaryContext([ParserRuleContext? parent, int? invokingState]) : super(parent, invokingState);
  @override
  int get ruleIndex => RULE_unary;
  @override
  T? accept<T>(ParseTreeVisitor<T> visitor) {
    if (visitor is RefinementPredicateVisitor<T>) {
     return visitor.visitUnary(this);
    } else {
    	return visitor.visitChildren(this);
    }
  }
}

class PrimaryContext extends ParserRuleContext {
  TerminalNode? INTEGER() => getToken(RefinementPredicateParser.TOKEN_INTEGER, 0);
  TerminalNode? BOOLEAN() => getToken(RefinementPredicateParser.TOKEN_BOOLEAN, 0);
  TerminalNode? IDENTIFIER() => getToken(RefinementPredicateParser.TOKEN_IDENTIFIER, 0);
  LengthExpressionContext? lengthExpression() => getRuleContext<LengthExpressionContext>(0);
  TerminalNode? LPAREN() => getToken(RefinementPredicateParser.TOKEN_LPAREN, 0);
  ExpressionContext? expression() => getRuleContext<ExpressionContext>(0);
  TerminalNode? RPAREN() => getToken(RefinementPredicateParser.TOKEN_RPAREN, 0);
  PrimaryContext([ParserRuleContext? parent, int? invokingState]) : super(parent, invokingState);
  @override
  int get ruleIndex => RULE_primary;
  @override
  T? accept<T>(ParseTreeVisitor<T> visitor) {
    if (visitor is RefinementPredicateVisitor<T>) {
     return visitor.visitPrimary(this);
    } else {
    	return visitor.visitChildren(this);
    }
  }
}

class LengthExpressionContext extends ParserRuleContext {
  TerminalNode? LENGTH() => getToken(RefinementPredicateParser.TOKEN_LENGTH, 0);
  TerminalNode? LPAREN() => getToken(RefinementPredicateParser.TOKEN_LPAREN, 0);
  TerminalNode? IDENTIFIER() => getToken(RefinementPredicateParser.TOKEN_IDENTIFIER, 0);
  TerminalNode? RPAREN() => getToken(RefinementPredicateParser.TOKEN_RPAREN, 0);
  LengthExpressionContext([ParserRuleContext? parent, int? invokingState]) : super(parent, invokingState);
  @override
  int get ruleIndex => RULE_lengthExpression;
  @override
  T? accept<T>(ParseTreeVisitor<T> visitor) {
    if (visitor is RefinementPredicateVisitor<T>) {
     return visitor.visitLengthExpression(this);
    } else {
    	return visitor.visitChildren(this);
    }
  }
}

