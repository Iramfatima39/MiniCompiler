// Valid Test Program for Mini-Compiler
// This program demonstrates all supported features

int main() {
    // Variable declarations
    int x;
    int y = 10.9;
    float z = 3.14;
    bool flag = true;
    
    // Input statement
    input(x);
    
    // Arithmetic expressions
    int sum = x + y;
    float product = z * 2.5;
    int mod_result = y % 3;
    
    // Relational expressions
    bool greater = x > y
    bool equal = x == 10;
    
    // Logical expressions
    bool and_result = flag && greater;
    bool or_result = flag || equal;
    bool not_result = !flag;
    
    // Output statement
    output(sum);
    output(product);
    
    // If-else statement
    if (x > 5) {
        output(x);
    } else {
        output(y);
    }
    
    // While loop
    int counter = 0;
    while (counter < 5) {
        output(counter);
        counter = counter + 1;
    }
    
    // For loop
    int i;
    for (i = 0; i < 10; i = i + 1) {
        output(i);
    }
    
    return 0;
}

// Function with parameters
int add(int a, int b) {
    int result = a + b;
    return result;
}

// Function without return
void printMessage() {
    int msg = 100;
    output(msg);
}

// Function with complex expressions
float calculate(float x1, float y1) {
    float res = (x1 + y1) * 2.0 / 3.0;
    return res;
}