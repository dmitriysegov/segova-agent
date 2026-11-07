@echo off
setlocal
title Segova Agent — local run
cd /d "%~dp0"

if not exist ".venv\Scripts\python.exe" (
    echo Virtual environment not found.
    echo Create it first: py -3.11 -m venv .venv
    echo Then install: .venv\Scripts\python.exe -m pip install -r requirements.txt
    pause
    exit /b 1
)

echo Starting Segova Agent...
".venv\Scripts\python.exe" main.py
set "exit_code=%errorlevel%"
echo.
echo Agent stopped with exit code %exit_code%. The error above was not hidden or restarted automatically.
pause
exit /b %exit_code%
