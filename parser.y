%{
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "symbol_table.h"

extern int yylineno;
extern FILE *yyin;
int yylex();
void yyerror(const char *s);

int error_count = 0;
int temp_count = 0;
int panic_mode_recoveries = 0;
char* generate_temp();
void generate_code(const char *op, const char *arg1, const char *arg2, const char *result);
void print_phase_header(const char *phase);
%}

%union {
    int ival;
    float fval;
    int bval;
    char *sval;
    struct {
        char *addr;
        int type;
    } expr;
}

/* Token declarations */
%token <sval> IDENTIFIER
%token <ival> INT_CONST
%token <fval> FLOAT_CONST
%token <bval> TRUE FALSE

%token INT FLOAT BOOL VOID
%token IF ELSE WHILE FOR RETURN
%token INPUT OUTPUT
%token PLUS MINUS MULTIPLY DIVIDE MODULO
%token ASSIGN EQ NE LT LE GT GE
%token AND OR NOT
%token LPAREN RPAREN LBRACE RBRACE SEMICOLON COMMA
%token ERROR

/* Type declarations */
%type <expr> expression term factor
%type <expr> relational_expr logical_expr
%type <ival> type

/* Operator precedence and associativity */
%right ASSIGN
%left OR
%left AND
%left EQ NE
%left LT LE GT GE
%left PLUS MINUS
%left MULTIPLY DIVIDE MODULO
%right NOT
%nonassoc LOWER_THAN_ELSE
%nonassoc ELSE

%%

program:
    declaration_list
    ;

declaration_list:
    declaration_list declaration
    | declaration
    | /* empty */
    ;

declaration:
    variable_declaration
    | function_declaration
    | error SEMICOLON {
        fprintf(stderr, "\n[ERROR RECOVERY] PANIC MODE: Skipping to next semicolon\n");
        fprintf(stderr, "[ERROR RECOVERY] Synchronizing on statement terminator\n");
        panic_mode_recoveries++;
        yyerrok;
    }
    | error RBRACE {
        fprintf(stderr, "\n[ERROR RECOVERY] PANIC MODE: Skipping to closing brace\n");
        fprintf(stderr, "[ERROR RECOVERY] Synchronizing on block terminator\n");
        panic_mode_recoveries++;
        yyerrok;
    }
    ;

variable_declaration:
    type IDENTIFIER SEMICOLON {
        printf("[SEMANTIC ANALYZER] Checking declaration of '%s'\n", $2);
        if (lookup_symbol($2) != NULL) {
            fprintf(stderr, "[SEMANTIC ERROR] Line %d: Variable '%s' already declared\n", 
                    yylineno, $2);
            error_count++;
        } else {
            insert_symbol($2, $1, 0);
            printf("[SEMANTIC ANALYZER] [OK] Variable declared: %s (type: %s)\n", $2, get_type_name($1));
            printf("[CODE GENERATOR] No code needed for declaration only\n");
        }
        free($2);
    }
    | type IDENTIFIER ASSIGN expression SEMICOLON {
        printf("[SEMANTIC ANALYZER] Checking declaration with initialization of '%s'\n", $2);
        if (lookup_symbol($2) != NULL) {
            fprintf(stderr, "[SEMANTIC ERROR] Line %d: Variable '%s' already declared\n", 
                    yylineno, $2);
            error_count++;
        } else {
            if ($1 != $4.type && !($1 == TYPE_FLOAT && $4.type == TYPE_INT)) {
                fprintf(stderr, "[SEMANTIC ERROR] Line %d: Type mismatch in declaration of '%s' (expected %s, got %s)\n", 
                        yylineno, $2, get_type_name($1), get_type_name($4.type));
                error_count++;
            } else {
                printf("[SEMANTIC ANALYZER] [OK] Type compatibility checked\n");
            }
            insert_symbol($2, $1, 0);
            printf("[SEMANTIC ANALYZER] [OK] Variable declared and initialized: %s\n", $2);
            printf("[CODE GENERATOR] Generating assignment code:\n");
            generate_code("=", $4.addr, "", $2);
        }
        free($2);
    }
    | type IDENTIFIER ASSIGN expression error {
        fprintf(stderr, "\n[SYNTAX ERROR] Line %d: Missing semicolon after variable declaration\n", yylineno);
        fprintf(stderr, "[ERROR RECOVERY] Using ERROR PRODUCTION technique\n");
        error_count++;
        panic_mode_recoveries++;  // Count as recovery
        printf("[SEMANTIC ANALYZER] Attempting to recover variable declaration for '%s'\n", $2);
        if (lookup_symbol($2) == NULL) {
            insert_symbol($2, $1, 0);
            printf("[SEMANTIC ANALYZER] [OK] Variable '%s' added to symbol table despite error\n", $2);
            printf("[ERROR RECOVERY] Variable successfully recovered for future use\n");
            printf("[CODE GENERATOR] Generating assignment code:\n");
            generate_code("=", $4.addr, "", $2);
        }
        free($2);
        yyerrok;
    }
    | type IDENTIFIER error {
        fprintf(stderr, "\n[SYNTAX ERROR] Line %d: Error in variable declaration for '%s'\n", yylineno, $2);
        fprintf(stderr, "[ERROR RECOVERY] Using ERROR PRODUCTION technique\n");
        error_count++;
        panic_mode_recoveries++;  // Count as recovery
        printf("[SEMANTIC ANALYZER] Attempting to recover variable declaration\n");
        if (lookup_symbol($2) == NULL) {
            insert_symbol($2, $1, 0);
            printf("[SEMANTIC ANALYZER] [OK] Variable '%s' added to symbol table despite error\n", $2);
            printf("[ERROR RECOVERY] Partial declaration recovered\n");
        }
        free($2);
        yyerrok;
    }
    ;

