#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build/web
touch build/.gdignore
./run.sh --headless --editor --import --quit
./run.sh --headless --export-release Web build/web/index.html
