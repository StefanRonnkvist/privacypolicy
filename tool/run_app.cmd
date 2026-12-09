@echo off
setlocal
set "PATH=C:\flutter\bin;C:\Program Files\Git\cmd;C:\Windows\System32;C:\Windows\System32\WindowsPowerShell\v1.0;%PATH%"

rem Run the app directly; policy text is bundled and needs no build defines.
call C:\flutter\bin\flutter.bat run -d windows
