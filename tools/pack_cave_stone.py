#!/usr/bin/env python3
"""The cave shell's stone pictures (B9; the user, 2026-11-30: the CC0 picks, "use, implement"; FEAT.453 B, earth and mud): ambientCG Ice001
("ice"), Rock050 ("hewn": rock cut by hand), Ground103 ("earth") and Ground051 ("mud"), packed as the land's mountain rock is
(assets/mountain/README.md), into the store's mountain pack:

    <stone>_albedo_height.png   rgb the colour as authored (sRGB), a the displacement (its height)
    <stone>_normals.png         rg the NormalGL's x and y (z rebuilt in the shader), b 128, a 255

Read by RockMass.STONE_MAPS (src/runtime/rooms/rock_mass.gd) into the cave shell's texture arrays, a slice a surface (CaveShellDraw.stone_arrays();
each point's surface from bake/cave_shell/tone.py layers_at(), FEAT.453).
The sources are the 1K-JPG downloads kept in keep/ (PROVENANCE.md beside them); nothing is resized or changed but the channels.

    python3 tools/pack_cave_stone.py [--src KEEP_FOLDER] [--out assets/mountain]
"""
from __future__ import annotations

import argparse
import os
import sys

from PIL import Image

# stone -> (the download folder under keep/, the asset's folder, its id). FEAT.453 B: Ground103 for packed earth, Ground051 for mud and clay.
STONES = {"ice": ("downloads/cc0-ice-hewn-2026-11-30", "ambientcg-Ice001", "Ice001"),
          "hewn": ("downloads/cc0-ice-hewn-2026-11-30", "ambientcg-Rock050", "Rock050"),
          "earth": ("downloads/cc0-cave-earth-2026-12-01", "ambientcg-Ground103", "Ground103"),
          "mud": ("downloads/cc0-cave-earth-2026-12-01", "ambientcg-Ground051", "Ground051")}


def default_src():
    """keep/, where every stone's download folder lies (STONES)."""
    sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    from bake import paths
    return paths.keep()


def pack(src, out):
    os.makedirs(out, exist_ok=True)
    made = []
    for stone, (download, folder, asset) in STONES.items():
        base = os.path.join(src, download, folder, asset + "_1K-JPG_")
        colour = Image.open(base + "Color.jpg").convert("RGB")
        height = Image.open(base + "Displacement.jpg").convert("L").resize(colour.size, Image.LANCZOS)
        r, g, b = colour.split()
        albedo = os.path.join(out, stone + "_albedo_height.png")
        Image.merge("RGBA", (r, g, b, height)).save(albedo, optimize=True)
        normal = Image.open(base + "NormalGL.jpg").convert("RGB").resize(colour.size, Image.LANCZOS)
        nx, ny, _ = normal.split()
        normals = os.path.join(out, stone + "_normals.png")
        Image.merge("RGBA", (nx, ny, Image.new("L", colour.size, 128), Image.new("L", colour.size, 255))).save(normals, optimize=True)
        made += [albedo, normals]
    return made


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--src", default=None, help="keep/, which holds each stone's download folder (default: the machine's keep/)")
    ap.add_argument("--out", default=os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "mountain"))
    args = ap.parse_args(argv)
    for path in pack(args.src or default_src(), args.out):
        print("wrote", path, os.path.getsize(path), "bytes")
    return 0


if __name__ == "__main__":
    sys.exit(main())
