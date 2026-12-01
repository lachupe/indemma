#!/usr/bin/env bash
# Builds the bands' bodies in C++ (native/band_body/, the native-bands experiment of 2026-10-09) into
# native/bin/libband_body.so, which native/band_body.gdextension loads. Release, at most four jobs (the ThinkPad shut
# down under heavy load), at NICE (machine.conf):
#
#   tools/build_native.sh [--clean] [--only=band_body|gag_index|mumecore_godot]
#
# Needs g++ and cmake; godot-cpp 10.0.0-stable (its API JSON for 4.7 equals the one 4.7.2 dumps) is cloned into
# native/godot-cpp from github.com/godotengine/godot-cpp on the first run, or taken from GODOT_CPP_DIR. The libraries
# are not in the repository (S1, 2026-10-21): each build is kept in a cache in the git common dir under its sources'
# key (tools/native_libs.py save, below), and tools/worktree_setup.sh (tools/native_libs.py) puts the cached one in
# native/bin; a checkout without one uses the GDScript fallback. Build again after changing native/band_body/src or
# native/gags/src (the Gag matcher, libgag_index.so, built into native/build-gags).
#
# mumecore_godot (native/mumecore_godot/, ADRs 0170 and 0188, libmumecore_godot.so, built into native/build-mumecore)
# links mumecore, MMapper's core, from the indemma-libs checkout INDEMMA_LIBS_DIR (default: indemma-libs beside the main
# checkout; tools/native_libs.py libs-dir) and needs Qt 6 Core's development files (CMAKE_PREFIX_PATH where they are not
# the system's). Without that checkout it is skipped with a line, never a failure: the game runs without it. It is built
# only with --only=mumecore_godot or when the checkout is there.
set -euo pipefail
cd "$(dirname "$0")/.."
source tools/machine.sh   # the machine's settings: NICE, SCRATCH (TMPDIR), GATE_JOBS (tools/machine.sh)
root="$PWD"
cpp="${GODOT_CPP_DIR:-$root/native/godot-cpp}"
if [[ ! -f "$cpp/CMakeLists.txt" ]]; then
  git clone --depth 1 --branch 10.0.0-stable https://github.com/godotengine/godot-cpp "$cpp"
fi
# Godot's importer leaves the sources alone.
touch "$cpp/.gdignore"
# Each library: its sources' folder under native/, its build folder, the library it writes. The Gag matcher
# (native/gags/, FEAT.34) builds beside the bands' bodies; `--only=band_body|gag_index` builds one.
only=""
for arg in "$@"; do [[ "$arg" == --only=* ]] && only="${arg#--only=}"; done
libs_dir="$(python3 "$root/tools/native_libs.py" libs-dir)"
for spec in "band_body:band_body:build" "gags:gag_index:build-gags" "mumecore_godot:mumecore_godot:build-mumecore"; do
  IFS=: read -r src name dir <<<"$spec"
  [[ -n "$only" && "$only" != "$name" ]] && continue
  extra=()
  if [[ "$name" == mumecore_godot ]]; then
    if [[ ! -f "$libs_dir/mumecore/src/core/MumeCore.h" ]]; then
      echo "build_native: no indemma-libs at $libs_dir (INDEMMA_LIBS_DIR): libmumecore_godot.so is not built"
      [[ "$only" == mumecore_godot ]] && exit 1
      continue
    fi
    extra=("-DINDEMMA_LIBS_DIR=$libs_dir")
  fi
  build="$root/native/$dir"
  [[ "${1:-}" == "--clean" ]] && rm -rf "$build"
  touch "$root/native/$src/.gdignore"
  mkdir -p "$build"
  touch "$build/.gdignore"
  nice -n "$NICE" cmake -S "$root/native/$src" -B "$build" -DCMAKE_BUILD_TYPE=Release -DGODOT_CPP_DIR="$cpp" "${extra[@]}" \
    "-DMUME_PARITY_FLAGS=$(python3 "$root/tools/native_cache.py" flags)" > "$build/configure.log"
  nice -n "$NICE" cmake --build "$build" --config Release -j4
  strip --strip-unneeded "$root/native/bin/lib$name.so"
  ls -l "$root/native/bin/lib$name.so"
  python3 "$root/tools/native_libs.py" save --only="$name"
done
