@echo off
setlocal
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Start-Hong-Tunnel.ps1" %*
set "ExitCode=%ERRORLEVEL%"
if not "%ExitCode%"=="0" pause
exit /b %ExitCode%
