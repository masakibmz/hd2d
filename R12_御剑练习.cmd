@echo off
setlocal EnableExtensions DisableDelayedExpansion
for /f "tokens=2 delims=:" %%C in ('chcp') do set "OLDCP=%%C"
chcp 65001 >nul
if /i "%~1"=="--verify-effects" (
    powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "%~dp0tools\verify\r12_capture.ps1" -Study
) else (
    call "%~dp0启动槐渡问剑.cmd" -- --r12-practice %*
)
set "RC=%errorlevel%"
if defined OLDCP chcp %OLDCP% >nul
exit /b %RC%
