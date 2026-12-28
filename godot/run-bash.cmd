@echo off
setlocal enabledelayedexpansion
set "SCRIPT_DIR=%~dp0"
set "TARGET=%~1"
shift
bash "%SCRIPT_DIR%%TARGET%" %*
exit /b !errorlevel!
