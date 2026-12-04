@echo off
chcp 65001 >nul
title Cai dat CSDL QLCH_HappyTails - Happy Tails PetShop
echo ========================================================================
echo       KHOI TAO CO SO DU LIEU SQL SERVER - HAPPY TAILS PETSHOP
echo ========================================================================
echo.

set "SQL_FILE=%~dp0QLCH_HappyTails_Database_Full.sql"
if not exist "%SQL_FILE%" (
    if exist "%~dp0..\QLCH_HappyTails_Database_Full.sql" (
        set "SQL_FILE=%~dp0..\QLCH_HappyTails_Database_Full.sql"
    )
)

if not exist "%SQL_FILE%" (
    echo [LOI] Khong tim thay tep QLCH_HappyTails_Database_Full.sql!
    pause
    exit /b 1
)

where sqlcmd >nul 2>&1
if errorlevel 1 (
    echo [THONG BAO] May chua cai cong cu sqlcmd tren PATH.
    echo Vui long mo SQL Server Management Studio ^(SSMS^), mo tep:
    echo   "%SQL_FILE%"
    echo va nhan F5 ^(Execute^) de tao CSDL QLCH_HappyTails.
    pause
    exit /b 1
)

set /p SERVER_NAME="Nhap ten SQL Server [nhan Enter de dung localhost,1433]: "
if "%SERVER_NAME%"=="" set "SERVER_NAME=localhost,1433"

echo.
echo Dang thu ket noi toi %SERVER_NAME% bang tai khoan mac dinh petshop...
sqlcmd -S "%SERVER_NAME%" -U "petshop" -P "Petshop@123" -C -i "%SQL_FILE%"
if not errorlevel 1 (
    echo.
    echo [THANH CONG] Da khoi tao CSDL QLCH_HappyTails thanh cong!
    pause
    exit /b 0
)

echo.
echo Dang thu ket noi bang quyen Windows Authentication (-E) toi %SERVER_NAME%...
sqlcmd -S "%SERVER_NAME%" -E -C -i "%SQL_FILE%"
if not errorlevel 1 (
    echo.
    echo [THANH CONG] Da khoi tao CSDL QLCH_HappyTails va tai khoan petshop/Petshop@123!
    pause
    exit /b 0
)

echo.
echo Khong the dang nhap tu dong. Chuyen sang tai khoan quan tri SQL Server (VD: sa):
set /p SQL_USER="Nhap tai khoan quan tri SQL [nhan Enter de dung sa]: "
if "%SQL_USER%"=="" set "SQL_USER=sa"
set /p SQL_PASS="Nhap mat khau cua %SQL_USER%: "

sqlcmd -S "%SERVER_NAME%" -U "%SQL_USER%" -P "%SQL_PASS%" -C -i "%SQL_FILE%"
if not errorlevel 1 (
    echo.
    echo [THANH CONG] Da khoi tao CSDL QLCH_HappyTails va tai khoan petshop/Petshop@123!
) else (
    echo.
    echo [LOI] Khong the chay script SQL. Vui long kiem tra lai SQL Server TCP/IP cong 1433 hoac chay truc tiep trong SSMS.
)
pause
