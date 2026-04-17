@echo off
echo Starting Windows Development Environment Setup...
echo.

REM Check if running as administrator
net session >nul 2>&1
if %errorlevel% == 0 (
    echo Running as Administrator...
    goto :run_script
) else (
    echo Requesting Administrator privileges...
    echo.
)

REM Request admin privileges and run the PowerShell script
powershell -Command "Start-Process PowerShell -ArgumentList '-ExecutionPolicy Bypass -File \"%~dp0setup-windows-dev.ps1\"' -Verb RunAs"
goto :end

:run_script
REM Run PowerShell script directly if already admin
powershell -ExecutionPolicy Bypass -File "%~dp0setup-windows-dev.ps1"

:end
echo.
pause