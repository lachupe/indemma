#!/usr/bin/env python3
"""Draws the social icons: an OpenMoji glyph on the parchment disc, one PNG per social.

    python3 tools/build_social_icons.py [--openmoji DIR] [--out DIR] [--size N] [--only a,b,c]

For every social in data/socials/glyphs.json it writes assets/ui/socials/_default/<social>.png
(128 px): the disc SocialBillboard.draw_placeholder() draws at runtime -- same centre, radius, rim,
antialiasing and the light from the top -- filled with its parchment and rimmed in the category's
colour darkened, as the lettered placeholder's rim is, and the glyph's black line art (OpenMoji,
CC BY-SA 4.0, fetched by tools/fetch_openmoji.sh) tinted in the category's muted colour and centred.
So the pictures read as tokens of the game rather than a phone's emoji. A social in glyphs.json's
_uncovered gets no file and keeps the runtime's lettered disc.

PIL only (no numpy). Rerun after editing glyphs.json or socials.json's categories; then run Godot's
--import once so the new PNGs get their .import files. See assets/ui/socials/README.md.
"""
import argparse
import json
import math
import os
import sys

from PIL import Image, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # the project, for the package bake
from bake.shared import paths as store_paths  # noqa: E402
REPO = store_paths.ROOT
sys.path.insert(0, os.path.join(REPO, "tools"))
PARCHMENT = (0.93, 0.89, 0.78)
# How much darker than the category's colour the rim and the glyph are drawn. The rim's is the
# runtime placeholder's (colour.darkened(0.45)); the glyph is darkened less, enough to read on the
# parchment and still show the category's hue.
RIM_DARKEN = 0.45
GLYPH_DARKEN = 0.30
# The glyph's line art is fitted into this share of the disc's size, which keeps a square glyph's
# corners inside the rim (0.58 * sqrt(2) / 2 < 0.46 - 0.05).
GLYPH_BOX = 0.58
# OpenMoji's lines, about 17 px wide at 618 px, come out near 2.4 px at 128; widened by this many
# source pixels (a max filter) they stay readable when the stamp is drawn small, as in a fight.
THICKEN = 7


def hex_colour(text):
    text = text.lstrip("#")
    return tuple(int(text[i:i + 2], 16) / 255.0 for i in (0, 2, 4))


def darkened(colour, amount):
    return tuple(c * (1.0 - amount) for c in colour)


def lightened(colour, amount):
    return tuple(c + (1.0 - c) * amount for c in colour)


def to_byte(value):
    return max(0, min(255, int(round(value * 255.0))))


def disc(size, fill, rim_colour):
    """The runtime placeholder's disc (SocialBillboard.draw_placeholder), with `fill` inside."""
    image = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    pixels = image.load()
    centre = (size - 1) / 2.0
    radius = size * 0.46
    rim = size * 0.05
    for y in range(size):
        for x in range(size):
            distance = math.hypot(x - centre, y - centre)
            alpha = max(0.0, min(1.0, radius - distance + 0.5))
            if alpha <= 0.0:
                continue
            shade = 0.08 * (centre - y) / radius
            inside = lightened(fill, shade) if shade > 0.0 else darkened(fill, -shade)
            paint = rim_colour if distance > radius - rim else inside
            pixels[x, y] = tuple(to_byte(c) for c in paint) + (to_byte(alpha),)
    return image


def glyph_mask(path, box):
    """The glyph's coverage, cropped to its lines and fitted into a `box` pixel square."""
    art = Image.open(path).convert("RGBA")
    # OpenMoji's black set is black lines on transparency: coverage is alpha times darkness.
    alpha = art.getchannel("A")
    bounds = alpha.getbbox()
    if bounds is None:
        return None
    alpha = alpha.crop(bounds)
    if THICKEN > 1:
        alpha = alpha.filter(ImageFilter.MaxFilter(THICKEN))
    scale = box / float(max(alpha.width, alpha.height))
    size = (max(1, round(alpha.width * scale)), max(1, round(alpha.height * scale)))
    return alpha.resize(size, Image.LANCZOS)


def build(social, hexcode, category_colour, openmoji, size):
    path = os.path.join(openmoji, hexcode + ".png")
    if not os.path.exists(path):
        raise FileNotFoundError(path)
    image = disc(size, PARCHMENT, darkened(category_colour, RIM_DARKEN))
    mask = glyph_mask(path, int(round(size * GLYPH_BOX)))
    if mask is None:
        raise ValueError("empty glyph " + path)
    ink = tuple(to_byte(c) for c in darkened(category_colour, GLYPH_DARKEN)) + (255,)
    layer = Image.new("RGBA", mask.size, ink)
    layer.putalpha(mask)
    left = (size - mask.width) // 2
    top = (size - mask.height) // 2
    image.alpha_composite(layer, (left, top))
    return image


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--openmoji", default=os.path.join(store_paths.beside_checkout(), "assets", "packs", "openmoji", "618x618-black"))
    parser.add_argument("--out", default=os.path.join(REPO, "assets/ui/socials/_default"))
    parser.add_argument("--size", type=int, default=128)
    parser.add_argument("--only", default="", help="comma-separated socials to build")
    args = parser.parse_args()
    if not os.path.isdir(args.openmoji):
        sys.exit("No OpenMoji glyphs at %s; run tools/fetch_openmoji.sh first." % args.openmoji)
    table = json.load(open(os.path.join(REPO, "data/socials/socials.json")))
    glyphs = json.load(open(os.path.join(REPO, "data/socials/glyphs.json")))
    categories = {k: hex_colour(v) for k, v in table["categories"].items()}
    category_of = {s["name"]: s["category"] for s in table["socials"]}
    only = set(filter(None, args.only.split(",")))
    os.makedirs(args.out, exist_ok=True)
    made = 0
    for social, hexcode in sorted(glyphs["glyphs"].items()):
        if only and social not in only:
            continue
        if social not in category_of:
            sys.exit("glyphs.json names %s, which socials.json does not have" % social)
        colour = categories.get(category_of[social], (0.46, 0.44, 0.37))
        build(social, hexcode, colour, args.openmoji, args.size).save(os.path.join(args.out, social + ".png"), optimize=True)
        made += 1
    print("built %d icons at %d px in %s; %d socials keep the lettered disc"
          % (made, args.size, args.out, len(glyphs.get("_uncovered", []))))


if __name__ == "__main__":
    main()