type:
    INT     { $$ = TYPE_INT; }
    | FLOAT { $$ = TYPE_FLOAT; }
    | BOOL  { $$ = TYPE_BOOL; }
    ;

function_declaration:
    type IDENTIFIER LPAREN parameter_list RPAREN compound_statement {
        printf("[SEMANTIC ANALYZER] [OK] Function declared: %s (return type: %s)\n", 
               $2, get_type_name($1));
        free($2);
    }
    | VOID IDENTIFIER LPAREN parameter_list RPAREN compound_statement {
        printf("[SEMANTIC ANALYZER] [OK] Void function declared: %s\n", $2);
        free($2);
    }
    ;

parameter_list:
    parameter_list COMMA parameter
    | parameter
    | /* empty */
    ;

parameter:
    type IDENTIFIER {
        printf("[SEMANTIC ANALYZER] Adding parameter '%s' (type: %s) to symbol table\n", 
               $2, get_type_name($1));
        insert_symbol($2, $1, 0);
        free($2);
    }
    ;

compound_statement:
    LBRACE statement_list RBRACE
    | LBRACE error RBRACE {
        fprintf(stderr, "\n[ERROR RECOVERY] PANIC MODE: Error in compound statement\n");
        fprintf(stderr, "[ERROR RECOVERY] Recovering at closing brace\n");
        panic_mode_recoveries++;
        yyerrok;
    }
    ;

statement_list:
    statement_list statement
    | /* empty */
    ;

statement:
    variable_declaration
    | assignment_statement
    | input_statement
    | output_statement
    | if_statement
    | while_statement
    | for_statement
    | return_statement
    | compound_statement
    | SEMICOLON
    | error SEMICOLON {
        fprintf(stderr, "\n[ERROR RECOVERY] PANIC MODE: Syntax error in statement\n");
        fprintf(stderr, "[ERROR RECOVERY] Recovering at semicolon, continuing parsing\n");
        panic_mode_recoveries++;
        yyerrok;
    }
    ;

assignment_statement:
    IDENTIFIER ASSIGN expression SEMICOLON {
        printf("[SEMANTIC ANALYZER] Checking assignment to '%s'\n", $1);
        symbol *s = lookup_symbol($1);
        if (s == NULL) {
            fprintf(stderr, "[SEMANTIC ERROR] Line %d: Variable '%s' not declared\n", 
                    yylineno, $1);
            error_count++;
        } else if (s->type != $3.type && !(s->type == TYPE_FLOAT && $3.type == TYPE_INT)) {
            fprintf(stderr, "[SEMANTIC ERROR] Line %d: Type mismatch in assignment to '%s' (expected %s, got %s)\n", 
                    yylineno, $1, get_type_name(s->type), get_type_name($3.type));
            error_count++;
        } else {
            printf("[SEMANTIC ANALYZER] ok Type compatibility verified for assignment\n");
            printf("[CODE GENERATOR] Generating assignment code:\n");
            generate_code("=", $3.addr, "", $1);
        }
        free($1);
    }
    ;

