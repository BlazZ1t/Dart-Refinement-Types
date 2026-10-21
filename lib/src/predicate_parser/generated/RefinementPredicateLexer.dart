// Generated from RefinementPredicate.g4 by ANTLR 4.13.2
// ignore_for_file: unused_import, unused_local_variable, prefer_single_quotes
import 'package:antlr4/antlr4.dart';


class RefinementPredicateLexer extends Lexer {
  static final checkVersion = () => RuntimeMetaData.checkVersion('4.13.2', RuntimeMetaData.VERSION);

  static final List<DFA> _decisionToDFA = List.generate(
        _ATN.numberOfDecisions, (i) => DFA(_ATN.getDecisionState(i), i));
  static final PredictionContextCache _sharedContextCache = PredictionContextCache();
  static const int
    TOKEN_LENGTH = 1, TOKEN_BOOLEAN = 2, TOKEN_OR = 3, TOKEN_AND = 4, TOKEN_EQ = 5, 
    TOKEN_NE = 6, TOKEN_LE = 7, TOKEN_GE = 8, TOKEN_LT = 9, TOKEN_GT = 10, 
    TOKEN_PLUS = 11, TOKEN_MINUS = 12, TOKEN_MUL = 13, TOKEN_DIV = 14, TOKEN_MOD = 15, 
    TOKEN_NOT = 16, TOKEN_LPAREN = 17, TOKEN_RPAREN = 18, TOKEN_INTEGER = 19, 
    TOKEN_IDENTIFIER = 20, TOKEN_WS = 21;
  @override
  final List<String> channelNames = [
    'DEFAULT_TOKEN_CHANNEL', 'HIDDEN'
  ];

  @override
  final List<String> modeNames = [
    'DEFAULT_MODE'
  ];

