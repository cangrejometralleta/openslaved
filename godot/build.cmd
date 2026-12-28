@echo off
setlocal enabledelayedexpansion
call "%~dp0run-bash.cmd" build.sh %*
exit /b !errorlevel!