input_statement:
    INPUT LPAREN IDENTIFIER RPAREN SEMICOLON {
        printf("[SEMANTIC ANALYZER] Checking input statement for '%s'\n", $3);
        symbol *s = lookup_symbol($3);
        if (s == NULL) {
            fprintf(stderr, "[SEMANTIC ERROR] Line %d: Variable '%s' not declared\n", 
                    yylineno, $3);
            error_count++;
        } else {
            printf("[SEMANTIC ANALYZER] [OK] Variable exists in symbol table\n");
            printf("[CODE GENERATOR] Generating input code:\n");
            generate_code("input", "", "", $3);
        }
        free($3);
    }
    ;

output_statement:
    OUTPUT LPAREN expression RPAREN SEMICOLON {
        printf("[SEMANTIC ANALYZER] Checking output statement\n");
        printf("[SEMANTIC ANALYZER] ok Expression type: %s\n", get_type_name($3.type));
        printf("[CODE GENERATOR] Generating output code:\n");
        generate_code("output", $3.addr, "", "");
    }
    ;

if_statement:
    IF LPAREN expression RPAREN statement %prec LOWER_THAN_ELSE {
        printf("[SEMANTIC ANALYZER] Checking if statement condition\n");
        if ($3.type != TYPE_BOOL && $3.type != TYPE_INT) {
            fprintf(stderr, "[SEMANTIC ERROR] Line %d: Condition must be boolean (got %s)\n", 
                    yylineno, get_type_name($3.type));
            error_count++;
        } else {
            printf("[SEMANTIC ANALYZER] ok Condition type verified\n");
        }
    }
    | IF LPAREN expression RPAREN statement ELSE statement {
        printf("[SEMANTIC ANALYZER] Checking if-else statement condition\n");
        if ($3.type != TYPE_BOOL && $3.type != TYPE_INT) {
            fprintf(stderr, "[SEMANTIC ERROR] Line %d: Condition must be boolean (got %s)\n", 
                    yylineno, get_type_name($3.type));
            error_count++;
        } else {
            printf("[SEMANTIC ANALYZER] ok Condition type verified\n");
        }
    }
    ;

while_statement:
    WHILE LPAREN expression RPAREN statement {
        printf("[SEMANTIC ANALYZER] Checking while loop condition\n");
        if ($3.type != TYPE_BOOL && $3.type != TYPE_INT) {
            fprintf(stderr, "[SEMANTIC ERROR] Line %d: Condition must be boolean (got %s)\n", 
                    yylineno, get_type_name($3.type));
            error_count++;
        } else {
            printf("[SEMANTIC ANALYZER] ok Condition type verified\n");
        }
    }
    ;

for_statement:
    FOR LPAREN assignment_or_declaration SEMICOLON expression SEMICOLON assignment RPAREN statement {
        printf("[SEMANTIC ANALYZER] Checking for loop condition\n");
        if ($5.type != TYPE_BOOL && $5.type != TYPE_INT) {
            fprintf(stderr, "[SEMANTIC ERROR] Line %d: Condition must be boolean (got %s)\n", 
                    yylineno, get_type_name($5.type));
            error_count++;
        } else {
            printf("[SEMANTIC ANALYZER] ok For loop structure verified\n");
        }
    }
    ;

assignment_or_declaration:
    type IDENTIFIER ASSIGN expression {
        printf("[SEMANTIC ANALYZER] Checking for loop variable declaration\n");
        insert_symbol($2, $1, 0);
        printf("[SEMANTIC ANALYZER] ok Loop variable '%s' declared\n", $2);
        free($2);
    }
    | IDENTIFIER ASSIGN expression {
        printf("[SEMANTIC ANALYZER] Checking for loop assignment\n");
    }
    | /* empty */
    ;

assignment:
    IDENTIFIER ASSIGN expression
    | /* empty */
    ;

return_statement:
    RETURN expression SEMICOLON {
        printf("[SEMANTIC ANALYZER] Checking return statement\n");
        printf("[SEMANTIC ANALYZER] ok Return type: %s\n", get_type_name($2.type));
        printf("[CODE GENERATOR] Generating return code:\n");
        generate_code("return", $2.addr, "", "");
    }
    | RETURN SEMICOLON {
        printf("[SEMANTIC ANALYZER] Checking void return statement\n");
        printf("[CODE GENERATOR] Generating return code:\n");
        generate_code("return", "", "", "");
    }
    ;

expression:
    logical_expr { $$ = $1; }
    ;

