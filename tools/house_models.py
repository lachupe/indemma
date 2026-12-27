#!/usr/bin/env python3
"""FEAT.271: the pilot's house models, from their sources to the installed files with working doors. Nothing is decimated or remeshed.

    python3 tools/house_models.py [NAME ...]

Each is stood with its way-in door on its +Z wall (tools/blender/house_normalise.py: `turn`, `long`), its door cut into a movable leaf
(tools/blender/door_leaves.py), and written to assets/props/meshy-houses/<Name>.glb, with <Name>_open.glb and the cut's report in SCRATCH.
A door is measured from the model's front elevation, in metres: `at` along +X from the middle, `width`, `height`, `sill`. The boat house has no
door on the wall that faces the road, so its leaf is cut from that wall's own planks; its painted door is on the jetty's end, toward the water."""
from __future__ import annotations

import json
import os
import shutil
import struct
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path[:0] = [ROOT, HERE]

import gem_spec  # noqa: E402
from bake.shared import paths  # noqa: E402

BLENDER = paths.machine("BLENDER_BIN")   # machine.conf BLENDER_BIN (tools/machine.sh)
KEEP = os.path.join(os.path.dirname(ROOT), "keep", "meshy", "houses-1123")
OUT = os.path.join(ROOT, "assets", "props", "meshy-houses")
LOOK = {"from_wall": {"thickness": 0.08, "recess": 0.03, "back": True, "reveal": 0.7},
        "from_wall_double": {"thickness": 0.1, "recess": 0.05, "back": True, "reveal": 0.7},
        "planks": {"thickness": 0.08, "recess": 0.03, "back": True, "reveal": 0.5}}
