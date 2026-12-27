#!/usr/bin/env python3
"""Who draws the ground at every point (fact ground.owner): the one writer of ground_owners.json.gz.

    python3 -m bake.ground_owners.ground_owners --in=DIR --out=DIR [--check] [--store=P]

The record (schema 1):

    {"schema": 1, "frames": {FRAME: {"base": DRAWER, "storeys": {STOREY: {"x,y": [[x0, y0, x1, y1, CHAIN], ...]}}}}, "counts": {...}}

FRAME is "" for the world (storey 0 only: the storey of the land) or a frame's id; a cell is "x,y" in the frame's cells; a rect is in
the frame's plan units (a cell is 1 x 1, centred on its integer point) and the rects of a cell tile it exactly. A cell not listed is
drawn whole by the frame's `base` ("land" in the world, "surround" in a frame).

CHAIN is [[DRAWER, WHEN], ..., [DRAWER, ""]]: the owner of the rect is the first entry whose WHEN holds; the last entry has no
condition, so every point has exactly one owner in every state. DRAWER: "land", "surround", "room:<id>" (the room's own floor),
"foot:<place>" (the footprint ground of a place), "model:<place>" (a place whose model is its ground). WHEN: "seen:<room>" (the
window draws the room), "floor:<room>" (the window draws the room's own floor: a room whose building's lid may stand a house model
over it, roof `model_over`, MapRoof.build_turf_model(), whose floor the window hides while the model stands over it and the body is
outside, or always under a model that keeps the body outside), "shown:<place>" (the place is drawn), "inside:<place>" (the body is
within a place that stands a model over its rooms), "" (always).
"""
from __future__ import annotations

import argparse
import json
import math
import os
import sys
import zlib
from typing import NamedTuple

from bake.shared import paths
from bake.shared.gzip_io import gzip_writer

WORLD = ""
SCHEMA = 1
FILE = "ground_owners.json.gz"
LAND = "land"
SURROUND = "surround"
ROOM = "room:"
FOOT = "foot:"
MODEL = "model:"
SEEN = "seen:"
SHOWN = "shown:"
INSIDE = "inside:"
FLOOR = "floor:"
DRAWERS = (LAND, SURROUND)
DRAWER_KINDS = (ROOM, FOOT, MODEL)
WHENS = (SEEN, FLOOR, SHOWN, INSIDE)
MINIATURE = "miniature"
HIDDEN = "hidden"
CAVE_ICON = "cave"
BUILT_MODEL = "built"
CUT = "cut"
DRAPED = "draped"
ALOFT = "aloft"
VERTICAL = ("up", "down")
SNAP = 1000.0
AREA_EPSILON = 1e-6
ROW_STOREY = 4


def plain(value):
    if isinstance(value, list):
        return [plain(part) for part in value]
    if not isinstance(value, dict):
        return value
    tag = value.get("#")
    if tag is None:
        return {key: plain(part) for key, part in value.items()}
    if tag == "d":
        return {hashed(plain(key)): plain(part) for key, part in zip(value["k"], value["v"])}
    if tag == "o":
        return plain(value["v"])
    if tag == "f":
        return float(value["v"])
    return plain(value["v"])


def hashed(key):
    return tuple(key) if isinstance(key, list) else key


def snapped(number):
    return round(float(number) * SNAP) / SNAP


def cell_key(x, y):
    return "%d,%d" % (x, y)


def cells_of(rect):
    x0, y0, x1, y1 = rect
    found = []
    for x in range(math.floor(x0 + 0.5), math.ceil(x1 - 0.5) + 1):
        for y in range(math.floor(y0 + 0.5), math.ceil(y1 - 0.5) + 1):
            if min(x + 0.5, x1) - max(x - 0.5, x0) > AREA_EPSILON and min(y + 0.5, y1) - max(y - 0.5, y0) > AREA_EPSILON:
                found.append((x, y))
    return found


def clipped(rect, cell):
    return (max(rect[0], cell[0] - 0.5), max(rect[1], cell[1] - 0.5), min(rect[2], cell[0] + 0.5), min(rect[3], cell[1] + 0.5))


