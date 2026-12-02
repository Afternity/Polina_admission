@echo off
powershell -NoProfile -File "%~dp0build_installer.ps1"
exit /b %errorlevel%
