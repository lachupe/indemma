#!/usr/bin/env python3
"""A world folder cut to a block of cells: the folder half of a small join case (tools/planes_join.py join_tiles()).

    python3 tools/join_crop.py SOURCE OUT --block X0 X1 Y0 Y1

The crop is a world of its own whose box is the block (cells inclusive, as the planes stage's blocks). World coordinates (cells, world
units) stay; grid indexes move by the block's offset from the source's north-west corner. The border is a map edge: nothing beyond it
exists. A room is kept only when its whole core lies inside (a room with no core: its plate's middle in the block); a room across the
border is cut whole. Then

- every raster is cut by its texels a cell (RASTERS, the sea mask, the fine grid);
- the water's runs are clipped; a reach is kept when it has points left or a kept room, and the kept reaches are numbered again from
  1 in their order (crop.json `reaches_from`: the old id of each);
- every document is cut by its table (DOCUMENTS): an entry keyed by a cut room goes, a row naming a cut room goes, a list of rooms
  inside a kept row is filtered, a grid index moves; a gem's bed goes with its socket's row. A name that is no reference stays
  (IDENTIFIERS: a water body is called by one of its rooms, kept or not). Every top-level key of a document has a rule; a key with none stops the crop
  with its name, so a new field never rides along stale.

Carried: the files the join reads (DOCUMENTS, GZIPPED, RASTERS, the sea mask, the runs); one the source lacks is listed in crop.json
`missing` and the join's pass that reads it stops on the crop. A source that holds a file the join reads when it is there and the crop has no rule for
yet (NO_RULE_YET: sides.json, corridors.bin, the arguments' join_args.pkl) stops the crop. Not carried: what the join writes anew (water_sheet.bin, mouth_seats.json, side_land.json)
and what it never reads; world.json still names those. Two crops of one folder are byte-equal."""
from __future__ import annotations

import argparse
import gzip
import hashlib
import json
import os
import sys
import zlib

import numpy as np

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))

from bake import fineio  # noqa: E402
from bake.grid import FINE  # noqa: E402

DROP = object()
CROP_NOTE = "crop.json"
DEFLATE = 6


class Cut(Exception):
    """The row under the rule names a cut room, a cut reach or a point outside the crop: it goes."""


class NoRule(Exception):
    """A file or a document's key the crop has no rule for."""


class Frame:
    """The crop's frame: its box, its offset in fine points, the rooms known, kept and cut, the reaches' new ids."""

    def __init__(self, box, block):
        x0, x1, y0, y1 = (int(v) for v in block)
        if not (box["west"] <= x0 <= x1 <= box["east"] and box["south"] <= y0 <= y1 <= box["north"]):
            raise ValueError("block %s is not inside the box %s" % (list(block), box))
        self.source = dict(box)
        self.block = (x0, x1, y0, y1)
        self.box = {"west": x0, "east": x1, "south": y0, "north": y1}
        self.cells_across, self.cells_down = x1 - x0 + 1, y1 - y0 + 1
        self.cell_i, self.cell_j = x0 - box["west"], box["north"] - y1
        self.di, self.dj = self.cell_i * FINE, self.cell_j * FINE
        self.columns, self.rows = self.cells_across * FINE, self.cells_down * FINE
        self.kept, self.cut, self.reach = set(), set(), {}

    def is_cut(self, value):
        return isinstance(value, (str, int)) and not isinstance(value, bool) and str(value) in self.cut

    def is_kept(self, value):
        return isinstance(value, (str, int)) and not isinstance(value, bool) and str(value) in self.kept

    def cell_inside(self, x, y):
        x0, x1, y0, y1 = self.block
        return x0 - 0.5 <= x < x1 + 0.5 and y0 - 0.5 <= y < y1 + 0.5

    def point(self, x, y):
        i, j = int(x) - self.di, int(y) - self.dj
        if not (0 <= i < self.columns and 0 <= j < self.rows):
            raise Cut()
        return i, j

    def span(self, i0, i1, j0, j1):
        a0, a1, b0, b1 = int(i0) - self.di, int(i1) - self.di, int(j0) - self.dj, int(j1) - self.dj
        if not (0 <= a0 <= a1 <= self.columns and 0 <= b0 <= b1 <= self.rows):
            raise Cut()
        return a0, a1, b0, b1


