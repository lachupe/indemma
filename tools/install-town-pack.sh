#!/usr/bin/env bash
# Takes a fresh download of the town pack this project renders settlements with into assets/emaceart.
#
# It is not in the repository: the licence allows using the assets in a project but not
# redistributing them as files, and a public git remote does exactly that. Since 2026-11-29 it is
# the private store's emaceart pack (FEAT.418): every machine gets it by tools/store.sh pull, and
# this script is only for a new version of the download, followed by an import and
# `tools/store.sh push --only=emaceart`. Without the pack a town is built in dressed stone.
#
# Usage:  tools/install-town-pack.sh [/path/to/SlavicWorldFree]
#
# With no argument it looks where the other packs are kept. Download it first from
# https://store.godotengine.org/asset/emace-art/free-fantasy-medieval-houses-and-props-pack/
# and unpack it anywhere.
set -euo pipefail
cd "$(dirname "$0")/.."
source_dir="${1:-$HOME/mume/assets/emaceart}"
if [[ ! -d "$source_dir/Objects" || ! -f "$source_dir/Textures/EA03_FREE_Slavica.png" ]]; then
  echo "No pack at $source_dir (expected Objects/ and Textures/EA03_FREE_Slavica.png)." >&2
  echo "Download it from the Godot Asset Store, unpack it, and pass the SlavicWorldFree folder." >&2
  exit 1
fi
# Only the models and the textures they ask for: the one palette every object's UVs index
# into, and the grass card texture the two EA03_Plant_Grass_02 models name as a PSD beside
# them (the pack ships it as a PNG; Godot takes the PNG under the same name, and without it
# the import logs "Can't open file ... Grass_Texture.psd" twice). The demo scenes and
# prefab compositions reference paths at the pack's own project root and would not
# resolve here anyway.
rm -rf assets/emaceart
mkdir -p assets/emaceart/models
cp "$source_dir"/Objects/*.fbx assets/emaceart/models/
cp "$source_dir/Textures/EA03_FREE_Slavica.png" assets/emaceart/
cp "$source_dir/Textures/Grass_Texture.png" assets/emaceart/models/
cp "$source_dir/LICENSE.txt" assets/emaceart/
echo "Installed $(ls assets/emaceart/models | wc -l) models into assets/emaceart."
echo "Run the project once so Godot imports them, then: tools/store.sh push --only=emaceart"
