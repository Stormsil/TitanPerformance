@echo off
chcp 65001 >nul
echo ==========================================
echo TitanPerformance Test Runner
echo ==========================================
echo.

REM Check if lua is in PATH
where lua >nul 2>nul
if %errorlevel% == 0 (
    echo Found Lua in PATH
    lua run_tests.lua
    exit /b
)

REM Try common Lua locations
if exist "C:\Program Files\Lua\lua.exe" (
    echo Found Lua at C:\Program Files\Lua\
    "C:\Program Files\Lua\lua.exe" run_tests.lua
    exit /b
)

if exist "C:\Program Files (x86)\Lua\lua.exe" (
    echo Found Lua at C:\Program Files (x86)\Lua\
    "C:\Program Files (x86)\Lua\lua.exe" run_tests.lua
    exit /b
)

if exist "C:\Lua\lua.exe" (
    echo Found Lua at C:\Lua\
    C:\Lua\lua.exe run_tests.lua
    exit /b
)

REM Check for WoW's Lua interpreter
if exist "C:\Program Files (x86)\World of Warcraft\_retail_\Utils\lua.exe" (
    echo Found WoW Lua
    "C:\Program Files (x86)\World of Warcraft\_retail_\Utils\lua.exe" run_tests.lua
    exit /b
)

echo.
echo ==========================================
echo ERROR: Lua not found!
echo ==========================================
echo.
echo Please install Lua 5.4:
echo.
echo Option 1 - Using Chocolatey (run as admin):
echo   choco install lua
echo.
echo Option 2 - Manual download:
echo   1. Download from: https://sourceforge.net/projects/luabinaries/files/
echo   2. Extract to C:\Lua\
echo   3. Add C:\Lua to your PATH
echo.
echo Option 3 - Use VS Code extension:
echo   Install "Lua" extension by sumneko
echo   It includes a Lua runtime
echo.
pause
