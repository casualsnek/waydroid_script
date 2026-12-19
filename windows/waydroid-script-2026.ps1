# Lanzador Windows para Waydroid Extras Script
# Uso: pwsh -File windows\waydroid-script-2026.ps1 [--list] [argumentos...]
# Detecta, por prioridad: .exe publicado, proyecto .NET (dotnet\<App>), lanzador
# PowerShell/.cmd de la raiz, programa Python (raiz/linux/*.py), shell via WSL y Java.
$ErrorActionPreference = "Stop"
$WinDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$Root = Split-Path -Parent $WinDir
$Rest = $args
function Has-Cmd($n) { [bool](Get-Command $n -ErrorAction SilentlyContinue) }

function Get-PyCandidates {
    $list = @()
    foreach ($d in @($Root, (Join-Path $Root "linux"))) {
        if (Test-Path $d) {
            $list += Get-ChildItem $d -File | Where-Object { $_.Extension -eq ".py" } |
                Where-Object { $_.Name -notmatch '^(mirror|verify|setup|uninstall)' } |
                ForEach-Object { $_.FullName }
        }
    }
    $list | Select-Object -Unique
}
function Get-DotnetApps {
    Get-ChildItem $Root -Recurse -File -Filter *.csproj -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -ne "MirrorNet.csproj" -and $_.FullName -notmatch '\\(\.git|obj|bin|dist|build)\\' } |
        ForEach-Object { $_.FullName }
}
function Get-RootLaunchers {
    Get-ChildItem $Root -File | Where-Object { $_.Extension -in @(".ps1",".cmd",".bat") } |
        Where-Object { $_.Name -notmatch '^mirror' } | ForEach-Object { $_.FullName }
}

if ($Rest -contains "--list") {
    Write-Host "== Waydroid Extras Script (Windows) =="
    Get-DotnetApps | ForEach-Object { Write-Host "dotnet: $_" }
    Get-RootLaunchers | ForEach-Object { Write-Host "launcher: $_" }
    Get-PyCandidates | ForEach-Object { Write-Host "python: $_" }
    Get-ChildItem $Root -Recurse -File | Where-Object { $_.Extension -eq ".exe" } |
        Where-Object { $_.FullName -notmatch '\\\.git\\' } | Select-Object -First 5 | ForEach-Object { Write-Host "exe: $($_.FullName)" }
    exit 0
}

# 1) Ejecutable ya publicado en el repo
$Exe = Get-ChildItem $Root -Recurse -File -Filter *.exe -ErrorAction SilentlyContinue |
    Where-Object { $_.FullName -notmatch '\\\.git\\' } | Select-Object -First 1
if ($Exe) { & $Exe.FullName @Rest; exit $LASTEXITCODE }

# 2) Proyecto .NET de la aplicacion (no MirrorNet)
$Proj = Get-DotnetApps | Select-Object -First 1
if ($Proj -and (Has-Cmd dotnet)) { & dotnet run --project $Proj -- @Rest; exit $LASTEXITCODE }

# 3) Lanzador PowerShell/.cmd/.bat de la raiz (p. ej. Fido.ps1, buscar-*.ps1, install_*.ps1)
$Launcher = Get-RootLaunchers | Select-Object -First 1
if ($Launcher) {
    if ($Launcher -like "*.ps1") { & powershell -ExecutionPolicy Bypass -File $Launcher @Rest; exit $LASTEXITCODE }
    & $Launcher @Rest; exit $LASTEXITCODE
}

# 4) Programa Python
$PyFile = Get-PyCandidates | Select-Object -First 1
if ($PyFile) {
    $Py = @("py","python","python3") | Where-Object { Has-Cmd $_ } | Select-Object -First 1
    if (-not $Py) { throw "No se encontro Python. Instala Python 3 desde python.org y reintenta." }
    & $Py $PyFile @Rest; exit $LASTEXITCODE
}

# 5) Java (java\*.java con metodo main)
$JavaFile = Get-ChildItem (Join-Path $Root "java") -File -Filter *.java -ErrorAction SilentlyContinue | Select-Object -First 1
if ($JavaFile -and (Has-Cmd javac) -and (Has-Cmd java)) {
    $Cls = [IO.Path]::GetFileNameWithoutExtension($JavaFile.Name)
    $Tmp = Join-Path $env:TEMP ("bender-" + $Cls)
    New-Item -ItemType Directory -Force $Tmp | Out-Null
    & javac -encoding UTF-8 -d $Tmp $JavaFile.FullName
    & java -cp $Tmp $Cls @Rest; exit $LASTEXITCODE
}

# 6) Script de shell via WSL
$ShFile = Get-ChildItem $Root -File -Filter *.sh -ErrorAction SilentlyContinue |
    Where-Object { $_.Name -notmatch '^mirror' } | Select-Object -First 1
if ($ShFile -and (Has-Cmd wsl)) { & wsl bash $ShFile.FullName @Rest; exit $LASTEXITCODE }

throw "No se encontro una version ejecutable para Windows en Waydroid Extras Script. Revisa windows\README.md y PLATAFORMAS.md"
