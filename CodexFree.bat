@echo off
setlocal EnableExtensions
title Codex Free
set "MODEL=qwen2.5-coder:7b"
set "CODEX_DIR=%LOCALAPPDATA%\CodexFree"
set "CODEX_BIN=%CODEX_DIR%\node_modules\.bin"
set "CODEX_CMD=%CODEX_BIN%\codex.cmd"
set "OLLAMA_EXE=%LOCALAPPDATA%\Programs\Ollama\ollama.exe"
set "WORK=%USERPROFILE%\Codex-Free"

echo ================================
echo            CODEX FREE
echo ================================
echo.

where winget >nul 2>nul || (
 echo ERROR: Install App Installer from Microsoft Store.
 goto fail
)

where node >nul 2>nul
if errorlevel 1 (
 echo Installing Node.js...
 winget install --id OpenJS.NodeJS.LTS -e --accept-package-agreements --accept-source-agreements
 if errorlevel 1 goto fail
)

where ollama >nul 2>nul
if errorlevel 1 (
 echo Installing Ollama...
 winget install --id Ollama.Ollama -e --accept-package-agreements --accept-source-agreements
 if errorlevel 1 goto fail
)

for /f "usebackq delims=" %%P in (`powershell -NoProfile -Command "[Environment]::GetEnvironmentVariable('Path','Machine')+';'+[Environment]::GetEnvironmentVariable('Path','User')"`) do set "PATH=%%P;%ProgramFiles%\nodejs;%LOCALAPPDATA%\Programs\Ollama"

where npm >nul 2>nul || (
 echo ERROR: npm is unavailable. Restart Windows and run this file again.
 goto fail
)

echo [1/3] Installing/checking Codex CLI...
if not exist "%CODEX_CMD%" (
 if not exist "%CODEX_DIR%" mkdir "%CODEX_DIR%"
 call npm install --prefix "%CODEX_DIR%" --no-audit --no-fund @openai/codex
 if errorlevel 1 goto fail
)

if not exist "%CODEX_CMD%" (
 echo ERROR: Codex command shim was not created:
 echo %CODEX_CMD%
 goto fail
)

set "PATH=%CODEX_BIN%;%PATH%"
echo Codex version:
call "%CODEX_CMD%" --version
if errorlevel 1 goto fail

echo.
echo [2/3] Starting Ollama and checking model...
where ollama >nul 2>nul || (
 echo ERROR: Ollama command not found after install. Restart Windows and retry.
 goto fail
)

ollama list >nul 2>nul
if errorlevel 1 (
 if exist "%OLLAMA_EXE%" (
  start "Ollama Server" /min cmd /c "set OLLAMA_CONTEXT_LENGTH=32768&& ""%OLLAMA_EXE%"" serve"
 ) else (
  start "Ollama Server" /min cmd /c "set OLLAMA_CONTEXT_LENGTH=32768&& ollama serve"
 )
 timeout /t 8 /nobreak >nul
)

ollama pull %MODEL%
if errorlevel 1 goto fail

echo.
echo [3/3] Launching Codex with local Qwen model...
if not exist "%WORK%" mkdir "%WORK%"
cd /d "%WORK%"
set "OLLAMA_CONTEXT_LENGTH=32768"
call "%CODEX_CMD%" --oss --local-provider ollama -m "%MODEL%"
set "RC=%ERRORLEVEL%"

echo.
echo Codex exited with code %RC%.
pause
exit /b %RC%

:fail
echo.
echo Setup failed. This window will stay open.
pause
exit /b 1
