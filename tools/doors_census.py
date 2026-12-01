#!/usr/bin/env python3
# ticket: FIX.512
"""The doors and exits census (FIX.512; the user, 2026-11-14, on MAPEDIT.707's missing gate: "This is a general and overall issue. Shitload
of doors are affected by this. RESEARCH! ALL CASES!"): every way of the map, MUME's truth (the MMapper XML: exits, DOOR, HIDDEN, door
names) held against what the bake decided the client draws (data/world/edges.json.gz: the edge's kind, each face's door record and its
leaf; side_pieces.bin's header: the framed entrances and the sides drawn walkable with no exit). Read-only; it changes nothing.

Classes (a way counted once per face, a room and a direction):
  a_read_hidden    a door the words read as a gate, bars or a portcullis (the reading's exit kind or the door's name: DoorLook.read_of(),
                   the record's `read`), drawn as a hidden door's look (a slab flush with the wall, a boulder, the rock's face, a thicket):
                   HIDDEN decides whether a door must be found, never what it looks like (FIX.475, the user 2026-11-13)
  a_secret_slab    a door with no name on either face shown as a slab flush with its wall (the wall reads unbroken over a way out): only a name of a
                   piece of the wall (wall, panel, slab ...) makes a slab (decided by Fable, 2026-11-14; the user on 5096 and 5098: "why do we have
                   this strange default stone slab standing everywhere as default?", "research why we have walls covering exits")
  a_wall_and_door  a door hung on a way's face (opening, drawn) whose wall the bake lays whole over it (no entrance row): a kit wall under any
                   leaf but a piece of the wall (slab, furniture, cloth, a rock face's inlay), a land course under a built door (plank, gate,
                   bars ...). The user, 2026-11-14: "the door being still covered by the wall -- there is both wall and door" (bake/side_frame.py
                   whole_of(); counted where side_pieces.bin is present)
  a_door_no_leaf   a DOOR exit on a side (one to no room of the map too: MUME's UNMAPPED) whose face has no door record with a leaf: the room
                   builds its doorway and hangs nothing ("DoorLeafDispatch: ... has no baked leaf", the user's log on 64fe0cedb)
  a_read_lid       the same over a way up or down: a grate or a gate the words name, drawn as a plank lid (no lid of bars yet)
  a_no_leaf        a DOOR exit whose face has no door record, or a record whose leaf hangs nothing, where nothing says the way is open
                   (an archway or a gap read, a hand's open side, a town's own gate)
  a_not_a_way      a DOOR exit to the room across whose edge the table does not hold as a way (closed, open floor, void) or holds no edge for
                   (a door whose way leads elsewhere, drawn as a far way, is the arrows census's: tools/arrow_census.py)
  c_exit_closed    an exit (no door) to the room across whose edge the table holds closed
  d_open_no_exit   a side with no exit drawn walkable (side_pieces.bin's header `open_sides`, bake/side_census.py: FIX.496)
  d_soft_closed    a closed world side with no exit (edge kind closed) where, along some span of GAP_MOST or more, nothing but soft heaps stands --
                   mounds (a bank, a gully, a ditch), scree, small stones, tufts -- and no hard piece CLOSE_H tall or wall courses stacked that high:
                   the bake's own census (bake/side_census.py closing()) counts such heaps closed by their height, the user walks over them
                   ("still open": MAPEDIT.624, 630, 636, 641, 677, 690). An upper bound: a side the land's own steep face closes is in it too
  e_way_in_bare    a way into a space (a Portal's way in) whose face neither draws an entrance model nor hangs a door
  b_sunk           doors and arches sunk into or floating over the ground: measured on built rooms, not here (tests/entrances_smoke.gd,
                   tools/door_objects_census.gd); counted as "-" so the table names every class

    python3 tools/doors_census.py [--map=MAP] [--world=DIR] [--out=DIR] [--examples=N] [--rooms=ID,ID,...] [--json]

--world is the folder with edges.json.gz and side_pieces.bin (default MUME_WORLD_FINE, else data/world); with no side_pieces.bin there (a worktree
before its store pull) d_open_no_exit is "-".
--out writes census.tsv (one line a face counted in a class: class, room, dir, target, door name, flags, read, leaf, edge kind, why) and
summary.json. --rooms prints every face of those rooms with its class, the check of a reported case.
"""
from __future__ import annotations

import argparse
import collections
import gzip
import json
import os
import struct
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # the project, for the package bake
from bake import mapxml  # noqa: E402
from bake import paths as store_paths  # noqa: E402
ROOT = store_paths.ROOT

