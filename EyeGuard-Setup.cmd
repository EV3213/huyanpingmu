@echo off
rem ============================================================
rem  EyeGuard online installer launcher
rem  Double-click this file: it fetches the latest Windows build
rem  from GitHub and installs it. No manual download needed.
rem ============================================================
setlocal
title EyeGuard - Online Setup
echo.
echo    EyeGuard online installer
echo    Looking up the latest release on GitHub ...
echo.
powershell -NoProfile -ExecutionPolicy Bypass -Command "$ErrorActionPreference='Stop'; $urls=@('https://raw.githubusercontent.com/EV3213/huyanpingmu/main/tools/online_install.ps1','https://cdn.jsdelivr.net/gh/EV3213/huyanpingmu@main/tools/online_install.ps1'); $dest=Join-Path $env:TEMP 'eyeguard_setup.ps1'; $ok=$false; foreach($u in $urls){ try { Invoke-WebRequest -Uri $u -OutFile $dest -UseBasicParsing -TimeoutSec 30; $ok=$true; break } catch {} }; if(-not $ok){ Write-Host ''; Write-Host '  Cannot reach GitHub. Please download the full package instead:' -ForegroundColor Red; Write-Host '  https://github.com/EV3213/huyanpingmu/releases/latest' -ForegroundColor Cyan; exit 1 }; & $dest"
if errorlevel 1 (
  echo.
  pause
)
endlocal
