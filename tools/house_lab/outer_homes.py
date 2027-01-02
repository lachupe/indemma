from __future__ import annotations

import argparse
import json
import re
import sys
from collections import deque
from dataclasses import replace
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
if not __package__:
    sys.path.insert(0, str(ROOT))

from bake.room_rules.side_records import kit_house
from bake.ways import way_records
from tools.house_lab import home_site, homes, whole_plan

OUT_PATH = ROOT / "data" / "house_kit" / "outer" / "homes.json"

OPEN_HOMES: tuple[tuple[str, str, dict], ...] = (
    ("space:house-3079", "cottage", {"wall": "board", "porch": False, "chimney": "", "note": "old shanty-like home to the west of the road, plain boards and no porch are our choice, no fire is mentioned"}),
    ("space:house-11110", "farmhouse", {}),
    ("space:house-113698", "farmhouse", {}),
    ("space:house-113702", "farmhouse", {}),
    ("space:an-old-mountain-hut", "hut", {}),
    ("space:abandoned-mountain-cabin", "cabin", {}),
    ("space:house-108347", "cabin", {"elven": True, "shutter": "745569"}),
    ("space:humble-home", "cottage", {}),
    ("space:abandoned-farmhouse", "farmhouse", {}),
    ("space:house-18769", "farmhouse", {}),
    ("space:house-113072", "cabin", {}),
    ("space:house-5497", "hut", {"sag": True}),
    ("space:house-5514", "hut", {}),
    ("space:house-113080", "cottage", {}),
    ("space:house-119768", "cottage", {}),
    ("space:house-11030", "barn", {}),
    ("space:house-10960", "cottage", {}),
    ("space:house-4750", "hut", {}),
    ("space:house-120206", "barn", {}),
    ("space:house-438", "hut", {}),
    ("space:an-old-decaying-farmhouse", "cabin", {}),
    ("space:house-113070", "barn", {}),
    ("space:house-112678", "cabin", {"depth": 6.9, "chimney": "left", "note": "its fireplace is east; as deep as that is our choice, so the west way leaves by its side"}),
    ("space:house-108540", "barn", {"window_sides": ("left", "back"), "note": "from outside it may look like a place where someone lives; shuttered windows are our way to show that"}),
    ("space:house-113683", "barn", {}),
    ("space:house-11106", "barn", {"fallen": "west", "note": "one side has collapsed, as its words say; that it is the west side, which has no way, is our choice"}),
    ("space:house-2410", "cabin", {}),
    ("space:dilapidated-hut", "hut", {}),
    ("space:house-12198", "cottage", {"wall": "stone", "no_door": ("south", "west"), "open_window": "north", "note": "walls of round stones; light comes in, so one window stands unshuttered, on a side of our choice"}),
    ("space:house-13150", "farmhouse", {"no_door": ("south",), "wear": ("shut_windows",), "note": "abandoned, so no window shows a light; the closed shutters are our choice"}),
    ("space:house-11288", "farmhouse", {"no_door": ("west", "east"), "paint": "painted red", "trim": "d9cdb2", "note": "red boards and white eaves, as seen from its yard"}),
    ("space:a-small-farmhouse", "farmhouse", {"no_door": ("north",), "note": "walls not stated: boards are our choice; closed shutters are our choice"}),
    ("space:house-16852", "barn", {"no_door": ("east",), "note": "a barn with horse stables; boards are our choice"}),
    ("space:house-18767", "hut", {"chimney": "left", "note": "a very large stove is built into the eastern wall; flat stones, split logs and thatch, as the room beside it tells"}),
    ("space:mayor-of-newbury-s-office", "cottage", {"no_door": ("south",), "note": "the outside is not told, so its walls and roof are our choice"}),
)

