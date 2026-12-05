@echo off
cd /d "%~dp0"
python build_report.py
if errorlevel 1 (echo Erro ao gerar & pause & exit /b 1)
start "" "%~dp0hunt_calc.html"
