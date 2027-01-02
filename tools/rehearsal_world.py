"""The made-up world of the rehearsal bake (tools/rehearsal.py): a small map, its hand layers and its own Arda, laid out as a checkout of its own.

The folder holds copies of bake/, tools/ and the data tables, and links to the rest of the checkout it was made from, so every path a step
takes from its own place in the tree (the map, the overlays, data/world, the store beside the checkout) lies inside the folder. The hand
layers that name rooms are the shipped ones with every row taken out, and the made-up rows laid in."""
from __future__ import annotations

import hashlib
import json
import os
import shutil
import subprocess
import sys
import time

PROJECT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, PROJECT)

from bake.shared import found_layer, hand_layer_files, paths  # noqa: E402
from bake.shared.gzip_io import gzip_writer  # noqa: E402

OWN = ("bake", "data", "tools")
UNREAD = ("docs", "tests")
SHELL = ("PATH", "HOME", "USER", "LOGNAME", "LANG", "LANGUAGE", "TZ")
LAID = ("data/map", "data/world", "data/overlays")
WORLD_KEPT = ("rule_settings.json",)
WORLD_EMPTIED = ("features.json.gz", "features_hand.json", "massifs.json", "mouths_hand.json", hand_layer_files.LAYERS["facts"][0], "map_lineage.json", "readings/cave_sizes.json")
VALE, HOLLOW = "the Made-up Vale", "the Made-up Hollow"
HEIGHTS = "made-up-heights"
CAVE, HOUSE, TREE = "space:made-up-hollow", "space:a-cosy-kitchen", "space:a-stand-of-oaks"
LANE, FORD, END, RIVER_W, RIVER_M, RIVER_E, FIELD, OAKS, SLOPE, CRAG = ("900001", "900002", "900003", "900004", "900005", "900006", "900007", "900008",
                                                                       "900009", "900010")
KITCHEN, LOFT, HALL, PASSAGE, PIT, TOR, BRANCHES = "900011", "900012", "900013", "900014", "900015", "900016", "900017"
BACK = {"north": "south", "south": "north", "east": "west", "west": "east", "up": "down", "down": "up"}

