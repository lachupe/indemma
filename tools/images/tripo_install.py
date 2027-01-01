"""Installs a picture batch's sorted Tripo Studio bodies and pins them on mobs (after tools/images/tripo_sort.py).

    python3 tools/images/tripo_install.py body BATCH SLUG [NAME] --mob KEY [--mob KEY ...] [--notable KEY ...]
            --shows WORDS [--names WORD,WORD] [--said WORDS] [--pack ID] [--request THING] [--class big|player]
        (arch: Blender) keep/tripo-studio/BATCH/SLUG/SLUG-rigged.zip -> assets/creatures/tripo/NAME_Tripo.glb: the FBX
        to a GLB, finished smooth at 4K (meshy_finish.py) and installed with its texture tiers
        (tools/meshy/character_tiers.py); refused without a rig. The mobs (or notables) it was made for are bound to it
        at once in data/mobs/made_for.json; NAME defaults to the first one's name (tools/made_for.py model_name:
        "swarm of blow-flies" -> Swarm_Of_Blow_Flies), and without --mob or --notable SLUG must be a mob's key in
        slug form (grey-wolf).
    python3 tools/images/tripo_install.py body BATCH SLUG NAME --glb BATCH/finished/SLUG.glb --notable KEY
        the same from a rigged GLB mended in Blender (its path under keep/tripo-studio) in place of Tripo's zip.
    python3 tools/images/tripo_install.py body BATCH SLUG NAME --glb ... --maker meshy --mob KEY --shows WORDS
        a body Meshy made, rigged on Mixamo's names and given fingers (tools/blender/add_fingers.py), as
        assets/creatures/meshy/NAME_Meshy.glb.
    python3 tools/images/tripo_install.py beast NAME BATCH/finished/SLUG.glb --mob KEY [--mob KEY ...] --shows WORDS
        a beast finished with its own clips (tools/blender/tripo_quadruped_retarget.py, tripo_body_clips.py; the path
        under keep/tripo-studio) as assets/creatures/tripo/NAME_Tripo.glb, with no texture tiers, bound to its mobs; a NAME
        already installed is replaced with the pictures Godot took out of it, and keeps its name even with a pool word in it (Fell_Drake).
    python3 tools/images/tripo_install.py body BATCH SLUG NAME --recolour 70:170=215 [--recolour 15:40=0] [--sat X]
        the same body with its texture's hues moved (tools/blender/recolour_texture.py): a variant of a shared body
        under its own NAME, the mesh and rig unchanged (a guard in grey for the prison, the elf in Galadhrim grey).
    python3 tools/images/tripo_install.py body BATCH SLUG NAME --proportions snaga [--proportions arms=1.3]
        the same body with other proportions (tools/blender/reproportion.py: presets snaga, uruk, brute, olog, child,
        cub, or group=factor), the rig the same rig.
    python3 tools/images/tripo_install.py variant SOURCE.glb NAME --shows WORDS --names WORD,WORD [--proportions ...] [--recolour ...]
        a variant of a body already installed (a beast, whose own clips come along): SOURCE.glb, reshaped and/or
        recoloured, as assets/creatures/tripo/NAME_Tripo.glb, with no texture tiers (a beast has none). The wolf cub
        from the grey wolf: variant assets/creatures/tripo/Grey_Lupus_Tripo.glb Grey_Lupus_Whelp --proportions cub,
        then pin it with --size 0.5.
    python3 tools/images/tripo_install.py pin NAME MOB [MOB ...] [--archetype A] [--tint HEX] [--girth G]
            [--size S | --height M] [--wear KIND ...]
        binds assets/creatures/tripo/NAME_Tripo.glb to each mob of data/mobs/mobs.json (by key) in the made-for table
        (data/mobs/made_for.json, tools/made_for.py; FEAT.507: the model made for a mob is drawn for it, nothing else),
        and writes in each mob's hand entry, today, the looks that set it apart from others on the same body (CreatureCatalogue.with_choice()): a tint
        multiplied into its colours, a girth, a size times the catalogue's height or a height in metres, and
        accessories (BodyProps.KINDS: staff, hat, light, crown, circlet, cloak).

--shows says in plain words what the body really looks like ("brown trout, side view") and --names the ordinary words somebody
would search ("trout,fish"; the mobs it is made for are added). Both go into the things database with its job
(tools/thingsdb/core.py record_body) in the same step, and an install without them is refused before any work: the file's
name cannot say it, since NAME must avoid the pool words, so the record does (ADR 0540; tools/assets.py find WORDS).

NAME must avoid every archetype's pool words (data/creature_catalogue.json `models`: orc, troll, man, soldier...), or
the body joins that archetype's pool and turns up on unbound mobs too (orcs-trolls-1: Ork_Sentry, Granite_Hulk); the
default NAME fuses a pool word with the word before it (grey wolf -> Greywolf_Tripo) and a one-word pool name (goose)
asks for --pool or a NAME. `body --pool` installs a body meant for that pool (a common uruk or troll) under its pool
words.
After a batch: ./run.sh --headless --import, data/asset-provenance.json, tools/store.sh push
--only=creatures,texture_variants, and data/store.json on the branch.
"""

