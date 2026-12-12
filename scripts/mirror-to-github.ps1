# Espejo estandar github (PowerShell): delega en scripts/mirror.sh mediante Git Bash/WSL si estan disponibles.
$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $PSScriptRoot
$Script = Join-Path $Root "scripts\mirror.sh"
if (Get-Command bash -ErrorAction SilentlyContinue) {
    & bash $Script --to github @args
    exit $LASTEXITCODE
}
if (Get-Command wsl -ErrorAction SilentlyContinue) {
    $WinBash = $Script -replace '\\','/'
    & wsl bash $WinBash --to github @args
    exit $LASTEXITCODE
}
throw "No se encontro bash. Instala Git for Windows (Git Bash) o WSL, o ejecuta: bash scripts/mirror.sh --to github"