OPERABLE_HOMES: tuple[tuple[str, str, dict], ...] = (
    ("space:shepherd-s-home", "hut", {"body": (5.8, 4.4), "drip": whole_plan.forms()["110528"]["roof_overhang"]["is"], "wall": "board", "shutter": "637057", "chimney": "left", "window_sides": ("right",), "note": "The west light faces away from the stove. The door retains muted green paint."}),
    ("space:herder-s-lodge", "cabin", {"body": (5.8, 4.6), "wall": "log", "chimney": "", "window_sides": ("back",), "note": "A single shuttered opening looks south over the crevice."}),
    ("space:inside-a-cottage", "cottage", {"body": (6.4, 5.0), "drip": whole_plan.forms()["104543"]["roof_overhang"]["is"], "verge": whole_plan.forms()["104543"]["roof_verge"]["is"], "wall": "stone", "chimney": "", "window_sides": (), "note": "Rough stone under slate; the cold chimney stands on the back wall of its whole house. The slate hangs 0.30 m out, clear of the road."}),
    ("space:lumberjack-s-hut-2", "hut", {"body": (6.0, 5.0), "drip": whole_plan.forms()["118007"]["roof_overhang"]["is"], "verge": whole_plan.forms()["118007"]["roof_verge"]["is"], "wall": "board", "chimney": "back", "window_sides": ("left",), "note": "Sawn boards under shingles; the picture window looks west, the fire stands on the north wall."}),
    ("space:an-abandoned-hut-2", "hut", {"body": (5.8, 5.0), "drip": whole_plan.forms()["105513"]["roof_verge"]["is"], "verge": whole_plan.forms()["105513"]["roof_overhang"]["is"], "wall": "board", "boards": whole_plan.forms()["105513"]["wall_colour"]["is"], "chimney": "", "window_sides": ("front",), "note": "Old grey boards with cracks between them; its gable stands over the door and keeps clear of the trail, the eaves hang over the two sides."}),
    ("space:house-99026", "cabin", {"porch": False, "chimney": "", "note": "a small house used to rest from field work, with ways to the south and east yards"}),
    ("space:a-farmer-s-hut", "hut", {}),
    ("space:house-13125", "cabin", {}),
    ("space:an-abandoned-mountain-cabin", "cabin", {}),
    ("space:house-117262", "hut", {}),
    ("space:house-1389", "barn", {}),
    ("space:house-1390", "barn", {"note": "a small stable, built as a barn; boards are our choice"}),
    ("space:an-untidy-kitchen", "cabin", {}),
    ("space:house-103449", "cabin", {}),
    ("space:house-2044", "hut", {}),
    ("space:sleeping-quarters", "hut", {}),
    ("space:house-12035", "hut", {}),
    ("space:house-11331", "cabin", {}),
    ("space:shepherdess-home", "cabin", {"elven": True, "shutter": "476f4e", "door_window": "476f4e"}),
    ("space:house-1396", "hut", {"wall": "board", "privy": True}),
    ("space:house-1483", "farmhouse", {"elven": True, "shutter": "466c62"}),
    ("space:entranceway-inside-a-farmhouse", "farmhouse", {"elven": True, "shutter": "536d76"}),
    ("space:a-large-foyer-3", "barn", {"elven": True, "wall": "log", "depth": 5.6, "trim": "a49378"}),
    ("space:house-7360", "hut", {}),
    ("space:seedy-hideout", "cottage", {}),
    ("space:house-15920", "hut", {}),
    ("space:house-4644", "hut", {}),
    ("space:house-2176", "farmhouse", {}),
    ("space:house-973", "hut", {}),
    ("space:house-2890", "barn", {"note": "walls not stated: boards are our choice"}),
    ("space:roadside-alehouse", "farmhouse", {}),
    ("space:house-113693", "cottage", {"window_sides": ("front",), "note": "one window, as its words say; its side is our choice"}),
    ("space:house-11289", "barn", {"paint": "red barn", "note": "red by its name"}),
    ("space:house-11935", "barn", {"wear": homes.WORN_BARN, "note": "its way in says it stands in a state of disrepair; which parts show it is our choice"}),
    ("space:flimsy-hut", "hut", {"wall": "board"}),
    ("space:rundown-entryway", "cabin", {"wall": "board", "sag": True, "note": "walls not stated: boards are our choice"}),
    ("space:house-878", "cabin", {"wall": "board", "depth": 6.4, "porch": False, "footing": False, "chimney": "",
                                  "note": "a large inside and many windows, as its words say; plank walls, thatch on the timber roof, and no stone foot, porch or chimney, to keep the triangles low, are our choice; no hearth is in its words"}),
    ("space:an-elegant-kitchen", "farmhouse", {"note": "a kitchen, a bedroom and a food storage under one roof; boards are our choice"}),
)


