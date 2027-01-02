#!/usr/bin/env python3
from __future__ import annotations

import argparse
import collections
import json
import math
import os
import re
import struct
import sys

sys.path[:0] = [os.path.dirname(os.path.dirname(os.path.abspath(__file__))), os.path.dirname(os.path.abspath(__file__))]

import house_census  # noqa: E402
import house_drawers  # noqa: E402

from bake.shared import paths as store_paths  # noqa: E402
from bake.shared import side_key  # noqa: E402
from bake.side_pieces.side_stretches import KIT_ROLES  # noqa: E402
from bake.tools import place_walls_census  # noqa: E402

ROOT = store_paths.ROOT
LIST = os.path.join("data", "house_kit", "old_kit_exceptions.json")
NEAR = 1e-3
LAID_SHELL = "shell_record.json"
WALLS, ROOFS, FRONTS = "walls", "roofs", "fronts"
KINDS = {
    "street_walls": (WALLS, "city street and town walls of buildings that only rooms under the open sky touch"),
    "house_walls": (WALLS, "walls of houses: Bree, town finishes, Rivendell, Grey Havens, Fornost, Tharbad, Lorien, elven, vale village, woodsman, timber"),
    "stone_walls": (WALLS, "old stone of castles, forts and towers"),
    "orc_walls": (WALLS, "orc stone, logs, hides and watch bays"),
    "tent_walls": (WALLS, "canvas and leather"),
    "dwarven_walls": (WALLS, "built dwarven halls"),
    "hewn_walls": (WALLS, "hewn rock"),
    "cave_walls": (WALLS, "natural cave and cavern panels"),
    "earth_walls": (WALLS, "earth"),
    "smooth_rock_walls": (WALLS, "black and smooth rock finishes"),
    "old_file_walls": (WALLS, "assets/wallkits and the packs cavekit and dungeonkit"),
    "roof_older": (ROOFS, "a lid chosen apart from the walls"),
    "hobbit_hill": (ROOFS, "a hobbit hill built in code"),
    "roof_stays": (ROOFS, "a lid over an orc or troll place, fort, crypt, tree home, hive, dugout or tent"),
    "icon_code": (FRONTS, "a house, hut, cabin or town built in code at a way in"),
    "icon_hobbit": (FRONTS, "a hobbit home at a way in without a named model"),
    "legend_home": (FRONTS, "a legend's home of wall panels under a lid"),
    "rooms_small": (FRONTS, "a building's rooms drawn small in place"),
    "icon_stays": (FRONTS, "an orc or troll place, fort, crypt, tree home, hive, dugout or tent at a way in"),
}
STAYS = {"roof_stays": "roof_older", "icon_stays": "icon_code"}
FAMILIES = (
    ("smooth_rock_walls", ("house_parts/town_finish/black-rock", "house_parts/town_finish/smooth-rock")),
    ("cave_walls", ("house_parts/dwarven/cave", "house_parts/dwarven/gate-cave")),
    ("hewn_walls", ("house_parts/hewn/", "house_parts/dwarven/hewn", "house_parts/dwarven/gate-hewn", "look/rough")),
    ("dwarven_walls", ("house_parts/dwarven/",)),
    ("orc_walls", ("house_parts/orc_camp/",)),
    ("stone_walls", ("house_parts/old_stone/",)),
    ("earth_walls", ("house_parts/earth_walls/", "look/earth")),
    ("tent_walls", ("look/canvas", "look/leather")),
    ("house_walls", ("house_parts/", "look/timber", "look/logs")),
    ("old_file_walls", ("wallkits/", "cavekit/", "dungeonkit/")),
)
LEFT_OUT = (
    "house_parts/bree_line/", "house_parts/woodsman/rail", "house_parts/orc_camp/rail", "house_parts/orc_camp/camp-gate", "house_parts/lorien/guard-rail",
    "house_parts/earth_walls/bank-crest", "house_parts/rivendell/balustrade", "house_parts/rivendell/wooden-balustrade", "house_parts/rivendell/garden-wall",
    "house_parts/rivendell/trellis", "house_parts/grey_havens/balustrade", "house_parts/lorien/screen-slits",
)
BUILT_ICONS = ("house", "hut", "tower", "dark_tower", "town", "village", "chapel")
ELVEN = {"elven", "silvan"}
HORIZONTAL = ("west", "north", "east", "south")
GROUPS = ("houses", "inns", "temples and towers", "cities", "villages", "forts", "halls underground", "Moria", "Blue Mountains", "other")
FRAMES = {
    "Moria": {"moria", "the-east-gate-of-moria"},
    "Blue Mountains": {"the-dwarven-halls-of-the-blue-mountains"},
    "cities": {"bree", "the-grey-havens", "fornost-erain", "a-space-in-fornost-1", "rivendell-2", "tharbad", "ost-in-edhil", "lorien", "valinor", "caras-galadhon"},
    "forts": {"the-old-castle", "the-old-castle-of-the-lone-lands", "front-entrance-of-a-tower", "the-entrance-hall-3", "weathertop", "weathertop-2", "dol-guldur",
              "trail-in-the-camp"},
}
FORT_WORDS = re.compile(r"fort\b|fortress|castle|citadel|outpost|\bkeep\b|barracks|guardpost")
INNS = {"inn or shop"}
TEMPLES = {"temple", "tower"}
HOUSES = {"house", "hut", "farm", "mill", "tent", "tree home", "hive", "dugout"}


