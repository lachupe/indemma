# Rebuilding the leaf crowns

The [private props library](store-and-machine.md#the-library-and-the-release-set-assetspy) holds
`assets/props/leaf-crown-sources/inputs.zip`. It contains the authored near and middle geometry
for 18 trees, the extra distant packets for elm and fir, and the atlas PNGs beside the near packets.
The separate `authoring.zip` preserves the authoring scripts for reference. Rebuilding the game
resources uses only `inputs.zip` and the matching checkout with its original tree kits.

## Prepare a build

Use a library checkout at the desired revision on the test machine. If needed, use
`tools/store.sh pull --library` to obtain the pinned library. Run from the checkout root in Bash.
Choose a fresh extraction directory so an old optional distant packet cannot change the build.

```bash
set -e
archive=assets/props/leaf-crown-sources/inputs.zip
dir=$(mktemp -d ../storage/leaf-crowns.XXXXXXXX)
python3 -m zipfile -e "$archive" "$dir"
keys=$(python3 tools/leaf_crown_sources.py verify "$dir")
python3 tools/leaf_crowns.py prepare "$dir" $keys
```

The archive's `recipe.json` lists the ordered keys and SHA-256 digest of every input.
Verification checks these digests and prints the keys. Preparation reads the original model and
LOD paths from `data/props/imported_pieces.json`. It writes `crowns-build.json` under the new
directory and installs the shared atlases and import settings in `assets/props/leaf-crowns/`.
Keep the library's existing import sidecars to preserve their UIDs and setting order.

After the required reviews, import and build in that checkout using the same shell.

```bash
./run.sh --headless --import
./run.sh --headless --script tools/build_leaf_crowns.gd -- "$(realpath "$dir/crowns-build.json")"
python3 tools/texture_imports.py check --only=assets/props/leaf-crowns
python3 tools/leaf_crowns.py record "$dir"
```

Inspect the generated resources and provenance changes before updating the store. Only the game
resources under `leaf-crowns/` belong in the release set. Keep both source archives private and
outside `data/release/props.txt`.

## Preserve a revised set

After preparing the complete selection, package the exact manifest used by the build. The output
must be a new file.

```bash
python3 tools/leaf_crown_sources.py pack "$dir/crowns-build.json" "$dir/inputs.zip"
```

The packer reads through symlinks and keeps the selected bytes under their canonical input names.
This preserves the revised elm, birch and poplar middle levels. File order and timestamps are fixed.
Use the same Python and zlib versions for byte comparisons. A rebuild from unchanged inputs should
match the original ZIP. The build manifest contains local absolute paths, so compare those files
after substituting the extraction directory. Preserve the new archive through the normal private
props store workflow. Keep raw sources and model data out of public Git.
