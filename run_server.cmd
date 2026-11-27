@echo off
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0app\server.ps1" 8080 "%~dp0app"
