#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
command -v javac >/dev/null 2>&1 || { echo "ERROR: se necesita javac" >&2; exit 1; }
rm -rf build && mkdir -p build/classes
javac -encoding UTF-8 --release 8 -d build/classes src/*.java
jar --create --file build/ProjectInfo.jar --main-class ProjectInfo -C build/classes .
echo "OK: java/build/ProjectInfo.jar"
