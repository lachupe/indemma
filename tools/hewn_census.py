#!/usr/bin/env python3
from __future__ import annotations

import argparse
import collections
import os
import posixpath
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

import numpy as np  # noqa: E402

from bake.room_rules import wall_kits  # noqa: E402
from bake.shared import paths as store_paths  # noqa: E402
from bake.shared import side_key  # noqa: E402
from bake.side_pieces import side_pieces_file  # noqa: E402
from bake.tiles import pack  # noqa: E402
from bake.ways import way_records  # noqa: E402

ROOT = store_paths.ROOT
HEWN = ("house_parts/hewn/", "house_parts/dwarven/hewn", "house_parts/dwarven/gate-hewn")
MORIA = "space:moria"
SCOPES = ("outside Moria", "Moria")
MEASURES = ("drawn", "generated")
SIDES, PANELS, POSTS, ARCHES, ORPHANS = "sides with panels", "panels", "corner posts", "arches", "orphan corner posts"
SLABS, SLAB_WAYS, NAMED, NAMED_WAYS = "moving slabs", "ways with moving slabs", "named moving slabs", "ways with named moving slabs"
HELD = (SIDES, PANELS, POSTS, ARCHES, SLABS, SLAB_WAYS)
SHOWN = (ORPHANS, NAMED, NAMED_WAYS)
SLAB_LEAVES = ("slab", "furniture")
TAKEN_SHELL, KIT_FLAG, ROLE_MASK = 1, 4, 0x7F


def kind_of(name, facts):
    file = facts.get("path", "").removeprefix("res://assets/") or name.removeprefix("kit:")
    if not name.startswith("kit:") or not file.startswith(HEWN):
        return ""
    base = name.rpartition("/")[2]
    return ARCHES if "gate" in base else POSTS if "corner" in base else PANELS


def hewn_kits():
    files = {kit: row.get("files", {}).get("wall", "") for kit, row in wall_kits.kits().items()}
    return frozenset(kit for kit, file in files.items() if file and posixpath.normpath(posixpath.join("wallkits", file)).startswith(HEWN))


def side_kit(rooms, face, far):
    own, other = rooms.get(str(face.get("room")), {}), rooms.get(str(far.get("room")), {})
    return wall_kits.side_kit(own.get("kit", ""), bool(own.get("kit_roofed")), other.get("kit", ""), bool(other.get("kit_roofed")))


def hangs(row, name, leaf):
    face = row["faces"][name]
    return "closed" in row.get("states", ()) and not (face.get("leafless") or face.get("unseen") or face.get("falls")
                                                      or leaf.get("file") or name in leaf.get("hung", {}).get("stands", ()))


def face_slabs(row, name, rooms, hewn):
    face = row["faces"][name]
    shared = row.get("leaf") or {}
    per_face = shared.get("per_face") or {}
    leaf = {**shared, **per_face.get(name if name in per_face else shared.get("hinge"), {})}
    named = (leaf.get("slab") or {}).get("kit", "")
    if named in hewn or leaf.get("kind") in SLAB_LEAVES:
        kit = named if leaf.get("kind") != "furniture" else ""
        if not kit and face.get("wall", "none") != "none":
            kit = side_kit(rooms, face, next((other for key, other in row["faces"].items() if key != name), {}))
        if kit in hewn:
            yield kit == named, hangs(row, name, leaf)
    piece = face.get("cover") or {}
    if hewn & {piece.get("kit") if piece.get("of") == "kit" else None, (piece.get("bay") or {}).get("kit")}:
        yield False, not (face.get("unseen") or face.get("falls"))


def slabs(ways, rooms, hewn):
    held = {measure: collections.Counter() for measure in MEASURES}
    for key, row in ways.items():
        for name, face in row.get("faces", {}).items():
            frame = face.get("frame", "")
            for named, drawn in face_slabs(row, name, rooms, hewn):
                for measure in MEASURES:
                    if drawn or measure == "generated":
                        for kind in (SLABS, NAMED) if named else (SLABS,):
                            held[measure][(SCOPES[frame == MORIA], frame, key, kind)] += 1
    return held


def shell_frames(path):
    frames = pack.read_store(path)[0].get("frames", {})
    return {str(room): name for name, frame in frames.items() for room in (*frame.get("rooms", ()), *frame.get("isles", ()))}