def tiled(cell, layers, tail):
    """The rects of `cell` with their chains: `layers` [(rect, [drawer, when])] in priority order over the cell's `tail` chain."""
    square = (cell[0] - 0.5, cell[1] - 0.5, cell[0] + 0.5, cell[1] + 0.5)
    xs = sorted({square[0], square[2]} | {edge for rect, _entry in layers for edge in (rect[0], rect[2]) if square[0] < edge < square[2]})
    ys = sorted({square[1], square[3]} | {edge for rect, _entry in layers for edge in (rect[1], rect[3]) if square[1] < edge < square[3]})
    rows = []
    for j in range(len(ys) - 1):
        row = []
        for i in range(len(xs) - 1):
            mx, my = (xs[i] + xs[i + 1]) * 0.5, (ys[j] + ys[j + 1]) * 0.5
            chain = [entry for rect, entry in layers if rect[0] < mx < rect[2] and rect[1] < my < rect[3]] + tail
            if row and row[-1][4] == chain:
                row[-1][2] = xs[i + 1]
            else:
                row.append([xs[i], ys[j], xs[i + 1], ys[j + 1], chain])
        rows.append(row)
    merged = []
    for row in rows:
        for part in row:
            above = next((held for held in merged if held[0] == part[0] and held[2] == part[2] and held[3] == part[1] and held[4] == part[4]), None)
            if above is not None:
                above[3] = part[3]
            else:
                merged.append(part)
    return merged


class Inputs:
    """What the writer reads, as plain values: rooms {id: (frame, storey, rect)}, room flags, spaces, claims, the land's cells."""

    def __init__(self, rooms, space_of, spaces, claims, holds=(), fixed=(), lifted=(), owned=lambda cell: False, frame_lands=(), space_grounds=None,
                 rooms_cells=None, modelled=(), aloft=()):
        self.rooms = rooms
        self.space_of = space_of
        self.spaces = spaces
        self.claims = claims
        self.holds = set(holds)
        self.fixed = set(fixed)
        self.lifted = set(lifted)
        self.owned = owned
        self.frame_lands = set(frame_lands)
        self.space_grounds = space_grounds or {}
        self.rooms_cells = rooms_cells or {}
        self.modelled = set(modelled)
        self.aloft = set(aloft)


def owned_reader(input_dir):
    info = paths.read_json(os.path.join(input_dir, "world.json"))
    mask = info["surface"]["mask"]
    box = info["box"]
    with open(os.path.join(input_dir, "surface_mask.bin"), "rb") as handle:
        bits = zlib.decompress(handle.read())
    width, height, west, north = int(mask["width"]), int(mask["height"]), int(box["west"]), int(box["north"])

    def in_mask(cell):
        column, row = cell[0] - west, north - cell[1]
        if column < 0 or row < 0 or column >= width or row >= height:
            return False
        index = row * width + column
        return (bits[index >> 3] >> (index & 7)) & 1 == 1
    return in_mask


def rect_of_row(row):
    return (snapped(row[0]), snapped(row[1]), snapped(row[0] + row[2]), snapped(row[1] + row[3]))


LAYOUT_FIELDS = ("frames", "rects", "claimed", "_world_cells", "grounds", "places", "space_grounds", "buildings")


def modelled_rooms(buildings):
    found = set()
    for cluster in (buildings.get("clusters") or {}).values():
        if (cluster.get("roof") or {}).get("model_over"):
            found.update(str(rid) for rid in cluster.get("rooms") or [])
    return found


def read(input_dir, store, stage="world"):
    from bake.layout import baked_layout
    from bake.shared import world_io
    from bake.side_pieces import frame_land_file

    reader = store.reader()
    layout = baked_layout.read(reader, LAYOUT_FIELDS)["layout"]
    table = world_io.parse_edges(world_io.file_of(reader, world_io.EDGES, stage))
    frames = plain(layout["frames"])
    rects = plain(layout["rects"])
    claimed = plain(layout["claimed"])
    rooms = {}
    for frame, held in table.get("frames", {}).items():
        for rid, row in held.get("rooms", {}).items():
            rooms[rid] = (frame, int(row[ROW_STOREY]), rect_of_row(row))
    for rid, row in table.get("world", {}).items():
        rooms[rid] = (WORLD, int(row[ROW_STOREY]), rect_of_row(row))
    cells = {}
    for cell, ids in plain(layout["_world_cells"]).items():
        for rid in ids:
            if rid not in rooms:
                cells.setdefault(rid, []).append(cell)
    for rid, found in cells.items():
        if len(found) != 1:
            raise ValueError("ground_owners: room %s is on its cell by the edge table and under %d cells by the layout" % (rid, len(found)))
        x, y, z = found[0]
        rooms[rid] = (WORLD, int(z), (x - 0.5, y - 0.5, x + 0.5, y + 0.5))
    space_of = {str(rid): str(space) for rid, space in frames.get("frame_of", {}).items()}
    realised = {str(rid): str(frame) for rid, frame in rects.get("realised", {}).items()}
    for rid, frame in realised.items():
        if rid in rooms and rooms[rid][0] != frame:
            raise ValueError("ground_owners: room %s is drawn in %r by the layout and in %r by the edge table" % (rid, frame, rooms[rid][0]))
    grounds = layout.get("grounds", {})
    if not grounds:
        raise ValueError("ground_owners: the store's layout holds no ground records (`grounds`): python3 -m bake.layout.transform_layout step puts them")
    holds = [rid for rid, record in grounds.items() if record.get("h")]
    lifted = [rid for rid, record in grounds.items() if record.get("x")]
    fixed = paths.read_json(os.path.join(input_dir, "heights.json")).get("fixed") or {}
    aloft = [rid for rid, record in fixed.items() if record.get("kind") == ALOFT]
    with open(os.path.join(input_dir, "frame_land.bin"), "rb") as handle:
        lands = frame_land_file.frames_with_land(handle.read())
    local = plain(layout["places"]).get("local", {})
    return Inputs(rooms, space_of, frames.get("spaces", {}), {str(frame): held for frame, held in claimed.get("cells", {}).items()}, holds, fixed, lifted,
                  owned_reader(input_dir), lands, plain(layout.get("space_grounds", {})), {str(rid): tuple(cell) for rid, cell in local.items()},
                  modelled_rooms(plain(layout.get("buildings", {}))), aloft)


