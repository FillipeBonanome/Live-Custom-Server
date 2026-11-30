@echo off
setlocal
rem ------------------------------------------------------------
rem Fecha o servidor por completo e abre de novo.
rem Uso:  reiniciar.bat              fecha (se estiver aberto) e abre
rem       reiniciar.bat fechar       so fecha
rem       reiniciar.bat nopause      nao espera tecla no final
rem Dica: rode /save (ou /closeserver) no jogo antes, para garantir o save dos players.
rem ------------------------------------------------------------

set "ROOT=%~dp0"
set "EXE=theforgottenserver.exe"
set "OPEN=1"
set "PAUSE=1"
for %%A in (%*) do (
    if /i "%%A"=="fechar" set "OPEN=0"
    if /i "%%A"=="nopause" set "PAUSE=0"
)

tasklist /FI "IMAGENAME eq %EXE%" 2>nul | find /I "%EXE%" >nul
if errorlevel 1 (
    echo [OK] O servidor nao estava aberto.
    goto :abrir
)

echo [..] Fechando o servidor...
taskkill /IM %EXE% >nul 2>&1

rem espera ate 20 s o processo sair sozinho; depois forca
set /a TRIES=0
:espera
tasklist /FI "IMAGENAME eq %EXE%" 2>nul | find /I "%EXE%" >nul
if errorlevel 1 goto :fechado
set /a TRIES+=1
if %TRIES% GEQ 20 (
    echo [AVISO] Nao fechou sozinho em 20 s, forcando...
    taskkill /F /IM %EXE% >nul 2>&1
    timeout /t 2 /nobreak >nul
    goto :fechado
)
timeout /t 1 /nobreak >nul
goto :espera

:fechado
echo [OK] Servidor fechado.

:abrir
if "%OPEN%"=="0" goto :fim

if not exist "%ROOT%%EXE%" (
    echo [ERRO] %EXE% nao encontrado em %ROOT%
    goto :fim
)

echo [..] Abrindo o servidor...
start "The Forgotten Server" /D "%ROOT%" "%ROOT%%EXE%"
echo [OK] Servidor iniciado.

:fim
echo.
if "%PAUSE%"=="1" pause
exit /b 0
