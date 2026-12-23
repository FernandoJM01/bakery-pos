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
wsl -d Ubuntu -u pos -- mkdir -p /tmp/pos-docker-nocreds >nul 2>&1
wsl -d Ubuntu -u pos --cd /opt/bakery-pos/deploy -- env DOCKER_CONFIG=/tmp/pos-docker-nocreds docker compose up -d >nul 2>&1
for /L %%i in (1,1,36) do (
  wsl -d Ubuntu -u pos -- docker inspect -f {{.State.Health.Status}} bakery-pos-server-1 2>nul | findstr /b healthy >nul && goto ok
  ping -n 6 127.0.0.1 >nul
)
echo   No arranco. Reinicia la computadora y vuelve a intentar;
echo   si sigue igual, llama a soporte.
echo.
if /I not "%~1"=="/auto" pause
exit /b 1
:ok
echo   Listo: Cowbread POS esta funcionando.
echo.
if /I not "%~1"=="/auto" pause
exit /b 0
