"""Install a character body's texture tiers (FEAT.102): Low 1024 px (the canonical body), Medium 2048, High 4096.

The user, 2026-10-23: download at 4K, keep the master in keep/ (never the store), and let Graphics > Character
textures pick the tier for player-race bodies (the player, other players, NPCs of playable races); ordinary mobs keep
1024 whatever the setting, a big or important mob gets Medium at most; the web always Low. Godot has no texture-quality
switch, so every tier is its own GLB and ModelTextures.resolve() loads the one the setting asks for.

    # 1. finish the 4K master at full size (the same flags as the installed body, but the texture side):
    blender -b --factory-startup -P tools/blender/meshy_finish.py -- --input <keep>/tripo/<job>/master.glb \\
        --output <scratch>/full.glb --smooth --texture 4096
    # 2. write the tiers from it and name them in data/character_texture_tiers.json:
    tools/meshy/character_tiers.py install --master <scratch>/full.glb --model assets/creatures/tripo/X.glb \\
        --class player --source tripo/<job>/master.glb --finish=--smooth
    # the bodies named and the size of each one's largest texture (a 4K master or a new download needed):
    tools/meshy/character_tiers.py masters

Only the image bytes differ between the tiers (texture_variants.write_model()): geometry, skin, UVs and materials are
the master's, and install checks them against the canonical body already installed (--canonical writes that too).
A tier larger than the master is not written (no upscaling); the loader then takes the next lower one.
"""
import argparse
import io
import json
import pathlib
import struct
import sys

from PIL import Image

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from texture_variants import read, resize, write_model  # noqa: E402
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1]))
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[2]))  # the project, for the package bake
from texture_imports import compress_pictures  # noqa: E402
from bake.shared import paths as store_paths  # noqa: E402

ROOT = pathlib.Path(store_paths.ROOT)
INDEX = ROOT / "data/character_texture_tiers.json"
TIERS = {"medium": 2048, "high": 4096}
LOW = 1024
# The highest tier each class gets (ModelTextures.CHARACTER_CAPS).
CLASSES = {"player": ["medium", "high"], "big": ["medium"]}
COMMENT = ("FEAT.102, tools/meshy/character_tiers.py: a canonical character body (1024 px, the Low tier) to its texture "
           "tiers. class: player (every tier) or big (a big or important mob: medium at most). medium and high: the "
           "2048 and 4096 px copies, only the images differing. source: the 4K master, relative to keep/ (never in the "
           "store); finish: the meshy_finish.py flags it went through besides --texture.")


def variant(relative, tier):
    """assets/creatures/x/Y.glb -> assets/texture_variants/characters/<tier>/creatures/x/Y.glb"""
    return "assets/texture_variants/characters/%s/%s" % (tier, relative.removeprefix("assets/"))


def same_body(master, canonical):
    """Whether two finished GLBs differ only in their images: every key but the buffers, and every buffer view that is
    not an image's, byte for byte."""
    def unpack(path):
        raw = path.read_bytes()
        length = struct.unpack_from("<I", raw, 12)[0]
        doc = json.loads(raw[20:20 + length])
        binary = raw[28 + length:]
        views = [binary[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]] for v in doc["bufferViews"]]
        return doc, views
    a, va = unpack(master)
    b, vb = unpack(canonical)
    images = {i["bufferView"] for i in a.get("images", [])}
    differ = [key for key in (a.keys() | b.keys()) - {"buffers", "bufferViews", "images", "asset"} if a.get(key) != b.get(key)]
    if len(va) != len(vb):
        differ.append("bufferViews: %d, %d" % (len(va), len(vb)))
    else:
        differ += ["bufferView %d" % n for n, (x, y) in enumerate(zip(va, vb)) if n not in images and x != y]
    return differ


# The tiers' pictures go to the card compressed, with mipmaps: 10.7 MB for a 4096 px colour map against 48 MB as the
# GLB extraction leaves them (lossless, no mipmaps; FEAT.102's measurement), and no shimmer when the body stands far off.
# (The import rule itself is tools/texture_imports.py's, one owner for every model picture.)


def replace(master, model, images):
    """write_model() to `model` after taking away the GLB and its pictures there: in a worktree they are hard links to
    the main checkout's (worktree_setup.sh), and a write through one would change that checkout's too."""
    for old in [model, *model.parent.glob(model.stem + "_*")]:
        if old.suffix in (".glb", ".jpg", ".png") and old.exists():
            old.unlink()
    write_model(master, model, images)


