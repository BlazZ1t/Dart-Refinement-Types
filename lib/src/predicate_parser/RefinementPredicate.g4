
grammar RefinementPredicate;

predicate
    : expression EOF
    ;

expression
    : logicalOr
    ;

logicalOr
    : logicalAnd (OR logicalAnd)*
    ;

logicalAnd
    : equality (AND equality)*
    ;

equality
    : relational ((EQ | NE) relational)*
    ;

relational
    : additive ((LT | LE | GT | GE) additive)*
    ;

additive
    : multiplicative ((PLUS | MINUS) multiplicative)*
    ;

multiplicative
    : unary ((MUL | DIV | MOD) unary)*
    ;

unary
    : (NOT | PLUS | MINUS) unary
    | primary
    ;

primary
    : INTEGER
    | BOOLEAN
    | IDENTIFIER
    | lengthExpression
    | LPAREN expression RPAREN
    ;

lengthExpression
    : LENGTH LPAREN IDENTIFIER RPAREN
    ;

// Keywords
LENGTH : 'length';
BOOLEAN : 'true' | 'false';

// Operators
OR    : '||';
AND   : '&&';
EQ    : '==';
NE    : '!=';
LE    : '<=';
GE    : '>=';
LT    : '<';
GT    : '>';
PLUS  : '+';
MINUS : '-';
MUL   : '*';
DIV   : '/';
MOD   : '%';
NOT   : '!';

// Delimiters
LPAREN : '(';
RPAREN : ')';

// Literals and identifiers
INTEGER : [0-9]+;
IDENTIFIER : [a-zA-Z_$] [a-zA-Z0-9_$]*;

WS : [ \t\r\n]+ -> skip;