def keep(frame, value):
    return value


def drop(frame, value):
    return DROP


def room(frame, value):
    if frame.is_cut(value):
        raise Cut()
    return value


def room_or_none(frame, value):
    return None if frame.is_cut(value) else value


def all_rooms(frame, value):
    for r in value or ():
        room(frame, r)
    return value


def some_rooms(frame, value):
    return [r for r in value if not frame.is_cut(r)]


def room_word(frame, value):
    room(frame, str(value).split(" ")[0])
    return value


def reach(frame, value):
    if int(value) not in frame.reach:
        raise Cut()
    return frame.reach[int(value)]


def point(frame, value):
    i, j = frame.point(value[0], value[1])
    return [i, j] + list(value[2:])


def points(frame, value):
    return [point(frame, p) for p in value]


def row_column_pairs(frame, value):
    out = []
    for n in range(0, len(value), 2):
        i, j = frame.point(value[n + 1], value[n])
        out.extend((j, i))
    return out


def core(frame, value):
    return list(frame.span(*value))


def window(frame, value):
    j0, j1, i0, i1 = value
    a0, a1, b0, b1 = frame.span(i0, i1, j0, j1)
    return [b0, b1, a0, a1]


def bbox(frame, value):
    if not value:
        return value
    i0, j0, i1, j1 = (int(v) for v in value)
    a0, b0 = max(i0 - frame.di, 0), max(j0 - frame.dj, 0)
    a1, b1 = min(i1 - frame.di, frame.columns - 1), min(j1 - frame.dj, frame.rows - 1)
    return DROP if a0 > a1 or b0 > b1 else [a0, b0, a1, b1]


def cells(frame, value):
    return [c for c in value if frame.cell_inside(c[0], c[1])]


def cell_rects(frame, value):
    x0, x1, y0, y1 = frame.block
    out = []
    for a0, b0, a1, b1 in value:
        a0, b0, a1, b1 = max(a0, x0), max(b0, y0), min(a1, x1), min(b1, y1)
        if a0 <= a1 and b0 <= b1:
            out.append([a0, b0, a1, b1])
    return out


def counts(frame, value):
    return {k: ([] if isinstance(v, list) else v) for k, v in value.items()}


def empty(frame, value):
    if value:
        raise NoRule("a value that was empty in every world read so far holds rows: %s" % json.dumps(value)[:120])
    return value


def by_room(rule=keep):
    def cut(frame, value):
        out = {}
        for k, v in value.items():
            if frame.is_cut(k):
                continue
            try:
                got = rule(frame, v)
            except Cut:
                continue
            if got is not DROP:
                out[k] = got
        return out
    return cut


def whole_by_room(frame, value):
    for k in value:
        room(frame, k)
    return value


def rows(rule):
    def cut(frame, value):
        out = []
        for row in value:
            try:
                got = rule(frame, row)
            except Cut:
                continue
            if got is not DROP:
                out.append(got)
        return out
    return cut


def fields(**rules):
    def cut(frame, value):
        out = dict(value)
        for k, rule in rules.items():
            if k in out:
                got = rule(frame, out[k])
                if got is DROP:
                    del out[k]
                else:
                    out[k] = got
        return out
    return cut


def at(index, rule):
    def cut(frame, value):
        out = list(value)
        for n in ((index,) if isinstance(index, int) else index):
            out[n] = rule(frame, out[n])
        return out
    return cut


def table(**rules):
    def cut(frame, value):
        out = {}
        for k, v in value.items():
            if k not in rules:
                raise NoRule(k)
            got = rules[k](frame, v)
            if got is not DROP:
                out[k] = got
        return out
    return cut