SIDES = ("west", "north", "east", "south")
VERTICAL = ("up", "down")
CLASSES = ("a_read_hidden", "a_secret_slab", "a_wall_and_door", "a_door_no_leaf", "a_read_lid", "a_no_leaf", "a_not_a_way", "c_exit_closed", "d_open_no_exit", "d_soft_closed", "e_way_in_bare", "b_sunk")

## The read families that name a door anyone sees (DoorLook.read_of()), and the leaves that draw each of them. A trapdoor, a curtain, an
## archway and a gap in a hedge are left out: a hidden trapdoor is MUME's usual secret, and the others hang no gate.
SEEN_READS = {
    "portcullis": {"portcullis"},
    "iron_gate": {"iron_gate", "portcullis"},
    "grate": {"iron_gate", "portcullis"},
    "gate": {"timber_gate", "field_gate", "palisade_gate", "iron_gate", "portcullis", "pair", "kit", "plank"},
}
## What a found secret's `found_leaf` hangs as (DoorLeafDispatch.FOUND_AS): the look shown once found, and with Discovery off.
FOUND_AS = {"branches": "branches", "boulder": "boulder", "rock": "rockdoor", "stonedoor": "slab"}
## Reads whose way is open (no leaf is right).
OPEN_READS = {"archway", "gap_in_hedge"}
WAY_KINDS = {"opening", "drawn", "vertical"}


def world_dir(given: str) -> str:
    """The folder with edges.json.gz: --world, else MUME_WORLD_FINE, else this tree's data/world (edges.json.gz is committed with each release)."""
    for d in (given, os.environ.get("MUME_WORLD_FINE", ""), os.path.join(ROOT, "data", "world")):
        if d and os.path.exists(os.path.join(d, "edges.json.gz")):
            return d
    raise SystemExit("doors_census: no edges.json.gz (give --world=DIR)")


def side_header(path: str) -> dict:
    with open(path, "rb") as handle:
        raw = handle.read()
    if raw[:1] == b"Z":
        from compression import zstd
        raw = zstd.decompress(raw[1:])
    elif raw[:1] == b"D":
        import zlib
        raw = zlib.decompress(raw[1:])
    return json.loads(raw[8:8 + struct.unpack_from("<I", raw, 4)[0]])


SOFT_MESHES = {"mound", "scree", "stone", "tuft", "reed", "snow", "ice", "cobble", "step", "rubble", "recess", "mouth", "lintel", "crown", "limb"}
STACK_MESHES = {"block", "wall"}
CLOSE_H, GAP_MOST = 1.0, 0.9          # bake/side_checks.py: a closing piece's height, the widest walkable gap
RECORD = [("mesh", "u1"), ("role", "u1"), ("x", "<u2"), ("y", "<u2"), ("z", "<i2"), ("yaw", "<u2"), ("w", "<u2"), ("h", "<u2"),
          ("r", "u1"), ("g", "u1"), ("b", "u1"), ("edge", "<u4")]


## bake/side_frame.py WALL_LEAVES and DOOR_LEAVES: a secret's kit wall runs whole only over a leaf of the wall, a land course over anything but a
## built door (whole_of()).
WALL_LEAVES = {"slab", "furniture", "cloth", "inlay", "rockdoor"}
DOOR_LEAVES = {"plank", "pair", "field_gate", "palisade_gate", "timber_gate", "iron_gate", "portcullis", "kit"}
KIT_ROLES = {"kit_wall", "kit_seam", "kit_post", "kit_door", "kit_mouth"}


def walled_doors(pieces_path: str, table: dict) -> dict:
    """{face: why} of the faces with a door hung where the bake laid the wall whole (a_wall_and_door): the edge has pieces in side_pieces.bin and
    no entrance row, and the face's leaf (or the leaf it shows found) is a door there: anything but WALL_LEAVES in a kit wall, DOOR_LEAVES in a
    land course."""
    head, rec = records(pieces_path)
    import numpy as np
    roles = np.array(head["roles"])[rec["role"] & 0x7F]      # | 0x80: the piece closes its side (the header's "record")
    kit = set(rec["edge"][np.isin(roles, sorted(KIT_ROLES))].tolist())
    laid = set(rec["edge"].tolist())
    index = {k: i for i, k in enumerate(head["edges"])}
    rows = head.get("entrances") or {}
    faces = {}
    for e in table.get("edges", []):
        i = index.get(e["key"])
        if i is None or i not in laid or e["key"] in rows or e.get("kind") not in WAY_KINDS:
            continue
        for k in ("a", "b"):
            face = "%s:%s" % (e.get(k), e.get("dir_" + k, ""))
            door = (table.get("doors") or {}).get(face)
            if not e.get(k) or door is None or e.get("dir_" + k) not in SIDES:
                continue
            hung = hung_on_whole(door, i in kit)
            if hung:
                faces[face] = "%s wall laid whole, leaf %s" % ("kit" if i in kit else "land", "/".join(hung))
    return faces


