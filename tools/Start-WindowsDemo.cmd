@echo off
setlocal
title RiskTrend v0.8 Demo Setup
powershell.exe -NoLogo -NoProfile -ExecutionPolicy RemoteSigned -File "%~dp0windows_demo_setup.ps1"
if errorlevel 1 (
  echo.
  echo Kurulum baslatilamadi. README-KURULUM.txt dosyasini oku.
  pause
)
endlocal
