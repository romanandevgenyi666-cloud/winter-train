@echo off
chcp 65001 >nul
setlocal
rem Обновление сборки Winter Train для любого лаунчера.
rem Положите этот файл и packwiz-installer-bootstrap.jar в папку игры
rem профиля с NeoForge (там, где папки mods и config) и запустите.

set "PACK_URL=@PACK_URL@"
cd /d "%~dp0"
title Winter Train - обновление сборки

if not exist "packwiz-installer-bootstrap.jar" (
    echo [x] Рядом нет packwiz-installer-bootstrap.jar - распакуйте архив целиком.
    goto :fail
)

rem Java 21: JAVA_HOME, иначе java из PATH
set "JAVA=java"
if defined JAVA_HOME if exist "%JAVA_HOME%\bin\java.exe" set "JAVA=%JAVA_HOME%\bin\java.exe"
"%JAVA%" -version >nul 2>&1
if errorlevel 1 (
    echo [x] Не найдена Java. Установите Java 21, например Temurin:
    echo     https://adoptium.net/temurin/releases/?version=21
    goto :fail
)

echo Обновляю сборку Winter Train в папке:
echo   %CD%
echo.
"%JAVA%" -jar packwiz-installer-bootstrap.jar -g -s client "%PACK_URL%"
if errorlevel 1 (
    echo.
    echo [x] Обновление не удалось - текст ошибки выше.
    echo     Частая причина - сеть: просто запустите ещё раз.
    goto :fail
)

set "VER="
for /f "usebackq delims=" %%v in (`powershell -NoProfile -Command "$t = (Invoke-WebRequest -UseBasicParsing '%PACK_URL%').Content; if ($t -match '(?m)^version\s*=\s*\x22([^\x22]+)\x22') { $Matches[1] }"`) do set "VER=%%v"
if not defined VER set "VER=(версию узнать не удалось)"
echo.
echo Сборка обновлена до версии %VER%
echo.
pause
exit /b 0

:fail
echo.
pause
exit /b 1
