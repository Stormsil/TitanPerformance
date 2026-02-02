@echo off
chcp 65001 >nul
cls
echo ==========================================
echo TitanPerformance Test Runner for WoW Lua
echo ==========================================
echo.

set "FOUND_LUA="

REM Check for WoW Lua interpreters first
for %%p in (
    "C:\Program Files (x86)\World of Warcraft\_retail_\Utils\lua.exe"
    "C:\Program Files\World of Warcraft\_retail_\Utils\lua.exe"
    "C:\Program Files (x86)\World of Warcraft\_classic_\Utils\lua.exe"
    "C:\Program Files\World of Warcraft\_classic_\Utils\lua.exe"
    "C:\World of Warcraft\_retail_\Utils\lua.exe"
    "C:\World of Warcraft\_classic_\Utils\lua.exe"
) do (
    if exist %%p (
        echo Found WoW Lua at: %%p
        set "FOUND_LUA=%%p"
        goto :run
    )
)

REM Check for standalone Lua
for %%p in (
    "C:\Program Files\Lua\lua.exe"
    "C:\Program Files (x86)\Lua\lua.exe"
    "C:\Lua\lua.exe"
    "C:\lua\lua.exe"
    "C:\lua54\lua.exe"
    "C:\lua53\lua.exe"
) do (
    if exist %%p (
        echo Found Lua at: %%p
        set "FOUND_LUA=%%p"
        goto :run
    )
)

REM Check PATH
where lua >nul 2>nul
if %errorlevel% == 0 (
    echo Found Lua in PATH
    set "FOUND_LUA=lua"
    goto :run
)

where lua54 >nul 2>nul
if %errorlevel% == 0 (
    echo Found Lua 5.4 in PATH
    set "FOUND_LUA=lua54"
    goto :run
)

where lua53 >nul 2>nul
if %errorlevel% == 0 (
    echo Found Lua 5.3 in PATH
    set "FOUND_LUA=lua53"
    goto :run
)

REM Not found
echo.
echo ==========================================
echo ERROR: Lua not found!
echo ==========================================
echo.
echo Please install Lua 5.4:
echo.
echo Option 1 - Download and extract:
echo   1. Go to: https://sourceforge.net/projects/luabinaries/files/5.4.2/Windows%20Libraries/
echo   2. Download: lua-5.4.2_Win32_bin.zip
echo   3. Extract to C:\Lua\
echo   4. Add C:\Lua to your PATH
echo.
echo Option 2 - Use WoW's Lua (if available):
echo   Copy this file to your WoW Utils folder and run from there
echo.
pause
exit /b 1

:run
echo.
echo Running tests...
echo.
cd /d "%~dp0"
"%FOUND_LUA%" run_tests.lua
echo.
if %errorlevel% == 0 (
    echo.
    echo ==========================================
    echo ALL TESTS PASSED!
    echo ==========================================
) else (
    echo.
    echo ==========================================
    echo SOME TESTS FAILED!
    echo ==========================================
)
pause
