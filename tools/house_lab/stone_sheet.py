#!/usr/bin/env python3
"""The stone sheet of a model with one material: SIDE x SIDE cells of the house pack's ashlar, each in one of TONES.

    python3 tools/house_lab/stone_sheet.py --out DIR     writes DIR/colour.jpg and DIR/normal.jpg, prints both sizes
"""
import argparse
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
PACK = ROOT / "assets" / "house_materials"
SIDE = 4
CELL = 1.2
LAYER = 1024
TONES = (
    (1.0, 0.97, 0.9), (0.9, 0.88, 0.84), (0.86, 0.8, 0.7), (0.76, 0.75, 0.72),
    (0.71, 0.66, 0.57), (0.62, 0.61, 0.58), (0.52, 0.49, 0.43), (0.4, 0.39, 0.36),
    (0.28, 0.27, 0.25), (0.16, 0.155, 0.145), (0.04, 0.04, 0.04), (0.2, 0.2, 0.215),
    (0.6, 0.61, 0.46), (0.42, 0.44, 0.31), (0.24, 0.35, 0.12), (0.3, 0.46, 0.37),
)
ASHLAR = (0.86, 0.82, 0.74)


def tone_cell(tone):
    return min(range(len(TONES)), key=lambda i: sum((a - b) ** 2 for a, b in zip(TONES[i], tone, strict=True)))


def main():
    from PIL import Image

    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", required=True, type=Path)
    args = parser.parse_args()
    args.out.mkdir(parents=True, exist_ok=True)
    half = LAYER // 2
    stone = Image.open(PACK / "house_albedo_height.webp").convert("RGB").crop((0, 0, LAYER, LAYER))
    bumps = Image.open(PACK / "house_normal_rough.webp").convert("RGBA").crop((0, 0, LAYER, LAYER)).split()
    bumps = Image.merge("RGB", (bumps[0], bumps[1], Image.new("L", (LAYER, LAYER), 255)))
    colour, normal = Image.new("RGB", (half * SIDE, half * SIDE)), Image.new("RGB", (half * SIDE, half * SIDE))
    for i, tone in enumerate(TONES):
        x, y = i % SIDE * half, i // SIDE * half
        part = (i % 2 * half, i // 2 % 2 * half, i % 2 * half + half, i // 2 % 2 * half + half)
        bands = stone.crop(part).split()
        tinted = [band.point([min(255, round(v * t * a)) for v in range(256)]) for band, t, a in zip(bands, tone, ASHLAR, strict=True)]
        colour.paste(Image.merge("RGB", tinted), (x, y))
        normal.paste(bumps.crop(part), (x, y))
    colour.save(args.out / "colour.jpg", quality=84)
    normal.resize((half * SIDE // 2, half * SIDE // 2), Image.LANCZOS).save(args.out / "normal.jpg", quality=84)
    print("stone_sheet:", *((args.out / name).stat().st_size for name in ("colour.jpg", "normal.jpg")), "bytes")


if __name__ == "__main__":
    main()
