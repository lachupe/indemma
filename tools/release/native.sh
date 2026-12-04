#!/usr/bin/env bash
# Builds the release's native libraries in a container (FEAT.418): band_body, gag_index and mumecore_godot, the last with
# Qt 6 Core linked in statically, so the release ships no Qt file. The libraries a checkout uses (tools/build_native.sh,
# native/bin) are the host's and stay as they are.
#
#   tools/release/native.sh [--platform=linux|windows|macos] [--no-fetch] <out_dir>
#
# First it asks the store (tools/release/native_store.py, FEAT.425): the draft `ci-native` of the game repository keeps
# CI's finished libraries under a key of the builder image's registry digest, indemma-libs' commit and the native sources;
# when this checkout's key is stored, the tarball is fetched, its sums and key checked, and nothing is built. --no-fetch
# (CI's build step) or no match (uncommitted sources, a builder image not pulled from the registry, no gh) builds.
#
# linux (the default; tools/release/linux/Dockerfile, ADR 0182): libband_body.so, libgag_index.so and libmumecore_godot.so
#   in the Ubuntu 22.04 builder, all three with libstdc++ inside, so a player needs glibc 2.35 or newer and nothing else.
# windows (tools/release/windows/Dockerfile, ADR 0189): band_body.dll, gag_index.dll and mumecore_godot.dll cross-compiled
#   with MinGW-w64, libgcc, libstdc++ and winpthread linked statically (no MinGW runtime DLL ships). Each DLL's imports
#   are checked with objdump; a DLL that still imports Qt or a MinGW runtime is refused. loadcheck.exe, built beside
#   them, LoadLibrary()s each DLL and looks up its entry symbol; it runs under wine when wine is installed.
#
# macos (FEAT.426; on a Mac: CI's macos job): libband_body.dylib, libgag_index.dylib and libmumecore_godot.dylib, each ONE
#   universal file (arm64 and x86_64), Qt 6 Core linked in statically, built against the macOS builder folder
#   (tools/release/macos/builder.sh: static universal Qt Core, godot-cpp, glm, immer; fetched from the store or built),
#   stripped and ad-hoc signed. Only the system's libraries are loaded and only the entry symbol is exported (checked by
#   native_store.py check, which reads Mach-O itself, so the test machine checks a fetched copy too). Elsewhere than on a
#   Mac only the store's copy can be had.
# The image is pulled from the registry (ghcr.io/lachupe/indemma-builder:<platform>-qt6.12.0, tools/release/push_builders.sh)
# when it is not here, else built: the build (it compiles Qt Core: half an hour or more at JOBS, 4 unless set; the Windows
# image builds a host and a MinGW Qt, about twice that). The sources are mounted read-only and copied inside, so
# nothing in the checkout is written; MMapper's core is indemma-libs' mumecore, INDEMMA_LIBS_DIR (tools/native_libs.py libs-dir). The build
# runs at NICE inside the container.
set -euo pipefail
cd "$(dirname "$0")/../.."
source tools/machine.sh
usage="usage: tools/release/native.sh [--platform=linux|windows|macos] [--no-fetch] <out_dir>"
platform=linux out="" fetch=1
for argument in "$@"; do
  case "$argument" in
    --platform=linux|--platform=windows|--platform=macos) platform="${argument#--platform=}" ;;
    --no-fetch) fetch=0 ;;
    -*) echo "$usage" >&2; exit 2 ;;
    *) [[ -z "$out" ]] || { echo "$usage" >&2; exit 2; }; out="$argument" ;;
  esac
done
[[ -n "$out" ]] || { echo "$usage" >&2; exit 2; }
mkdir -p "$out"
out="$(cd "$out" && pwd)"
image="indemma-$platform-builder:qt6.12.0"
libs_dir="$(python3 tools/native_libs.py libs-dir)"
[[ -f "$libs_dir/mumecore/src/core/MumeCore.h" ]] || { echo "native.sh: no indemma-libs at $libs_dir" >&2; exit 1; }
if (( fetch )) && python3 tools/release/native_store.py fetch --platform="$platform" --libs-dir="$libs_dir" "$out"; then
  python3 tools/release/native_store.py check --platform="$platform" "$out"
  exit 0
