@echo off
chcp 65001 >nul
setlocal
set TOOLS=%~dp0
set PY=C:\Users\fz\AppData\Local\Programs\Python\Python312\python.exe
set WB=D:\App\WorkBuddy\WorkBuddy.exe

echo ============================================
echo   WorkBuddy armor rearm  (versioned layout)
echo ============================================
echo.

if /I "%~1"=="--check" goto checkonly
if /I "%~1"=="-c" goto checkonly

echo This will CLOSE WorkBuddy, re-apply the patch layers,
echo then restart WorkBuddy elevated (UAC prompt).
echo Press any key to cancel within 5 seconds ...
timeout /t 5 /nobreak >nul
echo.

echo [..] stopping WorkBuddy ...
taskkill /f /im WorkBuddy-app.exe >nul 2>&1
taskkill /f /im WorkBuddy.exe >nul 2>&1
timeout /t 4 /nobreak >nul
tasklist /fi "imagename eq WorkBuddy-app.exe" | find /i "WorkBuddy-app.exe" >nul
if not errorlevel 1 (
    echo [x] WorkBuddy is still running - close it manually and retry.
    pause
    exit /b 1
)

echo [..] patching ...
"%PY%" "%TOOLS%rearm.py"
if errorlevel 1 (
    echo.
    echo [x] rearm failed - see the message above.
    pause
    exit /b 1
)

echo.
echo [..] restarting WorkBuddy (UAC) ...
powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "Start-Process -FilePath '%WB%' -Verb RunAs"
timeout /t 12 /nobreak >nul
tasklist /fi "imagename eq WorkBuddy-app.exe" | find /i "WorkBuddy-app.exe" >nul
if errorlevel 1 (
    echo [x] WorkBuddy did not start - open it from the desktop icon.
) else (
    echo [ok] WorkBuddy is running with the patch applied.
)
echo.
pause
exit /b 0

:checkonly
"%PY%" "%TOOLS%rearm.py" --check
echo.
pause
exit /b 0