def shelled(record):
    model = str(record.get("model", ""))
    return str(record.get("display", "")) == MINIATURE and model != "" and model != BUILT_MODEL


def room_cell(inputs, rid):
    if rid in inputs.rooms_cells:
        return inputs.rooms_cells[rid][:2]
    rect = inputs.rooms[rid][2]
    return (int(round((rect[0] + rect[2]) * 0.5)), int(round((rect[1] + rect[3]) * 0.5)))


def land_draws(inputs, rid):
    if rid in inputs.holds or rid in inputs.aloft:
        return True
    return (rid in inputs.fixed or rid in inputs.lifted) and inputs.owned(room_cell(inputs, rid))


def drawn_when(inputs, rid):
    frame = inputs.rooms[rid][0]
    place = inputs.space_of.get(rid, WORLD)
    if place != frame and shelled(inputs.spaces.get(place) or {}):
        return INSIDE + place
    return (FLOOR if rid in inputs.modelled else SEEN) + rid


def land_owns_foot(inputs, place, cells):
    own = inputs.space_grounds.get(place) or {}
    if not own.get("may_own"):
        return False
    if own.get("apart"):
        return True
    return bool(cells) and all(cell[2] == 0 and inputs.owned(cell[:2]) for cell in cells)


def foot_cells(inputs, place, claimed):
    """[(x, y, storey)] of the cells `place` lays its footprint ground on in its parent frame, and why it lays none ("" when it does)."""
    record = inputs.spaces.get(place) or {}
    display = str(record.get("display", ""))
    parent = str(record.get("parent", WORLD))
    front = record.get("front") or {}
    if display == HIDDEN:
        return [], "hidden"
    if display != MINIATURE and str(record.get("icon", "")) == CAVE_ICON:
        return [], "cave icon"
    if record.get("inside", True):
        return [], "inside"
    if not str(front.get("room", "")):
        return [], "no front room"
    if parent != WORLD and parent in inputs.frame_lands:
        return [], "frame land"
    on_land = bool((inputs.space_grounds.get(place) or {}).get("on"))
    if display == MINIATURE and on_land:
        return [], "on land"
    if str(record.get("footing", "")) in (CUT, DRAPED):
        return [], "model"
    if "cells" in record:
        cells = [tuple(cell) for cell in record["cells"]]
    else:
        fit = record.get("front_fit") or {}
        if "at" not in fit or "size" not in fit:
            return [], "no fit"
        storey = claimed[0][2] if claimed else 0
        (cx, cy), (w, h) = fit["at"], fit["size"]
        cells = [(x, y, storey) for (x, y) in cells_of((cx - w * 0.5, cy - h * 0.5, cx + w * 0.5, cy + h * 0.5))]
    if display == MINIATURE:
        taken = {tuple(cell) for cell in (inputs.space_grounds.get(place) or {}).get("taken", [])}
        cells = [cell for cell in cells if cell[:2] in taken]
    elif parent == WORLD:
        cells = [cell for cell in cells if not inputs.owned(cell[:2])]
    return cells, "" if cells else "no cell"


