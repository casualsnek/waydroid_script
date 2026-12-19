# Guía didáctica: Waydroid Extras Script

[Español](README.md) · [English](README_EN.md) · [Bable/Asturianu](README_AST.md) · [Guía ES](GUIA_DIDACTICA.md) · [Guía EN](GUIA_DIDACTICA_EN.md) · [Guía AST](GUIA_DIDACTICA_AST.md)

## Objetivo

Aprender a usar `install_waydroid.sh` paso a paso, entender qué hace cada opción y saber comprobar el resultado.

## Antes de empezar

Script to add Google Apps, microG, Magisk, ARM translation, Widevine and other extras to Waydroid.

## Paso 1. Preparar el entorno

```bash
git clone https://github.com/BENDER35/waydroid_script_2026.git
cd waydroid_script_2026
chmod +x install_waydroid.sh
```

## Paso 2. Probar sin efectos

Ejecuta primero el modo de ayuda o simulación (si existe) y lee la salida:

```bash
./install_waydroid.sh --help
```

## Paso 3. Ejecutar un caso real

```bash
sudo apt install lzip python3 python3-pip
echo $XDG_SESSION_TYPE
```

## Paso 4. Verificar

- Revisa los archivos generados y la salida por terminal.
- Comprueba que no se han modificado archivos inesperados con `git status`.
- Si algo falla, vuelve a ejecutar con `--help` y revisa los requisitos.

## Ejercicios propuestos

1. Ejecuta el script con cada opción principal y anota la diferencia.
2. Cambia un parámetro y explica cómo cambia el resultado.
3. Restaura el estado inicial con `git checkout -- .`.

## Solución de problemas

| Síntoma | Acción |
|---|---|
| `Permission denied` | `chmod +x install_waydroid.sh` |
| Falta un módulo de Python | `python3 -m pip install <módulo>` |
| El espejo no sincroniza | Comprueba los secretos `GITLAB_TOKEN` / `GH_TOKEN` |

## Glosario

- **script**: archivo con instrucciones para automatizar una tarea.
- **espejo**: copia idéntica del repositorio en otra plataforma.
- **dry-run**: simulación que no modifica nada.

Para más contexto: Script to add Google Apps, microG, Magisk, ARM translation, Widevine and other extras to Waydroid..

## Apéndice: Windows

1. Instala WSL2 con `wsl --install` y trabaja desde la distro Ubuntu.
2. Para sincronizar espejos desde PowerShell, define `GITLAB_TOKEN` o `GH_TOKEN` y ejecuta el `.ps1` correspondiente en `scripts/`.
3. Comprueba el resultado con `git status` y con `git ls-remote` en ambas plataformas.


## Apéndice: Android

1. Instala Termux desde F-Droid (no desde Google Play) y ejecuta `pkg update && pkg install git openssh`.
2. Clona el repositorio y entra en él: `git clone <url> && cd <repo>`.
3. Para sincronizar espejos desde el móvil, define `GITLAB_TOKEN` o `GH_TOKEN` y ejecuta `scripts/mirror-to-gitlab.termux.sh` o `scripts/mirror-to-github.termux.sh`.
4. Verifica con `git status`, `git ls-remote` y comprobando que los cambios aparecen en la otra plataforma.


## Apéndice: versión Windows (.NET)

1. Instala el SDK de .NET 10 y abre PowerShell en `dotnet/MirrorNet`.
2. Compila con `dotnet publish -c Release -r win-x64 --self-contained false`.
3. Define `GITLAB_TOKEN` o `GH_TOKEN` y ejecuta `MirrorNet.exe --to=gitlab` o `--to=github`.
4. El programa comprueba cada código de salida de `git` y avisa si falla algo.
