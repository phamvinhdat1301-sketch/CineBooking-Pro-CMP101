@echo off
setlocal EnableExtensions DisableDelayedExpansion
pushd "%~dp0" || exit /b 1
if not exist ".env.dacs" goto :missing
docker compose -f docker-compose.yml -f docker-compose.cinebot.yml --env-file .env.dacs -p cinebooking-dacs-v78 stop
if errorlevel 1 goto :error
echo Da dung cinebooking-dacs-v78. Du lieu van duoc giu lai.
popd
pause
exit /b 0
:missing
echo Hay mo dung thu muc da chay CHAY_DEMO.cmd truoc do.
goto :error
:error
echo Chua xac nhan dung dich vu. Kiem tra Docker Desktop.
popd
pause
exit /b 1