def reaches(frame, value):
    out = []
    for row in value:
        if int(row["id"]) not in frame.reach:
            continue
        new = dict(row, id=frame.reach[int(row["id"])])
        if "rooms" in new:
            new["rooms"] = some_rooms(frame, new["rooms"])
        if "points" in new:
            new["points"] = int(frame.reach_points[new["id"]])
        if "bbox" in new:
            got = bbox(frame, new["bbox"])
            if got is DROP:
                del new["bbox"]
            else:
                new["bbox"] = got
        out.append(new)
    return out


def edge(frame, value):
    a, b = value.get("a"), value.get("b")
    if frame.is_cut(a) or frame.is_cut(b) or not (frame.is_kept(a) or frame.is_kept(b)):
        raise Cut()
    return value


def site(frame, value):
    doors = [e.get("room") for e in value.get("entrances") or ()]
    if any(frame.is_cut(r) for r in doors) or not any(frame.is_kept(r) for r in doors):
        raise Cut()
    return value


def sites(frame, value):
    out = {}
    for space, site_rows in value.items():
        got = rows(site)(frame, site_rows or [])
        if got:
            out[space] = got
    return out


def frames(frame, value):
    out = {}
    for space, row in value.items():
        if frame.is_kept((row.get("front") or {}).get("room")) and not any(frame.is_cut(r) for r in row.get("rooms") or ()):
            out[space] = row
    return out


def massifs(frame, doc):
    kept = rows(fields(rooms=all_rooms, window_points=window, cells=cells))(frame, doc.get("massifs") or [])
    names = {m["id"] for m in kept}
    out = dict(doc, massifs=kept)
    if "rooms" in doc:
        out["rooms"] = {k: v for k, v in doc["rooms"].items() if not frame.is_cut(k) and v.get("massif") in names}
    return out


SOCKET_LISTS = ("list", "refused", "floor")
SOCKETS = fields(**{name: rows(fields(rooms=whole_by_room, bed=room)) for name in SOCKET_LISTS})
IDENTIFIERS = {"water.json": ("bodies",)}

DOCUMENTS = {
    "heights.json": table(
        schema=keep, made=keep, tool=keep, what=keep,
        rooms=by_room(fields(core=core)),
        fixed=by_room(fields(river=room)),
        hand_floors=rows(fields(rooms=all_rooms, neighbours=all_rooms, shore=all_rooms, room=room)),
        statements=rows(fields(rooms=all_rooms, neighbours=all_rooms, shore=all_rooms, room=room)),
        falls=rows(fields(top=room, foot=room, rooms=all_rooms)),
        vacated=cells,
        overlaps=rows(all_rooms),
        marshiness=by_room(), marsh_land=some_rooms,
        story=fields(guarantees=rows(at((1, 2), room)), hand_receipts=drop),
        report=drop, parity=drop, unmet=drop, squeezed=drop, occupied=drop, storeys_dropped=drop, elevation_unpaired=drop),
    "surface.json": table(
        schema=keep, mode=keep, tool=keep, what=keep, cuts=keep, timing=keep, corridors=keep, rivers=keep,
        plates=by_room(),
        steep_walks=rows(fields(a=room, b=room)),
        features=fields(gorges=rows(fields(bridge=room)), open_water=rows(fields(room=room)),
                        entrances=fields(faces=rows(room_word), portal_cut_list=rows(room_word))),
        stand_does_not_fit=some_rooms, edge_content=by_room(), deathtraps=some_rooms,
        lips=rows(fields(room=room)),
        sockets=SOCKETS,
        house_pads=fields(list=rows(fields(rooms=all_rooms))),
        terraces=fields(list=rows(fields(rooms=all_rooms))),
        borders=drop),
    "water.json": table(
        schema=keep, tool=keep, what=keep, constants=keep, stats=keep,
        reaches=reaches,
        steps=rows(fields(upper=reach, lower=reach, lip=points, foot=points)),
        rooms=by_room(reach),
        bodies=by_room(), deck_fronts=by_room(), decks=by_room(), marsh=by_room(),
        vessels=some_rooms, waded=some_rooms,
        docks=rows(fields(room=room, reach=reach, water_room=room)),
        courses=rows(fields(start_room=room_or_none, end_room=room_or_none)),
        checks=counts,
        marsh_steps=empty,
        closed_sides=rows(at(0, room)), open_corners=rows(at(0, room)),
        falls=drop),
    "side_probes.json": table(tool=keep, facts=rows(fields(room=room, probe=row_column_pairs, inner=row_column_pairs))),
    "massifs.json": massifs,
    "sites.json": table(schema=keep, made=keep, tool=keep, what=keep, hand_problems=empty, sites=sites, census=drop, undecided=drop),
    "people.json": table(schema=keep, tool=keep, what=keep, ids=by_room(), people=drop, by=drop, census=drop, unseated=drop),
}