def shell_rooms(path):
    with open(path, "rb") as handle:
        size = struct.unpack("<I", handle.read(8)[4:])[0]
        frames = json.loads(handle.read(size))["frames"]
    return {str(room) for frame in frames.values() for room in frame["rooms"]}


def piece_file(name, facts):
    path = facts.get("path", "")
    return path.removeprefix("res://assets/") if path else name.removeprefix("kit:")


def family(file):
    if file.startswith(LEFT_OUT):
        return ""
    return next((kind for kind, starts in FAMILIES if file.startswith(starts)), "house_walls")


def laid_shell(folder):
    """The rooms the cave shell draws: of a laid world its own record (shell_members.shell_record()), else of the baked shell."""
    path = os.path.join(folder, LAID_SHELL)
    if not os.path.exists(path):
        return shell_rooms(os.path.join(folder, "cave_shell.bin"))
    with open(path, encoding="utf-8") as handle:
        return {str(room) for room in json.load(handle)["rooms"]}


def gate_owner(row, shell):
    """A worked arch against bare natural rock belongs to the end that supplies the arch."""
    gate = row.get("doorway") or {}
    kit = gate.get("kit")
    if not kit or gate.get("of") != "gate_hewn" or gate.get("family") != "worked":
        return None
    if row.get("a") not in shell or row.get("b") not in shell:
        return None
    for end, other in (("a", "b"), ("b", "a")):
        built, rock = row.get("kit_" + end) or {}, row.get("kit_" + other) or {}
        if built.get("kit") == kit and built.get("family") == "worked" and rock.get("kit") == "" and rock.get("family") == "natural":
            return row[end]
    return None


class Walls:
    def __init__(self, world, folder):
        head, record = place_walls_census.read_pieces(os.path.join(folder, "side_pieces.bin"))
        self.shell = laid_shell(folder)
        self.sky = {room: facts["sky"] for room, facts in world.rooms.items()}
        meshes = head["kits"]["meshes"]
        self.files = [piece_file(name, meshes.get(name, {})) if name.startswith("kit:") else "" for name in head["meshes"]]
        self.edges, roles = head["edges"], head["roles"]
        kit_role = [role in KIT_ROLES for role in roles]
        self.laid = collections.defaultdict(set)
        gates, others = set(), set()
        for edge, mesh, role in set(zip(record["edge"].tolist(), record["mesh"].tolist(), (record["role"] & 0x7F).tolist(), strict=True)):
            if not self.files[mesh]:
                continue
            key = self.edges[edge]
            in_shell = role < len(roles) and kit_role[role] and all(room in self.shell for room in side_key.rooms_of(key))
            if not in_shell:
                self.laid[key].add(self.files[mesh])
                if role < len(roles) and roles[role] == "kit_door":
                    gates.add(key)
                else:
                    others.add(key)
        gates -= others
        self.gates = {row["key"]: owner for row in world.edges if row["key"] in gates and (owner := gate_owner(row, self.shell))}

    def owners(self, edge, whole=frozenset()):
        rooms = [room for room in side_key.rooms_of(edge) if room in self.sky]
        indoors = [room for room in rooms if self.sky[room] != "open" and room not in whole]
        if len(indoors) == 2 and self.gates.get(edge) in indoors:
            return [self.gates[edge]]
        return [room for room in indoors if room not in self.shell] or indoors or (rooms if whole.isdisjoint(rooms) else [])

    def kinds(self, edge):
        found = {family(file) for file in self.laid[edge]} - {""}
        if "house_walls" in found and all(self.sky.get(room) == "open" for room in side_key.rooms_of(edge)):
            found = found - {"house_walls"} | {"street_walls"}
        return found