class Footing(NamedTuple):
    frame: str
    place: str
    drawer: str
    claimed: list
    laid: list
    why: str


def footings(inputs):
    by_place = {}
    for frame, held in inputs.claims.items():
        for cell, place in held.items():
            by_place.setdefault((frame, str(place)), []).append(tuple(cell))
    for (frame, place), claimed in sorted(by_place.items()):
        claimed.sort()
        feet, why = foot_cells(inputs, place, claimed)
        model = str((inputs.spaces.get(place) or {}).get("footing", "")) == CUT
        drawer = (MODEL if model else FOOT) + place
        if frame == WORLD and land_owns_foot(inputs, place, claimed):
            yield Footing(frame, place, drawer, claimed, [], "the land owns the foot")
            continue
        laid = [cell for cell in (claimed if model else feet) if frame != WORLD or cell[2] == 0]
        yield Footing(frame, place, drawer, claimed, laid, why)


def world_cells_laid(inputs):
    return {cell[:2] for foot in footings(inputs) if foot.frame == WORLD for cell in foot.laid}


def land_waits(inputs, rid, laid):
    when = drawn_when(inputs, rid)
    return when.startswith(FLOOR) or (when.startswith(INSIDE) and any(cell not in laid for cell in cells_of(inputs.rooms[rid][2])))


def compose(inputs):
    counts = {"cells": 0, "rects": 0, "room_rects": 0, "contested_rects": 0, "foot_cells": 0, "model_cells": 0, "claims": 0, "claims_to_base": {},
              "foot_not_claimed": 0, "shelled_places": 0, "shelled_rooms": 0, "housed_rooms": 0}
    layers = {}
    tails = {}

    def tail_of(frame):
        return [LAND if frame == WORLD else SURROUND, ""]

    for foot in footings(inputs):
        counts["claims"] += len(foot.claimed)
        for cell in foot.laid:
            tails.setdefault((foot.frame, cell[2], cell[:2]), []).append([foot.drawer, SHOWN + foot.place])
            counts["model_cells" if foot.drawer.startswith(MODEL) else "foot_cells"] += 1
        counts["foot_not_claimed"] += len(set(foot.laid) - set(foot.claimed))
        for cell in foot.claimed:
            if cell not in foot.laid:
                counts["claims_to_base"][foot.why] = counts["claims_to_base"].get(foot.why, 0) + 1
        if shelled(inputs.spaces.get(foot.place) or {}):
            counts["shelled_places"] += 1
    for rid in sorted(inputs.rooms, key=lambda each: (len(each), each)):
        frame, storey, rect = inputs.rooms[rid]
        if frame == WORLD and (storey != 0 or land_draws(inputs, rid)):
            continue
        when = drawn_when(inputs, rid)
        counts["shelled_rooms"] += int(when.startswith(INSIDE))
        counts["housed_rooms"] += int(when.startswith(FLOOR))
        entry = [ROOM + rid, when]
        for cell in cells_of(rect):
            part = clipped(rect, cell)
            if part[2] - part[0] > AREA_EPSILON and part[3] - part[1] > AREA_EPSILON:
                layers.setdefault((frame, storey, cell), []).append((part, entry))
    frames = {}
    for key in sorted(set(layers) | set(tails), key=lambda each: (each[0], each[1], each[2])):
        frame, storey, cell = key
        tail = tails.get(key, []) + [tail_of(frame)]
        rects = tiled(cell, layers.get(key, []), tail)
        held = frames.setdefault(frame, {"base": tail_of(frame)[0], "storeys": {}})
        held["storeys"].setdefault(str(storey), {})[cell_key(*cell)] = [[snapped(r[0]), snapped(r[1]), snapped(r[2]), snapped(r[3]), r[4]] for r in rects]
        counts["cells"] += 1
        counts["rects"] += len(rects)
        for rect in rects:
            rooms = sum(1 for drawer, _when in rect[4] if drawer.startswith(ROOM))
            counts["room_rects"] += int(rooms > 0)
            counts["contested_rects"] += int(rooms > 1)
    return {"schema": SCHEMA, "frames": frames, "counts": counts}


