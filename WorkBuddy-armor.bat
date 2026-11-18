@echo off
rem Double-click this file. It runs the PowerShell patcher in tools\.
rem Zero dependency: Windows 10/11 ships PowerShell 5.1, nothing to install.
chcp 65001 >nul
title WorkBuddy armor
cd /d "%~dp0"

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\armor.ps1" %*

if errorlevel 1 (
    echo.
    echo [x] Something went wrong - see the message above.
    pause
)
