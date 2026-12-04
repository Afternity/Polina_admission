@echo off
setlocal
set "APP=%~dp0wpf\publish\SportApp.exe"
if exist "%APP%" (
    start "" /d "%~dp0wpf\publish" "%APP%"
    exit /b
)
where dotnet.exe >nul 2>nul
if errorlevel 1 (
    echo Use wpf\publish\SportApp-setup.exe or install the .NET 10 SDK to build from source.
    pause
    exit /b 1
)
pushd "%~dp0" || exit /b 1
dotnet run --project "wpf\src\SportApp\SportApp.csproj"
set "RESULT=%ERRORLEVEL%"
popd
if not "%RESULT%"=="0" pause
exit /b %RESULT%
