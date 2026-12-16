@echo off
setlocal
cd /d "%~dp0"
if not exist "build\web\index.html" (
    where flutter.bat >nul 2>&1
    if errorlevel 1 (
        echo Install Flutter and run flutter build web --no-web-resources-cdn first.
        pause
        exit /b 1
    )
    call flutter.bat build web --release --no-web-resources-cdn
    if errorlevel 1 (
        pause
        exit /b 1
    )
)
if exist "%USERPROFILE%\anaconda3\python.exe" (
    "%USERPROFILE%\anaconda3\python.exe" -I tool\serve.py
) else (
    python -I tool\serve.py
)
if errorlevel 1 pause