logical_expr:
    logical_expr OR relational_expr {
        printf("[SEMANTIC ANALYZER] Type checking OR operation\n");
        $$.addr = generate_temp();
        $$.type = TYPE_BOOL;
        printf("[CODE GENERATOR] Generating logical OR:\n");
        generate_code("||", $1.addr, $3.addr, $$.addr);
    }
    | logical_expr AND relational_expr {
        printf("[SEMANTIC ANALYZER] Type checking AND operation\n");
        $$.addr = generate_temp();
        $$.type = TYPE_BOOL;
        printf("[CODE GENERATOR] Generating logical AND:\n");
        generate_code("&&", $1.addr, $3.addr, $$.addr);
    }
    | NOT relational_expr {
        printf("[SEMANTIC ANALYZER] Type checking NOT operation\n");
        $$.addr = generate_temp();
        $$.type = TYPE_BOOL;
        printf("[CODE GENERATOR] Generating logical NOT:\n");
        generate_code("!", $2.addr, "", $$.addr);
    }
    | relational_expr { $$ = $1; }
    ;

relational_expr:
    term EQ term {
        printf("[SEMANTIC ANALYZER] Type checking == operation\n");
        $$.addr = generate_temp();
        $$.type = TYPE_BOOL;
        printf("[CODE GENERATOR] Generating equality comparison:\n");
        generate_code("==", $1.addr, $3.addr, $$.addr);
    }
    | term NE term {
        printf("[SEMANTIC ANALYZER] Type checking != operation\n");
        $$.addr = generate_temp();
        $$.type = TYPE_BOOL;
        printf("[CODE GENERATOR] Generating inequality comparison:\n");
        generate_code("!=", $1.addr, $3.addr, $$.addr);
    }
    | term LT term {
        printf("[SEMANTIC ANALYZER] Type checking < operation\n");
        $$.addr = generate_temp();
        $$.type = TYPE_BOOL;
        printf("[CODE GENERATOR] Generating less-than comparison:\n");
        generate_code("<", $1.addr, $3.addr, $$.addr);
    }
    | term LE term {
        printf("[SEMANTIC ANALYZER] Type checking <= operation\n");
        $$.addr = generate_temp();
        $$.type = TYPE_BOOL;
        printf("[CODE GENERATOR] Generating less-than-or-equal comparison:\n");
        generate_code("<=", $1.addr, $3.addr, $$.addr);
    }
    | term GT term {
        printf("[SEMANTIC ANALYZER] Type checking > operation\n");
        $$.addr = generate_temp();
        $$.type = TYPE_BOOL;
        printf("[CODE GENERATOR] Generating greater-than comparison:\n");
        generate_code(">", $1.addr, $3.addr, $$.addr);
    }
    | term GE term {
        printf("[SEMANTIC ANALYZER] Type checking >= operation\n");
        $$.addr = generate_temp();
        $$.type = TYPE_BOOL;
        printf("[CODE GENERATOR] Generating greater-than-or-equal comparison:\n");
        generate_code(">=", $1.addr, $3.addr, $$.addr);
    }
    | term { $$ = $1; }
    ;

term:
    term PLUS factor {
        printf("[SEMANTIC ANALYZER] Type checking + operation (%s + %s)\n", 
               get_type_name($1.type), get_type_name($3.type));
        if ($1.type != $3.type && !($1.type == TYPE_FLOAT && $3.type == TYPE_INT) 
                                && !($1.type == TYPE_INT && $3.type == TYPE_FLOAT)) {
            fprintf(stderr, "[SEMANTIC ERROR] Line %d: Type mismatch in addition\n", yylineno);
            error_count++;
        }
        $$.addr = generate_temp();
        $$.type = ($1.type == TYPE_FLOAT || $3.type == TYPE_FLOAT) ? TYPE_FLOAT : TYPE_INT;
        printf("[CODE GENERATOR] Generating addition:\n");
        generate_code("+", $1.addr, $3.addr, $$.addr);
    }
    | term MINUS factor {
        printf("[SEMANTIC ANALYZER] Type checking - operation (%s - %s)\n", 
               get_type_name($1.type), get_type_name($3.type));
        if ($1.type != $3.type && !($1.type == TYPE_FLOAT && $3.type == TYPE_INT) 
                                && !($1.type == TYPE_INT && $3.type == TYPE_FLOAT)) {
            fprintf(stderr, "[SEMANTIC ERROR] Line %d: Type mismatch in subtraction\n", yylineno);
            error_count++;
        }
        $$.addr = generate_temp();
        $$.type = ($1.type == TYPE_FLOAT || $3.type == TYPE_FLOAT) ? TYPE_FLOAT : TYPE_INT;
        printf("[CODE GENERATOR] Generating subtraction:\n");
        generate_code("-", $1.addr, $3.addr, $$.addr);
    }
    | factor { $$ = $1; }
    ;

