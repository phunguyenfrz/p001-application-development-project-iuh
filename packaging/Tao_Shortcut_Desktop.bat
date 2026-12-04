@echo off
chcp 65001 >nul
title Tao Shortcut tren Desktop - Happy Tails PetShop
set "APP_DIR=%~dp0"
set "EXE_PATH=%APP_DIR%HappyTails.exe"

if not exist "%EXE_PATH%" (
    if exist "%~dp0..\dist\HappyTails\HappyTails.exe" (
        for %%I in ("%~dp0..\dist\HappyTails") do set "APP_DIR=%%~fI\"
        for %%I in ("%~dp0..\dist\HappyTails\HappyTails.exe") do set "EXE_PATH=%%~fI"
    )
)

if not exist "%EXE_PATH%" (
    echo [LOI] Khong tim thay HappyTails.exe! Vui long mo thu muc dist\HappyTails.
    pause
    exit /b 1
)

powershell -NoProfile -ExecutionPolicy Bypass -Command ^
  "$ws = New-Object -ComObject WScript.Shell; ^
   $desk = [Environment]::GetFolderPath('Desktop'); ^
   $lnk = $ws.CreateShortcut((Join-Path $desk 'Happy Tails PetShop.lnk')); ^
   $lnk.TargetPath = '%EXE_PATH%'; ^
   $lnk.WorkingDirectory = '%APP_DIR%'; ^
   $lnk.IconLocation = '%EXE_PATH%,0'; ^
   $lnk.Description = 'He thong quan ly cua hang thu cung Happy Tails'; ^
   $lnk.Save();"

echo [THANH CONG] Da tao bieu tuong "Happy Tails PetShop" ngoai man hinh Desktop!
pause