def hung_on_whole(door: dict, kit: bool) -> list:
    """The leaf of door record `door` where it is a door on a wall laid whole (the leaf the bake keys the whole wall on, whole_of()): in a kit wall
    (`kit`) any but WALL_LEAVES, in a land course DOOR_LEAVES. [] where it is none."""
    leaves = {str(door.get("leaf") or "none")} - {"", "none"}
    return sorted(leaves - WALL_LEAVES if kit else leaves & DOOR_LEAVES)


def records(pieces_path: str):
    """(header, records) of side_pieces.bin."""
    import numpy as np
    with open(pieces_path, "rb") as handle:
        raw = handle.read()
    if raw[:1] == b"Z":
        from compression import zstd
        raw = zstd.decompress(raw[1:])
    elif raw[:1] == b"D":
        import zlib
        raw = zlib.decompress(raw[1:])
    hl = struct.unpack_from("<I", raw, 4)[0]
    head = json.loads(raw[8:8 + hl])
    return head, np.frombuffer(raw[8 + hl:8 + hl + head["count"] * 21], dtype=np.dtype(RECORD))


def soft_closed(pieces_path: str, table: dict, coords: dict) -> dict:
    """{edge key: widest soft-only span} over the world's closed sides keyed by a room at its map cell (side_pieces.bin's records)."""
    import numpy as np
    with open(pieces_path, "rb") as handle:
        raw = handle.read()
    if raw[:1] == b"Z":
        from compression import zstd
        raw = zstd.decompress(raw[1:])
    elif raw[:1] == b"D":
        import zlib
        raw = zlib.decompress(raw[1:])
    hl = struct.unpack_from("<I", raw, 4)[0]
    head = json.loads(raw[8:8 + hl])
    rec = np.frombuffer(raw[8 + hl:8 + hl + head["count"] * 21], dtype=np.dtype(RECORD))
    tile = head["tile"]
    ax, ay, world = np.zeros(len(rec)), np.zeros(len(rec)), np.zeros(len(rec), bool)
    for tx, ty, first, count, frame, _storey in head["tiles"]:
        sl = slice(first, first + count)
        ax[sl] = tx * tile + rec["x"][sl] / 65535.0 * tile
        ay[sl] = ty * tile + rec["y"][sl] / 65535.0 * tile
        world[sl] = frame == 0
    meshes = np.array(head["meshes"])[rec["mesh"]]
    kinds = {e["key"]: e["kind"] for e in table.get("edges", [])}
    moved = table.get("world", {})
    skip = set(head["city"]) | set(head["interface"]) | set(head["land"]) | set(head["held"])
    by_edge = collections.defaultdict(list)
    for i in np.nonzero(world)[0]:
        by_edge[int(rec["edge"][i])].append(i)
    out = {}
    for ei, idxs in by_edge.items():
        key = head["edges"][ei]
        if kinds.get(key) != "closed" or key in skip:
            continue
        room, way = key.split("|")[0].split(":")
        if room in moved or room not in coords or way not in SIDES:
            continue
        cx, cy = 16 * coords[room][0], 16 * coords[room][1]
        horiz = way in ("north", "south")
        line = (cy + (8 if way == "north" else -8)) if horiz else (cx + (8 if way == "east" else -8))
        idxs = np.array(idxs)
        u = (ax[idxs] if horiz else ay[idxs]) - ((cx if horiz else cy) - 8)
        v = (ay[idxs] if horiz else ax[idxs]) - line
        w, hh, z, mm = rec["w"][idxs] / 100.0, rec["h"][idxs] / 100.0, rec["z"][idxs] / 100.0, meshes[idxs]
        cover = np.zeros(161, bool)
        stacks = collections.defaultdict(list)
        for k in range(len(idxs)):
            if abs(v[k]) > 4.0:
                continue
            if mm[k] in STACK_MESHES:
                stacks[int(u[k] / 0.3)].append((z[k], z[k] + hh[k], w[k], u[k]))
            elif mm[k] not in SOFT_MESHES and hh[k] >= CLOSE_H:
                cover[int(max(0, (u[k] - w[k] / 2) * 10)):int(min(160, (u[k] + w[k] / 2) * 10)) + 1] = True
        for col in stacks.values():
            if max(c[1] for c in col) - min(c[0] for c in col) >= CLOSE_H:
                for _z0, _z1, ww, uu in col:
                    cover[int(max(0, (uu - ww / 2) * 10)):int(min(160, (uu + ww / 2) * 10)) + 1] = True
        best = run = 0
        for c in cover[5:156]:            # the corners' half unit is the room across's
            run = 0 if c else run + 1
            best = max(best, run)
        if best / 10.0 >= GAP_MOST:
            out[key] = best / 10.0
    return out