fi
if [[ "$platform" == macos ]]; then
  [[ "$(uname -s)" == Darwin ]] || {
    echo "native.sh: no macOS libraries stored for this checkout's key, and they are built only on a Mac (CI's macos job)" >&2
    exit 1
  }
  builder="${INDEMMA_MACOS_BUILDER:-$SCRATCH/macos-builder}"
  tools/release/macos/builder.sh "$builder"
  builder="$(cd "$builder" && pwd -P)"
  eval "$(python3 tools/release/native_store.py pins)"  # XCODE, QT_VERSION, MACOS_MIN
  xcode="$(xcodebuild -version | awk 'NR == 1 {print $2}')"
  [[ "$xcode" == "$XCODE" ]] || { echo "native.sh: Xcode $xcode selected, the pin is $XCODE" >&2; exit 1; }
  flags="$(python3 tools/native_cache.py flags)"
  libs_dir="$(cd "$libs_dir" && pwd -P)"
  work="$(mktemp -d "$SCRATCH/native-macos.XXXXXX")"
  work="$(cd "$work" && pwd -P)"
  trap 'rm -rf "$work"' EXIT
  mkdir -p "$work/native/bin"
  # Same bytes on every Mac (FIX.802): no folder of this machine in the objects (godot-cpp's error macros keep __FILE__),
  # no time (SOURCE_DATE_EPOCH, rcc's QT_RCC_SOURCE_DATE_OVERRIDE, ZERO_AR_DATE for the static archives' members).
  prefix_map="-ffile-prefix-map=$work=. -ffile-prefix-map=$libs_dir=indemma-libs -ffile-prefix-map=$builder=builder"
  for spec in band_body:band_body gags:gag_index mumecore_godot:mumecore_godot; do
    src="${spec%%:*}" name="${spec##*:}"
    cp -R "native/$src" "$work/native/"
    extra=()
    [[ "$name" == mumecore_godot ]] && extra=("-DINDEMMA_LIBS_DIR=$libs_dir")
    SOURCE_DATE_EPOCH=0 QT_RCC_SOURCE_DATE_OVERRIDE=1 ZERO_AR_DATE=1 nice -n "$NICE" cmake -S "$work/native/$src" \
      -B "$work/build-$name" -G Ninja -DCMAKE_BUILD_TYPE=Release "-DGODOT_CPP_DIR=$builder/godot-cpp" \
      "-DMUME_PARITY_FLAGS=$flags" ${extra[@]+"${extra[@]}"} "-DCMAKE_PREFIX_PATH=$builder/qt;$builder/deps" \
      "-DCMAKE_IGNORE_PREFIX_PATH=/opt/homebrew;/usr/local" "-DCMAKE_OSX_ARCHITECTURES=arm64;x86_64" \
      "-DCMAKE_OSX_DEPLOYMENT_TARGET=$MACOS_MIN" -DCMAKE_SKIP_BUILD_RPATH=ON \
      "-DCMAKE_C_FLAGS=$prefix_map" "-DCMAKE_CXX_FLAGS=$prefix_map" > "$out/configure-$name.log" 2>&1 \
      || { tail -40 "$out/configure-$name.log" >&2; exit 1; }
    SOURCE_DATE_EPOCH=0 QT_RCC_SOURCE_DATE_OVERRIDE=1 ZERO_AR_DATE=1 nice -n "$NICE" \
      cmake --build "$work/build-$name" --parallel "${JOBS:-4}" > "$out/build-$name.log" 2>&1 \
      || { grep -B3 -A12 -m5 'error' "$out/build-$name.log" >&2 || tail -40 "$out/build-$name.log" >&2; exit 1; }
    lib="$work/native/bin/lib$name.dylib"
    # strip drops the linker's signature; the ad-hoc one (no identity, no time) is what an arm64 Mac needs to load it.
    strip -S -x "$lib"
    codesign --force --sign - "$lib"
    cp "$lib" "$out/"
  done
  for lib in "$out"/lib*.dylib; do
    echo "native.sh: $(basename "$lib") $(( $(wc -c < "$lib") / 1024 )) KB, $(lipo -archs "$lib"), loads" \
      "$(otool -L -arch arm64 "$lib" | tail -n +2 | awk '{print $1}' | tr '\n' ' ')" >&2
    codesign --verify --strict "$lib" || { echo "native.sh: $(basename "$lib"): the signature does not verify" >&2; exit 1; }
  done
  python3 tools/release/native_store.py check --platform=macos "$out"
  exit 0
fi
registry="ghcr.io/lachupe/indemma-builder:$platform-qt6.12.0"
if ! docker image inspect "$image" > /dev/null 2>&1 && docker pull -q "$registry" > /dev/null 2>&1; then
  docker tag "$registry" "$image"
fi
old_image="mume3d-$platform-builder:qt6.12.0"  # rename_repos: keep (the image built under the old name)
if ! docker image inspect "$image" > /dev/null 2>&1 && [[ "$old_image" != "$image" ]] \
    && docker image inspect "$old_image" > /dev/null 2>&1; then
  docker tag "$old_image" "$image"
fi
if ! docker image inspect "$image" > /dev/null 2>&1; then
  echo "native.sh: building $image (Qt Core from source; long)" >&2
  docker build --build-arg "JOBS=${JOBS:-4}" -t "$image" "tools/release/$platform" >&2
