#!/usr/bin/env python3
"""Packs the ground textures (assets/ground/README.md) from the ambientCG downloads into two layered pictures.

Usage: python3 -I assets/ground/pack_ground.py <out folder> <downloads folder> [<downloads folder> ...]
  <downloads folder>: the unpacked 1K-JPG sets, one folder per id (../assets/downloads/ambientcg-ground-2026-10-22/,
  ../assets/downloads/ambientcg-ground2-2026-10-22/, ambientcg-mountain-2026-10-21/, ambientcg-cover-2026-11-15/); each id is looked
  for in each in turn. Run from the repository root (the two repo-held pictures below are read from it).
Writes ground_albedo_height.webp (rgb colour as authored, a height) and ground_normals.webp (rg the NormalGL x, y; b the
ambient occlusion; a 255), lossy WebP at quality 92, the layers in LAYERS' order -- the order bake/cover_codecs.py LAYERS and
ground_surface.gdshaderinc's GS_* constants name -- stacked in COLUMNS columns, row by row (a WebP is at most 16383 px a side;
the importer's slices/horizontal=COLUMNS, slices/vertical=LAYERS/COLUMNS cuts them back in the same order), SIZE x SIZE each.
A set without a Displacement or AmbientOcclusion picture gets a flat one. The last layer is a spare (flat grey, no picture).
Prints each layer's mean colour (bake/cover_codecs.py LAYER_MEAN, generated into the shaders).
"""
import os
import sys

import numpy as np
from PIL import Image

LAYERS = ["Grass004", "Grass001", "Grass003", "Ground037", "Ground023", "ScatteredLeaves009",
          "Ground103", "Ground079S", "Ground106", "Ground054", "Ground068", "Ground086",
          "Rock030", "Gravel040", "Ground048", "Rock029", "Granite002A", "Rock051", "Rock035", "PavingStones128", "PavingStones046",
          "Tiles038", "Marble012", "Planks029L", "ElvenPaving", "Rock060", "ThatchedRoof001A", None]
COLUMNS = 2
SIZE = 1024
# sets that are not an ambientCG download: id -> (colour picture, NormalGL picture or None for a flat one), from the repository root
OWN = {"Planks029L": ("assets/props/ambientcg-planks/weathered_deck_planks_albedo.jpg", "assets/props/ambientcg-planks/weathered_deck_planks_normal.jpg"),
       "ElvenPaving": ("assets/elven_floors/paving.jpg", None)}


def channel(folders, ident, suffix, mode, flat=None):
    if ident in OWN:
        path = {"Color": OWN[ident][0], "NormalGL": OWN[ident][1]}.get(suffix)
        paths = [path] if path else []
    else:
        paths = [os.path.join(folder, ident, "%s_1K-JPG_%s.jpg" % (ident or "spare", suffix)) for folder in folders]
    path = next((p for p in paths if os.path.exists(p)), None)
    if path is None:
        if flat is None:
            raise SystemExit("missing %s %s in %s" % (ident or "spare", suffix, folders))
        return Image.new(mode, (SIZE, SIZE), flat)
    return Image.open(path).convert(mode).resize((SIZE, SIZE), Image.LANCZOS)


def grid(layers):
    rows = [np.hstack(layers[i:i + COLUMNS]) for i in range(0, len(layers), COLUMNS)]
    return np.vstack(rows)


def main():
    out, source = sys.argv[1], sys.argv[2:]
    albedo = []
    normals = []
    for ident in LAYERS:
        if ident is None:       # the spare layer: flat grey, a flat normal
            colour, height = np.full((SIZE, SIZE, 3), 128, np.uint8), np.full((SIZE, SIZE), 128, np.uint8)
            normal, occlusion = np.dstack([np.full((SIZE, SIZE), 128, np.uint8)] * 2 + [np.full((SIZE, SIZE), 255, np.uint8)]), np.full((SIZE, SIZE), 255, np.uint8)
        else:
            colour = np.asarray(channel(source, ident, "Color", "RGB"))
            height = np.asarray(channel(source, ident, "Displacement", "L", 128))
            normal = np.asarray(channel(source, ident, "NormalGL", "RGB", (128, 128, 255)))
            occlusion = np.asarray(channel(source, ident, "AmbientOcclusion", "L", 255))
        albedo.append(np.dstack([colour, height]))
        normals.append(np.dstack([normal[:, :, 0], normal[:, :, 1], occlusion, np.full_like(occlusion, 255)]))
        mean = colour.reshape(-1, 3).mean(0) / 255.0
        print("%-20s mean %.3f %.3f %.3f  height mean %.3f" % (ident or "spare", mean[0], mean[1], mean[2], height.mean() / 255.0))
    for name, layers in (("ground_albedo_height.webp", albedo), ("ground_normals.webp", normals)):
        tmp = os.path.join(out, name + ".new")      # a new file, then a rename: the old one may be a hard link into the store checkout
        Image.fromarray(grid(layers).astype(np.uint8), "RGBA").save(tmp, format="WEBP", quality=92, method=6)
        os.replace(tmp, os.path.join(out, name))


if __name__ == "__main__":
    main()
