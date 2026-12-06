#!/usr/bin/env bash
set -euo pipefail
usage="usage: tools/release/macapp/godot.sh <editor_dir> <templates_dir>"
[[ $# == 2 ]] || { echo "$usage" >&2; exit 2; }
editor="$1" templates="$2"
version="$(python3 "$(dirname "$0")/launcher_app.py" templates | sed -E 's|.*/([0-9.]+)\.stable$|\1|')"
release="https://github.com/godotengine/godot/releases/download/$version-stable"
if [[ ! -x "$editor/Godot.app/Contents/MacOS/Godot" ]]; then
  mkdir -p "$editor"
  curl -fsSL -o "$editor/godot.zip" "$release/Godot_v$version-stable_macos.universal.zip"
  (cd "$editor" && unzip -q godot.zip && rm godot.zip)
fi
if [[ ! -s "$templates/macos.zip" ]]; then
  mkdir -p "$templates"
  curl -fsSL -o "$templates/all.tpz" "$release/Godot_v${version}-stable_export_templates.tpz"
  unzip -q -j "$templates/all.tpz" templates/macos.zip -d "$templates"
  rm "$templates/all.tpz"
fi
installed="$(python3 "$(dirname "$0")/launcher_app.py" templates)"
mkdir -p "$installed"
cp "$templates/macos.zip" "$installed/"
echo "$version.stable" > "$installed/version.txt"
arch -x86_64 /usr/bin/true 2> /dev/null || sudo softwareupdate --install-rosetta --agree-to-license > /dev/null
echo "$editor/Godot.app/Contents/MacOS/Godot"
