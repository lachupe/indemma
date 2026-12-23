#!/usr/bin/env python3
"""The player bodies remade in Tripo Studio by hand (FEAT.110): one body per picked portrait, made from a T-pose
picture Codex draws from that portrait.

The user, 2026-10-24: "we will take an avatar image, pick one and then you will prepare a special place for chatgpt,
where it can read image, description and generate a T pos image for that. I will then have to do manual work in
studio UI and at the end save zip file with the model somewhere ... which you can process." The steps, and who does
each, are in docs/tasks/player-bodies/README.md.

    tools/player_bodies.py plan --picks FILE     write data/players/body-plan.json from the picked avatar ids
    tools/player_bodies.py status                each body's step: picture wanted, picture ready, model in, done
    tools/player_bodies.py proportions           each T-pose picture's fingertip span over its height (under 0.92: redraw)
    tools/player_bodies.py body-proportions [CODE|NAME ...] [--dry]
                                                 measure every installed humanoid player body from its master (height,
                                                 span, leg, torso); in one pass shorten legs over their race's line and
                                                 lengthen arms under SPAN_LINE (tools/blender/body_proportions.py),
                                                 installed again with its tiers (Tripo bodies and Schu only; Meshy
                                                 bodies measured, never changed); the body before kept in
                                                 keep/<master folder>/before-proportions/
    tools/player_bodies.py intake [--from DIR] [--dry]
                                                 take Tripo zips or GLBs named with a body's code (pb01..) from the downloads
                                                 folder into keep/tripo-studio/player-bodies/<code>/
    tools/player_bodies.py install CODE NAME --shows WORDS [--names WORD,WORD] [--park FILE ...] [--zip FILE]
                                      [--fingers Right[:Ring,Pinky]]
                                                 the body's newest zip in keep/ as assets/creatures/tripo/players/
                                                 NAME.glb: refused without a rig; 1K with its 2K/4K tiers, its portrait's
                                                 `body` (assets/ui/avatars/index.json, the one list of player bodies),
                                                 the earlier body --park names added to the race's parked_bodies in
                                                 data/races.json; then ./run.sh --headless
                                                 --import, the gate, tools/store.sh push --only=creatures,texture_variants;
                                                 --shows and --names say what the body shows and how somebody would
                                                 search it (its race is added), kept in the things database;
                                                 --fingers SIDE[:FINGER,...] (repeatable) first gives that hand's finger
                                                 skin back to the finger it lies on (tools/blender/finger_weights.py),
                                                 for a body whose finger-tip check fails (pb10, 2026-12-20)

plan keeps a body's code and anything already recorded (picture, models) when it is run again. The T-pose picture
goes into the picture library as players/tpose/<code>-<name> (img.py import); status reads it from there. A file
whose name holds no code stays where it is and is listed. Nothing is ever deleted: intake moves the zip into keep/.
"""

import argparse
import glob
import json
import os
import re
import shutil
import subprocess
import sys
import time
import zipfile

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, os.path.dirname(HERE))
sys.path.insert(0, HERE)
from thingsdb import core  # noqa: E402

from bake.shared import paths as store_paths  # noqa: E402