GZIPPED = {
    "edges.json.gz": table(schema=keep, edges=rows(edge), models=by_room(), frames=frames, counts=drop, doors=drop, houses=drop, kit_table=drop,
                           models_inside=drop, rooms=drop, sides=drop, unplaced=drop, world=drop),
}

RASTERS = (("height",), ("height_fine",), ("classes",), ("surface", "mask"), ("surface", "cuts"), ("surface", "rock"))

WORLD = fields(doors=fields(list=rows(fields(room=room))), anchors=rows(fields(room=room)),
               surface=fields(areas=cell_rects), fit=drop, heights=drop)

WRITTEN_BY_THE_JOIN = ("water_sheet.bin", "mouth_seats.json", "side_land.json")
NO_RULE_YET = ("sides.json", "corridors.bin", "join_args.pkl")


def _read(folder, name):
    with open(os.path.join(folder, name), "rb") as handle:
        return handle.read()


def _write(folder, name, data):
    with open(os.path.join(folder, name), "wb") as handle:
        handle.write(data)
    return len(data)


def _document(doc, tabs=False):
    if tabs:
        return json.dumps(doc, indent="\t", ensure_ascii=False).encode("utf-8")
    return (json.dumps(doc, separators=(",", ":")) + "\n").encode("utf-8")


def _named(name, rule, frame, doc):
    try:
        return rule(frame, doc)
    except NoRule as e:
        raise NoRule("%s: no crop rule for %s" % (name, e)) from None


def cut_grid(grid, frame, source_cells):
    """`grid` (rows, columns[, depth]) over the source's cells (across, down), cut to the frame by its texels a cell."""
    across, down = source_cells
    if grid.shape[1] % across or grid.shape[0] % down:
        raise NoRule("a raster of %d x %d texels over %d x %d cells" % (grid.shape[1], grid.shape[0], across, down))
    fx, fy = grid.shape[1] // across, grid.shape[0] // down
    return np.ascontiguousarray(grid[frame.cell_j * fy:(frame.cell_j + frame.cells_down) * fy, frame.cell_i * fx:(frame.cell_i + frame.cells_across) * fx])