MODELS = {
    "Old_Mill": {"way": "11345 west", "source": "old-mill.glb", "turn": 90, "long": 11.2, "door": {"at": -0.70, "width": 1.76, "height": 2.78, "sill": 0.18, "leaf": "from_wall"}},
    "Small_Cabin": {"way": "101065 east", "source": "small-cabin.glb", "turn": 0, "long": 7.2, "door": {"at": -0.585, "width": 1.24, "height": 2.26, "sill": 0.08, "leaf": "from_wall"}},
    "Cosy_Hut": {"way": "11229 north", "source": "cosy-hut.glb", "turn": 0, "long": 8.8, "clean": "smoke", "door": {"at": -0.06, "width": 1.36, "height": 2.5, "sill": 0.08, "leaf": "from_wall"}},
    "Boat_House": {"way": "11180 west", "source": os.path.join("..", "models-1123", "boat-house-v2.glb"), "turn": -90, "long": 10.4, "door": {"at": 0.675, "width": 1.75, "height": 2.7, "sill": 0.125, "leaf": "from_wall"}},
    "Barn": {"way": "11401 north", "source": "barn.glb", "turn": -90, "long": 11.2, "door": {"at": -0.06, "width": 2.58, "height": 1.94, "sill": 0.09, "leaf": "from_wall_double"}},
    "Farmhouse": {"way": "11398 east", "source": os.path.join(ROOT, "assets", "props", "meshy-urgent", "Village_House_Thatched_Long.glb"), "turn": 0, "long": 11.2,
                  "door": {"at": -1.41, "width": 2.05, "height": 1.9, "sill": 0.06, "leaf": "from_wall"}},
    # The types of the rollout (plan.md section 3): each door measured once, at the size the type is drawn (`long`). `way` names the leaf; the game finds a
    # leaf by being one, whichever house stands the type. The shed's source is the one-door copy tools/blender/close_door.py made (its west door closed).
    "Hut_Round": {"way": "type door", "source": os.path.join(ROOT, "assets", "props", "meshy-generated", "Hut_Round_Hide.glb"), "turn": 0, "long": 7.2,
                  "door": {"at": -0.05, "width": 1.32, "height": 1.65, "sill": 0.03, "leaf": "from_wall"}},
    "Dunland_Round": {"way": "type door", "source": os.path.join(ROOT, "assets", "props", "meshy-next", "Dunland_Round_House.glb"), "turn": 0, "long": 8.8,
                      "door": {"at": 0.03, "width": 1.09, "height": 1.65, "sill": 0.04, "leaf": "from_wall"}},
    "Tudor_Cottage": {"way": "type door", "source": os.path.join(ROOT, "assets", "town", "meshy-mannish", "Tudor_Cottage.glb"), "turn": 0, "long": 8.8,
                      "door": {"at": -0.03, "width": 1.85, "height": 2.7, "sill": 0.2, "leaf": "from_wall"}},
    "Village_Timber": {"way": "type door", "source": os.path.join(ROOT, "assets", "props", "meshy-urgent", "Village_House_Timber_Mannish.glb"), "turn": 0, "long": 10.4,
                       "door": {"at": -0.02, "width": 2.2, "height": 3.0, "sill": 0.03, "leaf": "from_wall"}},
    "Timbered_House": {"way": "type door", "source": os.path.join(ROOT, "assets", "town", "meshy-mannish", "Timbered_House.glb"), "turn": 0, "long": 10.4,
                       "door": {"at": 0.0, "width": 1.4, "height": 2.75, "spring": 2.1, "sill": 0.06, "leaf": "from_wall"}},
    "House_Ruined": {"way": "type door", "source": os.path.join(ROOT, "assets", "props", "meshy-p1", "House_Ruined.glb"), "turn": 0, "long": 10.4,
                     "door": {"at": -0.5, "width": 1.4, "height": 2.45, "sill": 0.05, "leaf": "from_wall"}},
    "Dark_Chapel": {"way": "type door", "source": os.path.join(ROOT, "assets", "props", "meshy-mapedits", "Dark_Chapel.glb"), "turn": 0, "long": 12.8,
                    "door": {"at": 0.0, "width": 1.94, "height": 3.8, "sill": 0.2, "leaf": "from_wall"}},
    "Small_Shed": {"way": "type door", "source": os.path.join("..", "models-1123", "small-shed-one-door.glb"), "turn": -90, "long": 7.2,
                   "door": {"at": 0.0, "width": 2.1, "height": 3.05, "sill": 0.1, "leaf": "from_wall"}},
    # The eleven of 2026-11-23 (keep/meshy/buildings-1123, prompts.md there). `depth`: the large barn's mesh came out longer than its picture; `fill`: the hole left in its gable. `clean: turf_back`: a hill's back drawn in its own turf.
    # The tent's second flap is left painted shut; the treehouse's door stands on its deck, up the ladder.
    "Ruined_Cabin": {"way": "type door", "source": os.path.join("..", "buildings-1123", "001-ruined-wooden-cabin.glb"), "turn": 0, "long": 7.2,
                     "door": {"at": 0.75, "width": 1.2, "height": 2.4, "sill": 0.05, "leaf": "from_wall"}},
    "Ruined_Stone_Cottage": {"way": "type door", "source": os.path.join("..", "buildings-1123", "002-ruined-stone-cottage.glb"), "turn": -90, "long": 8.8,
                             "door": {"at": 1.1, "width": 1.3, "height": 2.6, "sill": 0.05, "leaf": "from_wall"}},
    "Treehouse": {"way": "type door", "source": os.path.join("..", "buildings-1123", "003-treehouse-platform.glb"), "turn": 0, "long": 10.4,
                  "door": {"at": -0.69, "width": 1.0, "height": 1.77, "sill": 4.79, "leaf": "from_wall"}},
    "Large_Barn": {"way": "type door", "source": os.path.join("..", "buildings-1123", "004-large-barn.glb"), "turn": 0, "long": 12.8, "depth": 0.7, "fill": [1.75, 3.7],
                   "door": {"at": 0.0, "width": 2.9, "height": 2.95, "sill": 0.05, "leaf": "from_wall_double"}},
    "Hobbit_Long_Burrow": {"way": "type door", "source": os.path.join("..", "buildings-1123", "005-hobbit-long-burrow.glb"), "turn": 0, "long": 10.4, "clean": "turf_back",
                           "door": {"at": -3.02, "width": 1.66, "height": 1.8, "spring": 0.97, "sill": 0.05, "leaf": "from_wall"}},
    "Large_Tent": {"way": "type door", "source": os.path.join("..", "buildings-1123", "006-large-tent.glb"), "turn": -90, "long": 11.2,
                   "door": {"at": -0.03, "width": 1.02, "height": 1.97, "sill": 0.04, "leaf": "from_wall"}},
    "Orc_Log_House": {"way": "type door", "source": os.path.join("..", "buildings-1123", "007-orc-log-building.glb"), "turn": 0, "long": 8.8,
                      "door": {"at": -0.15, "width": 1.25, "height": 1.95, "sill": 0.05, "leaf": "from_wall"}},
    "Hobbit_Two_Wing": {"way": "type door", "source": os.path.join("..", "buildings-1123", "008-hobbit-two-wing-smial.glb"), "turn": 0, "long": 10.4, "clean": "turf_back",
                        "door": {"at": -0.01, "width": 1.55, "height": 1.65, "spring": 0.85, "sill": 0.1, "leaf": "from_wall"}},
    "Hobbit_Hole": {"way": "type door", "source": os.path.join("..", "buildings-1123", "009-hobbit-one-room-hole.glb"), "turn": 0, "long": 7.2,
                    "door": {"at": -0.08, "width": 1.75, "height": 1.9, "spring": 1.0, "sill": 0.08, "leaf": "from_wall"}},
    "Hobbit_Overgrown": {"way": "type door", "source": os.path.join("..", "buildings-1123", "010-hobbit-overgrown-hole.glb"), "turn": 0, "long": 8.8,
                         "door": {"at": -0.9, "width": 1.02, "height": 1.62, "spring": 0.95, "sill": 0.06, "leaf": "from_wall"}},
    "Hobbit_Great": {"way": "type door", "source": os.path.join("..", "buildings-1123", "011-hobbit-great-smial.glb"), "turn": 0, "long": 12.8,
                     "door": {"at": -0.01, "width": 1.4, "height": 1.42, "spring": 0.72, "sill": 0.18, "leaf": "from_wall"}},
    # The Shire's low houses (the user, 2026-11-23: no two-storey Men's houses in the Shire): the owned hobbit-house models (data/props/hobbit_holes.json), each door from its measured patch; two have an open doorway, closed by a plank leaf at the stated `face`.
    "Hobbit_Stone_Cottage": {"way": "type door", "source": os.path.join(ROOT, "assets", "town", "meshy-shire", "Hobbit_Stone_Cottage.glb"), "turn": 0, "long": 9.6,
                             "door": {"at": 0.05, "width": 2.21, "height": 2.4, "spring": 1.3, "sill": 0.24, "leaf": "from_wall"}},
    "Hobbit_Thatched_Cottage": {"way": "type door", "source": os.path.join(ROOT, "assets", "town", "meshy-shire", "Hobbit_Thatched_Cottage.glb"), "turn": 0, "long": 8.8,
                                "door": {"at": 0.0, "width": 1.06, "height": 1.89, "spring": 1.36, "sill": 0.35, "face": -3.22, "leaf": "planks"}},
    "Hobbit_Low_Thatch": {"way": "type door", "source": os.path.join(ROOT, "assets", "town", "meshy-shire", "Hobbit_Small_Hole_A.glb"), "turn": 0, "long": 8.8,
                          "door": {"at": -0.2, "width": 1.54, "height": 1.63, "spring": 0.86, "sill": 0.35, "face": -3.03, "leaf": "planks"}},
    # The elven places' houses (ADR 0126: no Mannish house in an elven place), FIX.734: made again 2026-11-30 from the kept pictures with Meshy meshy-t2.5
    # Smart Topology at 30,000 (the user: "very high polygon count", "This is not a lowpoly compatible image"), N1 texture; keep/meshy/elven-*-t25-30k.
    # The cottage's pointed double door stands right of the middle, the two-storey house's left of it, each measured on the front elevation at `long`.
    "Elven_Cottage": {"way": "type door", "source": os.path.join("..", "elven-cottage-t25-30k", "model.glb"), "turn": 0, "long": 12.0,
                      "door": {"at": 1.66, "width": 1.22, "height": 2.0, "spring": 1.45, "sill": 0.55, "leaf": "from_wall"}},
    "Elven_House": {"way": "type door", "source": os.path.join("..", "elven-house-t25-30k", "model.glb"), "turn": 0, "long": 8.8,
                    "door": {"at": -1.66, "width": 1.37, "height": 1.93, "spring": 1.4, "sill": 0.57, "leaf": "from_wall"}},
}