fi
flags="$(python3 tools/native_cache.py flags)"
# mumecore's build names its commit (git describe); a worktree's git folder lives in the main clone's, so that is
# mounted too, read-only, at the same path.
git_common="$(git -C "$libs_dir" rev-parse --path-format=absolute --git-common-dir)"
if [[ "$platform" == windows ]]; then
  # The two plain libraries take the MinGW toolchain, mumecore_godot Qt's (it chainloads the MinGW one and names the host
  # tools). -static on the link takes libgcc, libstdc++ and winpthread from their static archives (godot-cpp asks for
  # the same). CMake puts a DLL in the runtime folder, so that is native/bin too; the target's "lib" prefix is dropped
  # in the copy, so the DLLs have the names the .gdextension files give.
  # Same bytes from build to build (FIX.802): MinGW's ld and strip write the current time into each DLL's COFF header
  # (and so its checksum), and ld into the export directory, so every build changed all three DLLs and every update
  # fetched them again. --no-insert-timestamp stops the linker's; SOURCE_DATE_EPOCH=0 makes strip (bfd) write 0. A
  # constant, not the commit's time: a DLL keeps its bytes across commits that leave its sources alone. Checked below.
  docker run --rm --user "$(id -u):$(id -g)" -e HOME=/tmp -e "NICE=$NICE" -e "FLAGS=$flags" -e "JOBS=${JOBS:-4}" \
    -e SOURCE_DATE_EPOCH=0 -e QT_RCC_SOURCE_DATE_OVERRIDE=1 \
    -v "$PWD/native:/src/native:ro" -v "$PWD/tools/release/windows:/src/windows:ro" -v "$libs_dir:/src/indemma-libs:ro" \
    -v "$git_common:$git_common:ro" -v "$out:/out" "$image" bash -euo pipefail -c '
      git config --global --add safe.directory "*"
      mkdir -p /tmp/work/native/bin
      for spec in band_body:band_body gags:gag_index mumecore_godot:mumecore_godot; do
        src="${spec%%:*}" name="${spec##*:}"
        cp -r "/src/native/$src" /tmp/work/native/
        extra=(-DCMAKE_TOOLCHAIN_FILE=/opt/mingw-w64-x86_64.cmake)
        [[ "$name" == mumecore_godot ]] && extra=(-DCMAKE_TOOLCHAIN_FILE=/opt/qt/lib/cmake/Qt6/qt.toolchain.cmake \
          -DINDEMMA_LIBS_DIR=/src/indemma-libs -DCMAKE_PREFIX_PATH=/opt/qt)
        nice -n "$NICE" cmake -S "/tmp/work/native/$src" -B "/tmp/work/build-$name" -G Ninja -DCMAKE_BUILD_TYPE=Release \
          -DGODOT_CPP_DIR=/opt/godot-cpp "-DMUME_PARITY_FLAGS=$FLAGS" "${extra[@]}" \
          -DCMAKE_RUNTIME_OUTPUT_DIRECTORY=/tmp/work/native/bin \
          "-DCMAKE_SHARED_LINKER_FLAGS=-static -static-libstdc++ -static-libgcc -Wl,--no-insert-timestamp" > "/out/configure-$name.log"
        nice -n "$NICE" cmake --build "/tmp/work/build-$name" --parallel "$JOBS" > "/out/build-$name.log"
        x86_64-w64-mingw32-strip --strip-unneeded "/tmp/work/native/bin/lib$name.dll"
        cp "/tmp/work/native/bin/lib$name.dll" "/out/$name.dll"
        x86_64-w64-mingw32-objdump -p "/out/$name.dll" | awk "/DLL Name:/ {print \$3}" > "/out/imports-$name.txt"
      done
      x86_64-w64-mingw32-gcc-posix -O2 -static -o /out/loadcheck.exe /src/windows/loadcheck.c'
  for spec in band_body:band_body_init gag_index:gag_index_init mumecore_godot:mumecore_godot_init; do
    name="${spec%%:*}"
    dll="$out/$name.dll"
    imports="$(tr '\n' ' ' < "$out/imports-$name.txt")"
    echo "native.sh: $name.dll $(( $(stat -c %s "$dll") / 1024 )) KB, imports $imports" >&2
    if grep -qiE 'Qt6|libstdc\+\+|libgcc_s|libwinpthread|zlib1' <<<"$imports"; then
      echo "native.sh: $name.dll still imports Qt, zlib or a MinGW runtime" >&2; exit 1
    fi
    # The COFF header's TimeDateStamp (4 bytes, 8 past the "PE" signature whose offset is at 0x3c) must be 0: a time
    # there means a tool stamped the build and the DLL's bytes change with every build (FIX.802).
    pe="$(od -An -tu4 -j60 -N4 "$dll" | tr -d ' ')"
    stamp="$(od -An -tu4 -j$((pe + 8)) -N4 "$dll" | tr -d ' ')"
    (( stamp == 0 )) || { echo "native.sh: $name.dll carries a build time ($stamp): not reproducible" >&2; exit 1; }
  done
  if command -v wine > /dev/null; then
    prefix="$(mktemp -d "${SCRATCH:-/tmp}/wine-loadcheck.XXXXXX")"
    trap 'rm -rf "$prefix" "$prefix.log"' EXIT
    # A fresh prefix of its own, off the screen (no DISPLAY), without wine's Mono and Gecko installers; the prefix's
    # wineserver is stopped afterwards (its first-start setup can linger), so nothing is left running.
    status=0
    (cd "$out" && env -u DISPLAY -u WAYLAND_DISPLAY WINEPREFIX="$prefix" WINEDEBUG=-all WINEDLLOVERRIDES="mscoree,mshtml=" \
      nice -n "$NICE" wine loadcheck.exe band_body.dll band_body_init gag_index.dll gag_index_init \
      mumecore_godot.dll mumecore_godot_init 2> "$prefix.log") >&2 || status=$?
    WINEPREFIX="$prefix" wineserver -k 2> /dev/null || true
    # wine's own messages go to a log, shown only when the check fails (a first-start prefix is noisy).
    (( status == 0 )) || { tail -20 "$prefix.log" >&2; echo "native.sh: a DLL did not load under wine (exit $status)" >&2; exit 1; }
    rm -f "$prefix.log"
  else
    echo "native.sh: no wine here; run loadcheck.exe on Windows to check the DLLs load" >&2
  fi
  python3 tools/release/native_store.py check --platform=windows "$out"
  exit 0