def _entries(space: str, members: list[str], rows: dict, front: str, no_door: tuple[str, ...] = ()) -> tuple[tuple[str, dict, dict], list[dict]]:
    entries = [(key, face) for key, row in rows.items() if row.get("drawer") == "model:" + space
               for face in row["faces"].values() if face["room"] in members and face.get("exit")]
    shown = [(key, face) for key, face in entries if not any(held.get("secret") for held in rows[key]["faces"].values())]
    fronts = entries if len(entries) == 1 else [(key, face) for key, face in entries if face["far"] == front and ((key, face) in shown or face["dir"] in no_door)]
    if len(fronts) != 1:
        raise ValueError(f"{space}: its front way is not one shown way of its own")
    key, face = fronts[0]
    others = [(other, held) for other, held in shown if other != key and held["dir"] not in no_door]
    further = [held for _, held in others]
    if further and (len(members) != 1 or any(rows[other]["leaf"]["kind"] != "none" for other, _ in others)):
        raise ValueError(f"{space}: a further doorway takes one room and an open way")
    return (key, face, rows[key]), further


def rough_room_windows(look: homes.Look, entry: str, rooms: dict, facing: str) -> homes.Look:
    if look.wall != "patch" and not any(w in look.wear for w in ("roof_holes", "sag")):
        return look
    shifts = {"front": 0, "back": 0, "left": -1, "right": 1}
    offsets = {entry: (0, 0)}
    pending = deque([entry])
    while pending:
        room = pending.popleft()
        along, storey = offsets[room]
        for direction, exit in rooms[room]["exits"].items():
            target = str(exit.get("target"))
            if target not in rooms or target in offsets:
                continue
            if direction in homes.COMPASS:
                other = along + shifts[homes.compass_to_local(direction, facing)], storey
            elif direction in ("up", "down"):
                other = along, storey + (1 if direction == "up" else -1)
            else:
                continue
            offsets[target] = other
            pending.append(target)
    groups = []
    chimney = look.chimney
    counts = {"a": 1, "one": 1, "two": 2, "three": 3, "four": 4}
    for room, (along, storey) in offsets.items():
        if storey < 0:
            continue
        text = rooms[room]["text"].partition(" . ")[2].lower()
        for match in re.finditer(r"\b(a|one|two|three|four) (?:small )?windows? (?:open onto a view of the front yard|(?:on|in) the (north|south|east|west)(?:ern)? wall)\b", text):
            side = homes.compass_to_local(match.group(2), facing) if match.group(2) else "front"
            hand = (along > 0) - (along < 0) if side == "front" else 0
            groups.append(homes.WindowGroup(side, counts[match.group(1)], hand, storey))
        match = re.search(r"\bfireplace stands on the (north|south|east|west)(?:ern)? wall connected to the chimney\b", text)
        if match:
            chimney = homes.compass_to_local(match.group(1), facing)
    if groups:
        return replace(look, window_groups=tuple(groups), window_sides=tuple(group.side for group in groups for _ in range(group.count)), chimney=chimney)
    return look


def open_home_plan(look: homes.Look, seed: str, old: bool, members: list[str], face_dir: str) -> dict:
    laid = homes.laid(look, seed, face_dir)
    laid["placements"] = [p for p in laid["placements"] if p["part"] != "door_leaf"]
    return laid | {"old": old, "rooms": members, "leaf_kind": "none"}


def operable_home_plan(look: homes.Look, seed: str, old: bool, members: list[str], key: str, face: dict, row: dict) -> dict:
    window = face["window"]
    size = [window["width"], window["height"]]
    if "closed" not in row["states"] or row["leaf"]["size"] != size:
        raise ValueError(f"{seed}: {key} needs a fitted operable door")
    for end in row["faces"].values():
        if [end["window"]["width"], end["window"]["height"]] != size:
            raise ValueError(f"{seed}: {key} has incompatible door openings")
    laid = homes.laid(homes.fitted(look, size, row["leaf"]["kind"]), seed, face["dir"], [face["room"], face["dir"]])
    return laid | {"old": old, "rooms": members, "way": key, "way_opening": size, "leaf_kind": row["leaf"]["kind"]}


def with_door_window(plan: dict, colour: str | None) -> dict:
    if not colour:
        return plan
    leaves = [row for row in plan["placements"] if row["part"] == "door_leaf"]
    for row in leaves:
        row.update(key=row["key"].rsplit("/", 1)[0] + "/peephole", colour=colour)
    return plan