def shown_leaf(door: dict) -> str:
    """The leaf a face shows with Discovery off (every secret found): its found_leaf's hanger where it has one, else its leaf
    (DoorLeafDispatch.state_look())."""
    return FOUND_AS.get(str(door.get("found_leaf") or ""), "") or str(door.get("leaf") or "")


HAND_OR_TOWN = ("states", "city draws", "town or village", "carries its own doors", "look inlay")


def across(edge: dict | None, targets: list) -> bool:
    """Whether the edge's other face is one of the exit's targets: the way is drawn across this side, not elsewhere (a far way's arrow)."""
    return edge is not None and any(t in (edge.get("a"), edge.get("b")) for t in targets)


def classify(face: str, exit_: dict, edge: dict | None, door: dict | None) -> tuple[str, str]:
    """(class, why) of one face with an exit, "" where it is drawn as MUME has it."""
    has_door = "DOOR" in exit_["flags"]
    kind = (edge or {}).get("kind", "")
    vertical = exit_["dir"] in VERTICAL
    if has_door:
        if edge is None or kind not in WAY_KINDS:
            return ("a_not_a_way", "edge %s" % (kind or "missing")) if vertical or across(edge, exit_["to"]) else ("", "")
        read = str((door or {}).get("read") or "")
        if door is None:
            return "a_no_leaf", "no door record"
        leaf = shown_leaf(door)
        why = str((door.get("by") or {}).get("leaf", ""))
        if any(w in why for w in HAND_OR_TOWN):
            return "", ""
        if read in SEEN_READS and leaf not in SEEN_READS[read] | {"field_gate", "palisade_gate"}:
            return ("a_read_lid" if vertical else "a_read_hidden"), "read %s, shown %s (%s)" % (read, leaf, why[:80])
        if leaf == "slab" and not any(door.get("names") or []) and not str(door.get("named") or ""):
            return ("a_read_lid" if vertical else "a_secret_slab"), "nameless, shown slab (%s)" % why[:80]
        if leaf in ("", "none") and read not in OPEN_READS:
            if kind == "drawn" and (edge.get("portal") or {}).get("look") not in ("", "none", None):
                return "", ""
            return "a_no_leaf", "leaf %r: %s" % (leaf, why[:80])
        return "", ""
    if not vertical and kind == "closed" and across(edge, exit_["to"]):
        return "c_exit_closed", "edge closed (%s)" % edge.get("kind_by", "")
    if kind == "drawn":
        portal = edge.get("portal") or {}
        if str(portal.get("look") or "") in ("", "none") and not str(portal.get("model") or "") and not str(portal.get("entrance_model") or ""):
            return "e_way_in_bare", "Portal look %r, no model" % portal.get("look")
    return "", ""


def map_path() -> str:
    """The MMapper map the release is baked from (bake/paths.py map_path())."""
    return store_paths.map_path()


