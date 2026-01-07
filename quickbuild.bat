@echo off
REM Quick Build Script for Mini-Compiler
REM This uses the exact commands that worked!

echo ========================================
echo Mini-Compiler Quick Build
echo ========================================
echo.

REM Change to project directory
cd /d "E:\MiniCompiler\mini projecct"

if "%1"=="clean" goto clean
if "%1"=="test" goto test
if "%1"=="help" goto help

:build
echo [Step 1/5] Cleaning old files...
del compiler.exe parser.tab.c parser.tab.h lex.yy.c *.o 2>nul

echo [Step 2/5] Running Bison (Parser Generator)...
"C:\Flex Windows\win_bison.exe" -d parser.y
if errorlevel 1 (
    echo ERROR: Bison failed!
    pause
    exit /b 1
)
if not exist parser.tab.c (
    echo ERROR: parser.tab.c not created!
    pause
    exit /b 1
)
echo    [OK] Parser files generated

echo [Step 3/5] Running Flex (Scanner Generator)...
"C:\Flex Windows\win_flex.exe" scanner.l
if errorlevel 1 (
    echo ERROR: Flex failed!
    pause
    exit /b 1
)
if not exist lex.yy.c (
    echo ERROR: lex.yy.c not created!
    pause
    exit /b 1
)
echo    [OK] Scanner file generated

echo [Step 4/5] Compiling symbol_table.c...
"C:\Flex Windows\gcc\bin\gcc.exe" -c symbol_table.c -o symbol_table.o
if errorlevel 1 (
    echo ERROR: Compilation failed!
    pause
    exit /b 1
)
echo    [OK] Object file created

echo [Step 5/5] Linking and creating executable...
"C:\Flex Windows\gcc\bin\gcc.exe" parser.tab.c lex.yy.c symbol_table.o -o compiler.exe
if errorlevel 1 (
    echo ERROR: Linking failed!
    pause
    exit /b 1
)
echo    [OK] Compiler executable created

echo.
echo ========================================
echo [SUCCESS] BUILD SUCCESSFUL!
echo ========================================
echo.
echo NEW FEATURES ADDED:
echo   [*] Detailed phase-wise output
echo   [*] Panic mode error recovery
echo   [*] Enhanced error messages
echo   [*] Recovery statistics
echo.
echo Compiler: compiler.exe
echo.
echo Usage:
echo   compiler.exe test_valid.c
echo   compiler.exe test_invalid.c
echo   compiler.exe test_panic_mode.c
echo   compiler.exe yourfile.c
echo.
echo Commands:
echo   quickbuild.bat         - Build compiler
echo   quickbuild.bat clean   - Clean files
echo   quickbuild.bat test    - Run tests
echo.
pause
goto end

:clean
echo Cleaning build files...
del /Q compiler.exe 2>nul
del /Q parser.tab.c parser.tab.h 2>nul
del /Q lex.yy.c 2>nul
del /Q *.o 2>nul
echo.
echo [SUCCESS] Clean complete!
echo.
pause
goto end

:test
if not exist compiler.exe (
    echo Compiler not found. Building first...
    call quickbuild.bat
    echo.
)

echo ========================================
echo Running Test Suite
echo ========================================
echo.

if exist test_valid.c (
    echo [TEST 1] Valid Program Test
    echo ----------------------------------------
    compiler.exe test_valid.c
    echo.
    echo.
) else (
    echo WARNING: test_valid.c not found!
    echo.
)

if exist test_invalid.c (
    echo [TEST 2] Invalid Program Test - Error Detection
    echo ----------------------------------------
    compiler.exe test_invalid.c
    echo.
    echo.
) else (
    echo WARNING: test_invalid.c not found!
    echo.
)

if exist test_panic_mode.c (
    echo [TEST 3] Panic Mode Recovery Test
    echo ----------------------------------------
    compiler.exe test_panic_mode.c
    echo.
    echo.
) else (
    echo WARNING: test_panic_mode.c not found!
    echo.
)

echo ========================================
echo Test suite complete!
echo ========================================
echo.
pause
goto end

:help
echo ========================================
echo Mini-Compiler Build System
echo ========================================
echo.
echo Commands:
echo   quickbuild.bat           Build the compiler
echo   quickbuild.bat clean     Remove generated files
echo   quickbuild.bat test      Run all test cases
echo   quickbuild.bat help      Show this help
echo.
echo After building:
echo   compiler.exe filename.c  Compile a C file
echo.
echo Project Location:
echo   E:\MiniCompiler\mini projecct
echo.
echo Tools:
echo   Bison: C:\Flex Windows\win_bison.exe
echo   Flex:  C:\Flex Windows\win_flex.exe
echo   GCC:   C:\Flex Windows\gcc\bin\gcc.exe
echo.
pause
goto end

:end