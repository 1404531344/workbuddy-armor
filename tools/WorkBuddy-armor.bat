@echo off
chcp 65001 >nul
title WorkBuddy armor
cd /d "%~dp0"

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0armor.ps1" %*

if errorlevel 1 (
    echo.
    echo [x] Something went wrong - see the message above.
    pause
)
