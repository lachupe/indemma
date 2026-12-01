#!/usr/bin/env python3
"""The cave shell's stone pictures (B9; the user, 2026-11-30: the CC0 picks, "use, implement"; FEAT.453 B, earth and mud): ambientCG Ice001
("ice"), Rock050 ("hewn": rock cut by hand), Ground103 ("earth") and Ground051 ("mud"), packed as the land's mountain rock is
(assets/mountain/README.md), into the store's mountain pack:

    <stone>_albedo_height.png   rgb the colour as authored (sRGB), a the displacement (its height); ice and hewn alone (RockMass.STONE_MAPS)
    <stone>_normals.png         rg the NormalGL's x and y (z rebuilt in the shader), b 128, a 255
    cave_stones_albedo_height.png, cave_stones_normals.png: every cave surface stacked top to bottom, a 1024 slice each in
                                tone.LAYERS' order ("" the land's rock: rock_albedo_height.png, mountain_normals.png, then ice, hewn,
                                earth, mud), imported as texture arrays (2d_array_texture) that the cave shell's shader reads whole
                                (CaveShellDraw.CAVE_STONES; each point's surface from bake/cave_shell/tone.py layers_at(), FEAT.453).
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


# The cave surfaces in the arrays' order: bake/cave_shell/tone.py LAYERS ("" the land's rock), CaveShellDraw.CAVE_STONE_LAYERS.
LAYERS = ("", "ice", "hewn", "earth", "mud")
SINGLES = ("ice", "hewn")       # also written alone: RockMass.STONE_MAPS reads them
LAND_ROCK = ("rock_albedo_height.png", "mountain_normals.png")      # the land's rock, from the store's mountain pack
SLICE = 1024


def maps(src, stone):
    """(albedo_height, normals) of a stone from its download, as RGBA images."""
    download, folder, asset = STONES[stone]
    base = os.path.join(src, download, folder, asset + "_1K-JPG_")
    colour = Image.open(base + "Color.jpg").convert("RGB")
    height = Image.open(base + "Displacement.jpg").convert("L").resize(colour.size, Image.LANCZOS)
    r, g, b = colour.split()
    normal = Image.open(base + "NormalGL.jpg").convert("RGB").resize(colour.size, Image.LANCZOS)
    nx, ny, _ = normal.split()
    return (Image.merge("RGBA", (r, g, b, height)),
            Image.merge("RGBA", (nx, ny, Image.new("L", colour.size, 128), Image.new("L", colour.size, 255))))


def pack(src, out):
    os.makedirs(out, exist_ok=True)
    made = []
    pairs = {}
    for stone in STONES:
        pairs[stone] = maps(src, stone)
        if stone in SINGLES:
            for image, name in zip(pairs[stone], ("_albedo_height.png", "_normals.png")):
                path = os.path.join(out, stone + name)
                image.save(path, optimize=True)
                made.append(path)
    pairs[""] = tuple(Image.open(os.path.join(out, name)).convert("RGBA") for name in LAND_ROCK)
    for i, name in enumerate(("cave_stones_albedo_height.png", "cave_stones_normals.png")):
        strip = Image.new("RGBA", (SLICE, SLICE * len(LAYERS)))
        for k, stone in enumerate(LAYERS):
            image = pairs[stone][i]
            strip.paste(image if image.size == (SLICE, SLICE) else image.resize((SLICE, SLICE), Image.LANCZOS), (0, k * SLICE))
        path = os.path.join(out, name)
        strip.save(path, optimize=True)
        made.append(path)
    return made


def measure(out):
    """{stone: (relief, grain)} of the stacked albedo_height array: the land's rock's mean height step and light-and-dark spread over each
    slice's own, at most 1 (cave_shell_top.gdshader STONE_RELIEF, STONE_GRAIN; FIX.777)."""
    import numpy as np
    image = np.asarray(Image.open(os.path.join(out, "cave_stones_albedo_height.png")).convert("RGBA"), float) / 255.0
    rows = {}
    for k, stone in enumerate(LAYERS):
        part = image[k * SLICE:(k + 1) * SLICE]
        rows[stone or "rock"] = (np.abs(np.diff(part[..., 3], axis=1)).mean(), part[..., :3].mean(-1).std())
    step, spread = rows["rock"]
    return {stone: (round(min(1.0, step / s), 2), round(min(1.0, spread / d), 2)) for stone, (s, d) in rows.items()}


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--src", default=None, help="keep/, which holds each stone's download folder (default: the machine's keep/)")
    ap.add_argument("--out", default=os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "mountain"))
    ap.add_argument("--measure", action="store_true", help="print each surface's relief and grain share (the shader's STONE_RELIEF, STONE_GRAIN)")
    args = ap.parse_args(argv)
    if args.measure:
        for stone, (relief, grain) in measure(args.out).items():
            print("%-6s relief %.2f grain %.2f" % (stone, relief, grain))
        return 0
    for path in pack(args.src or default_src(), args.out):
        print("wrote", path, os.path.getsize(path), "bytes")
    return 0


if __name__ == "__main__":
    sys.exit(main())