# How far (0..255, root mean square) the master's pictures, scaled to the installed body's size, may lie from the installed
# ones. The 48 Meshy player bodies (2048 px masters, 2026-10-23) lay at 2.6 to 6.0 from JPEG at quality 90 twice, with no
# colour shift and no 32 px patch above 14; a recoloured or retouched picture shows as a shift or as such patches.
LOOK_LIMIT = 8.0


def look_change(master, installed):
    """The largest RMSE between each master picture, scaled to its installed counterpart's size, and that picture."""
    import numpy as np
    worst = 0.0
    for a, b in zip(master, installed):
        with Image.open(io.BytesIO(a)) as big, Image.open(io.BytesIO(b)) as small:
            scaled = np.asarray(big.convert("RGB").resize(small.size, Image.Resampling.LANCZOS), dtype=np.float32)
            worst = max(worst, float(np.sqrt(np.mean((scaled - np.asarray(small.convert("RGB"), dtype=np.float32)) ** 2))))
    return worst if len(master) == len(installed) else float("inf")


def load_index():
    if INDEX.exists():
        return json.loads(INDEX.read_text())
    return {"_comment": COMMENT, "bodies": {}}


def install(args):
    relative = args.model.removeprefix("res://")
    canonical = ROOT / relative
    master = pathlib.Path(args.master)
    _, images = read(master)
    side = min(max(Image.open(io.BytesIO(data)).size) for data in images)
    if args.canonical:
        replace(master, canonical, [resize(data, LOW) for data in images])
    elif not canonical.exists():
        raise SystemExit("No installed body at %s (--canonical writes it from the master)" % relative)
    else:
        differ = same_body(master, canonical)
        if differ:
            raise SystemExit("The master is not the installed body's mesh (%s): finish it with the same flags" % ", ".join(differ[:6]))
        off = look_change(images, read(canonical)[1])
        print("LOOK rmse %.2f" % off)
        if off > LOOK_LIMIT and not args.allow_look_change:
            raise SystemExit("The installed body's pictures are not the master's (rmse %.1f > %.1f): edited after the "
                             "finish? --allow-look-change to install anyway" % (off, LOOK_LIMIT))
    entry = {"class": args.cls}
    for tier in CLASSES[args.cls]:
        if side < TIERS[tier]:
            print("TIER %s skipped: the master's smallest texture is %d px" % (tier, side))
            continue
        target = variant(relative, tier)
        replace(master, ROOT / target, [resize(data, TIERS[tier]) for data in images])
        compress_pictures(ROOT / target)
        entry[tier] = "res://" + target
        print("TIER", tier, target, (ROOT / target).stat().st_size)
    if args.source:
        entry["source"] = args.source
    entry["finish"] = args.finish
    index = load_index()
    index["_comment"] = COMMENT
    index["bodies"]["res://" + relative] = entry
    index["bodies"] = dict(sorted(index["bodies"].items()))
    INDEX.write_text(json.dumps(index, indent="\t") + "\n")


def masters(args):
    """Every player body (assets/creatures/**/players/*.glb and the index's) and its largest texture now."""
    bodies = load_index()["bodies"]
    paths = sorted({p.relative_to(ROOT).as_posix() for p in ROOT.glob("assets/creatures/**/players/*.glb")}
                   | {key.removeprefix("res://") for key in bodies})
    for relative in paths:
        entry = bodies.get("res://" + relative, {})
        tiers = ",".join(t for t in TIERS if t in entry) or "-"
        print("%s\t%s\t%s\t%s" % (relative, entry.get("class", "player"), tiers, entry.get("source", "")))


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = parser.add_subparsers(dest="command", required=True)
    one = sub.add_parser("install")
    one.add_argument("--master", required=True, help="the master finished at full size (meshy_finish.py --texture 4096)")
    one.add_argument("--model", required=True, help="the canonical body, assets/... or res://assets/...")
    one.add_argument("--class", dest="cls", choices=sorted(CLASSES), required=True)
    one.add_argument("--allow-look-change", action="store_true",
                     help="install although the installed pictures differ from the master's (LOOK_LIMIT)")
    one.add_argument("--canonical", action="store_true", help="write the 1024 px canonical body from the master too")
    one.add_argument("--source", default="", help="the raw master, relative to keep/")
    one.add_argument("--finish", default="--smooth", help="the meshy_finish.py flags besides --texture")
    sub.add_parser("masters")
    args = parser.parse_args()
    {"install": install, "masters": masters}[args.command](args)


if __name__ == "__main__":
    main()
