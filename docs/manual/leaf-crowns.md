---
status: current
checked: 2026-12-28
---
# Rebuilding the leaf crowns

The [private props library](store-and-machine.md#the-library-and-the-release-set-assetspy) holds
`assets/props/leaf-crown-sources/inputs.zip`. It contains the authored near, middle and distant geometry
for 18 trees and the atlas PNGs beside the near packets.
The separate `authoring.zip` preserves the authoring scripts for reference. Rebuilding the game
resources uses only `inputs.zip` and the matching checkout with its original tree kits.

## Prepare a build

Use a library checkout at the desired revision on the test machine. If needed, use
`tools/store.sh pull --library` to obtain the pinned library. Run from the checkout root in Bash.
Choose a fresh extraction directory for the complete set of authored levels.

```bash
set -e
archive=assets/props/leaf-crown-sources/inputs.zip
source tools/machine.sh
dir=$(mktemp -d "$SCRATCH/leaf-crowns.XXXXXXXX")
python3 -m zipfile -e "$archive" "$dir"
keys=$(python3 tools/leaf_crown_sources.py verify "$dir")
python3 tools/leaf_crowns.py prepare "$dir" $keys
```

The archive's `recipe.json` lists the ordered keys and SHA-256 digest of every input.
Verification checks these digests and prints the keys. Preparation reads the original model and
LOD paths from `data/props/imported_pieces.json`. It writes `crowns-build.json` under the new
directory and installs the shared atlases and import settings in `assets/props/leaf-crowns/`.
Keep the library's existing import sidecars to preserve their UIDs and setting order.

Preparation also decides the middle wood of each tree (`middle_wood`). It measures how far the authored
middle wood lies from the near wood (`tools/level_error.py`, the measure the hobbit houses use). Where that
is more than a pixel on a tree 200 pixels high, or any place of the near wood is more than two pixels away,
`tools/wood_levels.py` draws the middle wood from the near
wood instead, with the fewest triangles that meet both limits, so each tree gets its own count. The first limit holds for
95 percent of the surface; the second keeps the top of the trunk and the thin twigs, which have too little
surface to count in the first. The 200 pixels are the first of `NatureMeshes.LEVEL_PIXELS`. The bark
of each triangle comes from one piece of the near bark sheet, so no triangle runs over a seam. The authored
packet stays as it is. The chosen wood is in `KEY_wood.json` beside the manifest, its error in metres in the
manifest. Preparation prints both, and takes about three minutes for all trees.

Preparation prints how many wood faces of each near packet are thin sheets. The authoring scripts take
every connected component over 100 triangles as wood, so leaves welded to a bough are saved in the wood
surface, where they stay hanging when the crown opens. Move them to the leaves before the build, then
prepare again and look at the result:

```bash
python3 tools/leaf_sheets.py move "$dir/model/oak.json" "$dir/oak-moved.json"
mv "$dir/oak-moved.json" "$dir/model/oak.json"
python3 tools/leaf_crowns.py prepare "$dir" oak
```

A moved face keeps its place, size and normals. It is drawn on the atlas's white swatch, as the twigs are,
with its old bark sheet colour as vertex colour. The packet's `before` part keeps the original tree.
The oak's near packet is corrected (MAPEDIT.1536). The other trees are not: run
`python3 tools/leaf_sheets.py count PACKET...` for their numbers. Check any new tree
with `count`. Before keeping a `move`, look at a picture of the open crown: on other trees it may take real twigs too.

After the required reviews, import and build in that checkout using the same shell.

```bash
./run.sh --headless --import
./run.sh --headless --script tools/build_leaf_crowns.gd -- "$(realpath "$dir/crowns-build.json")"
python3 tools/texture_imports.py check --only=assets/props/leaf-crowns
python3 tools/leaf_crowns.py record "$dir"
```

The build writes the error into the crown (`wood_error`). The game changes the wood to its middle level once
that error is under a pixel, or under six pixels with near props detail. The leaves, and the distant level of
both, change at the sizes in `NatureMeshes.LEVEL_PIXELS`. A crown without a usable error is not drawn: the
tree keeps its original model. The build saves each crown as a new file and moves it into place, so a file
that is hard-linked into other checkouts stays as it is there.

Inspect the generated resources and provenance changes before updating the store. Only the game
resources under `leaf-crowns/` belong in the release set. Keep both source archives private and
outside `data/release/props.txt`.

After recording provenance, check the exact files and run the tree smoke tests. Push only the
props pack and add the runtime folder to the release set.

```bash
tools/store.sh push --only=props -m "Update tree crown levels and private build inputs"
python3 tools/assets.py add assets/props/leaf-crowns/*.{res,png}
python3 tools/asset_census.py check
tools/store.sh provenance
git diff -- data/store.json data/release/props.txt data/asset-provenance.json
```

Commit these three files with the runtime change. Check that the release includes every
tree resource and its atlas with import settings. Neither archive belongs in the release.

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