def cut_raster(data, spec, frame, source_cells):
    """A deflated raster's bytes (world.json's `spec`: width, height; its depth read from its size) cut to the frame: (bytes, spec)."""
    width, height = int(spec["width"]), int(spec["height"])
    raw = zlib.decompress(data)
    if str(spec.get("format", "")).startswith("1 bit"):
        bits = np.unpackbits(np.frombuffer(raw, np.uint8), bitorder="little")[:width * height].reshape(height, width)
        got = cut_grid(bits, frame, source_cells)
        out = np.packbits(got.ravel(), bitorder="little").tobytes()
    else:
        if len(raw) % (width * height):
            raise NoRule("a raster of %d bytes for %d x %d texels" % (len(raw), width, height))
        got = cut_grid(np.frombuffer(raw, np.uint8).reshape(height, width, len(raw) // (width * height)), frame, source_cells)
        out = got.tobytes()
    return zlib.compress(out, DEFLATE), dict(spec, width=int(got.shape[1]), height=int(got.shape[0]))


def cut_fine(data, spec, frame):
    """height_fine.bin's bytes cut to the frame, stored as the planes stage stores it (bake/fineio.py encode_fine()): (bytes, spec)."""
    fine = fineio.decode_fine(data, spec["codec"]).reshape(int(spec["height"]), int(spec["width"]))
    got = np.ascontiguousarray(fine[frame.dj:frame.dj + frame.rows, frame.di:frame.di + frame.columns])
    out = fineio.encode_fine(got)
    return out, dict(spec, width=frame.columns, height=frame.rows, codec="zstd", min=round(float(got.min()), 3), max=round(float(got.max()), 3),
                     sha256=hashlib.sha256(out).hexdigest(), bytes=len(out))


def cut_runs(runs, frame):
    """The water's runs [row, first column, length, reach id] clipped to the frame, their rows and columns moved; the ids as they were."""
    runs = np.asarray(runs, np.int64).reshape(-1, 4)
    row = runs[:, 0] - frame.dj
    first = np.maximum(runs[:, 1] - frame.di, 0)
    last = np.minimum(runs[:, 1] + runs[:, 2] - frame.di, frame.columns)
    inside = (row >= 0) & (row < frame.rows) & (last > first)
    return np.stack([row, first, last - first, runs[:, 3]], axis=1)[inside]


def room_sets(frame, heights, surface, water):
    """The rooms the source's documents know and the ones the crop keeps (module doc), into the frame."""
    plates = surface.get("plates") or {}
    known = set(heights.get("rooms") or {}) | set(plates) | set(water.get("rooms") or {})
    kept = set()
    for rid in known:
        row = (heights.get("rooms") or {}).get(rid) or {}
        if row.get("core"):
            try:
                frame.span(*row["core"])
            except Cut:
                continue
            kept.add(rid)
        elif plates.get(rid, {}).get("c") and frame.cell_inside(*plates[rid]["c"][:2]):
            kept.add(rid)
    for name in SOCKET_LISTS:
        for row in (surface.get("sockets") or {}).get(name) or ():
            if row.get("bed") is not None and any(str(r) in known - kept for r in list(row.get("rooms") or ()) + [row["bed"]]):
                kept.discard(str(row["bed"]))
    frame.kept, frame.cut = kept, known - kept


def number_reaches(frame, water, runs):
    """The kept reaches' new ids in the frame (frame.reach: old -> new, in order) and their points; the runs with the new ids."""
    ids = [int(r["id"]) for r in water["reaches"]]
    if ids != list(range(1, len(ids) + 1)):
        raise NoRule("water.json: reaches whose ids are not 1..n in order")
    wet = set(np.unique(runs[:, 3]).tolist())
    roomed = {int(k) for rid, k in (water.get("rooms") or {}).items() if rid in frame.kept}
    for r in water["reaches"]:
        if any(str(x) in frame.kept for x in r.get("rooms") or ()):
            roomed.add(int(r["id"]))
    old = [k for k in ids if k in wet or k in roomed]
    frame.reach = {k: n + 1 for n, k in enumerate(old)}
    table_ = np.zeros(len(ids) + 1, np.int64)
    for k, n in frame.reach.items():
        table_[k] = n
    out = runs.copy()
    out[:, 3] = table_[runs[:, 3]]
    frame.reach_points = np.bincount(out[:, 3], weights=out[:, 2], minlength=len(old) + 1).astype(np.int64)
    return out, old


def crop(source, out, block):
    """The world folder `source` cut to `block` (x0, x1, y0, y1 cells, inclusive) into the new folder `out` (module doc). Returns the
    crop's note (crop.json): block, offset, rooms kept and cut, the reaches' old ids, each file's bytes."""
    if os.path.isdir(out) and os.listdir(out):
        raise ValueError("%s is not empty" % out)
    os.makedirs(out, exist_ok=True)
    for name in NO_RULE_YET:
        if os.path.exists(os.path.join(source, name)):
            raise NoRule("%s: no crop rule for this file" % name)
    meta = json.loads(_read(source, "world.json"))
    frame = Frame(meta["box"], block)
    source_cells = (meta["box"]["east"] - meta["box"]["west"] + 1, meta["box"]["north"] - meta["box"]["south"] + 1)
    docs = {name: json.loads(_read(source, name)) for name in DOCUMENTS if os.path.exists(os.path.join(source, name))}
    for name in ("heights.json", "surface.json", "water.json"):
        if name not in docs:
            raise NoRule("%s: a join case has no world without it" % name)
    room_sets(frame, docs["heights.json"], docs["surface.json"], docs["water.json"])
    runs_name = meta["surface"]["water"]["runs"]
    runs, old = number_reaches(frame, docs["water.json"], cut_runs(np.frombuffer(zlib.decompress(_read(source, runs_name)), "<i4"), frame))
    sizes, missing = {}, [name for name in list(DOCUMENTS) + list(GZIPPED) if not os.path.exists(os.path.join(source, name))]
    sizes[runs_name] = _write(out, runs_name, zlib.compress(np.ascontiguousarray(runs.astype("<i4")).tobytes(), DEFLATE))
    for name, rule in DOCUMENTS.items():
        if name in docs:
            sizes[name] = _write(out, name, _document(_named(name, rule, frame, docs[name])))
    for name, rule in GZIPPED.items():
        if os.path.exists(os.path.join(source, name)):
            doc = _named(name, rule, frame, json.loads(gzip.decompress(_read(source, name))))
            sizes[name] = _write(out, name, gzip.compress(_document(doc), DEFLATE, mtime=0))
    meta = WORLD(frame, meta)
    meta["box"] = dict(frame.box)
    for path in RASTERS:
        holder = meta
        for key in path[:-1]:
            holder = holder.get(key) or {}
        spec = holder.get(path[-1])
        if not spec:
            continue
        if not os.path.exists(os.path.join(source, spec["file"])):
            missing.append(spec["file"])
            continue
        data = _read(source, spec["file"])
        data, holder[path[-1]] = cut_fine(data, spec, frame) if path == ("height_fine",) else cut_raster(data, spec, frame, source_cells)
        sizes[spec["file"]] = _write(out, spec["file"], data)
    if os.path.exists(os.path.join(source, "sea_mask.json")):
        sea = json.loads(_read(source, "sea_mask.json"))
        data, spec = cut_raster(_read(source, sea["file"]), sea, frame, source_cells)
        spec["sea_texels"] = int(np.count_nonzero(np.frombuffer(zlib.decompress(data), np.uint8)))
        if "classes" in meta and meta["classes"]["file"] in sizes:
            spec["classes_sha256"] = hashlib.sha256(_read(out, meta["classes"]["file"])).hexdigest()
        sizes[sea["file"]] = _write(out, sea["file"], data)
        sizes["sea_mask.json"] = _write(out, "sea_mask.json", (json.dumps(spec, indent=1) + "\n").encode("utf-8"))
    water_spec = meta["surface"]["water"]
    water_spec["runs_count"] = int(len(runs))
    for key, count in (("reaches", len(old)), ("steps", len(json.loads(_read(out, "water.json"))["steps"]))):
        if key in water_spec:
            water_spec[key] = count
    sizes["world.json"] = _write(out, "world.json", _document(meta, tabs=True))
    note = {"tool": "tools/join_crop.py", "block": list(frame.block), "source_box": frame.source, "offset_points": [frame.di, frame.dj],
            "rooms": sorted(frame.kept, key=lambda r: (len(r), r)), "rooms_cut": len(frame.cut), "reaches_from": old,
            "not_carried": list(WRITTEN_BY_THE_JOIN), "missing": sorted(missing), "files": dict(sorted(sizes.items()))}
    _write(out, CROP_NOTE, (json.dumps(note, indent=1) + "\n").encode("utf-8"))
    return note


def main(argv):
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("source")
    parser.add_argument("out")
    parser.add_argument("--block", nargs=4, type=int, required=True, metavar=("X0", "X1", "Y0", "Y1"))
    args = parser.parse_args(argv)
    note = crop(args.source, args.out, args.block)
    total = sum(note["files"].values())
    print("join crop: block %s, %d rooms kept, %d cut, %d reaches, %d files, %d bytes" % (
        note["block"], len(note["rooms"]), note["rooms_cut"], len(note["reaches_from"]), len(note["files"]), total))
    if note["missing"]:
        print("join crop: the source has no %s: the join's passes that read them stop on this crop" % ", ".join(note["missing"]))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
