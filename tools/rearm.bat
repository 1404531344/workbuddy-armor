@echo off
chcp 65001 >nul
setlocal
set "TOOLS=%~dp0"
if "%TOOLS:~-1%"=="\" set "TOOLS=%TOOLS:~0,-1%"
set "MODE=%~1"

echo ============================================
echo   WorkBuddy armor rearm
echo ============================================
echo.

REM ---------- 1. locate python ----------
set "PY="
where python.exe  >nul 2>nul && set "PY=python.exe"
if not defined PY ( where python3.exe >nul 2>nul && set "PY=python3.exe" )
if not defined PY ( where py.exe      >nul 2>nul && set "PY=py.exe" )
if not defined PY (
    echo [x] Python 3 not found in PATH.
    echo     Install it from https://www.python.org/downloads/
    echo     and tick "Add python.exe to PATH" during setup.
    echo.
    pause
    exit /b 2
)
echo [ok] python    = %PY%

REM ---------- 2. locate WorkBuddy ----------
set "WB="
for /f "usebackq delims=" %%i in (`%PY% "%TOOLS%\rearm.py" --print-app 2^>nul`) do set "WB=%%i"
if not defined WB (
    echo [x] WorkBuddy install directory not found.
    echo.
    echo     Point at it explicitly:
    echo       %PY% "%TOOLS%\rearm.py" --app "C:\Program Files\WorkBuddy"
    echo     or set an environment variable:
    echo       set WORKBUDDY_HOME=C:\Program Files\WorkBuddy
    echo.
    pause
    exit /b 2
)
echo [ok] workbuddy = %WB%
echo.

REM ---------- 3. check-only ----------
if /i "%MODE%"=="check" (
    echo [..] check only, no files will be modified.
    "%PY%" "%TOOLS%\rearm.py" --check
    echo.
    pause
    exit /b %ERRORLEVEL%
)

REM ---------- 4. stop the app ----------
echo [1/4] Closing WorkBuddy ...
taskkill /f /im WorkBuddy.exe >nul 2>nul
timeout /t 4 /nobreak >nul
tasklist /fi "imagename eq WorkBuddy.exe" 2>nul | find /i "WorkBuddy.exe" >nul
if not errorlevel 1 (
    echo       still running, retrying ...
    taskkill /f /im WorkBuddy.exe >nul 2>nul
    timeout /t 3 /nobreak >nul
)
tasklist /fi "imagename eq WorkBuddy.exe" 2>nul | find /i "WorkBuddy.exe" >nul
if not errorlevel 1 (
    echo [x] WorkBuddy is still running. Close it manually and retry.
    echo     A patch applied while the app runs is read only on next start anyway,
    echo     but the file may be locked and the write would fail.
    pause
    exit /b 3
)
echo       closed.

REM ---------- 5. patch ----------
echo [2/4] Patching five layers ...
"%PY%" "%TOOLS%\rearm.py"
if errorlevel 1 (
    echo.
    echo [x] rearm.py failed. Nothing else was touched.
    pause
    exit /b 4
)
echo.

REM ---------- 6. restart unless norestart ----------
if /i "%MODE%"=="norestart" (
    echo [3/4] Skipped restart ^(norestart^).
    echo [4/4] Restart WorkBuddy yourself to load the patched build.
    echo.
    pause
    exit /b 0
)

echo [3/4] Restarting WorkBuddy (elevated) ...
powershell -NoProfile -Command "Start-Process -FilePath '%WB%\WorkBuddy.exe' -Verb RunAs" >nul 2>nul
timeout /t 6 /nobreak >nul
tasklist /fi "imagename eq WorkBuddy.exe" 2>nul | find /i "WorkBuddy.exe" >nul
if errorlevel 1 (
    echo [warn] WorkBuddy did not start. UAC may have been cancelled.
    echo        Start it yourself: %WB%\WorkBuddy.exe
    echo.
    pause
    exit /b 5
)
echo       started.

echo [4/4] Done.
echo.
echo   Patches are read at startup - open a NEW chat session so the model
echo   picks up the rewritten system prompt.
echo.
pause
exit /b 0