def census(map_path: str, world: str) -> dict:
    with gzip.open(os.path.join(world, "edges.json.gz"), "rt", encoding="utf-8") as handle:
        table = json.load(handle)
    doors = table.get("doors", {})
    by_face: dict[str, dict] = {}
    for e in table.get("edges", []):
        by_face["%s:%s" % (e["a"], e.get("dir_a", ""))] = e
        if e.get("b"):
            by_face["%s:%s" % (e["b"], e.get("dir_b", ""))] = e
    rows, counts, faces, coords = [], collections.Counter(), {}, {}
    for r in mapxml.rooms_of(map_path):
        coords[r.id] = (r.x, r.y)
        for x in r.exits:
            targets = [t.strip() for t in x.to if (t or "").strip()]
            face = "%s:%s" % (r.id, x.dir)
            if x.dir in SIDES and "DOOR" in {(f or "").strip() for f in x.flags} and not str((doors.get(face) or {}).get("leaf") or ""):
                counts["a_door_no_leaf"] += 1
                rows.append(["a_door_no_leaf", r.id, x.dir, ",".join(targets), x.doorname or "", "", "", "", (by_face.get(face) or {}).get("kind", ""),
                             "no door record" if face not in doors else "record with no leaf"])
                continue
            if not targets:
                continue
            exit_ = {"dir": x.dir, "flags": {(f or "").strip() for f in x.flags}, "doorflags": {(f or "").strip() for f in x.doorflags},
                     "name": x.doorname or "", "to": targets}
            face = "%s:%s" % (r.id, x.dir)
            edge, door = by_face.get(face), doors.get(face)
            cls, why = classify(face, exit_, edge, door)
            faces[face] = (cls, why, exit_, edge, door)
            if cls:
                counts[cls] += 1
                rows.append([cls, r.id, x.dir, ",".join(targets), exit_["name"], "+".join(sorted(exit_["flags"] | exit_["doorflags"])),
                             str((door or {}).get("read") or ""), shown_leaf(door) if door else "", (edge or {}).get("kind", ""), why])
    pieces = os.path.join(world, "side_pieces.bin")
    open_sides = (side_header(pieces).get("open_sides") or {}) if os.path.exists(pieces) else {}
    counts["d_open_no_exit"] = len(open_sides) if os.path.exists(pieces) else -1
    soft = soft_closed(pieces, table, coords) if os.path.exists(pieces) else {}
    counts["d_soft_closed"] = len(soft) if os.path.exists(pieces) else -1
    walled = walled_doors(pieces, table) if os.path.exists(pieces) else {}
    counts["a_wall_and_door"] = len(walled) if os.path.exists(pieces) else -1
    for face in sorted(walled):
        room, way = face.split(":")
        rows.append(["a_wall_and_door", room, way, "", "", "", "", "", "", walled[face]])
        if face in faces and not faces[face][0]:
            faces[face] = ("a_wall_and_door", walled[face]) + faces[face][2:]
    for key in sorted(soft, key=lambda k: -soft[k]):
        rows.append(["d_soft_closed", key.split(":")[0], key.split(":")[1].split("|")[0], key.split("|")[1].split(":")[0], "", "", "", "",
                     "closed", "soft-only span %.1f" % soft[key]])
    for key in sorted(open_sides):
        rows.append(["d_open_no_exit", key.split(":")[0], key.split(":")[1].split("|")[0], "", "", "", "", "", "closed", json.dumps(open_sides[key])[:80]])
    return {"counts": {c: (counts.get(c, 0) if c != "b_sunk" and counts.get(c, 0) >= 0 else "-") for c in CLASSES}, "rows": rows, "faces": faces,
            "doors": sum(1 for f in faces.values() if "DOOR" in f[2]["flags"]), "exits": len(faces)}


def main(argv=None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--map", default="")
    ap.add_argument("--world", default="")
    ap.add_argument("--out", default="")
    ap.add_argument("--examples", type=int, default=8)
    ap.add_argument("--rooms", default="")
    ap.add_argument("--json", action="store_true")
    args = ap.parse_args(argv)
    world = world_dir(args.world)
    result = census(args.map or map_path(), world)
    if args.json:
        print(json.dumps(result["counts"]))
        return 0
    print("doors census: %d exits, %d with a door (world %s)" % (result["exits"], result["doors"], world))
    for cls in CLASSES:
        examples = [("%s:%s" % (row[1], row[2])) for row in result["rows"] if row[0] == cls][:args.examples]
        print("%-16s %5s  %s" % (cls, result["counts"][cls], " ".join(examples)))
    for room in [r for r in args.rooms.split(",") if r]:
        for face, (cls, why, exit_, edge, door) in sorted(result["faces"].items()):
            if face.split(":")[0] == room:
                print("  %-14s %-14s %s  door=%s read=%s leaf=%s edge=%s" % (face, cls or "ok", why, "DOOR" in exit_["flags"],
                      (door or {}).get("read", ""), shown_leaf(door) if door else "", (edge or {}).get("kind", "")))
    if args.out:
        os.makedirs(args.out, exist_ok=True)
        with open(os.path.join(args.out, "census.tsv"), "w", encoding="utf-8") as handle:
            handle.write("class\troom\tdir\tto\tname\tflags\tread\tleaf\tedge\twhy\n")
            for row in result["rows"]:
                handle.write("\t".join(str(v).replace("\t", " ") for v in row) + "\n")
        with open(os.path.join(args.out, "summary.json"), "w", encoding="utf-8") as handle:
            json.dump({"counts": result["counts"], "exits": result["exits"], "doors": result["doors"], "world": world}, handle, indent=1)
    return 0


if __name__ == "__main__":
    sys.exit(main())
