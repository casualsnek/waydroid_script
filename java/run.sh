#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
[ -f build/ProjectInfo.jar ] || ./build.sh
java -jar build/ProjectInfo.jar "$@"