PIECES = os.path.join(ROOT, "data", "props", "imported_pieces.json")
WHAT = {"Old_Mill": "an old Mannish watermill of stone and dark timber under a shingle roof, its oak wheel on one gable end, a door in its long wall",
        "Small_Cabin": "a small weathered plank cabin under ragged thatch with a stone chimney, a plank door and a shuttered window",
        "Cosy_Hut": "a cosy white-plastered cottage under deep thatch with a stone chimney, a wooden door between two shuttered windows (smoke ribbon and shutter smear removed)",
        "Boat_House": "a weathered timber boathouse under a plank roof, a framed plank door in its long wall and a broken jetty on its south end",
        "Barn": "a neat timber barn under thatch on a fieldstone footing, double doors in its gable end",
        "Farmhouse": "the thatched long house, its door cut into a leaf for the Small Farmhouse",
        "Hut_Round": "a round hide hut under a pole roof, a dark plank door", "Dunland_Round": "a Dunlending round house of daub on a stone footing under thatch, a plank door",
        "Tudor_Cottage": "a timber-framed Mannish cottage on a stone ground floor, a panelled door", "Village_Timber": "a Mannish village house, stone below and timber frame above, a plank door",
        "Timbered_House": "a timbered Mannish house on stone, an arched plank door", "House_Ruined": "a ruined brick house, two storeys fallen in, its chimney standing, a shut door",
        "Dark_Chapel": "a dark stone chapel with a bell cote, an iron-bound door",
        "Small_Shed": "a small plank shed on a fieldstone footing, its one door in a long wall (the other closed with the wall's own planks), a window in each gable",
        "Ruined_Cabin": "an abandoned log and plank cabin, its ridge sagging and half its roof fallen in, a battered plank door", "Ruined_Stone_Cottage": "a roofless fieldstone cottage, walls broken, a few rafters left, an old plank door",
        "Treehouse": "a small plank house on a railed round deck in the fork of an old oak, a rope ladder up to its door", "Large_Barn": "a huge red timber barn under old shingles on a fieldstone foot, wide double doors in its gable, a hay-loft hatch above",
        "Hobbit_Long_Burrow": "a long low turfed hobbit burrow, a round green door at one end of a white plaster front with three round windows", "Large_Tent": "a large ridge tent of patched canvas and hide on oak poles, one door flap (the far end's flap stays shut)",
        "Orc_Log_House": "a long crude orc hut of unpeeled logs under a lumpy roof of hide and straw, an iron-bound door, crossed axes daubed beside it", "Hobbit_Two_Wing": "a broad turfed smial with two whitewashed wings, a round blue door in its recessed middle, two chimneys",
        "Hobbit_Hole": "a small turfed hobbit hole, a round olive door in a front of old stone and timber, one round window, a stubby chimney", "Hobbit_Overgrown": "an abandoned hobbit hole under rank grass, a crooked round door under a sagging porch, a broken window, a fallen chimney",
        "Hobbit_Great": "a great smial in a long green hill, a round green door under a timber porch, rows of round windows on both sides, two chimneys",
        "Hobbit_Stone_Cottage": "a low hobbit house of pale stone under a mossy turf roof, a round orange door between two round windows",
        "Hobbit_Thatched_Cottage": "a small white hobbit cottage under a brown thatch with a chimney, a round door",
        "Hobbit_Low_Thatch": "a small low round hobbit house under a grey thatch, a round door between round windows, a path",
        "Elven_Cottage": "an elven cottage of white carved stone and pale wood posts under curved grey slate eaves, vines on its walls, a pointed double door",
        "Elven_House": "a two-storey elven house of white stone and pale wood under steep grey slate with upswept gables, a dormer, ivy, a pointed double door under a porch"}