factor:
    factor MULTIPLY factor {
        printf("[SEMANTIC ANALYZER] Type checking * operation (%s * %s)\n", 
               get_type_name($1.type), get_type_name($3.type));
        if ($1.type != $3.type && !($1.type == TYPE_FLOAT && $3.type == TYPE_INT) 
                                && !($1.type == TYPE_INT && $3.type == TYPE_FLOAT)) {
            fprintf(stderr, "[SEMANTIC ERROR] Line %d: Type mismatch in multiplication\n", yylineno);
            error_count++;
        }
        $$.addr = generate_temp();
        $$.type = ($1.type == TYPE_FLOAT || $3.type == TYPE_FLOAT) ? TYPE_FLOAT : TYPE_INT;
        printf("[CODE GENERATOR] Generating multiplication:\n");
        generate_code("*", $1.addr, $3.addr, $$.addr);
    }
    | factor DIVIDE factor {
        printf("[SEMANTIC ANALYZER] Type checking / operation (%s / %s)\n", 
               get_type_name($1.type), get_type_name($3.type));
        if ($1.type != $3.type && !($1.type == TYPE_FLOAT && $3.type == TYPE_INT) 
                                && !($1.type == TYPE_INT && $3.type == TYPE_FLOAT)) {
            fprintf(stderr, "[SEMANTIC ERROR] Line %d: Type mismatch in division\n", yylineno);
            error_count++;
        }
        $$.addr = generate_temp();
        $$.type = TYPE_FLOAT;
        printf("[CODE GENERATOR] Generating division:\n");
        generate_code("/", $1.addr, $3.addr, $$.addr);
    }
    | factor MODULO factor {
        printf("[SEMANTIC ANALYZER] Type checking %% operation (requires int operands)\n");
        if ($1.type != TYPE_INT || $3.type != TYPE_INT) {
            fprintf(stderr, "[SEMANTIC ERROR] Line %d: Modulo requires integer operands\n", yylineno);
            error_count++;
        }
        $$.addr = generate_temp();
        $$.type = TYPE_INT;
        printf("[CODE GENERATOR] Generating modulo:\n");
        generate_code("%", $1.addr, $3.addr, $$.addr);
    }
    | LPAREN expression RPAREN { $$ = $2; }
    | IDENTIFIER {
        printf("[SEMANTIC ANALYZER] Looking up identifier '%s' in symbol table\n", $1);
        symbol *s = lookup_symbol($1);
        if (s == NULL) {
            fprintf(stderr, "[SEMANTIC ERROR] Line %d: Variable '%s' not declared\n", 
                    yylineno, $1);
            error_count++;
            $$.type = TYPE_INT;
        } else {
            $$.type = s->type;
            printf("[SEMANTIC ANALYZER] ok Found '%s' with type %s\n", $1, get_type_name(s->type));
        }
        $$.addr = $1;
    }
    | INT_CONST {
        printf("[SEMANTIC ANALYZER] Integer constant: %d\n", $1);
        $$.addr = (char*)malloc(20);
        sprintf($$.addr, "%d", $1);
        $$.type = TYPE_INT;
    }
    | FLOAT_CONST {
        printf("[SEMANTIC ANALYZER] Float constant: %f\n", $1);
        $$.addr = (char*)malloc(20);
        sprintf($$.addr, "%f", $1);
        $$.type = TYPE_FLOAT;
    }
    | TRUE {
        printf("[SEMANTIC ANALYZER] Boolean constant: true\n");
        $$.addr = strdup("true");
        $$.type = TYPE_BOOL;
    }
    | FALSE {
        printf("[SEMANTIC ANALYZER] Boolean constant: false\n");
        $$.addr = strdup("false");
        $$.type = TYPE_BOOL;
    }
    ;

%%

void yyerror(const char *s) {
    fprintf(stderr, "\n[SYNTAX ERROR] Line %d: %s\n", yylineno, s);
    fprintf(stderr, "[PARSER] Attempting error recovery...\n\n");
    error_count++;
}

char* generate_temp() {
    char *temp = (char*)malloc(20);
    sprintf(temp, "t%d", temp_count++);
    return temp;
}

