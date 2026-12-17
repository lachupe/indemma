#!/usr/bin/env python3
"""The cave shell's stone pictures (B9; the user, 2026-11-30: the CC0 picks, "use, implement"; FEAT.453 B, earth and mud): ambientCG Ice001
("ice"), Rock050 ("hewn": rock cut by hand), Ground103 ("earth"), Ground051 ("mud"), Wood062 ("wood": inside a trunk), Bark001 ("bark":
boughs and trunks), a spun web drawn here (web_maps(), "web"; FEAT.453 step 7), and granite (Granite005A's colour over Rock028's relief,
RELIEF_FROM), marble (Marble012) and basalt (Rock035; FEAT.453 step 3), packed as the land's mountain rock is
(assets/mountain/README.md), into the store's mountain pack:

    <stone>_albedo_height.png   rgb the colour as authored (sRGB), a the displacement (its height); ice and hewn alone (RockMass.STONE_MAPS)
    <stone>_normals.png         rg the NormalGL's x and y (z rebuilt in the shader), b 128, a 255
    cave_stones_albedo_height.png, cave_stones_normals.png: every cave surface stacked top to bottom, a 1024 slice each in
                                tone.LAYERS' order ("" the land's rock: rock_albedo_height.png, mountain_normals.png, then ice, hewn,
                                earth, mud, wood, bark, web, granite, marble, basalt), imported as texture arrays (2d_array_texture) that the cave shell's shader reads whole
                                (CaveShellDraw.CAVE_STONES; each point's surface from bake/cave_shell/tone.py layers_at(), FEAT.453).
The sources are the 1K-JPG downloads kept in keep/ (PROVENANCE.md beside them); nothing is resized or changed but the channels. A new slice
also needs its count in the arrays' .import (slices/vertical) and its share in the shader's STONE_RELIEF and STONE_GRAIN (--measure).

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
          "mud": ("downloads/cc0-cave-earth-2026-12-01", "ambientcg-Ground051", "Ground051"),
          # FEAT.453 step 7: Wood062 for the hollow inside a trunk, Bark001 for the boughs and trunks of the webbed tree tunnels.
          "wood": ("downloads/cc0-cave-wood-2026-12-01", "ambientcg-Wood062", "Wood062"),
          "bark": ("downloads/cc0-cave-wood-2026-12-01", "ambientcg-Bark001", "Bark001"),
          "granite": ("downloads/cc0-cave-rock-2026-12-16", "ambientcg-Granite005A", "Granite005A"),
          "marble": ("downloads/cc0-cave-rock-2026-12-16", "ambientcg-Marble012", "Marble012"),
          "basalt": ("downloads/cc0-cave-rock-2026-12-16", "ambientcg-Rock035", "Rock035")}
RELIEF_FROM = {"granite": ("downloads/cc0-cave-rock-2026-12-16", "ambientcg-Rock028", "Rock028")}


def default_src():
    """keep/, where every stone's download folder lies (STONES)."""
    sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    from bake.shared import paths
    return paths.keep()


SINGLES = ("ice", "hewn")       # also written alone: RockMass.STONE_MAPS reads them
LAND_ROCK = ("rock_albedo_height.png", "mountain_normals.png")      # the land's rock, from the store's mountain pack
SLICE = 1024


def maps(src, stone):
    """(albedo_height, normals) of a stone from its download, as RGBA images."""
    download, folder, asset = STONES[stone]
    base = os.path.join(src, download, folder, asset + "_1K-JPG_")
    colour = Image.open(base + "Color.jpg").convert("RGB")
    download, folder, asset = RELIEF_FROM.get(stone, STONES[stone])
    relief = os.path.join(src, download, folder, asset + "_1K-JPG_")
    height = Image.open(relief + "Displacement.jpg").convert("L").resize(colour.size, Image.LANCZOS)
    r, g, b = colour.split()
    normal = Image.open(relief + "NormalGL.jpg").convert("RGB").resize(colour.size, Image.LANCZOS)
    nx, ny, _ = normal.split()
    return (Image.merge("RGBA", (r, g, b, height)),
            Image.merge("RGBA", (nx, ny, Image.new("L", colour.size, 128), Image.new("L", colour.size, 255))))


# Spider silk (FEAT.453 step 7, "web"): no CC0 set holds woven web, so it is drawn here, the same on every run: sheets of fine strands laid
# over each other at many slants, grey to white, the gaps between them dark (the hollow behind), its height the strands' thickness.
WEB_STRANDS = 700
WEB_SEED = 453


