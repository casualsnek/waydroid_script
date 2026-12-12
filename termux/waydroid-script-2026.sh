#!/usr/bin/env bash
# Termux CLI para Waydroid Extras Script
# Uso: bash termux/waydroid-script-2026.sh [--install|--list|--run N] [argumentos...]
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
PY="${PYTHON:-python3}"

collect() {
  {
    find . -maxdepth 1 -type f \( -name '*.py' -o -name '*.sh' \) ! -name 'mirror*' ! -name 'verify*' ! -name 'setup.py' ! -name 'uninstall.py' -printf '%P\n' 2>/dev/null || true
    find linux -maxdepth 1 -type f \( -name '*.py' -o -name '*.sh' \) -printf 'linux/%f\n' 2>/dev/null || true
    find . -maxdepth 2 -type f \( -name '*.py' -o -name '*.sh' \) -printf '%P\n' 2>/dev/null \
      | grep -vE '^(android|windows|termux|dotnet|java|scripts|tests|dist|build|venv|node_modules|\.github)/' \
      | grep -vE '(^|/)(mirror|verify|setup|uninstall)' || true
    for m in */__main__.py; do [[ -f "$m" ]] && printf 'module:%s\n' "${m%/__main__.py}"; done
    for jf in java/*.java ./*.java; do [[ -f "$jf" ]] && printf 'java:%s\n' "$jf"; done
  } | awk '!seen[$0]++'
}

if [[ "${1:-}" == "--install" ]]; then
  if command -v pkg >/dev/null 2>&1; then
    pkg install -y python git findutils 2>/dev/null || true
    pkg install -y openjdk-21 2>/dev/null || true
  fi
  [[ -f requirements.txt ]] && "$PY" -m pip install -r requirements.txt
  exit 0
fi

mapfile -t CANDS < <(collect)
if [[ ${#CANDS[@]} -eq 0 ]]; then
  echo "No se encontraron programas ejecutables (.py/.sh/__main__.py/.java) en Waydroid Extras Script." >&2
  echo "Revisa README.md y PLATAFORMAS.md: este repo puede ser de instaladores Linux/Windows o binarios." >&2
  exit 1
fi
if [[ "${1:-}" == "--list" ]]; then printf '%s\n' "${CANDS[@]}"; exit 0; fi

CHOICE=""
if [[ "${1:-}" == "--run" ]]; then
  CHOICE="${2:-}"; shift 2 || true
elif [[ -n "${1:-}" && -f "${1:-}" ]]; then
  CHOICE=""; TARGET="$1"; shift
  case "$TARGET" in
    *.py) exec "$PY" "$TARGET" "$@";;
    *.sh) exec bash "$TARGET" "$@";;
    *) echo "Tipo no soportado: $TARGET" >&2; exit 3;;
  esac
else
  echo "== Waydroid Extras Script (Termux) =="
  i=1; for c in "${CANDS[@]}"; do printf '%2d) %s\n' "$i" "$c"; i=$((i+1)); done
  read -r -p "Elige [1-${#CANDS[@]}]: " CHOICE
fi
if ! [[ "$CHOICE" =~ ^[0-9]+$ ]] || (( CHOICE < 1 || CHOICE > ${#CANDS[@]} )); then
  echo "Opción inválida." >&2; exit 2
fi
TARGET="${CANDS[$((CHOICE-1))]}"
case "$TARGET" in
  module:*) exec "$PY" -m "${TARGET#module:}" "$@";;
  java:*)
    SRC="${TARGET#java:}"; command -v javac >/dev/null || { echo "Instala Java: pkg install openjdk-21" >&2; exit 1; }
    CLS="$(basename "$SRC" .java)"; TMPD="$(mktemp -d)"; trap 'rm -rf "$TMPD"' EXIT
    javac -encoding UTF-8 -d "$TMPD" "$SRC" && exec java -cp "$TMPD" "$CLS" "$@";;
  *.py) exec "$PY" "$TARGET" "$@";;
  *.sh) exec bash "$TARGET" "$@";;
  *) echo "Tipo no soportado: $TARGET" >&2; exit 3;;
esac
