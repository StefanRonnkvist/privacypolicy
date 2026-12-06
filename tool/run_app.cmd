@echo off
setlocal
set "PATH=C:\flutter\bin;C:\Program Files\Git\cmd;C:\Windows\System32;C:\Windows\System32\WindowsPowerShell\v1.0;%PATH%"

rem Build date and the app identity from pubspec.yaml (app_info) and the Android
rem applicationId, produced by the same helper the release builds use. Each
rem define is quoted so values with spaces survive cmd's parsing.
set "DEFINE_FILE=%TEMP%\privacypolicy-defines.txt"
powershell -NoProfile -Command ". '%~dp0..\scripts\lib\BuildEnvironment.ps1'; (New-AppDefineArguments | ForEach-Object { '\"' + $_ + '\"' }) -join ' ' | Set-Content -Path $env:DEFINE_FILE"
if errorlevel 1 exit /b 1

set "DEFINES="
set /p DEFINES=<"%DEFINE_FILE%"
del "%DEFINE_FILE%" >nul 2>&1

call C:\flutter\bin\flutter.bat run -d windows %DEFINES%
