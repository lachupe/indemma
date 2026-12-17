#!/usr/bin/env python3
"""Packs the house lab's surface layers (assets/house_materials/README.md) into two layered pictures.

Usage: python3 -I assets/house_materials/pack_house_materials.py <out folder> <downloads folder> [<downloads folder> ...]
The layers and their order come from tools/house_lab/materials.json; each id is looked for in each downloads folder in turn.
Writes house_albedo_height.webp (rgb colour, a height) and house_normal_rough.webp (rg NormalGL x, y; b ambient occlusion;
a roughness), lossy WebP at quality 92, COLUMNS layers a row, SIZE x SIZE each. A missing channel gets a flat one.
"""
import json
import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
TABLE = os.path.join(HERE, "..", "..", "tools", "house_lab", "materials.json")


def channel(folders, ident, suffix, mode, size, flat):
    paths = [os.path.join(folder, ident, "%s_1K-JPG_%s.jpg" % (ident, suffix)) for folder in folders]
    path = next((p for p in paths if os.path.exists(p)), None)
    if path is None:
        if flat is None:
            raise SystemExit("missing %s %s in %s" % (ident, suffix, folders))
        return Image.new(mode, (size, size), flat)
    return Image.open(path).convert(mode).resize((size, size), Image.LANCZOS)


def grid(layers, columns):
    return np.vstack([np.hstack(layers[i:i + columns]) for i in range(0, len(layers), columns)])


def main():
    out, source = sys.argv[1], sys.argv[2:]
    with open(TABLE, encoding="utf-8") as f:
        table = json.load(f)
    pack = table["pack"]
    size, columns = int(pack["size"]), int(pack["columns"])
    albedo, normals = [], []
    for layer in table["layers"]:
        ident = layer["id"]
        colour = np.asarray(channel(source, ident, "Color", "RGB", size, None))
        height = np.asarray(channel(source, ident, "Displacement", "L", size, 128))
        normal = np.asarray(channel(source, ident, "NormalGL", "RGB", size, (128, 128, 255)))
        occlusion = np.asarray(channel(source, ident, "AmbientOcclusion", "L", size, 255))
        rough = np.asarray(channel(source, ident, "Roughness", "L", size, 200))
        albedo.append(np.dstack([colour, height]))
        normals.append(np.dstack([normal[:, :, 0], normal[:, :, 1], occlusion, rough]))
        mean = colour.reshape(-1, 3).mean(0) / 255.0
        print("%-18s mean %.3f %.3f %.3f  rough %.2f" % (ident, mean[0], mean[1], mean[2], rough.mean() / 255.0))
    for name, layers in ((pack["albedo"], albedo), (pack["normals"], normals)):
        tmp = os.path.join(out, name + ".new")
        Image.fromarray(grid(layers, columns).astype(np.uint8), "RGBA").save(tmp, format="WEBP", quality=92, method=6)
        os.replace(tmp, os.path.join(out, name))


if __name__ == "__main__":
    main()
