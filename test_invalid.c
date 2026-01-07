// Invalid Test Program for Mini-Compiler
// This program demonstrates various error detection capabilities

int main() {
    // Error 1: Undeclared variable
    x = 10;
    
    // Error 2: Variable redeclaration
    int y = 5;
    int y = 10;
    
    // Error 3: Type mismatch in assignment
    int a = 3.14;
    float b = true;
    
    // Error 4: Type mismatch in expression
    int c = 10;
    bool d = true;
    int result = c + d;
    
    // Error 5: Using undeclared variable in expression
    int sum = c + undefined_var;
    
    // Error 6: Modulo with float
    float f1 = 10.5;
    int f2 = 5;
    int mod_res = f1 % f2;
    
    // Error 7: Non-boolean condition in if
    int num = 5;
    if (num) {
        output(num);
    }
    
    // Error 8: Non-boolean condition in while
    while (num) {
        num = num - 1;
    }
    
    // Error 9: Type mismatch in comparison
    int i1 = 10;
    bool b1 = true;
    bool cmp = (i1 == b1);
    
    // Error 10: Multiple type mismatches
    float x1 = 10.5;
    int x2 = 20;
    bool x3 = x1 > x2 && x2;
    
    return 0;
}

// Additional syntax errors to test parser

// Error 11: Missing semicolon
int test1() {
    int x = 10
    return x;
}

// Error 12: Mismatched braces
int test2() {
    int y = 20;
    if (y > 10) {
        output(y);
    
    return y;
}