import argparse
import datetime
import glob
import json
import os
import pathlib
import re
import shutil
import subprocess
import sys
import zipfile

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
sys.path.insert(0, os.path.join(HERE, ".."))
sys.path.insert(0, os.path.join(HERE, "..", ".."))  # the project, for the package bake
from bake.shared import paths as store_paths  # noqa: E402
from texture_imports import compress_pictures  # noqa: E402
import made_for  # noqa: E402
from thingsdb import core  # noqa: E402

MOBS = os.path.join(ROOT, "data", "mobs", "mobs.json")
NOTABLES = os.path.join(ROOT, "data", "mobs", "notables.json")
CATALOGUE = os.path.join(ROOT, "data", "creature_catalogue.json")
TRIPO = "assets/creatures/tripo/%s_Tripo.glb"
MAKERS = {"tripo": TRIPO, "meshy": "assets/creatures/meshy/%s_Meshy.glb"}


def pool_words():
    archetypes = json.load(open(CATALOGUE, encoding="utf-8"))["archetypes"]
    return {str(w).lower() for a in archetypes.values() for w in a.get("models", [])}


def clashes(name):
    """The pool words among NAME's parts (its _-separated words and camel-case parts)."""
    parts = {p.lower() for chunk in name.split("_") for p in re.findall(r"[A-Z]?[a-z]+|[A-Z]+(?![a-z])|\d+", chunk)}
    parts |= {chunk.lower() for chunk in name.split("_")}
    return sorted(parts & pool_words())


def refuse_pool_words(name):
    bad = clashes(name)
    if bad:
        sys.exit("tripo_install.py: %s holds the pool word(s) %s; choose another file name, the plain words go in --names" % (name, ", ".join(bad)))


def names_of(args, keys=()):
    """The body's search names; stops the install when it does not say what it shows."""
    try:
        return core.body_names(args.shows, (args.names or "").split(","), keys)
    except ValueError as lacking:
        sys.exit("tripo_install.py: %s" % lacking)


def blender(script, tag, *args):
    found = os.environ.get("BLENDER") or os.path.expanduser("~/opt/blender/blender")
    out = subprocess.run(["nice", "-n", str(store_paths.nice()), found, "-b", "--factory-startup", "-P",
                          os.path.join(HERE, "..", "blender", script), "--", *args], capture_output=True, text=True).stdout
    line = next((l for l in out.splitlines() if l.startswith(tag + " {")), None)
    if line is None:
        sys.exit("tripo_install.py: %s printed no result:\n%s" % (script, out[-1500:]))
    return json.loads(line[len(tag) + 1:])


def target(args):
    """The mob keys and notable keys the body is made for: --mob and --notable, else SLUG as a mob key's slug form."""
    mobs = json.load(open(MOBS, encoding="utf-8"))["mobs"]
    notables = json.load(open(NOTABLES, encoding="utf-8"))["notables"]
    keys, nkeys = list(args.mobs or []), list(args.notables or [])
    if not keys and not nkeys:
        keys = [k for k in mobs if slug_of(k) == args.slug][:1]
    if not keys and not nkeys:
        sys.exit("tripo_install.py: name the mob it was made for: --mob KEY (or --notable KEY); %r is no mob's key" %
                 args.slug)
    for k in keys:
        if k not in mobs:
            sys.exit("tripo_install.py: no mob %r in data/mobs/mobs.json" % k)
    for k in nkeys:
        if k not in notables:
            sys.exit("tripo_install.py: no notable %r in data/mobs/notables.json" % k)
    return keys, nkeys


