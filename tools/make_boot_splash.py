#!/usr/bin/env python3
"""Draws the boot splash (project.godot, application/boot_splash/image) as the logo screen's own picture (ADR 0209
decision 1, FEAT.441), so the splash-to-logo step does not flash: INDEMMA in Cinzel Decorative, the tengwar under it,
the Quenya line in italic Cormorant Garamond and the empty start-up bar, on the same vignette. Every number and colour
is read from the logo screen itself (src/runtime/core/logo_screen.gd, its `const`s), never repeated here. Also writes
the logo screen's tengwar, assets/brand/indemma-tengwar.png: docs/brand's picture with its glyphs tinted the title
colour over a clear ground (their brightness over the grey becomes alpha), at twice the source's size so that the
screen draws it smoothly.

    python3 tools/make_boot_splash.py        (writes both; needs Pillow; the fonts are assets/fonts' own)

The splash is shown centred at its own size from the first moment the window is up until the first frame; its edge is
the vignette's dense colour, which project.godot's boot_splash/bg_color repeats, so it has no visible border.
assets/boot/ carries a .gdignore: the engine reads the file raw at boot, so it needs no import and no .import file.
"""
import re
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "boot" / "splash.png"
SCREEN = ROOT / "src" / "runtime" / "core" / "logo_screen.gd"
TENGWAR_SOURCE = ROOT / "docs" / "brand" / "indemma-tengwar.png"
TENGWAR = ROOT / "assets" / "brand" / "indemma-tengwar.png"
SIZE = (1280, 720)
# The source picture's grey ground and its glyphs' white: brightness between becomes the tint's alpha.
GREY, WHITE = 70, 240


def screen_constants(path: Path = SCREEN) -> dict:
    """The logo screen's numbers, colours, strings and resource paths, by name, as its script declares them."""
    text = path.read_text(encoding="utf-8")
    out = {}
    for name, value in re.findall(r'^const (\w+)(?:: \w+)? :?= (.+)$', text, re.M):
        value = value.strip()
        colour = re.fullmatch(r'Color8\((\d+), (\d+), (\d+)\)', value)
        if colour:
            out[name] = tuple(int(c) for c in colour.groups())
        elif re.fullmatch(r'-?\d+(\.\d+)?', value):
            out[name] = float(value)
        elif value.startswith('"'):
            out[name] = value[1:-1].encode("utf-8").decode("unicode_escape").encode("latin-1").decode("utf-8")
        elif value.startswith('preload("res://'):
            out[name] = ROOT / value[len('preload("res://'):-2]
    return out


def tinted_tengwar(colour) -> Image.Image:
    source = Image.open(TENGWAR_SOURCE).convert("L")
    source = source.resize((source.width * 2, source.height * 2), Image.LANCZOS)
    alpha = source.point(lambda v: max(0, min(255, int((v - GREY) * 255 / (WHITE - GREY)))))
    glyphs = Image.new("RGBA", source.size, tuple(colour) + (0,))
    glyphs.putalpha(alpha)
    return glyphs


def vignette(size, inner, outer) -> Image.Image:
    """GradientTexture2D's radial fill from the middle (inner) to the middle of each edge (outer), stretched."""
    side = 256
    mask = Image.new("L", (side, side))
    half = side / 2
    mask.putdata([min(255, round(255 * (((x + 0.5 - half) / half) ** 2 + ((y + 0.5 - half) / half) ** 2) ** 0.5))
                  for y in range(side) for x in range(side)])
    mask = mask.resize(size, Image.BILINEAR)
    return Image.composite(Image.new("RGBA", size, tuple(outer) + (255,)), Image.new("RGBA", size, tuple(inner) + (255,)),
                           mask)


def centred(draw, width, y, words, font, fill, spacing=0.0):
    widths = [draw.textlength(c, font=font) for c in words] if spacing else [draw.textlength(words, font=font)]
    total = sum(widths) + spacing * (len(widths) - 1)
    x = (width - total) / 2
    for chars, w in zip(words if spacing else [words], widths):
        draw.text((x, y), chars, font=font, fill=fill)
        x += w + spacing


def splash(c: dict, glyphs: Image.Image, size=SIZE) -> Image.Image:
    w, h = size
    k = min(w / c["DESIGN_W"], h / c["DESIGN_H"])
    top = (h - c["DESIGN_H"] * k) / 2
    image = vignette(size, c["INNER"], c["DENSE"])
    draw = ImageDraw.Draw(image)
    title = ImageFont.truetype(str(c["TITLE_FONT"]), round(c["TITLE_SIZE"] * k))
    centred(draw, w, top + c["TITLE_TOP"] * k, c["TITLE_TEXT"], title, c["TITLE_COLOUR"], round(c["TITLE_SPACING"] * k))
    scale = c["TENGWAR_SCALE"] * k
    big = glyphs.resize((round(glyphs.width * scale), round(glyphs.height * scale)), Image.LANCZOS)
    image.alpha_composite(big, (round((w - big.width) / 2), round(top + c["TENGWAR_TOP"] * k)))
    draw = ImageDraw.Draw(image)
    meaning = ImageFont.truetype(str(c["MEANING_FONT"]), round(c["MEANING_SIZE"] * k))
    centred(draw, w, top + c["MEANING_TOP"] * k, c["MEANING"], meaning, c["TEXT_COLOUR"])
    half = c["BAR_HALF"] * k
    bar_top = top + c["BAR_TOP"] * k
    draw.rounded_rectangle((w / 2 - half, bar_top, w / 2 + half, bar_top + max(3.0, c["BAR_HEIGHT"] * k)), 2,
                           fill=tuple(c["TRACK"]))
    return image


def main() -> None:
    c = screen_constants()
    glyphs = tinted_tengwar(c["TITLE_COLOUR"])
    TENGWAR.parent.mkdir(parents=True, exist_ok=True)
    glyphs.save(TENGWAR, optimize=True)
    # RGBA: the renderer takes no RGB8 texture and would convert it at boot, with a warning.
    OUT.parent.mkdir(parents=True, exist_ok=True)
    splash(c, glyphs).save(OUT, optimize=True)
    print(TENGWAR)
    print(OUT)


if __name__ == "__main__":
    main()
