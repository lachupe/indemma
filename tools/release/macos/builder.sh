#!/usr/bin/env bash
# The macOS builder (FEAT.426): on a Mac there is no container, so this folder plays the part the Linux and Windows
# builder images play (tools/release/<platform>/Dockerfile): Qt 6 Core built from source, static and universal
# (arm64;x86_64: ONE build, both halves), godot-cpp, and the glm and immer headers MMapper's core takes from the system.
# tools/release/native.sh --platform=macos builds the libraries against it.
#
#   tools/release/macos/builder.sh [--no-fetch] <dir>
#
# <dir> made under this key already (its key.json): nothing to do. Else the store's copy (native_store.py qt-fetch: the
# draft `ci-native` keeps it as qt-macos-<key16>.tar.gz, CI's store step uploads it), else built here: Qt Core alone is
# about half an hour on GitHub's macos-15 runner (3 cores). The key (native_store.py qt-key) covers Qt's version, the
# pinned Xcode, the deployment target and this file's bytes, so a change to the options below makes a new builder.
#
# Qt: the Linux image's options (no GUI, ICU, glib, D-Bus, OpenSSL; PCRE bundled, zlib the system's) and, as only Core is
# linked (indemma-libs' mumecore, mumetext, mumeproto: Qt6::Core), no other module either. Prefix /opt/qt as on Linux:
# QtCore keeps its configure prefix as a string, so the libraries carry the same text on every machine; the files are
# installed into <dir>/qt (DESTDIR) and Qt's CMake packages are relocatable. -ffile-prefix-map keeps the build folder out
# of the objects (FIX.802: no machine's folder in the bytes).
set -euo pipefail
cd "$(dirname "$0")/../../.."
source tools/machine.sh
usage="usage: tools/release/macos/builder.sh [--no-fetch] <dir>"
dir="" fetch=1
for argument in "$@"; do
  case "$argument" in
    --no-fetch) fetch=0 ;;
    -*) echo "$usage" >&2; exit 2 ;;
    *) [[ -z "$dir" ]] || { echo "$usage" >&2; exit 2; }; dir="$argument" ;;
  esac
done
[[ -n "$dir" ]] || { echo "$usage" >&2; exit 2; }
GODOT_CPP=10.0.0-stable
IMMER=0.8.1
GLM=0.9.9.8
eval "$(python3 tools/release/native_store.py pins)"  # XCODE, QT_VERSION, MACOS_MIN
key="$(python3 tools/release/native_store.py qt-key)"
have="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1])).get("key",""))' "$dir/key.json" 2> /dev/null || true)"
if [[ "$have" == "$key" ]]; then
  echo "builder.sh: the macOS builder is here (${key:0:16})" >&2
  exit 0
fi
if (( fetch )) && python3 tools/release/native_store.py qt-fetch "$dir"; then
  exit 0
fi
[[ "$(uname -s)" == Darwin ]] || { echo "builder.sh: the macOS builder is made on a Mac" >&2; exit 1; }
xcode="$(xcodebuild -version | awk 'NR == 1 {print $2}')"
[[ "$xcode" == "$XCODE" ]] || {
  echo "builder.sh: Xcode $xcode selected, the pin is $XCODE (sudo xcode-select -s /Applications/Xcode_$XCODE.app)" >&2
  exit 1
}
jobs="${JOBS:-$(sysctl -n hw.ncpu)}"
mkdir -p "$(dirname "$dir")"
dir="$(cd "$(dirname "$dir")" && pwd -P)/$(basename "$dir")"
work="$(mktemp -d "$SCRATCH/macos-builder.XXXXXX")"
work="$(cd "$work" && pwd -P)"
trap 'rm -rf "$work"' EXIT
stage="$work/stage"
mkdir -p "$stage/deps/include"
echo "builder.sh: building the macOS builder ${key:0:16} (Qt $QT_VERSION Core, universal; long)" >&2
started=$SECONDS

curl -fsSL "https://download.qt.io/official_releases/qt/${QT_VERSION%.*}/$QT_VERSION/submodules/qtbase-everywhere-src-$QT_VERSION.tar.xz" \
  -o "$work/qtbase.tar.xz"
echo "builder.sh: qtbase-everywhere-src-$QT_VERSION.tar.xz sha256 $(shasum -a 256 "$work/qtbase.tar.xz" | cut -d' ' -f1)" >&2
tar xJf "$work/qtbase.tar.xz" -C "$work"
src="$work/qtbase-everywhere-src-$QT_VERSION"
mkdir -p "$work/qt-build"
(cd "$work/qt-build" && nice -n "$NICE" "$src/configure" -static -release -prefix /opt/qt -nomake examples -nomake tests \
  -no-framework -no-gui -no-widgets -no-dbus -no-icu -no-glib -no-opengl -no-openssl -qt-pcre -system-zlib \
  -no-feature-network -no-feature-sql -no-feature-testlib -no-feature-concurrent -no-feature-xml \
  -- -G Ninja "-DCMAKE_OSX_ARCHITECTURES=arm64;x86_64" "-DCMAKE_OSX_DEPLOYMENT_TARGET=$MACOS_MIN" \
  "-DCMAKE_IGNORE_PREFIX_PATH=/opt/homebrew;/usr/local" \
  "-DCMAKE_C_FLAGS=-ffile-prefix-map=$work=." "-DCMAKE_CXX_FLAGS=-ffile-prefix-map=$work=." > "$work/configure.log" 2>&1) \
  || { tail -60 "$work/configure.log" >&2; exit 1; }
(cd "$work/qt-build" && nice -n "$NICE" cmake --build . --parallel "$jobs" > "$work/build.log" 2>&1) \
  || { grep -B5 -A20 -m3 'error' "$work/build.log" >&2 || tail -60 "$work/build.log" >&2; exit 1; }
(cd "$work/qt-build" && DESTDIR="$work/install" cmake --install . > "$work/install.log" 2>&1) \
  || { tail -40 "$work/install.log" >&2; exit 1; }
mv "$work/install/opt/qt" "$stage/qt"
echo "builder.sh: Qt Core built in $(( (SECONDS - started) / 60 )) min" >&2

git clone -q --depth 1 --branch "$GODOT_CPP" https://github.com/godotengine/godot-cpp "$stage/godot-cpp"
rm -rf "$stage/godot-cpp/.git"
curl -fsSL "https://github.com/arximboldi/immer/archive/v$IMMER.tar.gz" | tar xz -C "$work"
cp -R "$work/immer-$IMMER/immer" "$stage/deps/include/"
curl -fsSL "https://github.com/g-truc/glm/releases/download/$GLM/glm-$GLM.zip" -o "$work/glm.zip"
(cd "$work" && unzip -q glm.zip)
cp -R "$work/glm/glm" "$stage/deps/include/"
lipo -archs "$stage/qt/lib/libQt6Core.a" >&2
printf '{"key": "%s"}\n' "$key" > "$stage/key.json"
rm -rf "$dir"
mv "$stage" "$dir"
echo "builder.sh: the macOS builder is in $dir ($(( (SECONDS - started) / 60 )) min)" >&2
