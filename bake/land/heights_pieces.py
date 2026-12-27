"""What step 5h (bake/land/heights_step.py: the heights of the rooms and the coarse land) hands on to step 5 (bake/world_bake.py), as pieces of the
bake store, a kind a unit: a room, a row of the story, a pair of a channel, a course of the hand's rivers, a line of the report, a block of
BLOCK_CELLS cells of a grid, a file of the compiled landform objects. A part step 5 asks for that is not handed on stops it with its name
(bake/land/held.py HandedOn, take()); JSON keeps the order of a row's names, which the world's files are written in."""
from __future__ import annotations

import dataclasses
import hashlib
import json
import os
from typing import Any

import numpy as np

from bake.land import landform_field
from bake.land.held import HandedOn
from bake.shared.common import write_deflated

BY = "land.heights"
ROOM = "heights_room"
STORY = "heights_story"
FLOW = "heights_flow"
COURSE = "heights_course"
REPORT = "heights_report"
OBJECTS = "heights_objects"
SURFACE = "heights_surface"
ROOMS_HEIGHT = "heights_rooms_grid"
CLASSES = "heights_classes"
FAR_RIVERS = "heights_far_rivers"
KINDS = (ROOM, STORY, FLOW, COURSE, REPORT, OBJECTS, SURFACE, ROOMS_HEIGHT, CLASSES, FAR_RIVERS)
GROUND_FILE = "ground.bin"
OBJECT_FILES = (landform_field.GROUPS, landform_field.ROOMS)
BLOCK_CELLS = 128
TRIALS = ("trial-a", "trial-b")
REAL = "real"
PASSES = (*TRIALS, REAL)
AREAS_STEP = "land.heights.%s"
WINDOWS_STEP = "solve_regions.heights.%s"
PASS_KINDS = tuple("%s.%s" % (step % name, part) for step, own in ((AREAS_STEP, "area"), (WINDOWS_STEP, "window")) for name in PASSES
                   for part in (own, "code"))
RETIRED = tuple("land.land.%s.%s" % (name, part) for name in PASSES for part in ("area", "code", "inputs", "result")) + tuple(
    "solve_regions.land.%s.%s" % (name, part) for name in PASSES for part in ("window", "code")) + ("solve_regions.window",)
GRIDS = {SURFACE: ("<f2", 1), ROOMS_HEIGHT: ("<f8", 1), CLASSES: ("|u1", 4), FAR_RIVERS: ("|u1", 1)}
STORY_ROWS = ("storeys", "needs", "statements", "statement_edges", "unions", "links", "enforced", "cycle", "guarantees", "elevation_outcomes", "dry_lines",
              "unpaired", "dropped", "squeezed", "occupied", "water_falls")
STORY_COUNTS = ("clues", "stacked_links", "elevation_zero")
NEED_FIELDS = ("need", "origin", "words")
ROOM_STORY = {"solved": "solved", "held_why": "held_why", "cluster_of": "cluster"}
ORDER = "order"


@dataclasses.dataclass
class Heights:
    """What take() gives step 5: `height` {room: its solved height}, `solve` and `story` the parts named here (HandedOn), the coarse land."""
    height: dict
    house_rooms: set
    absent: set
    solve: HandedOn
    story: HandedOn
    report: dict
    coast_carved: Any
    hand_courses: list
    surface: list
    rooms_height: dict
    classes: np.ndarray
    far_rivers: np.ndarray


def _text(value):
    return json.dumps(value, separators=(",", ":"), ensure_ascii=False).encode("utf-8")


