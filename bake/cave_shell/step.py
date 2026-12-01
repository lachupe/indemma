"""The cave shell's bake step: every place of the waves (data/cave_shell_waves.json) into one file, cave_shell.bin, in a bake folder.

    python3 -m bake.cave_shell.step --out=DIR [--frames=LIST.json] [--edges=...] [--map=...]

The file: b"CSH5", u32 length of a JSON header, the header, then the tiles, each packed on its own with zstd (bake/cave_shell/packing.py).
Header: {"tile": units, "frames": {frame: {"rock": html colour, "stone": "" / "ice" / "hewn" (tone.stone_of()), "rooms": [ids], "halls": {place: {x, y, up, range, veils}},
"storeys": {storey: {"tx,tz": [byte offset from the end of the header, packed size, raw size]}},
"fields": [the same, of every room's map of its hollow and floor]}}}.
The client (src/shared/map/cave_shell_file.gd) reads the header, then only the tiles round the player; no file, no change."""
from __future__ import annotations

import argparse
import json
import os
import struct
import sys

from bake.cave_shell import formations, mesh, packing, ways, rooms as room_data, secrets, surface, tone, zones
from bake.cave_shell.field import StoreyField


WAVES = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), "data", "cave_shell_waves.json")
PILOT = os.path.join(os.path.dirname(WAVES), "cave_shell_pilot.json")


UNDER_ROCK = "under_rock"


def under_rock(frame) -> bool:
    """Whether every room of a frame (the edge table's `frames` entry) lies under rock: a cavern, a tunnel or water, its sky underground."""
    rows = list(frame.get("rooms", {}).values())
    return bool(rows) and not frame.get("vessel") and all(
        r[8] == "underground" and (r[9] in ("CAVERN", "TUNNEL") or r[9] in room_data.WET_TERRAINS) for r in rows)


def wave_frames(path=WAVES, table=None):
    """Every frame of every wave of data/cave_shell_waves.json, in order, once. A wave whose `rule` is UNDER_ROCK also takes every frame of
    `table` (the bake's edge table) whose rooms all lie under rock (under_rock()): a cave the found rules make a place of its own after the
    list was written (a one-room cave with two ways out, 20680 under the Pine Forest) is the shell's without a name in the list."""
    with open(path) as handle:
        waves = json.load(handle)["waves"]
    out = []
    for wave in waves:
        out.extend(wave["frames"])
        if wave.get("rule") == UNDER_ROCK and table is not None:
            out.extend(sorted(f for f, v in (table.get("frames") or {}).items() if under_rock(v)))
    return list(dict.fromkeys(out))


def in_bake(out, map_path, say=print):
    """The release bake's step (world_bake.py, after the planes stage): the waves' frames from the bake's own edge table, into OUT/cave_shell.bin.
    Nothing in a folder with no edge table (a bake run that makes none)."""
    if not os.path.exists(os.path.join(out, "edges.json.gz")):
        return
    say("  cave shell: " + run(out, None, os.path.join(out, "edges.json.gz"), map_path))
    say("  cave shell: " + verify(out))
    from bake import play_zones
    play_zones.write(out, say)     # again, now with the cave's floors (play_zones_cave.json): it ran at the planes stage's start without them


def verify(out):
    """FIX.657: OUT/cave_shell.bin read as the game reads it (checks.file_faults()); a ValueError where it does not read whole."""
    from bake.cave_shell import checks
    faults = checks.file_faults(os.path.join(out, "cave_shell.bin"))
    if faults:
        raise ValueError("cave_shell.bin: %d faults (%s)" % (len(faults), "; ".join(faults[:5])))
    return "the file reads whole"


def storey_parts(f, place, storey):
    """The mesh parts of one storey as the file carries them: the shell's, a void's column left open down, a way down's shaft cut through ground and lid
    (ways.cut_shafts(), B10b: the one place the vertical ways' footprint is cut, at the spot ways.shell_anchor() gives), and a way up's opening through
    the ceiling (B10c, ADR 0185)."""
    ways.seat_ups(f, place, storey)       # a way up stood in off the wall, before anything is cut or written by its spot
    parts = mesh.open_voids(mesh.build(f), place.open_over(storey))     # a void (a fall nobody draws) keeps its column open down
    parts = ways.cut_shafts(parts, [box for _k, box in ways.shaft_boxes(place, storey)])
    return ways.cut_shafts(parts, [box for _k, box in ways.up_boxes(place, storey)], ways.CEILING_PARTS)     # ADR 0185: a way up opens the rock over it


