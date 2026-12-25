@echo off
setlocal
cd /d "%~dp0"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0recuperar_clareira.ps1"
echo.
if errorlevel 1 (
  echo Houve falha no download. Nao aplique a atualizacao.
) else (
  echo Download concluido. Nenhum arquivo do projeto foi alterado.
)
pause
