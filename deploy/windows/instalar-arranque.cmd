@echo off
rem Installs, for the signed-in Windows user: a task that brings Cowbread
rem POS up one minute after sign-in, and the "Reiniciar Cowbread POS" icon
rem on the desktop. Run once from this folder; running it again updates both.
chcp 65001 >nul
set "HERE=%~dp0"
set "DEST=%LOCALAPPDATA%\CowbreadPOS"
if not exist "%DEST%" mkdir "%DEST%"
copy /Y "%HERE%Reiniciar-Cowbread-POS.cmd" "%DEST%\Reiniciar-Cowbread-POS.cmd" >nul
schtasks /Create /F /TN "Cowbread POS - arranque" /SC ONLOGON /DELAY 0001:00 /RL LIMITED /TR "\"%DEST%\Reiniciar-Cowbread-POS.cmd\" /auto" >nul
powershell -NoProfile -Command "$s=(New-Object -ComObject WScript.Shell).CreateShortcut([Environment]::GetFolderPath('Desktop')+'\Reiniciar Cowbread POS.lnk'); $s.TargetPath='%DEST%\Reiniciar-Cowbread-POS.cmd'; $s.WorkingDirectory='%DEST%'; $s.Description='Vuelve a arrancar Cowbread POS'; $s.Save()"
echo Listo: tarea de arranque y acceso directo en el escritorio.