def whole_rooms(root, world):
    """The rooms whose planned whole house stands on this world, and those whose plan it does not fit."""
    kit = os.path.join(root, "data", "house_kit")
    with open(os.path.join(kit, "whole_houses.json"), encoding="utf-8") as handle:
        held = json.load(handle)
    stands, bare = set(), set()
    for name in ("houses", "under"):
        for house in held[name]:
            with open(os.path.join(kit, "whole", house["design"] + ".json"), encoding="utf-8") as handle:
                plan = json.load(handle)
            rooms = [str(room) for room in house["rooms"]]
            (stands if fits(world, rooms, plan, "underground" if plan.get("under") else "roofed") else bare).update(rooms)
    return stands, bare


def fits(world, rooms, plan, sky):
    """Whether a whole house fits its rooms as they lie (BuildingIndex.fits())."""
    frames = world.plain_frames
    frame = next((rows["rooms"] for rows in frames.values() if rooms[0] in rows["rooms"] and rows is not frames.get("world")), frames.get("world", {}).get("rooms", {}))
    if rooms[0] not in frame or len(plan["offsets"]) != len(rooms):
        return False

    def middle(row):
        return [row[i] + row[i + 2] / 2 for i in (0, 1)]

    anchor = frame[rooms[0]]
    spans = plan.get("spans") or [[1, 1]] * len(rooms)
    for room, offset, span in zip(rooms, plan["offsets"], spans, strict=True):
        row = frame.get(room)
        if not row or world.rooms[room]["sky"] != sky or row[4:6] != anchor[4:6] or abs(row[6] - plan.get("scale", 1)) > NEAR:
            return False
        size = [plan["size"][i] * span[i] for i in (0, 1)]
        there = [middle(anchor)[i] + offset[i] * plan["size"][i] for i in (0, 1)]
        if math.dist(row[2:4], size) > NEAR or math.dist(middle(row), there) > NEAR:
            return False
    return True


def hand_front(record):
    return ((((record.get("entry") or {}).get("portals") or {}).get("front")) or {}).get("icon")


def code_fronts(world):
    found = [room for space, record in world.spaces.items() if record.get("display") == "portal" and not record.get("model") and record.get("outside") != "none"
             and (world.ways.get(space) or {}).get("dir") in ("up", "down") and hand_front(record) in BUILT_ICONS for room in map(str, record.get("claimed") or ())]
    for space, record in world.spaces.items():
        if record.get("icon") == "door" and record.get("display") == "portal" and not record.get("model") and record.get("kind") != "barrow" and not record.get("parent"):
            found.append(str((world.ways.get(space) or {}).get("to", "")))
    for edge in world.edges:
        if (edge.get("portal") or {}).get("front") in BUILT_ICONS:
            ends = [str(edge[end]) for end in ("a", "b") if str(edge.get(end)) in world.rooms]
            found += [room for room in ends if world.rooms[room]["sky"] != "open"] or ends
    return [room for room in found if room in world.rooms] + side_huts(world)


def side_huts(world):
    portals = {(str(edge[end]), edge.get("dir_" + end)): edge.get("portal") or {} for edge in world.edges for end in ("a", "b") if edge.get(end)}
    found = []
    for room, doors in world.side_doors.items():
        for side, door in doors.items():
            if door.get("marker") or door.get("model"):
                continue
            portal = portals.get((str(room), HORIZONTAL[int(side)]), {})
            piece = {**portal, **((portal.get("by_space") or {}).get(door.get("space")) or {})}.get("piece")
            if (door.get("icon") if door.get("by") == "hand" else piece) in BUILT_ICONS and str(door.get("member")) in world.rooms:
                found.append(str(door["member"]))
    return found


def legend_homes(world):
    found = {}
    for space, record in world.spaces.items():
        entrance = str((record.get("front") or {}).get("to", ""))
        if record.get("display") == "legendhome" and (world.facts.get(space) or {}).get("lh") and entrance in world.rooms and space not in world.outer:
            found[entrance] = entrance not in world.plot_rooms
    return found