  @override
  final List<String> ruleNames = [
    'LENGTH', 'BOOLEAN', 'OR', 'AND', 'EQ', 'NE', 'LE', 'GE', 'LT', 'GT', 
    'PLUS', 'MINUS', 'MUL', 'DIV', 'MOD', 'NOT', 'LPAREN', 'RPAREN', 'INTEGER', 
    'IDENTIFIER', 'WS'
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


  RefinementPredicateLexer(CharStream input) : super(input) {
    interpreter = LexerATNSimulator(_ATN, _decisionToDFA, _sharedContextCache, recog: this);
  }

  @override
  List<int> get serializedATN => _serializedATN;

  @override
  String get grammarFileName => 'RefinementPredicate.g4';

  @override
  ATN getATN() { return _ATN; }

  static const List<int> _serializedATN = [
      4,0,21,118,6,-1,2,0,7,0,2,1,7,1,2,2,7,2,2,3,7,3,2,4,7,4,2,5,7,5,2,
      6,7,6,2,7,7,7,2,8,7,8,2,9,7,9,2,10,7,10,2,11,7,11,2,12,7,12,2,13,7,
      13,2,14,7,14,2,15,7,15,2,16,7,16,2,17,7,17,2,18,7,18,2,19,7,19,2,20,
      7,20,1,0,1,0,1,0,1,0,1,0,1,0,1,0,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,
      1,3,1,60,8,1,1,2,1,2,1,2,1,3,1,3,1,3,1,4,1,4,1,4,1,5,1,5,1,5,1,6,1,
      6,1,6,1,7,1,7,1,7,1,8,1,8,1,9,1,9,1,10,1,10,1,11,1,11,1,12,1,12,1,
      13,1,13,1,14,1,14,1,15,1,15,1,16,1,16,1,17,1,17,1,18,4,18,101,8,18,
      11,18,12,18,102,1,19,1,19,5,19,107,8,19,10,19,12,19,110,9,19,1,20,
      4,20,113,8,20,11,20,12,20,114,1,20,1,20,0,0,21,1,1,3,2,5,3,7,4,9,5,
      11,6,13,7,15,8,17,9,19,10,21,11,23,12,25,13,27,14,29,15,31,16,33,17,
      35,18,37,19,39,20,41,21,1,0,4,1,0,48,57,4,0,36,36,65,90,95,95,97,122,
      5,0,36,36,48,57,65,90,95,95,97,122,3,0,9,10,13,13,32,32,121,0,1,1,
      0,0,0,0,3,1,0,0,0,0,5,1,0,0,0,0,7,1,0,0,0,0,9,1,0,0,0,0,11,1,0,0,0,
      0,13,1,0,0,0,0,15,1,0,0,0,0,17,1,0,0,0,0,19,1,0,0,0,0,21,1,0,0,0,0,
      23,1,0,0,0,0,25,1,0,0,0,0,27,1,0,0,0,0,29,1,0,0,0,0,31,1,0,0,0,0,33,
      1,0,0,0,0,35,1,0,0,0,0,37,1,0,0,0,0,39,1,0,0,0,0,41,1,0,0,0,1,43,1,
      0,0,0,3,59,1,0,0,0,5,61,1,0,0,0,7,64,1,0,0,0,9,67,1,0,0,0,11,70,1,
      0,0,0,13,73,1,0,0,0,15,76,1,0,0,0,17,79,1,0,0,0,19,81,1,0,0,0,21,83,
      1,0,0,0,23,85,1,0,0,0,25,87,1,0,0,0,27,89,1,0,0,0,29,91,1,0,0,0,31,
      93,1,0,0,0,33,95,1,0,0,0,35,97,1,0,0,0,37,100,1,0,0,0,39,104,1,0,0,
      0,41,112,1,0,0,0,43,44,5,108,0,0,44,45,5,101,0,0,45,46,5,110,0,0,46,
      47,5,103,0,0,47,48,5,116,0,0,48,49,5,104,0,0,49,2,1,0,0,0,50,51,5,
      116,0,0,51,52,5,114,0,0,52,53,5,117,0,0,53,60,5,101,0,0,54,55,5,102,
      0,0,55,56,5,97,0,0,56,57,5,108,0,0,57,58,5,115,0,0,58,60,5,101,0,0,
      59,50,1,0,0,0,59,54,1,0,0,0,60,4,1,0,0,0,61,62,5,124,0,0,62,63,5,124,
      0,0,63,6,1,0,0,0,64,65,5,38,0,0,65,66,5,38,0,0,66,8,1,0,0,0,67,68,
      5,61,0,0,68,69,5,61,0,0,69,10,1,0,0,0,70,71,5,33,0,0,71,72,5,61,0,
      0,72,12,1,0,0,0,73,74,5,60,0,0,74,75,5,61,0,0,75,14,1,0,0,0,76,77,
      5,62,0,0,77,78,5,61,0,0,78,16,1,0,0,0,79,80,5,60,0,0,80,18,1,0,0,0,
      81,82,5,62,0,0,82,20,1,0,0,0,83,84,5,43,0,0,84,22,1,0,0,0,85,86,5,
      45,0,0,86,24,1,0,0,0,87,88,5,42,0,0,88,26,1,0,0,0,89,90,5,47,0,0,90,
      28,1,0,0,0,91,92,5,37,0,0,92,30,1,0,0,0,93,94,5,33,0,0,94,32,1,0,0,
      0,95,96,5,40,0,0,96,34,1,0,0,0,97,98,5,41,0,0,98,36,1,0,0,0,99,101,
      7,0,0,0,100,99,1,0,0,0,101,102,1,0,0,0,102,100,1,0,0,0,102,103,1,0,
      0,0,103,38,1,0,0,0,104,108,7,1,0,0,105,107,7,2,0,0,106,105,1,0,0,0,
      107,110,1,0,0,0,108,106,1,0,0,0,108,109,1,0,0,0,109,40,1,0,0,0,110,
      108,1,0,0,0,111,113,7,3,0,0,112,111,1,0,0,0,113,114,1,0,0,0,114,112,
      1,0,0,0,114,115,1,0,0,0,115,116,1,0,0,0,116,117,6,20,0,0,117,42,1,
      0,0,0,5,0,59,102,108,114,1,6,0,0
  ];

  static final ATN _ATN =
      ATNDeserializer().deserialize(_serializedATN);
}