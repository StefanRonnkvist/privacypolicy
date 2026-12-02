@echo off
set "PATH=C:\flutter\bin;C:\Program Files\Git\cmd;C:\Windows\System32;C:\Windows\System32\WindowsPowerShell\v1.0;%PATH%"
rem Stamp the policy's effective date with the date the app is started.
for /f %%i in ('powershell -NoProfile -Command "Get-Date -Format MM/dd/yyyy"') do set "BUILD_DATE=%%i"
call C:\flutter\bin\flutter.bat run -d windows --dart-define=BUILD_DATE=%BUILD_DATE%