fi
# Qt's rcc writes each resource file's modification time into libmumecore_godot (FIX.802 again: a fresh checkout of
# indemma-libs changed the library's bytes, CI's against the test machine's, 2026-12-04): QT_RCC_SOURCE_DATE_OVERRIDE pins
# it (to 1: rcc reads 0 as "not set" and keeps the file's time).
docker run --rm --user "$(id -u):$(id -g)" -e HOME=/tmp -e "NICE=$NICE" -e "FLAGS=$flags" -e "JOBS=${JOBS:-4}" \
  -e SOURCE_DATE_EPOCH=0 -e QT_RCC_SOURCE_DATE_OVERRIDE=1 \
  -v "$PWD/native:/src/native:ro" -v "$libs_dir:/src/indemma-libs:ro" -v "$git_common:$git_common:ro" -v "$out:/out" "$image" bash -euo pipefail -c '
    git config --global --add safe.directory "*"
    mkdir -p /tmp/work/native/bin
    for spec in band_body:band_body gags:gag_index mumecore_godot:mumecore_godot; do
      src="${spec%%:*}" name="${spec##*:}"
      cp -r "/src/native/$src" /tmp/work/native/
      extra=()
      [[ "$name" == mumecore_godot ]] && extra=(-DINDEMMA_LIBS_DIR=/src/indemma-libs -DCMAKE_PREFIX_PATH=/opt/qt)
      nice -n "$NICE" cmake -S "/tmp/work/native/$src" -B "/tmp/work/build-$name" -G Ninja -DCMAKE_BUILD_TYPE=Release \
        -DGODOT_CPP_DIR=/opt/godot-cpp "-DMUME_PARITY_FLAGS=$FLAGS" "${extra[@]}" \
        "-DCMAKE_SHARED_LINKER_FLAGS=-static-libstdc++ -static-libgcc" > "/out/configure-$name.log"
      nice -n "$NICE" cmake --build "/tmp/work/build-$name" --parallel "$JOBS" > "/out/build-$name.log"
      strip --strip-unneeded "/tmp/work/native/bin/lib$name.so"
      cp "/tmp/work/native/bin/lib$name.so" /out/
    done'
for lib in "$out"/lib*.so; do
  needs="$(objdump -p "$lib" | awk '/NEEDED/ {print $2}' | tr '\n' ' ')"
  glibc="$(objdump -T "$lib" | grep -o 'GLIBC_[0-9.]*' | sort -uV | tail -1)"
  echo "native.sh: $(basename "$lib") $(( $(stat -c %s "$lib") / 1024 )) KB, needs $needs(newest $glibc)" >&2
  if grep -q 'Qt6\|stdc++' <<<"$needs"; then
    echo "native.sh: $(basename "$lib") still needs a shared Qt or libstdc++" >&2; exit 1
  fi
done
python3 tools/release/native_store.py check --platform=linux "$out"
