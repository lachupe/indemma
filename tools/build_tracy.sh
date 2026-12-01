#!/usr/bin/env bash
# The Tracy profiling build (docs/manual/profiling.md): native/tracy/ (MumeTracy, the zones of src/shared/core/prof.gd)
# into native/tracy/bin/libmume_tracy.so, and with --tools Tracy's command-line capture and CSV export. Release with
# symbols, at most four jobs, at NICE (machine.conf). Nothing here is part of the normal build: tools/build_native.sh and
# tools/native_libs.py do not know it, the game loads it only with INDEMMA_TRACY=1.
#
#   tools/build_tracy.sh [--clean]        the extension
#   tools/build_tracy.sh --tools          tracy-capture and tracy-csvexport (once per machine)
#   tools/build_tracy.sh --where          print Tracy's source folder and the tools' folder
#
# Tracy (BSD 3-clause, github.com/wolfpld/tracy) is cloned at TAG into <storage>/tools/tracy-TAG once per machine, shared
# by every worktree. The viewer the user connects with must be the same TAG (the wire protocol changes between versions).
# Needs g++ and cmake; godot-cpp as tools/build_native.sh has it (GODOT_CPP_DIR, else native/godot-cpp, cloned there).
set -euo pipefail
cd "$(dirname "$0")/.."
source tools/machine.sh
TAG="v0.15.0"
root="$PWD"
tracy="${TRACY_DIR:-$(python3 tools/store_paths.py storage)/tools/tracy-$TAG}"
bin="$tracy/bin"
case "${1:-}" in
  --where) echo "tracy source: $tracy"; echo "tracy tools: $bin"; exit 0 ;;
esac
if [[ ! -f "$tracy/public/TracyClient.cpp" ]]; then
  mkdir -p "$(dirname "$tracy")"
  git clone --depth 1 --branch "$TAG" https://github.com/wolfpld/tracy "$tracy"
fi
if [[ "${1:-}" == --tools ]]; then
  # Tracy's own CMake fetches the few libraries it lacks (CPM); arch has capstone, TBB and the rest as packages.
  mkdir -p "$bin"
  for tool in capture csvexport; do
    nice -n "$NICE" cmake -S "$tracy/$tool" -B "$tracy/$tool/build" -DCMAKE_BUILD_TYPE=Release > "$tracy/$tool/configure.log"
    nice -n "$NICE" cmake --build "$tracy/$tool/build" --config Release -j4
    cp "$tracy/$tool/build/tracy-$tool" "$bin/"
  done
  ls -l "$bin"
  exit 0
fi
cpp="${GODOT_CPP_DIR:-$root/native/godot-cpp}"
if [[ ! -f "$cpp/CMakeLists.txt" ]]; then
  git clone --depth 1 --branch 10.0.0-stable https://github.com/godotengine/godot-cpp "$cpp"
fi
touch "$cpp/.gdignore"
build="$root/native/tracy/build"
[[ "${1:-}" == --clean ]] && rm -rf "$build"
mkdir -p "$build"
nice -n "$NICE" cmake -S "$root/native/tracy" -B "$build" -DCMAKE_BUILD_TYPE=Release -DGODOT_CPP_DIR="$cpp" \
  -DTRACY_DIR="$tracy" > "$build/configure.log"
nice -n "$NICE" cmake --build "$build" --config Release -j4
ls -l "$root/native/tracy/bin/libmume_tracy.so"