def slug_of(key):
    """A mob key as a batch folder names it: "huge, black wolf" -> huge-black-wolf, a room line -> line-...."""
    text = "line-" + key[len("line:"):] if key.startswith("line:") else key
    return re.sub(r"[^a-z0-9]+", "-", ascii_of(text).lower()).strip("-")


def ascii_of(text):
    import unicodedata
    return unicodedata.normalize("NFKD", text).encode("ascii", "ignore").decode()


def body(args):
    keys, nkeys = target(args)
    names = names_of(args, keys + nkeys)
    if not args.name:
        args.name = made_for.model_name((nkeys or keys)[0], () if args.pool else pool_words())
        if not args.name:
            sys.exit("tripo_install.py: %r is one pool word: give NAME, or --pool for a body meant for that pool" %
                     (nkeys or keys)[0])
    if not args.pool:
        refuse_pool_words(args.name)
    converted, bones = rigged(args)
    source, changes = reshaped(args, converted)
    full = os.path.join(store_paths.scratch(), "%s_full.glb" % args.name)
    turn = args.turn
    if turn is None:
        facing = blender("facing.py", "FACING", "--input", converted)
        if "error" in facing or facing.get("left_on_left") is False:
            sys.exit("tripo_install.py: %s: cannot tell which way it faces (%s); give --turn" % (args.slug, facing))
        turn = facing["turn"]
    finished = blender("meshy_finish.py", "MESHY", "--input", source, "--output", full, "--smooth", "--texture", "4096",
                       "--turn", str(turn))
    path = MAKERS[args.maker] % args.name
    subprocess.run([sys.executable, os.path.join(HERE, "..", "meshy", "character_tiers.py"), "install", "--master", full,
                    "--model", path, "--class", args.cls, "--canonical", "--source",
                    os.path.relpath(converted, store_paths.keep()), "--finish=--smooth --turn %s" % turn], check=True, cwd=ROOT)
    os.remove(full)
    if source != converted:
        os.remove(source)
    made_for.bind(ROOT, "res://" + path, mobs=keys, notables=nkeys, said=args.said or "", pack=args.pack or "",
                  request=args.request or "")
    record = core.record_body(path, args.shows, names, mobs=keys, request=args.request or "",
                              source="tripo-studio/" + (args.glb or "%s/%s" % (args.batch, args.slug)))
    print("BODY " + json.dumps({"slug": args.slug, "model": path, "bones": bones, "turn": turn, "record": record,
                                "tris": finished.get("tris"),
                                "made_for": keys + ["notable " + k for k in nkeys], **changes}))


def studio_file(relative):
    path = os.path.join(store_paths.keep(), "tripo-studio", relative)
    if not os.path.exists(path):
        sys.exit("tripo_install.py: no %s" % path)
    return path


def rigged(args):
    """The body's rigged GLB and its bone count: --glb as it is, else the batch's zip unpacked and converted."""
    if args.glb:
        path = studio_file(args.glb)
        with open(path, "rb") as f:
            head = f.read(20)
            joints = json.loads(f.read(int.from_bytes(head[12:16], "little")))["skins"][0]["joints"]
        return path, len(joints)
    archive = os.path.join(store_paths.keep(), "tripo-studio", args.batch, args.slug, "%s-rigged.zip" % args.slug)
    if not os.path.exists(archive):
        sys.exit("tripo_install.py: no %s (tripo_sort.py file first)" % archive)
    unpacked = os.path.splitext(archive)[0]
    with zipfile.ZipFile(archive) as z:
        z.extractall(unpacked)
    fbx = sorted(glob.glob(os.path.join(unpacked, "**", "*.fbx"), recursive=True))
    if not fbx:
        sys.exit("tripo_install.py: no FBX in %s" % archive)
    converted = unpacked + ".glb"
    found = blender("fbx_to_glb.py", "FBX", "--input", fbx[0], "--output", converted)
    if not found["bones"]:
        sys.exit("tripo_install.py: %s has no rig (0 bones): download it again with the rig" % archive)
    return converted, found["bones"]


