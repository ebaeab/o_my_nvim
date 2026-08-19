@echo off
setlocal EnableDelayedExpansion
set "PACK=%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File "%PACK%deploy.ps1"
if errorlevel 1 (
  echo.
  echo DEPLOY FAILED - see messages above.
  echo.
) else (
  echo.
  echo DEPLOY OK.
  echo.
)
pause