PLAN = os.path.join(ROOT, "data", "players", "body-plan.json")
AVATARS = os.path.join(ROOT, "assets", "ui", "avatars")
RACES = os.path.join(ROOT, "data", "races.json")
CODE = re.compile(r"(?<![a-z0-9])pb(\d{2})(?![0-9])", re.I)
## The house T-pose picture (tools/meshy/family.json's character class) with the open hands of the finger-rigged
## orc (images: orc/figures/orc-warrior-male-open-hands): Tripo's rig v3 has finger bones.
## The arms full length (FEAT.110 review, 2026-10-25, the user: "somehow all tripo models have very short hands"): the
## first pictures were drawn on a tall 1024x1536 canvas, where a T-pose as wide as it is tall does not fit, and came back
## with the arms shortened to fit (fingertip span 0.68 to 0.87 of the height, a real adult's about 1.0); Tripo modelled
## them as drawn. Square now, and said in words; `proportions` measures each picture.
TPOSE = ("A single full-body character from head to feet in a T-pose, arms straight out to the sides at shoulder height, "
         "the arms full length: from fingertip to fingertip as wide as the figure is tall, as a real adult's are. The "
         "whole figure, both hands included, fits inside the square picture with a margin; never shorten the arms to "
         "fit. Legs slightly apart, facing the viewer, realistic adult proportions, on a plain light grey background, "
         "nothing else in "
         "the picture, no text. A realistic, finely detailed 3D game character in the reference portrait's own look, "
         "sober and weathered, Middle-earth in Tolkien's own tone: muted earthy colours, matte, not cartoonish, not "
         "glossy, no glow. The same individual as the reference portrait: "
         "the same face, hair, skin, build, clothing, colours and materials, continued down to the feet in the same "
         "style. HANDS: both hands open and flat, palms facing down, all five fingers straight and slightly apart so "
         "each finger and the thumb are clearly separate. No weapon, no scabbard, no shield, nothing in the hands, "
         "no cloak hiding the arms or legs; a cloak or robe may hang to the knees at most, so the legs read.")
BEAST = ("A single full-body {what} standing square on all four legs in a calm neutral stance, head level, seen from "
         "the front three-quarters so all four legs and the full length of the body show, on a plain light grey "
         "background, nothing else in the picture, no text. Natural animal anatomy, realistic proportions, muted "
         "earthy colours, matte, no glow, no saddle, no harness. The same animal as the reference portrait: the same "
         "fur, colour, face and build.")
SIZE = {"humanoid": "1024x1024", "beast": "1536x1024"}
## A T-pose picture whose fingertip span is less than this share of the figure's height has its arms short: redraw it.
SPAN_FLOOR = 0.92
## Words of the avatar prompt that describe the individual (the rest is portrait framing).
KEEP_LINES = ("Subject:", "Class cues:", "Variation", "Race cues:", "Style:", "Look:")
## A free-form portrait prompt's sentences about the picture rather than the person.
FRAMING = re.compile(r"use case|asset|portrait|bust|hud|circle|circular|square|backdrop|background|crop|frame|"
                     r"framing|camera|studio|lighting|watermark|centered|percent|%|boundary|silhouette|shoulders visible|"
                     r"upper shoulders|no text", re.I)


def read(path, default=None):
    if not os.path.exists(path):
        return default
    with open(path) as f:
        return json.load(f)


def write(path, data):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    tmp = path + ".tmp"
    with open(tmp, "w") as f:
        json.dump(data, f, indent=1, ensure_ascii=False)
        f.write("\n")
    os.replace(tmp, path)


def describe(prompt):
    """The lines of a portrait prompt that say who the person is, without the bust framing."""
    lines = [line.strip() for line in prompt.splitlines()]
    kept = [line for line in lines if line.startswith(KEEP_LINES)]
    if kept:
        return " ".join(kept)
    sentences = re.split(r"(?<=[.!])\s+", " ".join(lines))
    return " ".join(s for s in sentences if not FRAMING.search(s)).strip()


def heights():
    return {race["id"]: race.get("height") for race in read(RACES)["races"]}


