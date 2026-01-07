#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "symbol_table.h"

static symbol symbol_table[MAX_SYMBOLS];
static int symbol_count = 0;
static int current_scope = 0;

extern int yylineno;

/* Initialize symbol table */
void init_symbol_table() {
    symbol_count = 0;
    current_scope = 0;
    memset(symbol_table, 0, sizeof(symbol_table));
}

/* Enter a new scope */
void enter_scope() {
    current_scope++;
}

/* Exit current scope and remove symbols from that scope */
void exit_scope() {
    int i;
    for (i = symbol_count - 1; i >= 0; i--) {
        if (symbol_table[i].scope_level == current_scope) {
            free(symbol_table[i].name);
            symbol_count--;
        } else {
            break;
        }
    }
    current_scope--;
}

/* Lookup a symbol in the symbol table */
symbol* lookup_symbol(const char *name) {
    int i;
    /* Search from most recent to oldest (for scope handling) */
    for (i = symbol_count - 1; i >= 0; i--) {
        if (strcmp(symbol_table[i].name, name) == 0) {
            return &symbol_table[i];
        }
    }
    return NULL;
}

/* Insert a new symbol into the symbol table */
void insert_symbol(const char *name, DataType type, int scope_level) {
    if (symbol_count >= MAX_SYMBOLS) {
        fprintf(stderr, "Error: Symbol table overflow\n");
        return;
    }
    
    /* Check if symbol already exists in current scope */
    int i;
    for (i = symbol_count - 1; i >= 0; i--) {
        if (symbol_table[i].scope_level < current_scope) {
            break;
        }
        if (strcmp(symbol_table[i].name, name) == 0 && 
            symbol_table[i].scope_level == current_scope) {
            fprintf(stderr, "Warning: Symbol '%s' redeclared in same scope\n", name);
            return;
        }
    }
    
    symbol_table[symbol_count].name = strdup(name);
    symbol_table[symbol_count].type = type;
    symbol_table[symbol_count].scope_level = scope_level;
    symbol_table[symbol_count].is_initialized = 0;
    symbol_table[symbol_count].line_number = yylineno;
    symbol_count++;
}

/* Get type name as string */
const char* get_type_name(DataType type) {
    switch (type) {
        case TYPE_INT:   return "int";
        case TYPE_FLOAT: return "float";
        case TYPE_BOOL:  return "bool";
        case TYPE_VOID:  return "void";
        default:         return "unknown";
    }
}

/* Print symbol table */
void print_symbol_table() {
    int i;
    printf("+--------------------+------------+------------+------------+\n");
    printf("| %-18s | %-10s | %-10s | %-10s |\n", 
           "Name", "Type", "Scope", "Line");
    printf("+--------------------+------------+------------+------------+\n");
    
    for (i = 0; i < symbol_count; i++) {
        printf("| %-18s | %-10s | %-10d | %-10d |\n",
               symbol_table[i].name,
               get_type_name(symbol_table[i].type),
               symbol_table[i].scope_level,
               symbol_table[i].line_number);
    }
    
    if (symbol_count == 0) {
        printf("| (Empty)                                                  |\n");
    }
    
    printf("+--------------------+------------+------------+------------+\n");
}

/* Get symbol count */
int get_symbol_count() {
    return symbol_count;
}