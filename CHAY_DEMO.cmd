@echo off
setlocal EnableExtensions DisableDelayedExpansion
pushd "%~dp0" || exit /b 1
title CineBooking Pro - Do an co so
echo CineBooking Pro - Do an co so
echo.
if not exist "docker-compose.yml" goto :missing
if not exist "docker-compose.cinebot.yml" goto :missing
if not exist "database\lich_demo.sql" goto :missing
if not exist "extensions\cinebot\prepare.mjs" goto :missing
if not exist "backend\pom.xml" goto :missing
if not exist "frontend\package-lock.json" goto :missing
if not exist "infra\nginx\nginx.conf" goto :missing
docker info >nul 2>&1
if errorlevel 1 goto :engine
docker compose version
if errorlevel 1 goto :engine
set "DC=docker compose -f docker-compose.yml -f docker-compose.cinebot.yml --env-file .env.dacs -p cinebooking-dacs-v78"
for %%V in (APP_VERSION HTTP_PORT POSTGRES_PORT FRONTEND_URL PUBLIC_API_URL POSTGRES_DB POSTGRES_USER POSTGRES_PASSWORD JWT_SECRET ADMIN_EMAIL ADMIN_PASSWORD PAYMENT_PROVIDER PAYMENT_MOCK_ENABLED MAIL_ENABLED WEB_PUSH_ENABLED CHATBOT_OPENAI_API_KEY COMPOSE_PROFILES VNPAY_TMN_CODE VNPAY_HASH_SECRET MOMO_PARTNER_CODE MOMO_ACCESS_KEY MOMO_SECRET_KEY) do set "%%V="
echo [1/5] Kiem tra cau hinh rieng cho ban Do an co so...
if exist ".env.dacs" goto :validate
powershell.exe -NoProfile -NonInteractive -Command "$ports=[Net.NetworkInformation.IPGlobalProperties]::GetIPGlobalProperties().GetActiveTcpListeners().Port; if($ports -contains 8089 -or $ports -contains 55435){exit 1}; exit 0"
if errorlevel 1 goto :busy
docker volume inspect cinebooking-dacs-v78_postgres_data >nul 2>&1
if not errorlevel 1 goto :keepdata
powershell.exe -NoProfile -NonInteractive -Command "$ErrorActionPreference='Stop'; $rng=[Security.Cryptography.RandomNumberGenerator]::Create(); function NewDemoValue([int]$n){$b=New-Object byte[] $n; $rng.GetBytes($b); return [BitConverter]::ToString($b).Replace('-','').ToLowerInvariant()}; $lines=@('APP_VERSION=dacs-v78','HTTP_PORT=127.0.0.1:8089','POSTGRES_PORT=127.0.0.1:55435','FRONTEND_URL=http://127.0.0.1:8089','PUBLIC_API_URL=/api','POSTGRES_DB=cinebooking','POSTGRES_USER=cinebooking',('POSTGRES_PASSWORD='+(NewDemoValue 20)),('JWT_SECRET='+(NewDemoValue 40)),'ADMIN_EMAIL=admin-dacs@example.com',('ADMIN_PASSWORD=Demo@'+(NewDemoValue 10)+'9'),'PAYMENT_PROVIDER=mock','PAYMENT_MOCK_ENABLED=true','MAIL_ENABLED=false','WEB_PUSH_ENABLED=false','CHATBOT_OPENAI_API_KEY='); $rng.Dispose(); $lines | Out-File -LiteralPath '.\.env.dacs' -Encoding ascii -NoClobber"
if errorlevel 1 goto :config
:validate
if not exist ".env.dacs" goto :config
findstr /X /L /C:"APP_VERSION=dacs-v78" ".env.dacs" >nul
if errorlevel 1 goto :wrongenv
%DC% config --quiet
if errorlevel 1 goto :config
echo [2/5] Build backend va frontend. Lan dau can Internet, vui long doi...
rem Both backend services use the same image and build context.
%DC% build backend-1 frontend
if errorlevel 1 goto :build
echo [3/5] Khoi dong PostgreSQL, Redis, hai backend, frontend va nginx...
%DC% up -d --no-build --wait --wait-timeout 360
if errorlevel 1 goto :startup
echo [4/5] Bo sung lich chieu mau trong CSDL demo V78...
%DC% exec -T postgres psql -X -v ON_ERROR_STOP=1 -U cinebooking -d cinebooking < "database\lich_demo.sql"
if errorlevel 1 goto :schedule
echo [5/5] Kiem tra web, danh sach phim va suat chieu...
powershell.exe -NoProfile -NonInteractive -Command "$base='http://127.0.0.1:8089'; for($i=0;$i -lt 12;$i++){try{$web=Invoke-WebRequest -UseBasicParsing -Uri ($base+'/healthz') -TimeoutSec 5; $films=Invoke-RestMethod -Uri ($base+'/api/movies') -TimeoutSec 20; $slots=Invoke-RestMethod -Uri ($base+'/api/showtimes') -TimeoutSec 30; if($web.StatusCode -eq 200 -and $films.Count -gt 0 -and $slots.Count -gt 0){Write-Host ('Phim: '+$films.Count+' - Suat chieu dang mo: '+$slots.Count);exit 0}}catch{Write-Host $_.Exception.Message}; Start-Sleep -Seconds 2}; exit 1"
if errorlevel 1 goto :startup
echo.
echo CineBooking Pro V78 da san sang. Truy cap http://127.0.0.1:8089/
echo Mo .env.dacs bang Notepad de xem ADMIN_EMAIL va ADMIN_PASSWORD.
echo Khong gui tep .env.dacs cho nguoi khac.
echo Bam DUNG_DEMO.cmd khi muon dung cac dich vu.
start "" "http://127.0.0.1:8089/"
popd
pause
exit /b 0

:busy
echo Cong 8089 hoac 55435 dang duoc su dung.
echo Trong Docker Desktop, dung ban cinebooking-dacs cu neu dang chay, roi thu lai.
echo Khong can xoa container hoac volume.
goto :fail
:wrongenv
echo Cau hinh khong phai cua V78. Hay giai nen lai vao mot thu muc moi.
echo Khong chep .env.dacs tu ban cu sang.
goto :fail
:schedule
echo Khong tao duoc lich demo. Kiem tra thong bao PostgreSQL o tren.
goto :fail
:missing
echo Hay giai nen toan bo ZIP vao thu muc moi roi chay lai.
goto :fail
:engine
echo Hay mo Docker Desktop, cho Engine running va kiem tra Docker Compose.
goto :fail
:keepdata
echo Da co du lieu DACS. Mo lai thu muc DACS da chay lan dau hoac khoi phuc
echo file .env.dacs tu thu muc do. Khong xoa volume.
goto :fail
:config
echo Kiem tra quyen ghi, .env.dacs va docker-compose.yml.
goto :fail
:build
echo Build gap loi. Xem dong bao loi o tren va kiem tra ket noi Internet.
goto :fail
:startup
%DC% ps -a
echo Chua xac nhan web hoat dong. Kiem tra cong 8089, 55435 va nhat ky Docker Desktop.
echo Du lieu duoc giu nguyen.
:fail
popd
pause
exit /b 1