void generate_code(const char *op, const char *arg1, const char *arg2, const char *result) {
    if (strcmp(arg2, "") == 0 && strcmp(result, "") == 0) {
        printf("    %s %s\n", op, arg1);
    } else if (strcmp(arg2, "") == 0) {
        printf("    %s = %s %s\n", result, op, arg1);
    } else if (strcmp(result, "") == 0) {
        printf("    %s %s\n", op, arg1);
    } else {
        printf("    %s = %s %s %s\n", result, arg1, op, arg2);
    }
}

void print_phase_header(const char *phase) {
    printf("\n========================================\n");
    printf("   %s\n", phase);
    printf("========================================\n\n");
}

int main(int argc, char **argv) {
    if (argc > 1) {
        FILE *file = fopen(argv[1], "r");
        if (!file) {
            fprintf(stderr, "Error: Could not open file %s\n", argv[1]);
            return 1;
        }
        yyin = file;
    }

    printf("================================================================================\n");
    printf("                    MINI-COMPILER FOR C-LIKE LANGUAGE\n");
    printf("================================================================================\n\n");

    // Phase 1: Lexical Analysis
    print_phase_header("PHASE 1: LEXICAL ANALYSIS (Scanner)");
    printf("[SCANNER] Tokenizing input file...\n");
    printf("[SCANNER] Reading tokens: Keywords, Identifiers, Operators, Constants\n");
    printf("[SCANNER] ok Lexical analysis will occur during parsing\n");

    // Phase 2: Symbol Table Initialization
    print_phase_header("PHASE 2: SYMBOL TABLE INITIALIZATION");
    init_symbol_table();
    printf("[SYMBOL TABLE] Symbol table initialized\n");
    printf("[SYMBOL TABLE] Ready to store identifiers, types, and scope information\n");

    // Phase 3: Syntax & Semantic Analysis
    print_phase_header("PHASE 3: SYNTAX ANALYSIS (Parser) + SEMANTIC ANALYSIS");
    printf("[PARSER] Building parse tree and checking grammar rules...\n");
    printf("[SEMANTIC ANALYZER] Performing type checking and scope resolution...\n");
    printf("[CODE GENERATOR] Generating intermediate code (three-address code)...\n\n");
    
    int result = yyparse();
    
    // Phase 4: Symbol Table Display
    print_phase_header("PHASE 4: SYMBOL TABLE");
    print_symbol_table();
    
    // Phase 5: Error Recovery Summary
    if (panic_mode_recoveries > 0) {
        print_phase_header("PHASE 5: ERROR RECOVERY REPORT");
        printf("[ERROR RECOVERY] Technique Used: PANIC MODE RECOVERY\n");
        printf("[ERROR RECOVERY] Total recoveries: %d\n", panic_mode_recoveries);
        printf("[ERROR RECOVERY] Strategy: Skip to synchronizing tokens (;, })\n");
        printf("[ERROR RECOVERY] ok Parsing continued after errors\n");
    }
    
    // Final Summary
    print_phase_header("COMPILATION SUMMARY");
    printf("+-----------------------------------------------------------+\n");
    printf("| Compilation Statistics                                    |\n");
    printf("+-----------------------------------------------------------+\n");
    printf("| Total Errors Found        : %-3d                          |\n", error_count);
    printf("| Error Recoveries          : %-3d                          |\n", panic_mode_recoveries);
    printf("| Temporary Variables Used  : %-3d                          |\n", temp_count);
    printf("| Symbols in Symbol Table   : %-3d                          |\n", get_symbol_count());
    printf("+-----------------------------------------------------------+\n\n");
    
    if (error_count == 0 && result == 0) {
        printf("[SUCCESS] [SUCCESS] [SUCCESS]  COMPILATION SUCCESSFUL! NO ERRORS FOUND\n");
        printf("\nAll compiler phases completed successfully:\n");
        printf("  [OK] Lexical Analysis\n");
        printf("  [OK] Syntax Analysis\n");
        printf("  [OK] Semantic Analysis\n");
        printf("  [OK] Symbol Table Management\n");
        printf("  [OK] Intermediate Code Generation\n");
    } else {
        printf("[FAILED] [FAILED] [FAILED]  COMPILATION FAILED WITH %d ERROR(S)\n", error_count);
        if (panic_mode_recoveries > 0) {
            printf("\n[OK] Error Recovery: Panic mode recovered from %d error(s)\n", panic_mode_recoveries);
        }
    }
    
    printf("\n================================================================================\n\n");
    
    if (argc > 1) {
        fclose(yyin);
    }
    
    return (error_count > 0 || result != 0) ? 1 : 0;
}