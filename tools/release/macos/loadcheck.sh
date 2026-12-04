#!/usr/bin/env bash
# Loads the macOS release libraries in a headless Godot (FEAT.426): a throwaway project holding the game's three
# .gdextension files and the dylibs; a SceneTree script checks each class the libraries register exists and makes one of
# each. --arch=x86_64 runs Godot's Intel half under Rosetta 2, so the libraries' x86_64 halves load too.
#
#   tools/release/macos/loadcheck.sh [--arch=arm64|x86_64] <godot_binary> <libs_dir>
#
# Godot: the official 4.7.2 macOS editor (universal; it allows unsigned extensions); CI's macos job downloads it.
set -euo pipefail
cd "$(dirname "$0")/../../.."
source tools/machine.sh
usage="usage: tools/release/macos/loadcheck.sh [--arch=arm64|x86_64] <godot_binary> <libs_dir>"
arch="" godot="" libs=""
for argument in "$@"; do
  case "$argument" in
    --arch=arm64|--arch=x86_64) arch="${argument#--arch=}" ;;
    -*) echo "$usage" >&2; exit 2 ;;
    *) if [[ -z "$godot" ]]; then godot="$argument"; elif [[ -z "$libs" ]]; then libs="$argument"
       else echo "$usage" >&2; exit 2; fi ;;
  esac
done
[[ -n "$godot" && -n "$libs" ]] || { echo "$usage" >&2; exit 2; }
arch="${arch:-$(uname -m)}"
project="$(mktemp -d "$SCRATCH/loadcheck.XXXXXX")"
trap 'rm -rf "$project"' EXIT
mkdir -p "$project/native/bin" "$project/.godot"
cp native/band_body.gdextension native/gag_index.gdextension native/mumecore_godot.gdextension "$project/native/"
cp "$libs"/lib*.dylib "$project/native/bin/"
printf 'config_version=5\n\n[application]\n\nconfig/name="loadcheck"\n' > "$project/project.godot"
printf 'res://native/band_body.gdextension\nres://native/gag_index.gdextension\nres://native/mumecore_godot.gdextension\n' \
  > "$project/.godot/extension_list.cfg"
cat > "$project/check.gd" <<'GD'
extends SceneTree

func _initialize() -> void:
	var missing: Array[String] = []
	for name: String in ["NativeBands", "NativeGagIndex", "MumeCoreGodot", "TtLanguage"]:
		if not ClassDB.class_exists(name):
			missing.append(name)
			continue
		var made: Object = ClassDB.instantiate(name)
		if made == null:
			missing.append(name + " (not made)")
		elif not (made is RefCounted):
			made.free()
	print("LOADCHECK %s %s" % [Engine.get_architecture_name(), "ok" if missing.is_empty() else "missing " + ", ".join(missing)])
	quit(0 if missing.is_empty() else 1)
GD
log="$project/godot.log"
status=0
arch -"$arch" "$godot" --headless --path "$project" --script res://check.gd > "$log" 2>&1 || status=$?
grep -E 'LOADCHECK|ERROR|error|dlopen|Can.t open' "$log" >&2 || tail -20 "$log" >&2
grep -q "^LOADCHECK $arch ok" "$log" || { echo "loadcheck.sh: the libraries did not load in Godot ($arch, exit $status)" >&2; exit 1; }
echo "loadcheck.sh: band_body, gag_index and mumecore_godot load in Godot 4.7.2 ($arch)" >&2
