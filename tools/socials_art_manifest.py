#!/usr/bin/env python3
"""Writes assets/ui/socials/manifest.json: one image to make for every race and social.

    python3 tools/socials_art_manifest.py            # from the repository root

Each entry has the path the picture goes to and a prompt for an image generator (Meshy, DALL-E,
Stable Diffusion, ...) or a brief for drawing it by hand. The prompts share one style so the
icons match: a fixed prefix, the race's look, what the social shows (data/socials/socials.json's
'visual'), a fixed suffix. The races are data/races.json's; `_default`, a neutral hooded figure,
is the fallback SocialBillboard uses when a race has no picture, so it is the set to make first.
Nothing here generates images: there is no image API or GPU in this project's tooling.
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # the project, for the package bake
from bake.shared import paths as store_paths  # noqa: E402
ROOT = store_paths.ROOT
SOCIALS = os.path.join(ROOT, "data", "socials", "socials.json")
RACES = os.path.join(ROOT, "data", "races.json")
OUT = os.path.join(ROOT, "assets", "ui", "socials", "manifest.json")

SIZE = 256
STYLE = ("flat icon, muted earthy palette, parchment background, "
         "simple silhouette of {figure}, {doing}")
SUFFIX = ("centred in a round frame, bold readable shapes at small size, Tolkien low-poly game style, "
          "no text, no letters, no watermark, 256x256")
NEGATIVE = "text, letters, words, watermark, photorealistic, modern clothing, bright saturated colours, cartoon eyes"

# How each race looks in one line, kept to Tolkien and to the game's bodies (data/races.json).
LOOKS = {
    "_default": "a neutral hooded traveller in a plain cloak, face hidden",
    "man": "a Man of the North in a travel-worn tunic and cloak",
    "elf": "a tall slender Elf with long hair and a flowing cloak",
    "half-elf": "a lithe Half-elven wanderer with a ranger's hood thrown back",
    "hobbit": "a small barefoot Hobbit with curly hair and a waistcoat",
    "dwarf": "a stout bearded Dwarf in mail with a hood",
    "orc": "a hunched Orc in crude dark armour with a jagged helm",
    "troll": "a huge hulking Troll with rough stony skin",
    "numenorean": "a tall stern Black Numenorean in a dark robe and high collar",
}


def main() -> int:
    socials = json.load(open(SOCIALS, encoding="utf-8"))["socials"]
    races = [r["id"] for r in json.load(open(RACES, encoding="utf-8"))["races"]]
    missing = [r for r in races if r not in LOOKS]
    if missing:
        print("no look written for races: " + ", ".join(missing), file=sys.stderr)
        return 1
    entries = []
    for race in ["_default"] + races:
        for social in socials:
            entries.append({
                "race": race,
                "social": social["name"],
                "category": social["category"],
                "path": "assets/ui/socials/%s/%s.png" % (race, social["name"]),
                "prompt": STYLE.format(figure=LOOKS[race], doing=social["visual"]) + ", " + SUFFIX,
            })
    manifest = {
        "_comment": [
            "Made by tools/socials_art_manifest.py from data/socials/socials.json and data/races.json; do not edit, rerun it.",
            "One entry per race and social. Make the _default set first: SocialBillboard falls back to it for any race without its own picture, and draws a lettered disc when neither exists. See README.md here.",
        ],
        "size": [SIZE, SIZE],
        "format": "png, transparent or parchment background",
        "style_prefix": STYLE,
        "style_suffix": SUFFIX,
        "negative_prompt": NEGATIVE,
        "looks": LOOKS,
        "count": len(entries),
        "images": entries,
    }
    with open(OUT, "w", encoding="utf-8") as out:
        json.dump(manifest, out, indent=1, ensure_ascii=False)
        out.write("\n")
    print("%d images, %d races with _default, %d socials -> %s"
          % (len(entries), len(races) + 1, len(socials), os.path.relpath(OUT, ROOT)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
