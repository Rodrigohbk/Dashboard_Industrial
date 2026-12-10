@echo off
cd /d "%~dp0.."
docker compose restart nodered
echo Aguarde 15 segundos e teste no Telegram.
timeout /t 15 /nobreak >nul
pause
