@echo off
rem Lanzador Windows para Waydroid Extras Script (delega en el .ps1 de esta carpeta)
setlocal
powershell -ExecutionPolicy Bypass -File "%~dp0waydroid-script-2026.ps1" %*
exit /b %ERRORLEVEL%
