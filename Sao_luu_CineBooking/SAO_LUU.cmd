@echo off
setlocal EnableExtensions DisableDelayedExpansion
title CineBooking Pro - Sao luu va xuat du lieu de xem
set "KIT=%~dp0"
if not exist "%KIT%XEM.sql" goto :wrong
pushd "%KIT%" || goto :wrong
if not exist "CHAY_DEMO.cmd" cd ..
if not exist "CHAY_DEMO.cmd" cd ..
if not exist "CHAY_DEMO.cmd" goto :wrongroot
if not exist "docker-compose.yml" goto :wrongroot
if not exist ".env.dacs" goto :wrongroot
if not exist "uploads\movies\" goto :wrongroot
set "PROJECT="
findstr /L /X /C:"APP_VERSION=dacs-v78" ".env.dacs" >nul
if not errorlevel 1 set "PROJECT=cinebooking-dacs-v78"
findstr /L /X /C:"APP_VERSION=dacs-local" ".env.dacs" >nul
if not errorlevel 1 set "PROJECT=cinebooking-dacs"
if not defined PROJECT goto :wrongroot
set "EXTRA="
if "%PROJECT%"=="cinebooking-dacs-v78" set "EXTRA=-f docker-compose.cinebot.yml"
if defined EXTRA if not exist "docker-compose.cinebot.yml" goto :wrongroot
set "DC=docker compose -f docker-compose.yml %EXTRA% --env-file .env.dacs -p %PROJECT%"
set "PG=%DC% exec -T postgres"
echo.
echo [1/4] Kiem tra Docker va du an %PROJECT%
echo Thu muc dang chay: "%CD%"
docker info >nul 2>&1
if errorlevel 1 goto :engine
%PG% pg_isready -U cinebooking -d cinebooking
if errorlevel 1 goto :engine
set "STAMP="
for /f "delims=" %%I in ('powershell.exe -NoProfile -NonInteractive -Command "Get-Date -Format yyyyMMdd_HHmmss_fff"') do set "STAMP=%%I"
if not defined STAMP goto :nooutput
set "FOLDER=GIU_RIENG_%STAMP%"
set "PRIVATE=backups\%FOLDER%"
set "REMOTE=/backups/%FOLDER%/cinebooking.dump"
set "REPORT=%PRIVATE%\du_lieu_xem.json"
set "OUT=backups\GUI_XEM\GUI_XEM_%STAMP%.zip"
if exist "%PRIVATE%" goto :nooutput
if exist "%OUT%" goto :nooutput
mkdir "%PRIVATE%"
if errorlevel 1 goto :nooutput
%PG% ls -d /backups/%FOLDER% >nul 2>&1
if errorlevel 1 goto :mount
echo.
echo [2/4] Tao ban sao PostgreSQL rieng va kiem tra kha nang doc...
%PG% pg_dump -w -U cinebooking -d cinebooking --format=custom --no-owner --no-privileges --lock-wait-timeout=15s --file=%REMOTE%
if errorlevel 1 goto :dbfail
if not exist "%PRIVATE%\cinebooking.dump" goto :dbfail
for %%I in ("%PRIVATE%\cinebooking.dump") do if %%~zI LSS 512 goto :dbfail
%PG% pg_restore --list %REMOTE% >nul
if errorlevel 1 goto :dbfail
%PG% pg_restore --no-owner --no-privileges --file=/dev/null %REMOTE%
if errorlevel 1 goto :dbfail
echo.
echo [3/4] Sao chep uploads gom cac anh trong uploads\movies...
robocopy "uploads" "%PRIVATE%\uploads" /E /XJ /R:1 /W:1 /NP /NFL /NDL /NJH /NJS
if errorlevel 8 goto :photofail
if not exist "%PRIVATE%\uploads\movies\" goto :photofail
echo Ban sao du lieu va anh: "%CD%\%PRIVATE%"
echo GIU RIENG thu muc nay. Khong gui file .dump.
echo.
echo [4/4] Xuat ban xem da thay ten nhan vien bang ma NV...
if not exist "backups\GUI_XEM\" mkdir "backups\GUI_XEM"
if not exist "backups\GUI_XEM\" goto :reviewfail
%DC% exec -T -e PGCLIENTENCODING=UTF8 postgres psql -X -w -q -A -t -v ON_ERROR_STOP=1 -U cinebooking -d cinebooking -f - < "%KIT%XEM.sql" > "%REPORT%"
if errorlevel 1 goto :reviewfail
powershell.exe -NoProfile -NonInteractive -Command "$ErrorActionPreference='Stop'; $file=Get-Item -LiteralPath $env:REPORT; $obj=Get-Content -Raw -Encoding UTF8 -LiteralPath $file.FullName | ConvertFrom-Json; if($obj.dinh_dang -ne 'CineBooking-review-1'){throw 'Sai dinh dang JSON'}; foreach($k in @('rap','phong','phim','suat_chieu','nhan_vien','xep_ca','cham_cong','ton_kho')){if($null -eq $obj.$k -or $obj.$k.Count -ne $obj.tong_so.$k){throw ('Khong du du lieu: '+$k)}}; Write-Host ($obj.tong_so | Format-List | Out-String); Add-Type -AssemblyName System.IO.Compression; Add-Type -AssemblyName System.IO.Compression.FileSystem; $outFile=[IO.Path]::GetFullPath($env:OUT); $tmp=$outFile+'.partial'; $zip=[IO.Compression.ZipFile]::Open($tmp,[IO.Compression.ZipArchiveMode]::Create); try{[void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip,$file.FullName,'du_lieu_xem.json')}finally{$zip.Dispose()}; $read=[IO.Compression.ZipFile]::OpenRead($tmp); try{if($read.Entries.Count -ne 1 -or $read.Entries[0].FullName -ne 'du_lieu_xem.json' -or $read.Entries[0].Length -ne $file.Length){throw 'Loi ZIP'}}finally{$read.Dispose()}; [IO.File]::Move($tmp,$outFile)"
if errorlevel 1 goto :reviewfail
if not exist "%OUT%" goto :reviewfail
echo.
echo THANH CONG. Chi gui file ZIP ben duoi de xem du lieu:
echo "%CD%\%OUT%"
echo Khong gui thu muc GIU_RIENG, file .env.dacs hoac file .dump.
echo Kiem tra ten phim, rap, san pham va gio lam truoc khi gui.
start "" explorer.exe /select,"%CD%\%OUT%"
popd
pause
exit /b 0