def run(out, only=None, edges=None, map_path=None):
    with open(PILOT) as handle:
        pilot = json.load(handle)
    header, blob, at = {"tile": packing.TILE, "formations": list(formations.INDEX), "frames": {}}, [], 0
    triangles, tiles, raw_total, largest = 0, 0, 0, 0
    standing = {}
    edges = edges or "data/world/edges.json.gz"
    for frame in (only if only is not None else wave_frames(table=room_data.sources(edges, map_path or room_data.default_map())[0])):
        place = room_data.load(frame, edges, map_path, PILOT)
        stone = tone.stone_of(place.rooms.values())     # B9: ice, hewn or the land's rock (the game's grain for it, RockMass.STONE_MAPS)
        row = {"rock": pilot.get("rock", {}).get(frame, tone.ICE_ROCK if stone == "ice" else "6a6058"), "stone": stone,
               "rooms": sorted(r.id for r in place.rooms.values() if r.shell), "storeys": {}, "halls": {}, "doors": place.doors, "formations": {}, "secrets": {}}
        maps = []
        for storey in place.storeys():
            f = StoreyField(place, storey)
            plans = formations.plan(f)
            f.aprons = formations.aprons(f, plans)    # the floor rises into what grows on it
            parts = storey_parts(f, place, storey)
            row["halls"].update(mesh.hearts(f))
            for key, patch, raw in secrets.patches(place, storey, f.aprons, f):      # before the doors: a secret's rock door fits the opening its patch cuts
                packed = packing.compress(raw)
                patch["block"] = [at, len(packed), len(raw)]
                row["secrets"][key] = patch
                blob.append(packed)
                at += len(packed)
            for key, door in place.doors.items():
                room = place.rooms[key.split(":")[0]]
                if room.storey == storey and "clear" not in door:
                    other = place.rooms.get(door["other"])
                    door["clear"] = mesh.door_clear(f, room, other) if other is not None and other.storey == storey and room_data.shared_side(room, other) \
                        else mesh.side_clear(f, room, room_data.STEP[key.split(":")[1]])
            triangles += sum(len(tri) for _, _, tri in parts.values())
            cells = {}
            for (tx, tz), batches in sorted(packing.tiles_of(parts).items()):
                raw = packing.pack_tile(batches, lambda v: surface.at(f, v))
                packed = packing.compress(raw)
                cells["%d,%d" % (tx, tz)] = [at, len(packed), len(raw)]
                blob.append(packed)
                at += len(packed)
                tiles += 1
                raw_total += len(raw)
                largest = max(largest, len(packed))
            row["storeys"][str(storey)] = cells
            standing.update(zones.rows_of(f))
            maps += [(r.id, *mesh.room_field(f, r), plans[r.id]) for r in f.members if not r.wet]
            sections = packing.pack_formations([(r.id, r.centre[0], -r.centre[1], r.floor, plans[r.id]) for r in f.members if plans[r.id]], formations.INDEX)
            grown = {}
            for (tx, tz), raw in sorted(sections.items()):
                packed = packing.compress(raw)
                grown["%d,%d" % (tx, tz)] = [at, len(packed), len(raw)]
                blob.append(packed)
                at += len(packed)
            row["formations"][str(storey)] = grown
        row["ways"] = ways.written(place)       # after the storeys: the ways up are seated by then
        raw = packing.pack_fields(maps, formations.INDEX)
        packed = packing.compress(raw)
        row["fields"] = [at, len(packed), len(raw)]
        blob.append(packed)
        at += len(packed)
        header["frames"][frame] = row
    text = json.dumps(header, separators=(",", ":")).encode()
    path = os.path.join(out, "cave_shell.bin")
    with open(path + ".tmp", "wb") as handle:
        handle.write(b"CSH5" + struct.pack("<I", len(text)) + text + b"".join(blob))
    os.replace(path + ".tmp", path)
    zones.write(out, standing)
    rooms = sum(len(row["rooms"]) for row in header["frames"].values())
    return "cave_shell.bin: %d frames, %d rooms, %d triangles, %d tiles, %d KB (header %d KB, unpacked %d KB, largest tile %d KB)" % (
        len(header["frames"]), rooms, triangles, tiles, os.path.getsize(path) // 1024, len(text) // 1024, raw_total // 1024, largest // 1024)


if __name__ == "__main__":
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--out", required=True)
    ap.add_argument("--frames", help="a JSON file listing the frames to bake, instead of the waves' (data/cave_shell_waves.json)")
    ap.add_argument("--edges", help="the edge table (default: data/world/edges.json.gz)")
    ap.add_argument("--map", help="the map (default: the bake's)")
    args = ap.parse_args()
    print(run(args.out, json.load(open(args.frames)) if args.frames else None, args.edges, args.map))
    sys.exit(0)