def beast(args):
    args.slug = args.name
    keys, nkeys = target(args)
    names = names_of(args, keys + nkeys)
    if not os.path.exists(os.path.join(ROOT, TRIPO % args.name)):
        refuse_pool_words(args.name)
    source = studio_file(args.source)
    path = TRIPO % args.name
    whole = os.path.join(ROOT, path)
    for picture in glob.glob(glob.escape(os.path.splitext(whole)[0]) + "_*"):
        os.remove(picture)
    shutil.copyfile(source, whole + ".new")
    os.replace(whole + ".new", whole)
    compress_pictures(pathlib.Path(whole))
    made_for.bind(ROOT, "res://" + path, mobs=keys, notables=nkeys, said=args.said or "", pack=args.pack or "",
                  request=args.request or "")
    record = core.record_body(path, args.shows, names, source="tripo-studio/" + args.source, mobs=keys, request=args.request or "")
    print("BEAST " + json.dumps({"from": args.source, "model": path, "record": record, "made_for": keys + ["notable " + k for k in nkeys]}))


def reshaped(args, source):
    """`source` recoloured (--recolour) and reshaped (--proportions) into a scratch GLB, and what each step reported;
    `source` itself when neither is asked."""
    changes = {}
    if args.recolour:
        moves = []
        for move in args.recolour:
            span, _, target = move.partition("=")
            moves += ["--hues", span, "--to", target]
        out = os.path.join(store_paths.scratch(), "%s_recoloured.glb" % args.name)
        changes["recolour"] = blender("recolour_texture.py", "RECOLOUR", "--input", source, "--output", out, *moves,
                                      "--sat", str(args.sat), "--val", str(args.val), "--min-sat", str(args.min_sat))
        source = out
    if args.proportions:
        presets = [p for p in args.proportions if "=" not in p]
        sets = [p for p in args.proportions if "=" in p]
        out = os.path.join(store_paths.scratch(), "%s_reshaped.glb" % args.name)
        changes["proportions"] = blender("reproportion.py", "PROPORTION", "--input", source, "--output", out,
                                         *(["--preset", presets[-1]] if presets else []), "--set", ",".join(sets))
        if source != out and source.endswith("_recoloured.glb"):
            os.remove(source)
        source = out
    return source, changes


def variant(args):
    refuse_pool_words(args.name)
    names = names_of(args)
    if not (args.recolour or args.proportions):
        sys.exit("tripo_install.py: a variant needs --proportions or --recolour")
    original = os.path.join(ROOT, args.source) if not os.path.isabs(args.source) else args.source
    if not os.path.exists(original):
        sys.exit("tripo_install.py: no %s" % args.source)
    source, changes = reshaped(args, original)
    path = TRIPO % args.name
    os.replace(source, os.path.join(ROOT, path))
    compress_pictures(pathlib.Path(ROOT, path))  # FEAT.148: the rule for every model picture
    parent = core.owner(core.records(), os.path.relpath(original, ROOT), "")[1] or {}
    record = core.record_body(path, args.shows, names, source=parent.get("source", ""))
    print("VARIANT " + json.dumps({"from": args.source, "model": path, "record": record, **changes}))


def pin(args):
    refuse_pool_words(args.name)
    path = next((p % args.name for p in (TRIPO, MAKERS["meshy"]) if os.path.exists(os.path.join(ROOT, p % args.name))), None)
    if path is None:
        sys.exit("tripo_install.py: no body %s by Tripo or Meshy (install it first)" % args.name)
    text = open(MOBS, encoding="utf-8").read()
    data = json.loads(text)
    if json.dumps(data, indent=1, ensure_ascii=False) + "\n" != text:
        sys.exit("tripo_install.py: data/mobs/mobs.json is not laid out as json.dumps(indent=1) writes it")
    today = datetime.date.today().isoformat()
    for key in args.mobs:
        mob = data["mobs"].get(key)
        if mob is None:
            sys.exit("tripo_install.py: no mob %r in data/mobs/mobs.json" % key)
        old = (mob.get("model") or {}).get("model", "")
        archetype = args.archetype or (mob.get("model") or {}).get("archetype") or mob.get("race") or "man"
        # The model itself is the made-for table's (one writer); the hand entry keeps the looks.
        mob["model"] = {"archetype": archetype, "at": today, "by": "hand"}
        if args.tint:
            mob["model"]["body_tint"] = args.tint
        if args.girth:
            mob["model"]["girth"] = args.girth
        if args.height:
            mob["model"]["height"] = args.height
        elif args.size:
            mob["model"]["size"] = args.size
        if args.wear:
            mob["model"]["accessories"] = args.wear
        print("%s: %s%s" % (key, args.name, " (was %s)" % old if old else ""))
    with open(MOBS, "w", encoding="utf-8") as f:
        f.write(json.dumps(data, indent=1, ensure_ascii=False) + "\n")
    made_for.bind(ROOT, "res://" + path, mobs=args.mobs, said=args.said or "")


