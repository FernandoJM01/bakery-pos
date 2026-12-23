@echo off
rem Cowbread POS: brings the server back up on the bakery's laptop.
rem Double-click it when the tills can't reach the server; also runs by
rem itself at sign-in (instalar-arranque.cmd) with /auto, without waiting
rem for a key. It deletes nothing and can be run any number of times.
chcp 65001 >nul
title Cowbread POS
echo.
echo   Arrancando Cowbread POS, espera un momento...
echo.
wsl -d Ubuntu -u pos -- sh -c "mkdir -p /tmp/pos-docker-nocreds && cd /opt/bakery-pos/deploy && DOCKER_CONFIG=/tmp/pos-docker-nocreds docker compose up -d" >nul 2>&1
for /L %%i in (1,1,36) do (
  wsl -d Ubuntu -u pos -- curl -fsS -o /dev/null http://127.0.0.1:8080/health >nul 2>&1 && goto ok
  timeout /t 5 /nobreak >nul
)
echo   No arranco. Reinicia la computadora y vuelve a intentar;
echo   si sigue igual, llama a soporte.
echo.
if /I not "%~1"=="/auto" pause
exit /b 1
:ok
echo   Listo: Cowbread POS esta funcionando.
echo.
if /I not "%~1"=="/auto" timeout /t 15
exit /b 0