def _spans(box, per_cell):
    """[(key, rows, columns)] of the grid's blocks: `key` the block's place on the map in blocks of BLOCK_CELLS, its slices of a north-to-south grid."""
    def cut(low, high):
        return [(b, max(b * BLOCK_CELLS, low), min((b + 1) * BLOCK_CELLS - 1, high)) for b in range(low // BLOCK_CELLS, high // BLOCK_CELLS + 1)]
    return [("%d,%d" % (bx, by), slice((box["north"] - top) * per_cell, (box["north"] - bottom + 1) * per_cell),
             slice((west - box["west"]) * per_cell, (east - box["west"] + 1) * per_cell))
            for by, bottom, top in cut(box["south"], box["north"]) for bx, west, east in cut(box["west"], box["east"])]


def grid_pieces(kind, grid, box, per_cell):
    dtype, channels = GRIDS[kind]
    whole = (((box["north"] - box["south"] + 1) * per_cell, (box["east"] - box["west"] + 1) * per_cell) + ((channels,) if channels > 1 else ()))
    if grid.shape != whole:
        raise ValueError("%s: a grid of %s where the box holds %s" % (kind, grid.shape, whole))
    packed = grid.astype(dtype)
    if not np.array_equal(packed, grid, equal_nan=grid.dtype.kind == "f"):
        raise ValueError("%s: the grid does not fit %s" % (kind, dtype))
    return {key: packed[rows, columns].tobytes() for key, rows, columns in _spans(box, per_cell)}


def grid_of(kind, blobs, box, per_cell):
    dtype, channels = GRIDS[kind]
    tail = (channels,) if channels > 1 else ()
    grid = np.empty(((box["north"] - box["south"] + 1) * per_cell, (box["east"] - box["west"] + 1) * per_cell) + tail, dtype)
    for key, rows, columns in _spans(box, per_cell):
        if key not in blobs:
            raise LookupError("%s %s: step 5h handed on no such block" % (kind, key))
        grid[rows, columns] = np.frombuffer(blobs[key], dtype).reshape((rows.stop - rows.start, columns.stop - columns.start) + tail)
    return grid


def _row_key(row):
    if isinstance(row, dict):
        for names in (("id",), ("upper", "lower"), ("room",), ("a", "b")):
            if all(row.get(name) is not None for name in names):
                return "|".join(str(row[name]) for name in names)
        return hashlib.sha256(_text(row)).hexdigest()[:16]
    return "|".join(part for part in row if isinstance(part, str)) if not isinstance(row, str) else row


def _keyed(rows):
    out = {}
    for row in rows:
        name = _row_key(row)
        key, more = name, 1
        while key in out:
            more += 1
            key = "%s#%d" % (name, more)
        out[key] = row
    return out


def _story_rows(story):
    rows = {name: _keyed(story[name]) for name in STORY_ROWS if name not in ("storeys", "needs", "cycle")}
    rows["storeys"] = dict(story["storeys"])
    rows["needs"] = {"|".join(pair): {name: entry[name] for name in NEED_FIELDS if name in entry} for pair, entry in story["needs"].items()}
    rows["cycle"] = {"|".join(pair): list(pair) for pair in sorted(story["cycle"])}
    return rows


def _story_of(blobs, rooms):
    if not blobs:
        raise LookupError("no %s pieces in the store: step 5h (the heights) has not run" % STORY)

    def part(key):
        if key not in blobs:
            raise LookupError("%s %s: step 5h handed on no such piece" % (STORY, key))
        return json.loads(blobs[key])
    rows = {name: {key: part("%s/%s" % (name, key)) for key in part("%s/%s" % (name, ORDER))} for name in STORY_ROWS}
    story = {name: list(held.values()) for name, held in rows.items()}
    story["storeys"] = rows["storeys"]
    story["needs"] = {tuple(key.split("|")): entry for key, entry in rows["needs"].items()}
    story["cycle"] = {tuple(pair) for pair in story["cycle"]}
    story["statement_edges"] = [tuple(edge) for edge in story["statement_edges"]]
    story.update({name: part(name) for name in STORY_COUNTS})
    story["world"] = {i for i, row in rooms.items() if row.get("world")}
    for name, field in ROOM_STORY.items():
        story[name] = {i: row[field] for i, row in rooms.items() if field in row}
    return HandedOn("story", story)


def _room_rows(rooms, height, solve, story, absent):
    lowest = {}
    for i, group in story["cluster_of"].items():
        lowest[group] = min(lowest.get(group, i), i, key=int)
    rows = {}
    for i in rooms:
        row = {}
        if i in height:
            row["height"] = float(height[i])
        if i in solve["landform"]:
            row["landform"] = solve["landform"][i]
        for name, held in (("house", solve["house_rooms"]), ("silent", solve["silent"]), ("absent", absent), ("world", story["world"])):
            if i in held:
                row[name] = True
        for name in ("solved", "held_why"):
            if i in story[name]:
                row[name] = story[name][i]
        if i in story["cluster_of"]:
            row["cluster"] = lowest[story["cluster_of"][i]]
        if row:
            rows[i] = row
    strange = sorted((set(height) | story["world"] | set(story["solved"])) - set(rooms))
    if strange:
        raise ValueError("%s: rooms the map does not hold: %s" % (ROOM, ", ".join(strange[:12])))
    rows.update({bed: {"bed": row} for bed, row in solve["beds"].items()})
    return rows


def pieces_of(heights, objects):
    """{kind: {key: bytes}} of what the last pass left (`heights`, heights_step.Pass) and the folder `objects` of the compiled landform objects."""
    solve, story, box, texels = heights.solve, heights.story, heights.box, heights.texels
    size = (heights.rows, heights.width)
    laid = np.full(size[0] * size[1], np.nan)
    laid[np.fromiter(heights.rooms_height.keys(), np.int64)] = np.fromiter(heights.rooms_height.values(), np.float64)
    rows = _story_rows(story)
    courses = {course["id"]: {"order": n, "course": course} for n, course in enumerate(heights.hand_courses)}
    if len(courses) != len(heights.hand_courses):
        raise ValueError("%s: two courses of one id" % COURSE)
    carved = (heights.fit_report.get("coast") or {}).get("carved")
    made = {
        ROOM: {i: _text(row) for i, row in _room_rows(heights.rooms, heights.height, solve, story, heights.layer["absent"]).items()},
        STORY: {**{"%s/%s" % (name, key): _text(row) for name, held in rows.items() for key, row in held.items()},
                **{"%s/%s" % (name, ORDER): _text(list(held)) for name, held in rows.items()},
                **{name: _text(story[name]) for name in STORY_COUNTS}},
        FLOW: {"|".join(pair): _text(list(pair)) for pair in solve["flows"]},
        COURSE: {key: _text(row) for key, row in courses.items()},
        REPORT: {**{"heights/%s" % name: _text(row) for name, row in heights.height_report.items()},
                 ORDER: _text(list(heights.height_report)), "coast_carved": _text(carved)},
        SURFACE: grid_pieces(SURFACE, np.asarray(heights.surface, np.float64).reshape(size), box, texels),
        ROOMS_HEIGHT: grid_pieces(ROOMS_HEIGHT, laid.reshape(size), box, texels),
        CLASSES: grid_pieces(CLASSES, np.asarray(heights.classes), box, heights.per_room),
        FAR_RIVERS: grid_pieces(FAR_RIVERS, np.asarray(heights.far_blue), box, heights.per_room),
        OBJECTS: {},
    }
    for name in OBJECT_FILES:
        with open(os.path.join(objects, name), "rb") as handle:
            made[OBJECTS][name] = handle.read()
    return made


def put(store, made):
    """The pieces put, those gone removed. Returns how many of each moved."""
    with store.tx() as tx:
        for kind in KINDS:
            for key, data in made[kind].items():
                tx.put_bytes(kind, key, data, BY)
            for key in set(tx.keys(kind)) - set(made[kind]):
                tx.remove(kind, key, BY)
        return dict(tx.puts)


def write_ground(out, ground):
    os.makedirs(out, exist_ok=True)
    write_deflated(os.path.join(out, GROUND_FILE), ground.tobytes())


def write_objects(tx, out):
    """The compiled landform objects as the files the land's stages and the later steps open, into step 5's folder."""
    held = tx.all_bytes(OBJECTS)
    os.makedirs(out, exist_ok=True)
    for name in OBJECT_FILES:
        if name not in held:
            raise LookupError("%s %s: step 5h handed on no such file" % (OBJECTS, name))
        with open(os.path.join(out, name), "wb") as handle:
            handle.write(held[name])


def _course(course):
    return {name: [tuple(point) for point in value] if name in ("points", "hand_points") else value for name, value in course.items()}


def take(tx, rooms, box, texels):
    """The Heights of the rooms of the map (`rooms`, whose order the heights take) on the grid of `box`."""
    held = {i: json.loads(data) for i, data in tx.all_bytes(ROOM).items()}
    if not held:
        raise LookupError("no %s pieces in the store: step 5h (the heights) has not run" % ROOM)
    report = tx.all_bytes(REPORT)
    beds = {i: row["bed"] for i, row in sorted(((i, row) for i, row in held.items() if "bed" in row), key=lambda kv: int(kv[0]))}
    laid = grid_of(ROOMS_HEIGHT, tx.all_bytes(ROOMS_HEIGHT), box, texels).reshape(-1)
    stood = np.flatnonzero(~np.isnan(laid))
    house_rooms = {i for i, row in held.items() if row.get("house")}
    solve = {"flows": sorted((tuple(json.loads(data)) for data in tx.all_bytes(FLOW).values()), key=lambda pair: (int(pair[0]), int(pair[1]))),
             "beds": beds, "house_rooms": house_rooms, "landform": {i: row["landform"] for i, row in held.items() if "landform" in row},
             "silent": {i for i, row in held.items() if row.get("silent")}}
    return Heights(
        height={i: held[i]["height"] for i in rooms if "height" in held.get(i, ())}, house_rooms=house_rooms,
        absent={i for i, row in held.items() if row.get("absent")}, solve=HandedOn("solve", solve), story=_story_of(tx.all_bytes(STORY), held),
        report={name: json.loads(report["heights/%s" % name]) for name in json.loads(report[ORDER])}, coast_carved=json.loads(report["coast_carved"]),
        hand_courses=[_course(row["course"]) for row in sorted((json.loads(data) for data in tx.all_bytes(COURSE).values()), key=lambda row: row["order"])],
        surface=grid_of(SURFACE, tx.all_bytes(SURFACE), box, texels).astype(np.float64).reshape(-1).tolist(),
        rooms_height=dict(zip(stood.tolist(), laid[stood].tolist(), strict=False)), classes=grid_of(CLASSES, tx.all_bytes(CLASSES), box, box["ground_texels_per_room"]),
        far_rivers=grid_of(FAR_RIVERS, tx.all_bytes(FAR_RIVERS), box, box["ground_texels_per_room"]))