def patches(rng, x, y, size, most):
    """0..1 smooth tileable noise: random waves of whole numbers of turns across the tile, up to `most`."""
    import numpy as np
    out = np.zeros_like(x)
    for _ in range(8):
        kx, ky = int(rng.integers(-most, most + 1)), int(rng.integers(-most, most + 1))
        out += np.sin(2.0 * np.pi * (kx * x + ky * y) / size + rng.uniform(0.0, 2.0 * np.pi))
    return np.clip(0.5 + out / 6.0, 0.0, 1.0)


def web_maps(size=SLICE):
    """(albedo_height, normals) of spun web, tileable, as RGBA images."""
    import numpy as np
    rng = np.random.default_rng(WEB_SEED)
    y, x = np.mgrid[0:size, 0:size].astype(np.float32)
    height = np.zeros((size, size), np.float32)
    for _ in range(WEB_STRANDS):
        # a strand along any slant, its wave a whole number of times across the tile so that it wraps
        kx, ky = int(rng.integers(-9, 10)), int(rng.integers(-9, 10))
        if kx == 0 and ky == 0:
            continue
        phase = (kx * x + ky * y) / size + rng.uniform(0.0, 1.0)
        width = rng.uniform(0.0005, 0.002) * np.hypot(kx, ky)
        d = np.abs(phase - np.round(phase))
        lit = rng.uniform(0.2, 1.0) * patches(rng, x, y, size, 4)     # a strand shows in stretches, not across the whole tile
        height = np.maximum(height, lit * np.clip(1.0 - d / width, 0.0, 1.0))
    sheet = patches(rng, x, y, size, 3)    # where the silk lies thicker: a haze under the strands, in broad patches
    h = np.clip(height * (0.55 + 0.45 * sheet) + sheet * 0.16, 0.0, 1.0)
    grey = 0.04 + 0.72 * h ** 0.9
    colour = np.stack([grey * 0.96, grey * 0.97, grey], -1)
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 2.0
    gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 2.0
    n = np.stack([-gx, gy, np.ones_like(h)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    to8 = lambda a: Image.fromarray(np.clip(a * 255.0 + 0.5, 0, 255).astype(np.uint8))
    rgb = [to8(colour[..., i]) for i in range(3)]
    return (Image.merge("RGBA", rgb + [to8(h)]),
            Image.merge("RGBA", (to8(n[..., 0] * 0.5 + 0.5), to8(n[..., 1] * 0.5 + 0.5), Image.new("L", (size, size), 128),
                                 Image.new("L", (size, size), 255))))


def save(image, path):
    if os.path.lexists(path):
        os.unlink(path)
    image.save(path, optimize=True)


def layers():
    sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    from bake.cave_shell import tone
    return tone.LAYERS


def pack(src, out):
    os.makedirs(out, exist_ok=True)
    made = []
    pairs = {"web": web_maps()}
    for stone in STONES:
        pairs[stone] = maps(src, stone)
        if stone in SINGLES:
            for image, name in zip(pairs[stone], ("_albedo_height.png", "_normals.png")):
                path = os.path.join(out, stone + name)
                save(image, path)
                made.append(path)
    pairs[""] = tuple(Image.open(os.path.join(out, name)).convert("RGBA") for name in LAND_ROCK)
    for i, name in enumerate(("cave_stones_albedo_height.png", "cave_stones_normals.png")):
        strip = Image.new("RGBA", (SLICE, SLICE * len(layers())))
        for k, stone in enumerate(layers()):
            image = pairs[stone][i]
            strip.paste(image if image.size == (SLICE, SLICE) else image.resize((SLICE, SLICE), Image.LANCZOS), (0, k * SLICE))
        path = os.path.join(out, name)
        save(strip, path)
        made.append(path)
    return made


def measure(out):
    """{stone: (relief, grain)} of the stacked albedo_height array: the land's rock's mean height step and light-and-dark spread over each
    slice's own, at most 1 (cave_shell_top.gdshader STONE_RELIEF, STONE_GRAIN; FIX.777)."""
    import numpy as np
    image = np.asarray(Image.open(os.path.join(out, "cave_stones_albedo_height.png")).convert("RGBA"), float) / 255.0
    rows = {}
    for k, stone in enumerate(layers()):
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
