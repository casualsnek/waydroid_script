#!/data/data/com.termux/files/usr/bin/bash
# Versión Termux de waydroid_script_2026. No requiere root.
set -euo pipefail
echo "waydroid_script_2026 — versión Termux"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
if [ -f "$ROOT/README.md" ]; then head -20 "$ROOT/README.md"; fi
if [ $# -gt 0 ]; then
  echo "Ejecutando: $*"
  "$@"
else
  echo "Uso: ./waydroid_script_2026.sh <comando> [args...]"
  echo "Ejemplo: ./waydroid_script_2026.sh bash $ROOT/scripts/build.sh"
fi