ROOMS = {
    LANE: ("A Quiet Lane", VALE, "ROAD", (0, 0, 0), "A narrow lane of packed earth runs east between low hedges."),
    FORD: ("A Lane above the River", VALE, "ROAD", (1, 0, 0), "The lane follows the river, which runs just south of it."),
    END: ("The Lane's End", VALE, "ROAD", (2, 0, 0), "The lane ends before the door of a small cottage."),
    RIVER_W: ("A Slow River", VALE, "WATER", (0, -1, 0), "The river flows slowly east."),
    RIVER_M: ("A Slow River", VALE, "WATER", (1, -1, 0), "The river flows slowly east."),
    RIVER_E: ("A Slow River", VALE, "WATER", (2, -1, 0), "The river flows slowly east."),
    FIELD: ("A Grassy Field", VALE, "FIELD", (0, 1, 0), "Tall grass covers the field."),
    OAKS: ("A Stand of Oaks", VALE, "FOREST", (1, 1, 0), "Old oaks stand close together here."),
    SLOPE: ("A Rocky Slope", VALE, "HILLS", (2, 1, 0), "A narrow trail winds up the slope to a crag in the east. A dark opening gapes in the rock to the north."),
    CRAG: ("A Bare Crag", VALE, "MOUNTAINS", (3, 1, 0), "Wind blows over the bare rock high above the slope."),
    BRANCHES: ("In the Branches", VALE, "FOREST", (1, 1, 1), "High in the branches of the oldest oak a few planks make a floor."),
    TOR: ("A Flat Rock", VALE, "MOUNTAINS", (0, 2, 0), "The top of the rock is flat, and its sides fall away sheer."),
    KITCHEN: ("A Cosy Kitchen", VALE, "INDOORS", (3, 0, 0), "A wooden table and two chairs stand before the hearth. A ladder leads up."),
    LOFT: ("A Small Loft", VALE, "INDOORS", (3, 0, 1), "A narrow bed stands under the roof."),
    HALL: ("A Dark Cave", HOLLOW, "CAVERN", (2, 2, 0), "Stalagmites and pale flowstone fill this cave of grey limestone."),
    PASSAGE: ("A Sloping Passage", HOLLOW, "TUNNEL", (2, 3, 0), "The tunnel slopes over broken slabs. Dirt and mud cover the floor."),
    PIT: ("A Black Pit", HOLLOW, "CAVERN", (2, 3, -1), "Cold water drips on the smooth stone."),
}
WAYS = (
    (LANE, "east", FORD, {}), (FORD, "east", END, {}), (LANE, "north", FIELD, {}), (FIELD, "east", OAKS, {}), (OAKS, "east", SLOPE, {}),
    (END, "north", SLOPE, {}), (FORD, "south", RIVER_M, {}), (RIVER_W, "east", RIVER_M, {}), (RIVER_M, "east", RIVER_E, {}),
    (SLOPE, "up", CRAG, {}), (END, "east", KITCHEN, {"door": "door"}), (KITCHEN, "up", LOFT, {}), (SLOPE, "north", HALL, {}),
    (HALL, "north", PASSAGE, {}), (PASSAGE, "down", PIT, {}), (FIELD, "north", TOR, {}), (OAKS, "up", BRANCHES, {}),
)
INSIDE = {KITCHEN: HOUSE, LOFT: HOUSE, HALL: CAVE, PASSAGE: CAVE, PIT: CAVE, OAKS: TREE, BRANCHES: TREE}
SPACES = {
    HOUSE: {"family": "house", "kind": "house", "icon": "house", "front": (END, "east"), "display": "miniature", "name": "A Cosy Kitchen", "number": 1,
            "rule_id": "S-7", "sky": "roofed", "footprint": False},
    CAVE: {"family": "cave", "kind": "cave", "icon": "cave", "front": (SLOPE, "north"), "display": "instance", "name": "A Dark Cave", "number": 2,
           "rule_id": "S-8", "sky": "underground", "footprint": False},
    TREE: {"family": "perch", "kind": "path", "icon": "path", "front": (FIELD, "east"), "display": "miniature", "name": "A Stand of Oaks", "number": 3,
           "rule_id": "S-9", "sky": "open", "footprint": True},
}
OUT = {"north": (0, 1), "south": (0, -1), "east": (1, 0), "west": (-1, 0)}
FACING = {"north": 180, "south": 0, "east": 270, "west": 90}
CHAMBERS = (HALL, PIT)
BOX = {"west": -5, "east": 8, "south": -5, "north": 8, "ground_texels_per_room": 2}
ARDA_SIDE = 400
ARDA_METRES = 2001300.0
CELL_METRES = 1500.0
ROAD = "Great East Road"


class World:
    """The made-up map as rows: `rooms` {id: (name, area, terrain, cell, words)} and `ways` [(room, direction, far room, {door})]."""

    def __init__(self, rooms=None, ways=None):
        self.rooms = dict(ROOMS if rooms is None else rooms)
        self.ways = [tuple(way) for way in (WAYS if ways is None else ways)]

    def edited(self):
        """The map after one edit: a room moved, an exit given a door, a room gone."""
        rooms = dict(self.rooms)
        name, area, terrain, (x, y, z), words = rooms[TOR]
        rooms[TOR] = (name, area, terrain, (x, y + 1, z), words)
        del rooms[PIT]
        ways = [(a, d, b, {"door": "gate"} if (a, b) == (LANE, FIELD) else more) for a, d, b, more in self.ways if PIT not in (a, b)]
        return World(rooms, ways)


def server(room):
    return str(int(room) + 1000000)


def key(room):
    from bake.shared import keys
    return keys.room_key(room, server(room))


def seed(world):
    from bake.shared import map_seed
    made = []
    for room, (name, area, terrain, cell, words) in world.rooms.items():
        items = [("id", room), ("name", name), ("area", area), ("terrain", terrain), ("coord", "%d %d %d" % cell)]
        for a, side, b, more in world.ways:
            for own, d, far in ((a, side, b), (b, BACK[side], a)):
                if own == room:
                    door = [("exitflag", "DOOR"), ("doorname", more["door"])] if "door" in more else []
                    items.append(("exit", map_seed.Exit(d, [("to", far)] + door)))
        made.append(map_seed.Room(key(room), items + [("description", words)]))
    return map_seed.Seed([("type", "mmapper2xml"), ("version", "1.0.0"), ("position", "0 0 0")], made, [])


def bases(world):
    """{space: the least cell of its rooms}, its frame's origin."""
    out = {}
    for space in SPACES:
        cells = [world.rooms[room][3] for room, held in INSIDE.items() if held == space and room in world.rooms]
        out[space] = [min(c[i] for c in cells) for i in range(3)]
    return out