def faults(record):
    """Every break of the record's rule, as text: a cell not tiled exactly by its rects, a chain without exactly one unconditional last entry,
    an unknown drawer or condition, a drawer named twice in a chain."""
    found = []
    for frame, held in record.get("frames", {}).items():
        base = held.get("base")
        if base not in DRAWERS:
            found.append("frame %r: base %r is no drawer" % (frame, base))
        for storey, cells in held.get("storeys", {}).items():
            for key, rects in cells.items():
                where = "frame %r storey %s cell %s" % (frame, storey, key)
                x, y = (int(part) for part in key.split(","))
                area = 0.0
                for at, rect in enumerate(rects):
                    x0, y0, x1, y1, chain = rect
                    if not (x - 0.5 - AREA_EPSILON <= x0 < x1 <= x + 0.5 + AREA_EPSILON and y - 0.5 - AREA_EPSILON <= y0 < y1 <= y + 0.5 + AREA_EPSILON):
                        found.append("%s: rect %s leaves the cell or is empty" % (where, rect[:4]))
                    area += (x1 - x0) * (y1 - y0)
                    for other in rects[at + 1:]:
                        if min(x1, other[2]) - max(x0, other[0]) > AREA_EPSILON and min(y1, other[3]) - max(y0, other[1]) > AREA_EPSILON:
                            found.append("%s: rects %s and %s overlap" % (where, rect[:4], other[:4]))
                    found += ["%s rect %s: %s" % (where, rect[:4], fault) for fault in chain_faults(chain, base)]
                if abs(area - 1.0) > 1e-3:
                    found.append("%s: its rects cover %.4f of the cell" % (where, area))
    return found


def chain_faults(chain, base):
    found = []
    if not chain or chain[-1][1] != "":
        found.append("the chain does not end on an unconditional drawer")
    if chain and chain[-1][0] != base:
        found.append("the chain ends on %r, not on the frame's base %r" % (chain[-1][0] if chain else None, base))
    drawers = [drawer for drawer, _when in chain]
    if len(set(drawers)) != len(drawers):
        found.append("a drawer is named twice")
    for drawer, when in chain[:-1]:
        if when == "":
            found.append("%r draws unconditionally before the chain's end" % drawer)
        elif not when.startswith(WHENS):
            found.append("unknown condition %r" % when)
        if not drawer.startswith(DRAWER_KINDS):
            found.append("unknown drawer %r" % drawer)
    return found


def owner(chain, holds):
    """The drawer of a rect with `chain` in the state where exactly the conditions of `holds` are true."""
    for drawer, when in chain:
        if when == "" or when in holds:
            return drawer
    raise ValueError("a chain with no unconditional end: %r" % (chain,))


def chain_at(record, frame, storey, point):
    """The chain of the rect holding `point` (frame plan units): the frame's base for a cell the record does not list."""
    held = record["frames"].get(frame) or {}
    cell = (int(round(point[0])), int(round(point[1])))
    rects = (held.get("storeys", {}).get(str(storey)) or {}).get(cell_key(*cell))
    if rects is None:
        return [[held.get("base", LAND if frame == WORLD else SURROUND), ""]]
    for x0, y0, x1, y1, chain in rects:
        if x0 <= point[0] <= x1 and y0 <= point[1] <= y1:
            return chain
    raise ValueError("ground_owners: no rect of frame %r storey %s cell %s holds %r" % (frame, storey, cell, point))


def write(record, folder):
    path = os.path.join(folder, FILE)
    payload = json.dumps(record, sort_keys=True, separators=(",", ":")).encode("utf-8")
    with gzip_writer(path) as packed:
        packed.write(payload)
    return path


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("--in", dest="input_dir", required=True)
    parser.add_argument("--out", required=True)
    parser.add_argument("--check", action="store_true")
    parser.add_argument("--store", default=None)
    args = parser.parse_args(argv)
    from bake.shared import fault
    from bake.shared.store import NoStore, Store, store_path
    try:
        store = Store(args.store or store_path(), create=False)
    except NoStore as error:
        print("ground_owners: %s (python3 -m bake.layout.transform_layout step puts the layout)" % error, file=sys.stderr)
        return 1
    try:
        record = compose(read(args.input_dir, store))
    except FileNotFoundError as error:
        print("ground_owners: missing input: %s" % error.filename, file=sys.stderr)
        return 1
    except LookupError as error:
        print("ground_owners: missing input: %s" % error, file=sys.stderr)
        return 1
    finally:
        store.close()
    broken = faults(record)
    for line in broken[:20]:
        print("ground_owners: FAULT %s" % line, file=sys.stderr)
    if broken and not fault.tell(broken):
        print("ground_owners: %d faults; nothing written" % len(broken), file=sys.stderr)
        return 1
    print("ground_owners: %s" % json.dumps(record["counts"], sort_keys=True))
    if not args.check:
        print("ground_owners: wrote %s" % write(record, args.out))
    return 0


if __name__ == "__main__":
    sys.exit(main())