def main():
    p = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    sub = p.add_subparsers(dest="command", required=True)
    one = sub.add_parser("body")
    one.add_argument("batch")
    one.add_argument("slug")
    one.add_argument("name", nargs="?", help="the file's stem before _Tripo.glb, free of pool words; default: the first "
                     "mob's name (tools/made_for.py name)")
    one.add_argument("--mob", dest="mobs", action="append", help="a mob key it was made for (repeatable): bound at once")
    one.add_argument("--notable", dest="notables", action="append", help="a notable key it was made for (repeatable)")
    one.add_argument("--said", help="the user's words naming what the model is for (made_for.json `said`)")
    one.add_argument("--pack", help="the provenance pack id (data/asset-provenance.json)")
    one.add_argument("--request", help="the request row's thing id (docs/model-requests.md), e.g. mob:blow-fly")
    one.add_argument("--class", dest="cls", default="big", choices=["big", "player"])
    one.add_argument("--pool", action="store_true", help="the pool words in NAME are wanted: the body joins that pool")
    one.add_argument("--glb", help="a rigged GLB mended in Blender, its path under keep/tripo-studio, instead of the zip")
    one.add_argument("--turn", type=float, help="degrees about the vertical, for a rig without feet facing.py can read")
    one.add_argument("--maker", default="tripo", choices=sorted(MAKERS),
                     help="who made the mesh: the folder and the file's last word say so")
    four = sub.add_parser("beast")
    four.add_argument("name", help="the file's stem before _Tripo.glb, free of pool words")
    four.add_argument("source", help="the finished GLB, its path under keep/tripo-studio")
    four.add_argument("--mob", dest="mobs", action="append", help="a mob key it was made for (repeatable)")
    four.add_argument("--notable", dest="notables", action="append", help="a notable key it was made for (repeatable)")
    four.add_argument("--said", help="the user's words naming what the model is for (made_for.json `said`)")
    four.add_argument("--pack", help="the provenance pack id (data/asset-provenance.json)")
    four.add_argument("--request", help="the request row's thing id (docs/model-requests.md)")
    three = sub.add_parser("variant")
    three.add_argument("source", help="an installed body, assets/creatures/...glb")
    three.add_argument("name", help="the variant's stem before _Tripo.glb, free of pool words")
    for parser in (one, four, three):
        parser.add_argument("--shows", help="what the body really shows, in plain words (required)")
        parser.add_argument("--names", help="the ordinary names somebody would search, comma-separated; the mobs' names are added")
    for parser in (one, three):
        parser.add_argument("--recolour", action="append", help="FROM:TO=HUE in degrees (repeatable)")
        parser.add_argument("--sat", type=float, default=1.0, help="with --recolour: the moved texels' saturation x")
        parser.add_argument("--val", type=float, default=1.0, help="with --recolour: the moved texels' value x")
        parser.add_argument("--min-sat", type=float, default=0.15, help="with --recolour: greys under this stay")
        parser.add_argument("--proportions", action="append",
                            help="a preset (snaga, uruk, brute, olog, child, cub) and/or group=factor (repeatable)")
    two = sub.add_parser("pin")
    two.add_argument("name")
    two.add_argument("mobs", nargs="+", help="mob keys of data/mobs/mobs.json")
    two.add_argument("--archetype")
    two.add_argument("--said", help="the user's words naming what the model is for (made_for.json `said`)")
    two.add_argument("--tint", help="a colour multiplied into the body's own, #rrggbb")
    two.add_argument("--girth", type=float)
    two.add_argument("--size", type=float, help="times the height the catalogue gives")
    two.add_argument("--height", type=float, help="metres, over --size")
    two.add_argument("--wear", action="append", choices=["staff", "hat", "light", "crown", "circlet", "cloak"],
                     help="an accessory (repeatable)")
    args = p.parse_args()
    {"body": body, "beast": beast, "variant": variant, "pin": pin}[args.command](args)


if __name__ == "__main__":
    main()
