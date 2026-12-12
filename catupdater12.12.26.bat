
@echo off
setlocal EnableExtensions EnableDelayedExpansion
title CatSDK Windows Update 1.0
color 0B

set "ROOT=%~dp0"
set "LOG=%ROOT%CatSDK_Update.log"
set "OFFLINE=%ROOT%OfflineUpdates"

:: Administrator check
net session >nul 2>&1
if errorlevel 1 (
    echo Run this script as Administrator.
    pause
    exit /b 1
)

echo ==========================================
echo       CatSDK Windows Update 1.0
echo       AC Kondo Software
echo ==========================================
echo.

echo [%date% %time%] Starting update > "%LOG%"

:MENU
echo.
echo [1] Online Windows Update
echo [2] Install offline MSU/CAB packages
echo [3] Repair Windows Update components
echo [4] DISM component health repair
echo [5] System file checker
echo [6] Windows Defender updates
echo [7] Run complete maintenance
echo [8] Exit
echo.
set /p CHOICE=Select option: 

if "%CHOICE%"=="1" goto ONLINE
if "%CHOICE%"=="2" goto OFFLINE
if "%CHOICE%"=="3" goto RESET
if "%CHOICE%"=="4" goto DISM
if "%CHOICE%"=="5" goto SFC
if "%CHOICE%"=="6" goto DEFENDER
if "%CHOICE%"=="7" goto FULL
if "%CHOICE%"=="8" exit /b 0

echo Invalid selection.
goto MENU

:ONLINE
echo.
echo Checking Microsoft Windows Update...
echo [%date% %time%] Online update >> "%LOG%"

powershell -NoProfile -ExecutionPolicy Bypass -Command ^
 "Install-Module PSWindowsUpdate -Scope AllUsers -Force -Confirm:$false"

if errorlevel 1 (
    echo Failed to install PSWindowsUpdate.
    echo Check internet connectivity and PowerShell Gallery access.
    goto MENU
)

powershell -NoProfile -ExecutionPolicy Bypass -Command ^
 "Import-Module PSWindowsUpdate; Get-WindowsUpdate -MicrosoftUpdate -Install -AcceptAll -IgnoreReboot -Verbose"

echo Online update operation finished.
goto MENU

:OFFLINE
echo.
if not exist "%OFFLINE%" (
    mkdir "%OFFLINE%"
)

echo Place downloaded .MSU and .CAB files in:
echo %OFFLINE%
echo.

echo Installing offline MSU packages...
for %%F in ("%OFFLINE%\*.msu") do (
    if exist "%%~fF" (
        echo Installing %%~nxF
        echo Installing %%~nxF >> "%LOG%"
        wusa.exe "%%~fF" /quiet /norestart
    )
)

echo Installing offline CAB packages...
for %%F in ("%OFFLINE%\*.cab") do (
    if exist "%%~fF" (
        echo Installing %%~nxF
        echo Installing %%~nxF >> "%LOG%"
        DISM /Online /Add-Package /PackagePath:"%%~fF" /NoRestart
    )
)

echo Offline installation completed.
goto MENU

:RESET
echo.
echo Repairing Windows Update services...

net stop wuauserv
net stop bits
net stop cryptsvc

if exist "%windir%\SoftwareDistribution.old" (
    rmdir /s /q "%windir%\SoftwareDistribution.old"
)

if exist "%windir%\SoftwareDistribution" (
    ren "%windir%\SoftwareDistribution" SoftwareDistribution.old
)

if exist "%windir%\System32\catroot2" (
    ren "%windir%\System32\catroot2" catroot2.old
)

net start cryptsvc
net start bits
net start wuauserv

echo Windows Update components reset.
goto MENU

:DISM
echo.
DISM /Online /Cleanup-Image /ScanHealth
DISM /Online /Cleanup-Image /RestoreHealth
goto MENU

:SFC
echo.
sfc /scannow
goto MENU

:DEFENDER
echo.
echo Updating Microsoft Defender definitions...
"%ProgramFiles%\Windows Defender\MpCmdRun.exe" -SignatureUpdate
goto MENU

:FULL
echo.
echo Running complete maintenance...

DISM /Online /Cleanup-Image /RestoreHealth
sfc /scannow

powershell -NoProfile -ExecutionPolicy Bypass -Command ^
 "Import-Module PSWindowsUpdate -ErrorAction SilentlyContinue; Get-WindowsUpdate -MicrosoftUpdate -Install -AcceptAll -IgnoreReboot"

"%ProgramFiles%\Windows Defender\MpCmdRun.exe" -SignatureUpdate

echo.
echo Maintenance finished.
echo Check Windows Update for remaining updates.
goto MENU