def make_plan(picks):
    index = {a["id"]: a for a in read(os.path.join(AVATARS, "index.json"))["avatars"]}
    prompts = {a["id"]: a for a in read(os.path.join(AVATARS, "prompts.json"))["assets"]}
    before = read(PLAN, {"bodies": []})
    old = {b["avatar"]: b for b in before["bodies"]}
    tall = heights()
    used = {int(b["code"][2:]) for b in old.values()}
    bodies = []
    for avatar_id in picks:
        avatar = index.get(avatar_id)
        if avatar is None:
            sys.exit("player_bodies.py: %s is not in assets/ui/avatars/index.json" % avatar_id)
        body = old.get(avatar_id)
        if body is None:
            number = next(n for n in range(1, 100) if n not in used)
            used.add(number)
            body = {"code": "pb%02d" % number, "avatar": avatar_id}
        beast = avatar["race"] == "beorning-bear"
        race = "man" if avatar["race"] in ("beorning-bear", "zaugurz") and not beast else avatar["race"]
        name = re.sub(r"-+", "-", avatar_id.replace("--", "-"))
        who = describe(prompts.get(avatar_id, {}).get("prompt", ""))
        if beast:
            prompt = BEAST.format(what="great brown bear, a Beorning in bear form") + " " + who
        else:
            height = tall.get("orc" if avatar["race"] == "zaugurz" else race)
            prompt = "%s The character: %s About %s m tall." % (TPOSE, who.rstrip(".") + ".", height)
        body.update({
            "name": name,
            "kind": "beast" if beast else "humanoid",
            "race": avatar["race"], "subrace": avatar.get("subrace", ""), "sex": avatar["sex"],
            "class": avatar["class"], "style": avatar.get("style", ""),
            "reference": avatar["image"],
            "description": who,
            "tpose": {"picture": "players/tpose/%s-%s" % (body["code"], name), "size": SIZE["beast" if beast else
                                                                                               "humanoid"],
                      "prompt": prompt},
            "tripo": {"zip_name": "%s-%s-tripo.zip" % (body["code"], name),
                      "rig": "quadruped" if beast else "biped (rig v3, finger bones)", "texture": "4K"},
        })
        body.setdefault("models", [])
        bodies.append(body)
    data = {"schema": 1,
            "_comment": ["Player bodies remade in Tripo Studio (FEAT.110). Written by tools/player_bodies.py plan; "
                         "the steps are in docs/tasks/player-bodies/README.md. Codex reads 'reference' (the portrait, "
                         "a repository path) and 'tpose.prompt', and files its picture with tools/images/img.py import "
                         "as 'tpose.picture'. The user names the Tripo zip with the body's code, as 'tripo.zip_name'."],
            "bodies": sorted(bodies, key=lambda b: b["code"])}
    data.update({key: value for key, value in before.items() if key not in data})
    write(PLAN, data)
    print("wrote %s: %d bodies" % (os.path.relpath(PLAN, ROOT), len(bodies)))


def keep_dir():
    return os.path.join(store_paths.keep(), "tripo-studio", "player-bodies")


def picture_ready(picture_id):
    return os.path.exists(os.path.join(store_paths.store("images"), picture_id + ".png"))


def step(body):
    if any(m.get("installed") for m in body.get("models", [])):
        return "installed"
    if body.get("models") and all("no rig" in m.get("note", "") for m in body["models"]):
        return "no rig: download it again from Tripo Studio with the rig"
    if body.get("models"):
        return "not installed: " + (body["models"][-1].get("note") or "model in keep/")
    if picture_ready(body["tpose"]["picture"]):
        span = picture_span(body)
        if span is not None and span < SPAN_FLOOR:
            return "picture's arms short (span %.2f of the height): redraw it" % span
        return "picture ready: make it in Tripo"
    return "picture wanted (Codex)"


def picture_span(body):
    """The T-pose picture's width over its height, measured on what differs from the background: for a figure in a
    T-pose, its fingertip span over its height (a real adult's is about 1.0). None for a beast or no picture."""
    if body.get("kind") != "humanoid":
        return None
    path = os.path.join(store_paths.store("images"), body["tpose"]["picture"] + ".png")
    if not os.path.exists(path):
        return None
    try:
        import numpy
        from PIL import Image
    except ImportError:
        return None
    pixels = numpy.asarray(Image.open(path).convert("RGB")).astype(int)
    edge = numpy.concatenate([pixels[:8].reshape(-1, 3), pixels[:, :8].reshape(-1, 3), pixels[:, -8:].reshape(-1, 3)])
    figure = numpy.abs(pixels - numpy.median(edge, axis=0)).sum(2) > 40
    ys, xs = numpy.nonzero(figure)
    if len(xs) == 0:
        return None
    x0, x1 = numpy.percentile(xs, [0.1, 99.9])
    y0, y1 = numpy.percentile(ys, [0.1, 99.9])
    return float((x1 - x0) / max(y1 - y0, 1.0))


