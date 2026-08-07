@echo off
setlocal
cd /d "%~dp0"

set "SCRIPT=%~dp0DonutSMP_Hotbar_AH_Seller.ahk"
set "AHK_EXE=%~dp0AutoHotkey64.exe"

rem Use the 32-bit runtime only on 32-bit Windows.
if /i "%PROCESSOR_ARCHITECTURE%"=="x86" if "%PROCESSOR_ARCHITEW6432%"=="" set "AHK_EXE=%~dp0AutoHotkey32.exe"

if not exist "%SCRIPT%" (
    echo ERROR: DonutSMP_Hotbar_AH_Seller.ahk was not found.
    pause
    exit /b 1
)

if not exist "%AHK_EXE%" (
    echo ERROR: The bundled AutoHotkey runtime was not found.
    echo Download the repository again and keep all files in the same folder.
    pause
    exit /b 1
)

start "DonutSMP Hotbar Seller" "%AHK_EXE%" "%SCRIPT%"
exit /b 0
