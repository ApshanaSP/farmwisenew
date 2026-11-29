@echo off
rem District IQ, fast: double-click this file to open the site at http://127.0.0.1:3000 (the production build).
rem Use this, not "npm run dev": "npm run dev" compiles each page on first use (15-40 s per click) and grew to 6 GB of
rem memory (measured 17 Nov 2026); the production build answers most clicks in under 0.3 s and uses under 1 GB.
rem
rem On a fresh download it does the set-up by itself: checks Node.js, creates .env (and opens it in Notepad for the two
rem team secrets), installs the packages, builds once (several minutes), then starts the site and opens the browser
rem when it is ready. Later starts take seconds. It rebuilds by itself after a code change or a "git pull";
rem "start-fast.bat rebuild" forces a build. Keep this window open while you use the site; close it to stop the site.
title District IQ (http://127.0.0.1:3000)
setlocal
cd /d "%~dp0chennai-grievance-portal-main" || goto fail

where node >nul 2>nul
if errorlevel 1 (
  echo.
  echo   Node.js is not installed. Install the 22.x LTS from https://nodejs.org, then double-click start-fast.bat again.
  goto fail
)

node scripts\start-fast-prepare.cjs
if errorlevel 3 goto editenv
if errorlevel 2 goto fail
if errorlevel 1 goto install
goto checked

:editenv
start "" notepad "%CD%\.env"
goto fail

:install
echo Installing the packages, a few minutes the first time...
rem ONNXRUNTIME_NODE_INSTALL=skip: no extra GPU download (it often fails behind antivirus or a proxy; the site does not use it)
set ONNXRUNTIME_NODE_INSTALL=skip
call npm install --no-audit --no-fund
if errorlevel 1 goto failnpm
rem marks this install as current, so the next start does not install again
node -e "const f='node_modules/.package-lock.json',t=new Date();require('fs').utimesSync(f,t,t)"

:checked
rem PaddleOCR, step one of reading a Manu, in its own small window. The desk still works without it.
if exist "%~dp0manu_paddle_ocr\.venv\Scripts\python.exe" start "PaddleOCR" /min "%~dp0manu_paddle_ocr\start.bat"
set NEXT_DIST_DIR=.next-prod
rem Avast scans HTTPS with its own certificate: without it the AWS data download fails ("unable to verify the first certificate")
if exist "C:\ProgramData\Avast Software\Avast\wscert.pem" set "NODE_EXTRA_CA_CERTS=C:\ProgramData\Avast Software\Avast\wscert.pem"
set REBUILD=
if /I "%~1"=="rebuild" set REBUILD=1
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\start-fast-check.ps1 -Dist .next-prod -Port 3000
if errorlevel 2 goto fail
if errorlevel 1 set REBUILD=1
if defined REBUILD goto build
goto run

:build
echo Building District IQ, several minutes. Next time it starts in seconds.
rmdir /s /q .next-prod 2>nul
call npm run build
if errorlevel 1 goto failbuild

:run
rem opens the browser once the site answers (the first start downloads the data first)
start "" /min powershell -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File scripts\open-when-ready.ps1 -Port 3000
echo.
echo   District IQ is starting at http://127.0.0.1:3000 - the browser opens by itself when it is ready.
echo   Keep this window open while you use the site. Close it to stop the site.
echo.
call npm run start -- -p 3000
echo.
echo   The site stopped.
goto fail

:failnpm
echo.
echo   npm install failed (see the messages above). Check the internet connection and run start-fast.bat again.
echo   "unable to get local issuer certificate": your antivirus checks HTTPS; see "Problems" in README.md.
goto fail

:failbuild
echo.
echo   The build failed (see the messages above). Run "start-fast.bat rebuild" after fixing it.
goto fail

:fail
echo.
pause
exit /b 1