def proportions():
    for body in read(PLAN)["bodies"]:
        span = picture_span(body)
        if span is None:
            continue
        print("%-5s %-46s span/height %.2f%s" % (body["code"], body["name"], span,
                                                "  arms short: redraw" if span < SPAN_FLOOR else ""))


def status():
    plan = read(PLAN)
    if not plan:
        sys.exit("player_bodies.py: no plan yet; run plan --picks FILE")
    for body in plan["bodies"]:
        print("%-5s %-46s %s" % (body["code"], body["avatar"], step(body)))


def intake(source, dry):
    plan = read(PLAN)
    by_code = {b["code"].lower(): b for b in plan["bodies"]}
    # A zip (FBX and its texture) or a GLB straight from Tripo Studio: both carry the rig (pb31, 2026-10-24).
    found = sorted(glob.glob(os.path.join(source, "*.zip")) + glob.glob(os.path.join(source, "*.glb")))
    unknown = []
    for path in found:
        match = CODE.search(os.path.basename(path))
        body = by_code.get("pb" + match.group(1)) if match else None
        if body is None:
            unknown.append(os.path.basename(path))
            continue
        dest_dir = os.path.join(keep_dir(), body["code"])
        dest = os.path.join(dest_dir, os.path.basename(path))
        print("%s  %s -> %s" % (body["code"], os.path.basename(path), dest))
        if dry:
            continue
        os.makedirs(dest_dir, exist_ok=True)
        if os.path.exists(dest):
            stem, ext = os.path.splitext(dest)
            dest = "%s-%s%s" % (stem, time.strftime("%Y%m%d-%H%M%S"), ext)
        shutil.move(path, dest)
        body["models"].append({"zip" if path.endswith(".zip") else "glb": os.path.relpath(dest, store_paths.keep()), "at": time.strftime("%Y-%m-%d %H:%M"),
                               "size": os.path.getsize(dest)})
    if not dry:
        write(PLAN, plan)
    for name in unknown:
        print("no body code (pb01..) in its name, left where it is: %s" % name)
    if not found:
        print("no zip or GLB in %s" % source)


RACE_TABLE = os.path.join(ROOT, "data", "races.json")
PLAYERS = "res://assets/creatures/tripo/players/"
RACE_OF = {"zaugurz": "orc", "beorning-bear": "man"}


def blender():
    found = os.environ.get("BLENDER") or shutil.which("blender") or os.path.expanduser("~/opt/blender/blender")
    if not os.path.exists(found):
        sys.exit("player_bodies.py: no Blender (BLENDER, blender on PATH, or ~/opt/blender/blender)")
    return found


def run_blender(script, *args):
    """A headless Blender step at the machine's niceness; the JSON its line starting with `tag` prints."""
    command = ["nice", "-n", str(store_paths.nice()), blender(), "-b", "--factory-startup", "-P",
               os.path.join(HERE, "blender", script[0]), "--", *args]
    out = subprocess.run(command, capture_output=True, text=True).stdout
    line = next((l for l in out.splitlines() if l.startswith(script[1] + " {")), None)
    if line is None:
        sys.exit("player_bodies.py: %s printed no result:\n%s" % (script[0], out[-2000:]))
    return json.loads(line[len(script[1]) + 1:])