def overridden(look: homes.Look, overrides: dict, space: str, door_side: str) -> homes.Look:
    if not overrides:
        return look
    if overrides.get("elven"):
        look = replace(look, elven=True, trim=overrides.get("trim", "dccaa5"), shutter=overrides.get("shutter", look.shutter))
    if overrides.get("wall") == "stone":
        look = replace(look, wall="stone", paint="b8b4aa")
    elif overrides.get("wall") == "log":
        look = replace(look, wall="log", paint="")
    elif overrides.get("wall") == "board":
        look = replace(look, wall="board", paint=overrides.get("boards") or homes.pick(homes.table()["paints"]["board"], space, "paint"))
    if "body" in overrides:
        look = replace(look, ends=("gable", "gable"), porch=False, extra="", shutter=overrides.get("shutter", look.shutter))
    if overrides.get("privy"):
        look = replace(look, window_sides=(), shutters=False, chimney="", extra="", porch=False)
    if "open_sides" in overrides:
        look = replace(look, open_sides=overrides["open_sides"])
    if "chimney" in overrides:
        side = overrides["chimney"]
        ends = ("gable" if side == "left" else look.ends[0], "gable" if side == "right" else look.ends[1])
        look = replace(look, chimney=side, ends=ends)
    if "paint" in overrides:
        look = replace(look, paint=homes.said(homes.table()["said_paint"], overrides["paint"]))
    if "trim" in overrides:
        look = replace(look, trim=overrides["trim"])
    if "open_window" in overrides:
        look = replace(look, wear=look.wear + (f"open_window:{homes.compass_to_local(overrides['open_window'], door_side)}",))
    look = replace(look, porch=overrides.get("porch", look.porch), footing=overrides.get("footing", look.footing))
    if "window_sides" in overrides:
        look = replace(look, window_sides=overrides["window_sides"], dormer=False)
    if "fallen" in overrides:
        look = replace(look, wear=look.wear + (f"fallen:{homes.compass_to_local(overrides['fallen'], door_side)}",))
    if overrides.get("sag"):
        look = replace(look, wear=look.wear + ("sag",))
    look = replace(look, wear=tuple(dict.fromkeys(look.wear + overrides.get("wear", ()))))
    return look


def stamp_floor(outside: dict, fronts: dict, heights: dict) -> float:
    room = outside["room"]
    key = f"{room}:{outside['dir']}"
    seat = fronts.get(key)
    if not seat or "rise" not in seat:
        raise ValueError(f"{key}: the stamped house needs its front seat")
    return heights[room]["floor"] + seat["rise"]