WAY_IN = "the way in"


def blender(script, *args):
    done = subprocess.run([BLENDER, "-b", "--factory-startup", "-P", os.path.join(HERE, "blender", script), "--", *args], capture_output=True, text=True, timeout=300)
    lines = [l for l in done.stdout.splitlines() if l.startswith(("house_normalise", "door_leaves", "TRIAL")) or "Error" in l]
    print("\n".join(l[:220] for l in lines))
    if done.returncode != 0 or "Traceback" in done.stderr + done.stdout:
        sys.exit("house_models: %s failed" % script)


def install(source, target):
    """`source` as a new file at `target`: a checkout's store files are hard links shared with other checkouts, so never written through."""
    fresh = target + ".new"
    shutil.copyfile(source, fresh)
    os.replace(fresh, target)


def extract_texture(path, name):
    """The texture Godot's import reads beside the model (`<name>_Image_0.<ext>`), from the model itself: the import keeps a file already there,
    so a replaced model would be drawn in its old texture."""
    with open(path, "rb") as handle:
        blob = handle.read()
    size = struct.unpack("<I", blob[12:16])[0]
    doc = json.loads(blob[20:20 + size])
    image = doc["images"][0]
    view = doc["bufferViews"][image["bufferView"]]
    start = 20 + size + 8 + view.get("byteOffset", 0)
    with tempfile.NamedTemporaryFile(delete=False) as handle:
        handle.write(blob[start:start + view["byteLength"]])
    install(handle.name, os.path.join(OUT, "%s_Image_0.%s" % (name, "png" if image["mimeType"].endswith("png") else "jpg")))
    os.unlink(handle.name)