def set_list(text, race_id, field, paths):
    races = list(re.finditer(r'"id": "([^"]+)", "name": "[^"]+", "side"', text))
    start = next(m.start() for m in races if m.group(1) == race_id)
    end = next((m.start() for m in races if m.start() > start), len(text))
    block = text[start:end]
    match = re.search(r'"%s": \[[^\]]*\]' % field, block)
    value = '"%s": %s' % (field, json.dumps(paths))
    if match:
        block = block[:match.start()] + value + block[match.end():]
    else:
        anchor = re.search(r'\n(\t+)"id": "[^"]+", "name": "[^"]+", "side"[^\n]*', block)
        block = block[:anchor.end()] + "\n" + anchor.group(1) + value + "," + block[anchor.end():]
    return text[:start] + block + text[end:]


def install(code, name, park, chosen, fingers=(), shows="", names=()):
    plan = read(PLAN)
    body = next((b for b in plan["bodies"] if b["code"] == code), None)
    if body is None:
        sys.exit("player_bodies.py: no body %s in the plan" % code)
    try:
        names = core.body_names(shows, [*names, body["race"]])
    except ValueError as lacking:
        sys.exit("player_bodies.py: %s" % lacking)
    zips = [m for m in body["models"] if "zip" in m]
    model = next((m for m in zips if os.path.basename(m["zip"]) == chosen), None) if chosen else \
        max(zips, key=lambda m: m["at"], default=None)
    if model is None:
        sys.exit("player_bodies.py: %s has no zip in keep/ (intake first)" % code)
    archive = os.path.join(store_paths.keep(), model["zip"])
    unpacked = os.path.splitext(archive)[0]
    with zipfile.ZipFile(archive) as z:
        z.extractall(unpacked)
    fbx = sorted(glob.glob(os.path.join(unpacked, "**", "*.fbx"), recursive=True))
    if not fbx:
        sys.exit("player_bodies.py: no FBX in %s" % archive)
    converted = unpacked + ".glb"
    found = run_blender(("fbx_to_glb.py", "FBX"), "--input", fbx[0], "--output", converted)
    if not found["bones"]:
        model["note"] = "no rig (0 bones): not installed, download it again with the rig"
        write(PLAN, plan)
        sys.exit("player_bodies.py: %s has no rig (0 bones): download it again from Tripo Studio with the rig" %
                 os.path.basename(archive))
    fixed = []
    for spec in fingers:
        side, _, which = spec.partition(":")
        mended = unpacked + "-fingers.glb"
        extra = ["--fingers", which] if which else []
        fixed.append(run_blender(("finger_weights.py", "FINGERS"), "--input", converted, "--output", mended,
                                 "--hands", side, *extra))
        converted = mended
    facing = run_blender(("facing.py", "FACING"), "--input", converted)
    if "error" in facing or facing.get("left_on_left") is False:
        sys.exit("player_bodies.py: %s: cannot tell which way it faces (%s)" % (os.path.basename(archive), facing))
    full = os.path.join(store_paths.scratch(), "%s_full.glb" % name)
    finished = run_blender(("meshy_finish.py", "MESHY"), "--input", converted, "--output", full, "--smooth",
                           "--texture", "4096", "--turn", str(facing["turn"]))
    path = PLAYERS + name + ".glb"
    subprocess.run([sys.executable, os.path.join(HERE, "meshy", "character_tiers.py"), "install", "--master", full,
                    "--model", path, "--class", "player", "--canonical", "--source",
                    os.path.relpath(converted, store_paths.keep()), "--finish=--smooth"], check=True)
    os.remove(full)
    model.update({"installed": path, "rig": "%d bones" % found["bones"], "triangles": finished.get("tris"),
                  "turn": facing["turn"]})
    if fixed:
        model["fingers"] = {"hands": list(fingers), "moved": [f["moved"] for f in fixed],
                            "tips_set": [t for f in fixed for t in f["tips_set"]]}
    write(PLAN, plan)
    core.record_body(path, shows, names, source=os.path.dirname(model["zip"]))
    earlier = []
    for where, key in (("index.json", "avatars"), ("prompts.json", "assets")):
        table = read(os.path.join(AVATARS, where))
        for avatar in table[key]:
            if avatar["id"] == body["avatar"]:
                if where == "index.json" and avatar.get("body") and os.path.basename(avatar["body"]) in park:
                    earlier.append(avatar["body"])
                avatar["body"] = path
        with open(os.path.join(AVATARS, where), "w") as f:
            f.write(json.dumps(table, indent=2, ensure_ascii=where == "index.json") + "\n")
    race_id = RACE_OF.get(body["race"], body["race"])
    if earlier:
        with open(RACE_TABLE) as f:
            text = f.read()
        race = next(r for r in json.loads(text)["races"] if r["id"] == race_id)
        text = set_list(text, race_id, "parked_bodies", race.get("parked_bodies", []) + earlier)
        json.loads(text)
        with open(RACE_TABLE + ".tmp", "w") as f:
            f.write(text)
        os.replace(RACE_TABLE + ".tmp", RACE_TABLE)
    print("%s %s: %d triangles, %d bones, %s, portrait %s%s" % (code, path, finished.get("tris", 0), found["bones"],
          race_id, body["avatar"], ", parked " + ", ".join(earlier) if earlier else ""))