def hill_homes(world):
    clustered = {room for cluster in world.clusters.values() for room in cluster["rooms"]}
    return {anchor for crowns in (world.bree, world.room_crowns) for anchor, crown in crowns.items()
            if crown["rooms"] == [anchor] and anchor in world.rooms and anchor not in clustered and not crown.get("hillside_crown")}


def hide_lid(world, rooms):
    hides = sum((world.rooms[room]["look"].get("materials") or {}).get("roof") == "hide" for room in rooms if room in world.rooms)
    return hides > 0 and hides * 2 >= len(rooms)


def elven_lid(world, rooms, roof):
    return bool({roof["culture_around"], *(world.rooms[room]["culture"] for room in rooms if room in world.rooms)} & ELVEN)


def lid_kind(world, rooms, roof):
    if roof["smial"]:
        return "hobbit_hill"
    return "roof_stays" if house_drawers.roof_reason(world, rooms, roof, roof["culture_around"]) else "roof_older"


def storeys(cluster):
    pairs = list(zip(cluster["rooms"], cluster["cells"], strict=False))
    for level in sorted({cell[2] for _, cell in pairs}):
        yield [(room, cell) for room, cell in pairs if cell[2] == level]


def beside_lid(world, rooms):
    """Whether an elven building's farmhouse lid has its elven roof beside it: without one the game draws neither (HouseKitRoofs.over())."""
    return any(room in world.lids for room in rooms if any(room in plan["bare"] for plan in world.plain_lids["roofs"].values()))


def old_lids(world, bare=frozenset()):
    kit = house_drawers.kit_rooms(world) - bare
    streets = {room for crown in world.fornost.values() if len(crown["rooms"]) > 1 for room in crown["rooms"]}
    towers = {room for room, body in world.towers.items() if body.get("placements")}
    elven = world.lids.keys() | world.homes.keys()
    found = {}
    for cluster in world.clusters.values():
        roof = cluster["roof"]
        if (roof.get("house") or {}).get("model") or roof.get("unwalled") or streets & set(cluster["rooms"]):
            continue
        kind = lid_kind(world, [room for room in dict.fromkeys(cluster["rooms"]) if room not in kit] or cluster["rooms"], roof)
        for storey in storeys(cluster):
            held = [(room, cell) for room, cell in storey if room not in kit]
            rooms = list(dict.fromkeys(room for room, _ in held))
            open_storey = {"rooms": [room for room, _ in held], "cells": [cell for _, cell in held], "capped": [False] * len(held), "roof": roof}
            if not rooms:
                continue
            if not hide_lid(world, open_storey["rooms"]) and not roof["smial"]:
                mixed = elven_lid(world, rooms, roof)
                if (mixed and house_drawers.lidded(open_storey, elven)) or house_drawers.crowned(open_storey, world) \
                        or (house_drawers.plain_lidded(open_storey, world.plain_lids, world.plain_frames) and (not mixed or beside_lid(world, rooms))):
                    continue
                rooms = [room for room in rooms if room not in towers]
            found.update(dict.fromkeys(rooms, kind))
    return found


def still_old(rooms, whole):
    """The rooms the one front of a place is charged to: those without a whole house, or all of them where none is left."""
    return [room for room in rooms if room not in whole] or rooms


def draws(world, folder, whole, bare=frozenset()):
    found = collections.defaultdict(set)
    walls = Walls(world, folder)
    for edge in walls.laid:
        for room in walls.owners(edge, frozenset() if edge.startswith(("lip:", "ring:", "steps:")) else whole):
            found[room] |= walls.kinds(edge)
    for room, kind in old_lids(world, bare).items():
        found[room].add(kind)
    for row in house_drawers.icons(world):
        if row["drawer"] in KINDS and row["drawer"] != "legend_home":
            for room in still_old(row["rooms"], whole):
                found[room].add(row["drawer"])
    for room, old in legend_homes(world).items():
        if old:
            found[room].add("legend_home")
    for room in hill_homes(world):
        found[room].add("hobbit_hill")
    for room in code_fronts(world):
        found[room].add("icon_code")
    return {room: kinds for room, kinds in found.items() if kinds}