def build_outer_homes(world_root: Path | None = None, only: frozenset[str] = frozenset()) -> dict:
    unknown = only - {space for space, _, _ in OPEN_HOMES + OPERABLE_HOMES}
    if unknown:
        raise ValueError(f"no outer home is listed for {sorted(unknown)}")
    sys.path.insert(0, str(ROOT / "tools"))
    import house_drawers

    base = world_root or ROOT
    world = house_drawers.Baked(str(base))
    rows = way_records.read_sides(way_records.path_in(base / "data" / "world"))
    ground = home_site.read(base / "data" / "world", world.spaces)
    spaces = {}
    heights = None
    for operable, group in ((False, OPEN_HOMES), (True, OPERABLE_HOMES)):
        for space, kind, overrides in group:
            if only and space not in only:
                continue
            record = world.spaces[space]
            members = [str(room) for room in record.get("claimed") or record["members"]]
            no_door = overrides.get("no_door", ())
            (key, face, row), further = _entries(space, members, rows, record["front"]["room"], no_door)
            outside = next(held for held in row["faces"].values() if held["room"] == face["far"])
            fit = record["front_fit"]
            door = tuple(at * home_site.CELL_UNITS + toward + along for at, toward, along in zip(fit["at"], fit["toward"], outside["window"]["at"], strict=True))
            middle = tuple(at - off for at, off in zip(door, face["window"]["at"], strict=True))
            ways = tuple((homes.compass_to_local(held["dir"], face["dir"]), *middle, *(at + off for at, off in zip(middle, held["window"]["at"], strict=True))) for held in further)
            if "body" in overrides:
                if heights is None:
                    heights = world.read(str(base / "data" / "world" / "heights.json"))["rooms"]
                land = stamp_floor(outside, world.fronts, heights)
            else:
                land = record["land"]
            site = home_site.Site(space, door, face["dir"], land, ways)
            texts = {room: world.rooms[room]["text"].partition(" . ") for room in members}
            indoor = [room for room in members if world.rooms[room].get("indoor")] or members
            read = {room: (world.rooms[room]["look"].get("materials") or {}) for room in indoor}
            state = kit_house.state_named("cottage", {room: r.get("state") for room, r in read.items()},
                                          {room: kit_house.old_named(texts[room][0]) for room in indoor},
                                          {room: kit_house.falling_named(texts[room][0], texts[room][2]) for room in indoor})
            text = " ".join(part for _, _, part in texts.values()) + " " + world.rooms[face["far"]]["text"]
            near = replace(ground, homes={k: r for k, r in ground.homes.items() if k != space})
            look = home_site.chosen(site, kind, text, near, depth=overrides.get("depth"), body=overrides.get("body"), drip=overrides.get("drip"), verge=overrides.get("verge"))
            look = rough_room_windows(look, face["room"], {room: world.rooms[room] for room in members}, face["dir"])
            other_dirs = sorted({
                f["dir"] for rk, r in rows.items() if rk != key
                for f in r["faces"].values() if f["room"] in members and f.get("far") not in members and f.get("exit") and not f.get("secret") and f["dir"] in homes.COMPASS and f["dir"] != face["dir"] and f["dir"] not in no_door
                and r.get("drawer") == "way_object"
            })
            extra_doors = tuple(homes.compass_to_local(d, face["dir"]) for d in other_dirs if homes.compass_to_local(d, face["dir"]) != "front")
            if extra_doors:
                look = replace(look, extra_doors=extra_doors, chimney="ridge" if look.chimney in extra_doors else look.chimney)
            if ways:
                shut = [word for word, *_ in ways]
                look = replace(look, doorways=home_site.doorways(site, look), chimney="ridge" if look.chimney in shut else look.chimney)
            look = overridden(look, overrides, space, face["dir"])
            old = state != "kept"
            if face["dir"] in no_door:
                look = replace(look, porch=False)
                if not (look.doorways or look.extra_doors):
                    look = replace(look, wear=tuple(dict.fromkeys(look.wear + ("shut_windows",))))
                if "shut_windows" in look.wear:
                    look = replace(look, dormer=False)
            if operable or face["dir"] in no_door:
                spaces[space] = with_door_window(operable_home_plan(look, space, old, members, key, face, row), overrides.get("door_window"))
            else:
                if row["leaf"]["kind"] != "none":
                    raise ValueError(f"{space}: {key} expected open doorway")
                spaces[space] = open_home_plan(look, space, old, members, face["dir"])
    return {"schema": "house-kit-outer-1", "spaces": spaces}


def with_stored(built: dict, stored: dict) -> dict:
    held = stored["spaces"] | built["spaces"]
    return built | {"spaces": {space: held[space] for space, _, _ in OPEN_HOMES + OPERABLE_HOMES if space in held}}


def main(argv: list[str] | None = None) -> None:
    ask = argparse.ArgumentParser(description="Builds the outer homes the two tables of this file list")
    ask.add_argument("places", nargs="*", metavar="space:NAME", help="places to build, every other stored plan stays as it is; none: build all of them")
    ask.add_argument("--world", type=Path, default=ROOT, metavar="CHECKOUT", help="the checkout whose data/world is read; without it this one")
    ask.add_argument("--check", action="store_true", help="writes nothing and fails where a stored plan differs from the one built now")
    given = ask.parse_args(argv)
    only = frozenset(given.places)
    doc = build_outer_homes(given.world, only)
    if only:
        doc = with_stored(doc, json.loads(OUT_PATH.read_text(encoding="utf-8")))
    if given.check:
        spaces = json.loads(OUT_PATH.read_text(encoding="utf-8"))["spaces"]
        made = json.loads(json.dumps(doc))["spaces"]
        stale = sorted(space for space in spaces.keys() | made.keys() if spaces.get(space) != made.get(space))
        if stale:
            raise SystemExit(f"stale: {', '.join(stale)}")
        return
    OUT_PATH.parent.mkdir(parents=True, exist_ok=True)
    OUT_PATH.write_text(json.dumps(doc, separators=(",", ":")), encoding="utf-8")
    total_pieces = sum(len(v["placements"]) for v in doc["spaces"].values())
    print(f"wrote {OUT_PATH}: {len(doc['spaces'])} outer homes, {total_pieces} pieces")


if __name__ == "__main__":
    main()