## body-proportions (the user, 2026-10-25: "Is it possible to manually pull the arms a bit to fit the 1.0 rule?"; "Not
## all tripo body, Schu for example is ok. It needs to do measurement at least"; 2026-11-02: "can you check all models
## and see if we can get hands a bit more longer, like comparable to Schu?"; "at least man female models have way too
## long legs. If possible this could be fixed by changing both directions at the same time ... please check ALL
## models"): every installed humanoid player body is measured from its master in keep/ (tools/blender/
## body_proportions.py) and, in one pass, a leg (hip joint to sole) over its race's LEG_LINE of the height is shortened
## to its LEG_TARGET (thighs and shins only, LEG_FLOOR at most), then a fingertip span under SPAN_LINE of the new height
## is lengthened towards SPAN_TARGET (upper arms and forearms only, ARM_CAP at most, where the sleeves start to smear).
## Schu (Dwarf_Warrior_Female_Schu, span 1.05 and leg 0.45 of the height) is the look the others are brought to.
SPAN_LINE = 0.97
SPAN_TARGET = 0.99
ARM_CAP = 1.40
LEG_FLOOR = 0.80
## The leg (hip joint to sole) over the height: a body over its race's line is brought to the target. Measured this
## way the bodies the user called right lie at 0.51 (Schu 0.506, Orc_Warrior_Male_Tripo 0.510; a real adult's hip
## joint stands at about 0.52), while the long-legged Tripo bodies reach 0.57. Men, elves and orcs come to 0.50, a hair
## under Schu's; dwarves and hobbits, shorter in the leg, to 0.49, so Schu herself stays as she is. Trolls keep their
## own look (None).
LEG_LINE = {"dwarf": 0.51, "hobbit": 0.51, "troll": None, "": 0.505}
LEG_TARGET = {"dwarf": 0.49, "hobbit": 0.49, "troll": None, "": 0.50}
## The bodies changed, by the file name's last word: the Tripo bodies and Schu. The Meshy bodies (2026-11-02 brief:
## the Tripo humanoids) are measured and listed only.
CHANGED = ("_Tripo", "_Schu")
## A body's race by its file name's first words.
NAME_RACE = (("Black_Numenorean", "numenorean"), ("Half_Elf", "half-elf"), ("Beorning", "man"), ("Man", "man"),
             ("Dwarf", "dwarf"), ("Elf", "elf"), ("Hobbit", "hobbit"), ("Orc", "orc"), ("Uruk", "orc"),
             ("Zaugurz", "orc"), ("Troll", "troll"))
FIX_TAG = "body_proportions.py"
TIERS_INDEX = os.path.join(ROOT, "data", "character_texture_tiers.json")


