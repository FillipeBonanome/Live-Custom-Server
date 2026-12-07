@echo off
setlocal
rem ------------------------------------------------------------
rem Abre o servidor do jogo E o servidor de atualizacao do client (updater),
rem cada um somente se ainda nao estiver rodando. Pode rodar varias vezes sem problema.
rem Para reiniciar o servidor do jogo use reiniciar.bat (o updater nao precisa reiniciar).
rem ------------------------------------------------------------

set "ROOT=%~dp0"
set "EXE=theforgottenserver.exe"
set "UPD=%ROOT%tools\otc-updater"
set "UPD_PORT=8080"

rem ---- servidor do jogo ----
tasklist /FI "IMAGENAME eq %EXE%" 2>nul | find /I "%EXE%" >nul
if not errorlevel 1 (
    echo [OK] Servidor do jogo ja estava aberto.
) else if not exist "%ROOT%%EXE%" (
    echo [ERRO] %EXE% nao encontrado em %ROOT%
) else (
    start "The Forgotten Server" /D "%ROOT%" "%ROOT%%EXE%"
    echo [OK] Servidor do jogo iniciado.
)

rem ---- updater (UPD_PORT precisa ser igual a "port" em tools\otc-updater\config.json) ----
netstat -ano | findstr /R /C:":%UPD_PORT% .*LISTENING" >nul
if not errorlevel 1 (
    echo [OK] Updater ja estava aberto na porta %UPD_PORT%.
    goto :fim
)

where python >nul 2>&1
if errorlevel 1 (
    echo [ERRO] Python nao encontrado no PATH. O updater nao foi iniciado.
    goto :fim
)

start "OTC Updater" /MIN /D "%UPD%" cmd /c "python -I updater_server.py & pause"
echo [OK] Updater iniciado na porta %UPD_PORT% (janela minimizada).

:fim
echo.
pause
exit /b 0