def group(world, room):
    frame = str(world.frame_of.get(room, ""))
    name = frame.removeprefix("space:")
    for title, frames in FRAMES.items():
        if name in frames:
            return title
    icon = (world.spaces.get(frame) or {}).get("icon")
    if icon == "town":
        return "cities"
    if icon == "village":
        return "villages"
    if FORT_WORDS.search(name.replace("-", " ")):
        return "forts"
    if world.rooms[room]["sky"] == "underground":
        return "halls underground"
    title, words = world.words(room)
    kind = house_census.kind_of([title], [words])
    if kind == "other" and icon in ("house", "hut", "legend_home"):
        kind = "house"
    return "inns" if kind in INNS else "temples and towers" if kind in TEMPLES else "houses" if kind in HOUSES else "other"


def census(root, folder=None):
    world = house_drawers.Baked(root)
    found = draws(world, folder or os.path.join(root, "data", "world"), *whole_rooms(root, world))
    return {room: {"group": group(world, room), "draws": [kind for kind in KINDS if kind in found[room]]} for room in sorted(found, key=int)}, world


def grown(now, listed):
    found = {}
    for room, row in now.items():
        held = set(listed.get(room, {}).get("draws", ()))
        drawers = {KINDS[kind][0] for kind in held}
        more = [kind for kind in row["draws"] if KINDS[kind][0] not in drawers]
        more += [older for stays, older in STAYS.items() if stays in held and older in row["draws"] and older not in held]
        if more:
            found[room] = more
    return found


def outdated(now, listed):
    return sorted((room for room, row in listed.items() if now.get(room) != row), key=int)


def text(rooms):
    head = {
        "about": "The places still drawn by the old building systems, by room (ADR 0616). It only shrinks: python3 tools/old_kit.py --write takes off what is converted.",
        "kinds": {kind: {"drawer": drawer, "what": what} for kind, (drawer, what) in KINDS.items()},
        "left_out": list(LEFT_OUT),
    }
    lines = [" %s: %s" % (json.dumps(key), json.dumps(value, indent=1).replace("\n", "\n ")) for key, value in head.items()]
    rows = ["  %s: %s" % (json.dumps(room), json.dumps(rooms[room])) for room in sorted(rooms, key=int)]
    return "{\n" + ",\n".join(lines) + ',\n "rooms": {\n' + ",\n".join(rows) + "\n }\n}\n"


def listed_in(root):
    with open(os.path.join(root, LIST), encoding="utf-8") as handle:
        return json.load(handle)["rooms"]


def places(world, rooms):
    return len({(str(world.frame_of.get(room, "")) or room) for room in rooms})


def report(world, rows):
    names = [kind for kind in KINDS if any(kind in row["draws"] for row in rows.values())]
    lines = ["| group | places | rooms | walls | roofs | fronts |", "|---|---|---|---|---|---|"]
    for title in (*GROUPS, "all"):
        held = [room for room, row in rows.items() if title in (row["group"], "all")]
        by = [sum(any(KINDS[kind][0] == drawer for kind in rows[room]["draws"]) for room in held) for drawer in (WALLS, ROOFS, FRONTS)]
        lines.append("| %s | %d | %d | %d | %d | %d |" % (title, places(world, held), len(held), *by))
    lines += ["", "| kind | " + " | ".join(GROUPS) + " | all |", "|---|" + "---|" * (len(GROUPS) + 1)]
    for kind in names:
        count = collections.Counter(row["group"] for row in rows.values() if kind in row["draws"])
        lines.append("| %s | %s | %d |" % (kind, " | ".join(str(count[title]) for title in GROUPS), sum(count.values())))
    return "\n".join(lines)


def main():
    parser = argparse.ArgumentParser(description="The places still drawn by the old building systems, held against the list that only shrinks")
    parser.add_argument("--root", default=ROOT, help="the folder whose data is read")
    parser.add_argument("--write", action="store_true", help="take the converted places off the list; a place that is not on it is refused")
    args = parser.parse_args()
    now, world = census(args.root)
    listed = listed_in(ROOT)
    more, less = grown(now, listed), outdated(now, listed)
    print(report(world, now))
    print("listed %d rooms, drawn old %d, to take off or shorten %d, not allowed %d" % (len(listed), len(now), len(less), len(more)))
    if more:
        raise SystemExit("not on the list, nothing written; give the place a plan or a whole model: "
                         + ", ".join("%s (%s)" % (room, ", ".join(kinds)) for room, kinds in sorted(more.items(), key=lambda row: int(row[0]))))
    if args.write and less:
        with open(os.path.join(ROOT, LIST), "w", encoding="utf-8") as handle:
            handle.write(text(now))


if __name__ == "__main__":
    main()