def humanoid_bodies():
    """Every installed player body standing on two legs, as (model path, its tiers entry, its plan model or None)."""
    plan_models = {m["installed"]: (body, m) for body in read(PLAN)["bodies"] for m in body.get("models", [])
                   if m.get("installed")}
    for path, entry in read(TIERS_INDEX)["bodies"].items():
        planned = plan_models.get(path)
        if entry.get("class") != "player" or "quadruped" in entry.get("finish", "") or \
                (planned and planned[0].get("kind") != "humanoid"):
            continue
        yield path, entry, planned


def race_of(name):
    return next((race for prefix, race in NAME_RACE if name.startswith(prefix + "_")), "")


def body_proportions(only, dry):
    """Measures every installed humanoid player body from its master in keep/ and brings its legs and arms to the
    rule in one pass from that master: finished and installed as the body (its 1K canonical and its texture tiers) the
    way install does it. The master is never changed; the body installed before is copied to
    keep/<the master's folder>/before-proportions/ first, to undo it by copying back. Each body's measures before and
    after, its two factors and the undo path go to body-plan.json's `proportions`. Only the Tripo bodies and Schu
    (CHANGED) are changed; the Meshy bodies are measured and listed only (the user, 2026-11-03: "Meshy bodies were
    ok")."""
    plan = read(PLAN)
    records = plan.setdefault("proportions", {})
    print("%-44s %-10s %6s %5s %5s %5s | %5s %5s | %s" % ("body", "race", "height", "span", "leg", "torso", "legs",
                                                           "arms", "after (span, leg)"))
    for path, entry, planned in humanoid_bodies():
        name = os.path.basename(path)[:-len(".glb")]
        code = planned[0]["code"] if planned else ""
        if only and code not in only and name not in only:
            continue
        race = race_of(name)
        line, target = LEG_LINE.get(race, LEG_LINE[""]), LEG_TARGET.get(race, LEG_TARGET[""])
        master = os.path.join(store_paths.keep(), entry["source"])
        rule = ["--target", str(SPAN_TARGET), "--cap", str(ARM_CAP), "--leg-floor", str(LEG_FLOOR), "--leg-line",
                str(line or 0.0), "--leg-target", str(target or 0.0)]
        measured = run_blender(("body_proportions.py", "PROPORTIONS"), "--input", master, "--measure", *rule)
        before = measured["before"]
        fix_legs = measured["legs"] < 0.9999
        fix_arms = measured["arms"] > 1.0001 and (before["span"] < SPAN_LINE or fix_legs)
        row = "%-44s %-10s %6.3f %5.3f %5.3f %5.3f |" % (name, race, before["height"], before["span"], before["leg"],
                                                         before["torso"])
        flags = entry.get("finish", "--smooth").split(";")[0].strip()
        if not (fix_legs or fix_arms):
            print(row + "   -     -   | as it is")
            continue
        done = records.get(path, {})
        if FIX_TAG in entry.get("finish", "") and done.get("rule") == rule:
            print(row + " %5.3f %5.3f | done before: %s" % (done["legs"], done["arms"], done.get("after")))
            continue
        left = "would change" if dry else "measured only (not a Tripo body)" if not name.endswith(CHANGED) else \
            "left: its finish closes the fists, do it by hand" if "close_fists" in entry.get("finish", "") else ""
        if left:
            print(row + " %5.3f %5.3f | %s%s%s" % (measured["legs"], measured["arms"], left,
                  " (legs held, %.3f wanted)" % measured["legs_wanted"] if fix_legs and measured["legs_held"] else "",
                  " (arms held, %.3f wanted)" % measured["arms_wanted"] if measured["arms_held"] else ""))
            continue
        backup = os.path.join(store_paths.keep(), os.path.dirname(entry["source"]), "before-proportions")
        os.makedirs(backup, exist_ok=True)
        for relative in [path] + [entry[t] for t in ("medium", "high") if t in entry]:
            source = os.path.join(ROOT, relative.removeprefix("res://"))
            kept = os.path.join(backup, relative.removeprefix("res://").replace("/", "__"))
            if os.path.exists(source) and not os.path.exists(kept):
                shutil.copy2(source, kept)
        changed = os.path.join(store_paths.scratch(), "%s_proportions.glb" % name)
        full = os.path.join(store_paths.scratch(), "%s_full.glb" % name)
        rule_now = list(rule)
        if not fix_arms:
            rule_now[rule_now.index("--cap") + 1] = "1.0"
        result = run_blender(("body_proportions.py", "PROPORTIONS"), "--input", master, "--output", changed, *rule_now)
        run_blender(("meshy_finish.py", "MESHY"), "--input", changed, "--output", full, *flags.split(), "--texture",
                    "4096")
        subprocess.run([sys.executable, os.path.join(HERE, "meshy", "character_tiers.py"), "install", "--master", full,
                        "--model", path, "--class", entry.get("class", "player"), "--canonical", "--source",
                        entry["source"], "--finish=%s; %s --legs %.3f --arms %.3f first" % (
                            flags, FIX_TAG, result["legs"], result["arms"])], check=True)
        os.remove(full)
        os.remove(changed)
        records[path] = {"code": code, "race": race, "before": result["before"], "after": result["after"],
                         "legs": result["legs"], "arms": result["arms"], "arms_held": result["arms_held"],
                         "arms_wanted": result["arms_wanted"], "rule": rule,
                         "at": time.strftime("%Y-%m-%d"), "undo": os.path.relpath(backup, store_paths.keep())}
        if planned:
            planned[1].pop("arms", None)
        write(PLAN, plan)
        print(row + " %5.3f %5.3f | span %.3f, leg %.3f%s" % (result["legs"], result["arms"], result["after"]["span"],
              result["after"]["leg"], " (arms held, %.3f wanted)" % result["arms_wanted"] if result["arms_held"] else ""))


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = parser.add_subparsers(dest="command", required=True)
    planned = sub.add_parser("plan")
    planned.add_argument("--picks", required=True, help="a file of avatar ids, one per line")
    sub.add_parser("status")
    sub.add_parser("proportions")
    fixed = sub.add_parser("body-proportions")
    fixed.add_argument("codes", nargs="*", help="only these bodies, by code (pb01) or file name (default: every one)")
    fixed.add_argument("--dry", action="store_true", help="measure and say what would be done")
    taken = sub.add_parser("intake")
    taken.add_argument("--from", dest="source", default=None, help="default: the downloads folder")
    taken.add_argument("--dry", action="store_true")
    put = sub.add_parser("install")
    put.add_argument("code")
    put.add_argument("name", help="the body's file name without .glb, e.g. Orc_Scout_Male_Tripo")
    put.add_argument("--shows", help="what the body really shows, in plain words (required)")
    put.add_argument("--names", default="", help="the ordinary names somebody would search, comma-separated")
    put.add_argument("--park", action="append", default=[], help="an earlier body's file name it replaces")
    put.add_argument("--zip", default="", help="which of the body's zips (default: the newest)")
    put.add_argument("--fingers", action="append", default=[],
                     help="SIDE[:FINGER,...]: mend that hand's finger weights first (tools/blender/finger_weights.py)")
    args = parser.parse_args()
    if args.command == "plan":
        with open(args.picks) as f:
            make_plan([line.strip() for line in f if line.strip() and not line.startswith("#")])
    elif args.command == "status":
        status()
    elif args.command == "proportions":
        proportions()
    elif args.command == "body-proportions":
        body_proportions(set(args.codes), args.dry)
    elif args.command == "install":
        install(args.code, args.name, args.park, args.zip, args.fingers, args.shows, args.names.split(","))
    else:
        intake(args.source or store_paths.downloads(), args.dry)


if __name__ == "__main__":
    main()
