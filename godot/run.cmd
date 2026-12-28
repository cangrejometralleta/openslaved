@echo off
setlocal enabledelayedexpansion
call "%~dp0run-bash.cmd" run.sh %*
exit /b !errorlevel!
