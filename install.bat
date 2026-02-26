@echo off
chcp 65001 >nul
echo ============================================
echo  Windows 右键菜单管理器
echo ============================================
echo.
echo 请选择操作:
echo   1. 安装菜单
echo   2. 卸载菜单
echo   3. 更新菜单
echo   4. 查看状态
echo   5. 退出
echo.
set /p choice=请输入数字 (1-5): 

if "%choice%"=="1" (
    PowerShell -ExecutionPolicy Bypass -File "%~dp0manage.ps1" install
) else if "%choice%"=="2" (
    PowerShell -ExecutionPolicy Bypass -File "%~dp0manage.ps1" uninstall
) else if "%choice%"=="3" (
    PowerShell -ExecutionPolicy Bypass -File "%~dp0manage.ps1" update
) else if "%choice%"=="4" (
    PowerShell -ExecutionPolicy Bypass -File "%~dp0manage.ps1" status
) else (
    echo 退出
    exit /b
)

echo.
pause