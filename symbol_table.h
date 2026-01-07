#ifndef SYMBOL_TABLE_H
#define SYMBOL_TABLE_H

#define MAX_SYMBOLS 1000

/* Data type enumeration */
typedef enum {
    TYPE_INT,
    TYPE_FLOAT,
    TYPE_BOOL,
    TYPE_VOID
} DataType;

/* Symbol structure */
typedef struct {
    char *name;
    DataType type;
    int scope_level;
    int is_initialized;
    int line_number;
} symbol;

/* Symbol table functions */
void init_symbol_table();
symbol* lookup_symbol(const char *name);
void insert_symbol(const char *name, DataType type, int scope_level);
void print_symbol_table();
const char* get_type_name(DataType type);
void enter_scope();
void exit_scope();
int get_symbol_count();

#endif