:wrongroot
popd
:wrong
echo Khong tim thay thu muc demo dang dung.
echo Giai nen va dat thu muc Sao_luu_CineBooking canh CHAY_DEMO.cmd va .env.dacs.
echo Can giu SAO_LUU.cmd va XEM.sql cung thu muc.
pause
exit /b 1
:engine
echo Hay mo Docker Desktop va chay CHAY_DEMO.cmd o dung thu muc cu. Doi web san sang.
goto :fail
:nooutput
echo Chua tao duoc thu muc moi. Kiem tra quyen ghi, PowerShell va dung luong dia.
goto :fail
:mount
echo Container PostgreSQL khong thay thu muc backups nay. Kiem tra dung thu muc dang chay.
goto :fail
:dbfail
echo Ban sao PostgreSQL chua duoc xac minh. Kiem tra thong bao ben tren va dung luong dia.
goto :fail
:photofail
echo Da sao luu PostgreSQL nhung chua sao chep du thu muc uploads.
goto :fail
:reviewfail
echo Da co ban sao rieng. Ban GUI_XEM chua duoc xac minh. Khong gui file nao tu lan chay nay.
:fail
echo Chua hoan tat. Khong xoa du lieu. Hay chup rieng dong loi neu can ho tro.
popd
pause
exit /b 1
