@echo off
chcp 65001 >nul

:: ---- Request administrator elevation if not already elevated ----
net session >nul 2>&1
if %errorlevel% neq 0 (
    echo Requesting administrator privileges...
    PowerShell -Command "Start-Process cmd -ArgumentList '/c \"\"%~f0\"\"' -Verb RunAs"
    exit /b
)

echo ============================================
echo  Windows Context Menu Manager
echo ============================================
echo.
echo Please select an action:
echo   1. Install menu
echo   2. Uninstall menu
echo   3. Update menu
echo   4. Show status
echo   5. Exit
echo.
set /p choice=Enter number (1-5): 

if "%choice%"=="1" (
    PowerShell -ExecutionPolicy Bypass -File "%~dp0manage.ps1" install
) else if "%choice%"=="2" (
    PowerShell -ExecutionPolicy Bypass -File "%~dp0manage.ps1" uninstall
) else if "%choice%"=="3" (
    PowerShell -ExecutionPolicy Bypass -File "%~dp0manage.ps1" update
) else if "%choice%"=="4" (
    PowerShell -ExecutionPolicy Bypass -File "%~dp0manage.ps1" status
) else (
    echo Exiting...
    exit /b
)

echo.
pause