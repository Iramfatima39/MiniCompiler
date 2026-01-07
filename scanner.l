%{
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "parser.tab.h"
#include "symbol_table.h"

extern int yylineno;
void yyerror(const char *s);
%}

%option yylineno
%option noyywrap

/* Definitions */
DIGIT       [0-9]
LETTER      [a-zA-Z_]
ID          {LETTER}({LETTER}|{DIGIT})*
INTEGER     {DIGIT}+
FLOAT       {DIGIT}+\.{DIGIT}+
WHITESPACE  [ \t\r]+
NEWLINE     \n

%%

    /* Keywords */
"int"           { return INT; }
"float"         { return FLOAT; }
"bool"          { return BOOL; }
"true"          { yylval.bval = 1; return TRUE; }
"false"         { yylval.bval = 0; return FALSE; }
"if"            { return IF; }
"else"          { return ELSE; }
"while"         { return WHILE; }
"for"           { return FOR; }
"return"        { return RETURN; }
"void"          { return VOID; }
"input"         { return INPUT; }
"output"        { return OUTPUT; }

    /* Operators */
"+"             { return PLUS; }
"-"             { return MINUS; }
"*"             { return MULTIPLY; }
"/"             { return DIVIDE; }
"%"             { return MODULO; }
"="             { return ASSIGN; }
"=="            { return EQ; }
"!="            { return NE; }
"<"             { return LT; }
"<="            { return LE; }
">"             { return GT; }
">="            { return GE; }
"&&"            { return AND; }
"||"            { return OR; }
"!"             { return NOT; }

    /* Delimiters */
"("             { return LPAREN; }
")"             { return RPAREN; }
"{"             { return LBRACE; }
"}"             { return RBRACE; }
";"             { return SEMICOLON; }
","             { return COMMA; }

    /* Identifiers and Constants */
{ID}            { 
                    yylval.sval = strdup(yytext); 
                    return IDENTIFIER; 
                }

{INTEGER}       { 
                    yylval.ival = atoi(yytext); 
                    return INT_CONST; 
                }

{FLOAT}         { 
                    yylval.fval = atof(yytext); 
                    return FLOAT_CONST; 
                }

    /* Comments */
"//".*          { /* Single line comment - ignore */ }
"/*"            { 
                    int c;
                    while((c = input()) != 0) {
                        if(c == '*') {
                            if((c = input()) == '/')
                                break;
                        }
                    }
                }

    /* Whitespace */
{WHITESPACE}    { /* Ignore whitespace */ }
{NEWLINE}       { /* Newline handled by yylineno */ }

    /* Error handling */
.               { 
                    fprintf(stderr, "\n[LEXICAL ERROR] Line %d: Unrecognized character '%s'\n", 
                            yylineno, yytext);
                    fprintf(stderr, "[SCANNER] Character not in language alphabet\n\n");
                    return ERROR;
                }

%%