def portals(world, row, rooms):
    """The ways into a space of `rooms`: its front, and every other way from the world, each a door."""
    out = []
    for a, d, b, _more in world.ways:
        for room, side, far in ((a, d, b), (b, BACK[d], a)):
            if far not in rooms or room in rooms or side not in OUT:
                continue
            (x, y, _z), (dx, dy) = world.rooms[room][3], OUT[side]
            front = (room, side) == row["front"]
            off = 0.5 if not front else 1.0 if row["footprint"] else 0.281
            out.append({"at": [x + dx * off, y + dy * off], "by": "front" if front else "plain", "cells": [], "dir": side, "facing": FACING[side],
                        "display": row["display"] if front else "plain", "front": front, "icon": row["icon"] if front else "", "key": "%s %s" % (room, side),
                        "look": ("model" if row["family"] == "cave" else "window") if front else "door", "room": room,
                        "size": ([1, 1] if row["footprint"] else [0.438, 0.438]) if front else [0, 0], "storey": 0, "to": far})
    return sorted(out, key=lambda portal: not portal["front"])


def found(world):
    """The found layer of the made-up map: its local spaces, the bake's section and the rooms' sky and masonry; the stamps are set by stamp()."""
    spaces, baked, base, realised, levels = {}, {}, bases(world), {}, {}
    for space, row in SPACES.items():
        rooms = [room for room, held in INSIDE.items() if held == space and room in world.rooms]
        a, side = row["front"]
        x, y, _z = base[space]
        dug, open_air = row["family"] == "cave", row["family"] == "perch"
        spaces[space] = {"dark": False, "depth": 1, "evidence": "made up", "family": row["family"], "flags": [], "frame": {"base": base[space]},
                         "front": "%s %s" % (key(a), side), "icon": row["icon"], "kind": row["kind"], "name": row["name"], "name_by": "its entrance",
                         "notes": [], "number": row["number"], "open": open_air, "origin": "rule", "parent": "", "rooms": [key(room) for room in rooms],
                         "rule": row["family"], "rule_id": row["rule_id"], "rules": [row["family"]],
                         "skies": {name: len(rooms) if name == row["sky"] else 0 for name in ("open", "roofed", "underground")}}
        baked[space] = {"display": row["display"], "family": row["family"], "floor_by": "cells" if row["footprint"] else "room",
                        "footprint": [[x, y, 0]] if row["footprint"] else [], "front": "%s %s" % (a, side), "front_room": a, "origin": "rule", "rooms": rooms,
                        "rule": row["family"], "portals": portals(world, row, rooms)}
        if row["footprint"]:
            baked[space].update(own_ground=False, room_cells=[[x, y, 0]])
            for at, room in enumerate(rooms):
                realised[room] = [x - 0.5 + at / len(rooms), y - 0.5, 1 / len(rooms), 1, 0]
                levels[room] = {"lift": 2.3 * at, "space": space, "storey": 0}
    dug = [room for room, space in INSIDE.items() if space == CAVE and room in world.rooms]
    return {"schema": 4, "world": "mume", "found": {"format": 1, "steps": "1-5", "tool": 1}, "held": {}, "retired": [], "rooms": {}, "spaces": spaces,
            "bake": {"schema": 1, "aloft": [], "held": len(INSIDE), "land_rooms": {}, "levels": levels, "map": "map", "paths": {}, "positions": {},
                     "realised": realised, "rects": {}, "rooms": len(world.rooms), "spaces": baked, "streets": {}},
            "facts": {"aloft": [], "chamber": [key(room) for room in CHAMBERS if room in world.rooms], "maze": [],
                      "masonry": {key(room): {"cut_kit": "", "drawer": "shell", "finish": "natural", "hewn": False, "masonry": "natural"} for room in dug},
                      "sky": {key(room): "underground" for room in dug}}}


def emptied(doc):
    """A hand layer with every row taken out: its tables and lists empty, its words, numbers and the terrain's rows kept."""
    keep = ("_comment", "about", "what", "terrain", "regions", "anchors")
    return {name: value if name in keep or not isinstance(value, (dict, list)) else type(value)() for name, value in doc.items()}


def write_json(path, doc):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    data = json.dumps(doc, ensure_ascii=False, indent=1, sort_keys=True).encode()
    with gzip_writer(path) if path.endswith(".gz") else open(path, "wb") as handle:
        handle.write(data)