def piece_row(name):
    """The piece's row in data/props/imported_pieces.json, {} where the model has none yet."""
    with open(PIECES, encoding="utf-8") as handle:
        return json.load(handle)["pieces"].get("houses_" + name.lower(), {})


def ruin(name):
    """Whether the model stands for a ruined house (its row's `entrance.looks`): its inside is seen, so door_leaves cuts it "open"."""
    return "ruined_house" in piece_row(name).get("entrance", {}).get("looks", [])


def build(name, row, scratch):
    stood = os.path.join(scratch, name + "_stood.glb")
    args = ["--input", os.path.join(KEEP, row["source"]), "--output", stood, "--turn", str(row["turn"]), "--long", str(row["long"])]
    blender("house_normalise.py", *(args + (["--clean", row["clean"]] if row.get("clean") else []) + (["--depth", str(row["depth"])] if row.get("depth") else [])
                                         + (["--fill", ",".join(str(v) for v in row["fill"])] if row.get("fill") else [])))
    door = row["door"]
    opening = {"name": gem_spec.leaf_name(row["way"]), "wall": "S", **door, **LOOK[door["leaf"]], **({"open": True} if ruin(name) else {})}
    spec = os.path.join(scratch, name + ".json")
    with open(spec, "w", encoding="utf-8") as handle:
        json.dump({"openings": [opening]}, handle)
    stem = os.path.join(scratch, name)
    blender("door_leaves.py", "--input", stood, "--spec", spec, "--output", stem)
    os.makedirs(OUT, exist_ok=True)
    install(stem + "_closed.glb", os.path.join(OUT, name + ".glb"))
    extract_texture(os.path.join(OUT, name + ".glb"), name)
    with open(stem + "_openings.json", encoding="utf-8") as handle:
        return json.load(handle)


def register(name, row, got):
    """The piece's row in data/props/imported_pieces.json (`houses_<name>`), its door measured and its cut recorded as a gem block's."""
    door = row["door"]
    size_class = "small" if door["width"] <= gem_spec.WIDTH_RANGE["small"][1] else "large"
    measured = gem_spec.measure(os.path.join(OUT, name + ".glb"))
    gem = {"size": measured["size"], "floor": 0.0, "sink": 0.0,
           "doors": [{"bearing": 90, "at": -door["at"], "width": door["width"], "height": door["height"], "sill": door["sill"], "size": size_class,
                      "leaf": "double" if door["leaf"] == "from_wall_double" else "single", "name": WAY_IN}],
           "measured": "2026-11-23, the front elevation (tools/house_models.py)",
           "leaves": {"source": "res://" + os.path.relpath(row["source"], ROOT) if os.path.isabs(row["source"]) else os.path.normpath(os.path.join("keep/meshy/houses-1123", row["source"])),
                      "openings": {WAY_IN: {"kind": door["leaf"], "nodes": got["nodes"]}}}}
    entry = {"path": "res://assets/props/meshy-houses/%s.glb" % name, "width": measured["size"][0], "depth": measured["size"][1], "height": measured["height"],
             "gem": gem, "centre": True, "kit": "houses-1123", "item": list(MODELS).index(name) + 1, "what": WHAT[name]}
    if "entrance" in piece_row(name):
        entry["entrance"] = piece_row(name)["entrance"]
    with open(PIECES, encoding="utf-8") as handle:
        lines = handle.read().split("\n")
    key = '\t\t"houses_%s": ' % name.lower()
    text = key + json.dumps(entry, ensure_ascii=False)
    at = next((i for i, line in enumerate(lines) if line.startswith(key)), None)
    if at is not None:
        lines[at] = text + ("," if lines[at].endswith(",") else "")
    else:
        end = max(i for i, line in enumerate(lines) if line == "\t}")
        lines[end - 1] = lines[end - 1].rstrip(",") + ","
        lines.insert(end, text)
    with open(PIECES, "w", encoding="utf-8") as handle:
        handle.write("\n".join(lines))


def main(argv=None):
    names = (sys.argv[1:] if argv is None else argv) or list(MODELS)
    scratch = os.environ.get("HOUSE_MODELS_SCRATCH") or tempfile.mkdtemp(prefix="house-models-")
    os.makedirs(scratch, exist_ok=True)
    for name in names:
        got = build(name, MODELS[name], scratch)
        register(name, MODELS[name], got)
        print("%s: %s" % (name, json.dumps(got["nodes"])))
    print("house_models: scratch", scratch)
    return 0


if __name__ == "__main__":
    sys.exit(main())
