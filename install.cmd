@echo off
rem GoodbyeDPI Tray kurulumu: cift tikla, Windows izin sorunca Evet de.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0install.ps1"
if errorlevel 1 pause