def pieces(head, rec, shell):
    frames = side_pieces_file.placed(head, rec)["frame"]
    meshes = head["kits"]["meshes"]
    kinds = [kind_of(name, meshes.get(name, {})) for name in head["meshes"]]
    taken, flags = head["side_index"]["shell"], head["side_index"]["role_flags"]
    for at in np.flatnonzero(np.array([bool(kind) for kind in kinds])[rec["mesh"]]):
        row = rec[at]
        edge = int(row["edge"])
        key, frame = head["edges"][edge], head["frames"][frames[at]]
        rooms = side_key.rooms_of(key)
        given = bool(shell) and bool(frame) and taken[edge] == TAKEN_SHELL and frame in [shell.get(room, "") for room in rooms]
        walled = bool(shell) and bool(flags[int(row["role"]) & ROLE_MASK] & KIT_FLAG) and all(room in shell for room in rooms)
        yield frame, key, kinds[row["mesh"]], not (given or walled)


def census(head, rec, shell):
    held = {measure: collections.Counter() for measure in MEASURES}
    for frame, key, kind, drawn in pieces(head, rec, shell):
        for measure in MEASURES:
            if drawn or measure == "generated":
                held[measure][(SCOPES[frame == MORIA], frame, key, kind)] += 1
    return held


def totals(rows):
    out = {}
    for scope in SCOPES:
        here = [(key, kind, count) for (where, _frame, key, kind), count in rows.items() if where == scope]
        panelled = {room for key, kind, _count in here if kind == PANELS for room in side_key.rooms_of(key)}
        out[scope] = {SIDES: len({key for key, kind, _count in here if kind == PANELS})}
        for name in (PANELS, POSTS, ARCHES):
            out[scope][name] = sum(count for _key, kind, count in here if kind == name)
        for name, ways in ((SLABS, SLAB_WAYS), (NAMED, NAMED_WAYS)):
            out[scope][name] = sum(count for _key, kind, count in here if kind == name)
            out[scope][ways] = len({key for key, kind, _count in here if kind == name})
        out[scope][ORPHANS] = sum(count for key, kind, count in here if kind == POSTS and panelled.isdisjoint(side_key.rooms_of(key)))
    return out


def counts(held):
    return {measure: totals(rows) for measure, rows in held.items()}


def risen(now, ceilings):
    return ["%s %s, %s: %d, over the ceiling of %d" % (measure, name, scope, now[measure][scope][name], ceilings[measure][scope][name])
            for measure in MEASURES for scope in SCOPES for name in HELD if now[measure][scope][name] > ceilings[measure][scope][name]]


def ceilings_of(now):
    return {measure: {scope: {name: now[measure][scope][name] for name in HELD} for scope in SCOPES} for measure in MEASURES}


def read(world):
    head, rec = side_pieces_file.read(os.path.join(world, "side_pieces.bin"))
    held = census(head, rec, shell_frames(os.path.join(world, "cave_shell.bin")))
    ways = way_records.read_sides(os.path.join(world, way_records.NAME))
    rooms = store_paths.read_json(os.path.join(world, "rooms.json.gz"))["rooms"]
    for measure, rows in slabs(ways, rooms, hewn_kits()).items():
        held[measure].update(rows)
    return held


def report(now):
    lines = []
    for measure in MEASURES:
        for scope in SCOPES:
            lines += ["%s, %s, %s: %d" % (measure, scope, name, now[measure][scope][name]) for name in (*HELD, *SHOWN)]
    return "\n".join(lines)


def listing(rows):
    return "\n".join("%s\t%s\t%s\t%s\t%d" % (scope, frame or "world", key, kind, count) for (scope, frame, key, kind), count in sorted(rows.items()) if kind not in SHOWN)


def main():
    parser = argparse.ArgumentParser(description="The old hewn kit pieces in the baked world, drawn and generated")
    parser.add_argument("--world", default=os.path.join(ROOT, "data", "world"), help="the folder with the baked side pieces, cave shell, ways and rooms")
    parser.add_argument("--rooms", choices=MEASURES, help="list the rooms and sides of this count")
    args = parser.parse_args()
    held = read(args.world)
    print(listing(held[args.rooms]) if args.rooms else report(counts(held)))


if __name__ == "__main__":
    main()
