// Test file to demonstrate Panic Mode Error Recovery
// This file contains intentional errors to show error recovery

int main() {
    // Error 1: Missing semicolon (will trigger panic mode)
    int x = 10
    
    // After panic mode recovery, compilation continues
    int y = 20;
    
    // Error 2: Syntax error with recovery
    if (x > 5 {
        output(x);
    }
    
    // After recovery, next statement should work
    output(y);
    
    // Error 3: Type mismatch
    bool flag = 42;
    
    // Panic mode will recover and continue
    int z = 30;
    
    // Error 4: Multiple errors in compound statement
    {
        int a = 5
        int b = 10
        int c = a + b;
    }
    
    // Should recover here
    output(z);
    
    // Error 5: Undeclared variable
    int result = undefined_var + 10;
    
    // Continues after error
    return 0;
}

// Function with errors
int calculate(int a, int b) {
    // Error 6: Missing semicolon
    int sum = a + b
    
    // Panic mode recovery
    return sum;
}

// Error 7: Syntax error in statement
void test() {
    int x = 5;
    int y = 10
    int z = x + y;
    
    output(z);
}