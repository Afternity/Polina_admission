@echo off
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0start_exam.ps1" -WorkDirectory "%~dp0." %*
set "RESULT=%ERRORLEVEL%"
if not "%RESULT%"=="0" pause
exit /b %RESULT%
