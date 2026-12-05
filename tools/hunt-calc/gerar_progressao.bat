@echo off
cd /d "%~dp0"
python build_progression.py
if errorlevel 1 (echo Erro ao gerar & pause & exit /b 1)
start "" "%~dp0progressao.html"
