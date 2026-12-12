#!/usr/bin/env bash
# Espejo estandar gitlab (wrapper seguro hacia scripts/mirror.sh, sin --force).
set -euo pipefail
cd "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
exec bash scripts/mirror.sh --to gitlab "$@"
