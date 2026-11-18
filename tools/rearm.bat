@echo off
chcp 65001 >nul
setlocal
set TOOLS=D:\App\WorkBuddy\_armor_tools
set PY=C:\Users\fz\AppData\Local\Programs\Python\Python312\python.exe
set WB=D:\App\WorkBuddy\WorkBuddy.exe

echo ============================================
echo   WorkBuddy armor rearm
echo ============================================
echo.

if /I "%~1"=="check" goto checkonly
if /I "%~1"=="norestart" goto patch

echo This will CLOSE WorkBuddy, re-apply the 5-layer patch,
echo then restart WorkBuddy elevated (UAC prompt).
echo Press any key to cancel within 5 seconds ...
timeout /t 5 /nobreak >nul

echo.
echo [..] stopping WorkBuddy ...
taskkill /f /im WorkBuddy.exe >nul 2>&1
timeout /t 4 /nobreak >nul
tasklist /fi "imagename eq WorkBuddy.exe" 2>nul | find /i "WorkBuddy.exe" >nul
if not errorlevel 1 (
  echo [warn] some WorkBuddy processes are still alive, retrying ...
  taskkill /f /im WorkBuddy.exe >nul 2>&1
  timeout /t 3 /nobreak >nul
)
goto patch

:checkonly
echo [..] check only, no files will be modified.
"%PY%" "%TOOLS%\rearm.py" --check
goto end

:patch
echo [..] applying patch ...
"%PY%" "%TOOLS%\rearm.py"
if errorlevel 1 goto fail

if /I "%~1"=="norestart" goto end

echo.
echo [..] restarting WorkBuddy elevated (click YES on the UAC prompt) ...
powershell -NoProfile -Command "Start-Process -FilePath '%WB%' -Verb RunAs" >nul 2>&1
timeout /t 6 /nobreak >nul

tasklist /fi "imagename eq WorkBuddy.exe" 2>nul | find /i "WorkBuddy.exe" >nul
if errorlevel 1 (
  echo.
  echo [warn] WorkBuddy did not start. UAC may have been cancelled.
  echo        Start "%WB%" manually as administrator, then open a NEW conversation.
) else (
  echo.
  echo [ok] WorkBuddy restarted with the patched layers.
  echo      IMPORTANT: open a NEW conversation - old sessions keep the old prompt.
)
goto end

:fail
echo.
echo [fail] rearm reported an error - see messages above.

:end
echo.
echo   rearm.bat            = patch + elevated restart (default)
echo   rearm.bat check      = inspect only
echo   rearm.bat norestart  = patch only
echo.
pause
