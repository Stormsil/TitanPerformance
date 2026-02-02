@echo off
chcp 65001 >nul
echo ==========================================
echo Lua Installer for Windows
echo ==========================================
echo.

set "INSTALL_DIR=C:\Lua"
set "LUA_VERSION=5.4.2"
set "DOWNLOAD_URL=https://sourceforge.net/projects/luabinaries/files/%LUA_VERSION%/Windows%20Libraries/lua-%LUA_VERSION%_Win32_bin.zip/download"
set "TEMP_FILE=%TEMP%\lua_binaries.zip"

echo This will install Lua %LUA_VERSION% to %INSTALL_DIR%
echo.
echo Press any key to continue or CTRL+C to cancel...
pause >nul

REM Create directory
echo Creating directory %INSTALL_DIR%...
if not exist "%INSTALL_DIR%" mkdir "%INSTALL_DIR%"

REM Download Lua
echo.
echo Downloading Lua %LUA_VERSION%...
echo URL: %DOWNLOAD_URL%
echo.

powershell -Command "& {$progressPreference = 'silentlyContinue'; Invoke-WebRequest -Uri '%DOWNLOAD_URL%' -OutFile '%TEMP_FILE%' -UseBasicParsing}"

if not exist "%TEMP_FILE%" (
    echo ERROR: Download failed!
    echo.
    echo Please download manually from:
    echo https://sourceforge.net/projects/luabinaries/files/%LUA_VERSION%/Windows%%20Libraries/
    pause
    exit /b 1
)

echo Download complete!
echo.

REM Extract
echo Extracting to %INSTALL_DIR%...
powershell -Command "& {$progressPreference = 'silentlyContinue'; Expand-Archive -Path '%TEMP_FILE%' -DestinationPath '%INSTALL_DIR%' -Force}"

if not exist "%INSTALL_DIR%\lua.exe" (
    echo ERROR: Extraction failed or lua.exe not found!
    pause
    exit /b 1
)

echo Extraction complete!
echo.

REM Clean up
del "%TEMP_FILE%" 2>nul

REM Add to PATH
echo Adding to PATH...
setx PATH "%PATH%;%INSTALL_DIR%" >nul 2>&1
if %errorlevel% == 0 (
    echo PATH updated successfully!
) else (
    echo Could not update PATH automatically.
    echo Please add %INSTALL_DIR% to your PATH manually.
)

echo.
echo ==========================================
echo Installation Complete!
echo ==========================================
echo.
echo Lua installed to: %INSTALL_DIR%
echo.
echo Testing installation...
echo.
"%INSTALL_DIR%\lua.exe" -v
echo.

if %errorlevel% == 0 (
    echo.
    echo ==========================================
    echo SUCCESS! Lua is ready to use.
    echo ==========================================
    echo.
    echo You can now run tests with:
    echo   cd Tests
    echo   lua run_tests.lua
    echo.
    echo Or double-click run_with_wow_lua.bat
) else (
    echo.
    echo ==========================================
    echo WARNING: Installation may have issues.
    echo ==========================================
)

echo.
pause