def recipe():
    """The bake's recipe (data/world/bake.json) for the made-up box: its rules and numbers kept, every row that names a room taken out."""
    doc = paths.read_json(os.path.join(PROJECT, "data/world/bake.json"))
    centre = ARDA_METRES / 2.0
    corners = ((LANE, 0, 0), (END, 2, 0), (FIELD, 0, 1), (CRAG, 3, 1))
    doc["box"] = dict(BOX)
    doc["named"] = [{"name": ROOMS[room][0], "mume": {"rooms": [int(room)]}, "arda": {"at": [centre + x * CELL_METRES, centre + y * CELL_METRES]}, "kind": "point"}
                    for room, x, y in corners]
    doc["rivers"], doc["coast"] = {"Slow": "Slow"}, {}
    doc["roads"] = [{"arda": ROAD, "areas": [VALE], "name_has": ["Lane"]}]
    heights = doc["heights"]
    for name in ("lifts", "silent", "seats", "storey_zero", "storey_keep"):
        heights[name] = []
    doc["facts"]["areas"] = {HEIGHTS: {"prior": "relief"}}
    return doc


def areas():
    return {"schema": 1, "about": "made up", "areas": [
        {"name": HEIGHTS, "title": "The heights over the made-up vale", "kind": "surface", "step": 2.3, "draft": False, "rooms": [key(SLOPE), key(CRAG)]}]}


def relief(world):
    """The relief reading of the made-up heights: how high each of its rooms stands, and the field below as its ring."""
    rows = {}
    for room, height in ((SLOPE, 24.0), (CRAG, 42.0)):
        name, _area, terrain, (x, y, _z), _words = world.rooms[room]
        rows[key(room)] = {"name": name, "at": [x, y], "terrain": terrain, "height": height, "zone": {"floor": 18.0, "summit": 48.0}}
    name, _area, _terrain, (x, y, _z), _words = world.rooms[FIELD]
    return {"schema": 2, "draft": False, "generated_by": "made up", "area": HEIGHTS, "with": [], "inputs": {}, "rooms": rows,
            "ring": [{"room": key(FIELD), "name": name, "at": [x, y], "height": 20.0}],
            "climbs": [{"upper": key(CRAG), "lower": key(SLOPE)}],
            "cues": [{"room": key(CRAG), "dir": "n", "kind": "high", "at": [3, 2], "height": 48.0}]}


def bands():
    """The checks' table with no count of today's world: a total held against the last landed one has nothing to be held against here."""
    doc = paths.read_json(os.path.join(PROJECT, "data/count_bands.json"))
    for row in doc["counting"].values():
        if row["basis"] == "landed":
            row.update(base=0, warn=0, fail=None)
    return doc


def heights():
    return {"schema": 1, "statements": [{"id": "HS.1", "kind": "above", "rooms": [CRAG, SLOPE], "by_at_least": 10.0, "storey": False, "reason": "made up",
                                         "author": "made up", "made": "2026-12-22", "request": "made up"}]}


def shell_waves():
    return {"waves": [{"wave": 1, "note": "made up", "frames": [CAVE]}]}


def shell_hand():
    """The cave shell's hand table with the made-up cave's rows."""
    doc = emptied(paths.read_json(os.path.join(PROJECT, "data/cave_shell_pilot.json")))
    doc.update(frames=[CAVE], finish={"natural": [HALL], "rough": [PASSAGE], "finished": []}, ceiling={HALL: 9.0})
    return doc


def readings():
    """One room's reading: the slope says that its way up climbs."""
    return [{"key": key(SLOPE), "text_hash": "made up", "reader": {"model": "made up", "prompt": "rr-6", "date": "2026-12-22"}, "name": ROOMS[SLOPE][0],
             "summary": "A slope below a crag.", "verdicts": {"stance": ["ground", "stated", "winds up the slope"]},
             "rises": [["up", "+", "stated", "winds up the slope"], ["south", "=", "stated", "A narrow trail"]], "features": []}]


def massifs():
    return {"schema": 1, "massifs": [{"id": "MS.1", "name": "The made-up tor", "style": "sheer", "rooms": [TOR], "reason": "made up", "author": "made up",
                                      "made": "2026-12-22"}]}


LAID_DOWN = {"data/world/bake.json": recipe, "data/world/pandora_areas.json": areas, "data/overlays/massifs.json": massifs,
             os.path.relpath(hand_layer_files.path_of("heights"), PROJECT): heights,
             "data/count_bands.json": bands, "data/cave_shell_waves.json": shell_waves, "data/cave_shell_pilot.json": shell_hand}


def write_shapes(folder, name, rows=()):
    """An ME-GIS layer `name` of `rows` ((NAME, points) each)."""
    import struct
    kind = 5 if name in ("Forests", "Lakes", "Wetlands02") else 3
    records = b""
    for at, (_label, points) in enumerate(rows, 1):
        xs, ys = [p[0] for p in points], [p[1] for p in points]
        body = struct.pack("<i4d2i", kind, min(xs), min(ys), max(xs), max(ys), 1, len(points)) + struct.pack("<i", 0)
        body += b"".join(struct.pack("<2d", *p) for p in points)
        records += struct.pack(">2i", at, len(body) // 2) + body
    head = struct.pack(">7i", 9994, 0, 0, 0, 0, 0, (100 + len(records)) // 2) + struct.pack("<2i", 1000, kind) + struct.pack("<8d", *([0.0] * 8))
    with open(os.path.join(folder, name + ".shp"), "wb") as handle:
        handle.write(head + records)
    fields = (("NAME", 24), ("TYPE", 12))
    size = 1 + sum(width for _name, width in fields)
    table = struct.pack("<4BiHH20x", 3, 24, 1, 1, len(rows), 32 + 32 * len(fields) + 1, size)
    table += b"".join(label.encode().ljust(11, b"\0") + b"C" + b"\0" * 4 + bytes((width, 0)) + b"\0" * 14 for label, width in fields) + b"\r"
    with open(os.path.join(folder, name + ".dbf"), "wb") as handle:
        handle.write(table + b"".join(b" " + label.encode().ljust(size - 1) for label, _points in rows) + b"\x1a")


def write_arda(folder):
    """A small Arda: land everywhere, higher in the north, and one far wood, lake and road."""
    from PIL import Image
    dem, gis = os.path.join(folder, "arda-dem"), os.path.join(folder, "me-gis")
    os.makedirs(dem)
    os.makedirs(gis)
    picture = Image.new("L", (ARDA_SIDE, ARDA_SIDE))
    picture.putdata([60 - 20 * row // ARDA_SIDE for row in range(ARDA_SIDE) for _column in range(ARDA_SIDE)])
    picture.save(os.path.join(dem, "dem.jpg"), quality=95)
    c = ARDA_METRES / 2.0
    square = lambda x, y, r: [(x - r, y - r), (x - r, y + r), (x + r, y + r), (x + r, y - r), (x - r, y - r)]
    across = lambda y: [(c + at * CELL_METRES, y) for at in range(-14, 18)]
    layers = {"Forests": [("Wood", square(c - 6 * CELL_METRES, c + 4 * CELL_METRES, 2 * CELL_METRES))],
              "Lakes": [("Mere", square(c + 9 * CELL_METRES, c - 7 * CELL_METRES, CELL_METRES))], "Wetlands02": [],
              "Rivers": [("Slow", across(c - CELL_METRES))], "Roads": [(ROAD, across(c))]}
    for name, rows in layers.items():
        write_shapes(gis, name, rows)


def clean():
    """The caller's environment without its switches: the words that name the machine and its user, nothing a step or git reads as an order."""
    return {name: value for name, value in os.environ.items() if name in SHELL or name.startswith("LC_")}


def stamp(root, env=None):
    """The found layer's stamps set to the made-up layers' own fingerprints, by the check the release starts with (found_fresh.py)."""
    code = ("import json, sys\nfrom bake.layout_py import found_fresh as f\nprint(json.dumps(f.current_stamps(sys.argv[1])))")
    said = subprocess.run([sys.executable, "-c", code, os.path.join(root, "data", "map")], cwd=root, env=env, check=True, stdout=subprocess.PIPE,
                          text=True).stdout
    now, path = json.loads(said), os.path.join(root, found_layer.REL)
    doc = paths.read_json(path)
    doc["found"].update(rules=now["rules"], layers={"rule_inputs": now["rule_inputs"], "layout_inputs": now["layout_inputs"]})
    doc["bake"]["layers"] = now["layout_inputs"]
    write_json(path, doc)


def lay_map(root, world, env=None):
    """The map and what is made from it (the found layer, the relief reading) of `world` laid into the checkout at `root`."""
    from bake.shared import map_seed
    folder = os.path.join(root, "data", "map")
    shutil.rmtree(folder, ignore_errors=True)
    map_seed.write(folder, seed(world))
    write_json(os.path.join(root, found_layer.REL), found(world))
    write_json(os.path.join(root, "data/world/relief.json"), relief(world))
    stamp(root, env)


def remove(folder):
    """A rehearsal's folder gone, the read-only ones of its steps too, and what a step that was just killed still wrote."""
    for _again in range(10):
        for here, folders, _files in os.walk(folder):
            for name in folders:
                path = os.path.join(here, name)
                if not os.path.islink(path):
                    os.chmod(path, 0o700)
        shutil.rmtree(folder, ignore_errors=True)
        if not os.path.lexists(folder):
            return
        time.sleep(0.2)


def listed(*argv):
    """The names `git ARGV` prints in the checkout this module lies in."""
    return [name for name in subprocess.run(["git", *argv], cwd=PROJECT, env=clean(), check=True, stdout=subprocess.PIPE, text=True).stdout.split("\0") if name]


def linked():
    """The entries of the checkout a made-up one links to."""
    return [name for name in listed("ls-tree", "-z", "--name-only", "HEAD") if name not in OWN and not name.startswith(".")]


def file_sum(path):
    with open(path, "rb") as handle:
        return hashlib.file_digest(handle, "sha256").hexdigest()


def summed(side):
    """[(name, sum)] of every file in `side` and of every entry it links to, as git has it and as it was changed since; no compiled Python, no UNREAD."""
    out = []
    for here, folders, names in os.walk(side):
        folders[:] = sorted(name for name in folders if name != "__pycache__")
        out += [(os.path.relpath(path, side), file_sum(path)) for path in (os.path.join(here, name) for name in sorted(names)) if not os.path.islink(path)]
    read = [name for name in linked() if name not in UNREAD and not name.endswith(".md")]
    changed = listed("diff", "--name-only", "-z", "HEAD", "--", *read) + listed("ls-files", "-z", "--others", "--exclude-standard", "--", *read)
    paths_of = [(rel, os.path.join(PROJECT, rel)) for rel in sorted(set(changed))]
    return out + listed("ls-tree", "-z", "HEAD", "--", *read) + [(rel, file_sum(path) if os.path.isfile(path) else "") for rel, path in paths_of]


def make(root, store):
    """The made-up checkout at `root`, a folder that is not there yet, and its Arda in the store checkout `store`."""
    for rel in listed("ls-files", "-z", "--cached", "--others", "--exclude-standard", *OWN):
        source = os.path.join(PROJECT, rel)
        if os.path.isfile(source) and not any(rel.startswith(laid + "/") for laid in LAID):
            target = os.path.join(root, rel)
            os.makedirs(os.path.dirname(target), exist_ok=True)
            shutil.copy2(source, target)
    for here, folders, _files in os.walk(os.path.join(PROJECT, "bake")):
        if "__pycache__" in folders:
            shutil.copytree(os.path.join(here, "__pycache__"), os.path.join(root, os.path.relpath(here, PROJECT), "__pycache__"))
    for name in linked():
        os.symlink(os.path.join(PROJECT, name), os.path.join(root, name))
    overlays = os.path.join(PROJECT, "data", "overlays")
    for name in sorted(os.listdir(overlays)):
        if name.endswith((".json", ".json.gz")) and name != "found.json":
            write_json(os.path.join(root, "data/overlays", name), emptied(paths.read_json(os.path.join(overlays, name))))
    os.makedirs(os.path.join(root, "data/world/readings"))
    with gzip_writer(os.path.join(root, "data/world/readings/made-up.jsonl.gz")) as handle:
        handle.write("".join(json.dumps(row, sort_keys=True) + "\n" for row in readings()).encode())
    for name in WORLD_KEPT:
        shutil.copy2(os.path.join(PROJECT, "data/world", name), os.path.join(root, "data/world", name))
    for name in WORLD_EMPTIED:
        write_json(os.path.join(root, "data/world", name), emptied(paths.read_json(os.path.join(PROJECT, "data/world", name))))
    for rel, made in LAID_DOWN.items():
        write_json(os.path.join(root, rel), made())
    write_json(os.path.join(root, "data/world_overlay.json"), emptied(paths.read_json(os.path.join(PROJECT, "data/world_overlay.json"))))
    plot_houses = os.path.join(root, "data/house_kit/plot_houses.json")
    write_json(plot_houses, {**paths.read_json(plot_houses), "looks": {}})
    write_arda(os.path.join(store, "arda"))
