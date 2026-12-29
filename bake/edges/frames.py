from __future__ import annotations

import numpy as np

from bake.shared import vocab
from bake.edges import kit_face
from bake.room_rules import trunks, wall_packs
from bake.room_rules.room_facts import look, presentation as p, water, words
from bake.room_rules.room_facts.catalogue import SIDES
from bake.room_rules.side_records import boundary, door_models, geometry

COURSE = "-"
KIT = "k"
ALOFT = "a"
RING = "r"
WAYS = ("north", "east", "south", "west", "up", "down")
ROW_STOREY = 4
ROW_FLOOR = 5
ROW_WATER = 10
POOL = "pool"
NO_DISPLAY = "portal"
VESSEL_ICON = "ship"
MODEL_LOOK = "model"
ASSETS = "res://assets/"
MODEL_FILE = ".glb"
NO_POOL = [0.0, 0.0, 0.0, 0.0]
CELL_HALF = 0.5
CELL_SIZE = 1.0
FULL_SCALE = 1.0
RECT_EPSILON = 0.001
CORNER_DIGITS = 4


def snapped(value):
    return kit_face.snapped(float(value))


def laid(value):
    return float(np.format_float_positional(np.float32(value), unique=True, trim="0"))


def laid_rect(x, y, w, h):
    """The row's west, south, width and depth of a rectangle of the layout: its corners are rounded and its size is what lies between them, so
    two rooms that touch in the layout's float32 numbers lie on one line here; a gap the layout leaves stays (meet.on_one_line() says who meets)."""
    low, high = ([round(float(v), CORNER_DIGITS) for v in corner] for corner in ((x, y), (float(x) + float(w), float(y) + float(h))))
    return [*low, *(kit_face.written(round(b - a, CORNER_DIGITS)) for a, b in zip(low, high, strict=True))]


def cause_of(step, rid, side):
    kind = str(boundary.boundary(step, rid, side, step.land).get("kind", "none"))
    if kind == "none":
        return ""
    family = p.cave_masonry(step, rid, side)
    if family:
        return "cave" if wall_packs.available(family) else ""
    indoors = p.is_indoor(step, rid)
    if kind == "stone" or kind == "rock" and indoors:
        masonry = look.family_of(step.resolve(rid), step.catalogue.field(rid, "terrain", ""), step.up_a_tree(rid))
        if wall_packs.available(masonry):
            return "building" if indoors else "stone"
    return ""


def wall_of(step, rid, side):
    if p.stands_aloft(step, rid):
        return ALOFT
    if boundary.palisade_ring(step, rid, side) or boundary.palisade_inner(step, rid, side):
        return RING
    return KIT if cause_of(step, rid, side) else COURSE


def water_words(name, said):
    pond = words.rx("ground_edges.POND_WORDS")
    if pond.search(name.lower()):
        return "lake"
    if words.rx("sea_level.INLAND_NAMES").search(name):
        return "river"
    both = name + " " + said
    if words.rx("sea_level.INLAND_WORDS").search(both):
        return "lake" if pond.search(both.lower()) else "river"
    if words.rx("sea_level.SEA_WORDS").search(both) or words.rx("sea_level.WAVE_WORDS").search(both):
        return "sea"
    return "lake"


def terrain_of(step, rid):
    return step.floors.water_terrain(rid) if step.floors.wet(rid) else step.catalogue.field(rid, "terrain", "")


def water_kind(step, rid):
    c = step.catalogue
    terrain = terrain_of(step, rid)
    if terrain not in vocab.terrain("water"):
        return ""
    if terrain == "RAPIDS":
        return "river"
    return water_words(c.name(rid), c.field(rid, "description", ""))


def world_water(step, rid):
    if not water_kind(step, rid):
        return ""
    c, layout = step.catalogue, step.layout
    wet = vocab.terrain("water_and_under")
    for way in WAYS:
        found = [other for other in c.targets(rid, way) if layout.frame_of(other) == layout.WORLD and c.field(other, "terrain", "") in wet]
        if found:
            return "%s:%s" % (way, min(found, key=int))
    return ""


def row_of(step, rid):
    c, layout = step.catalogue, step.layout
    x, y, w, h = geometry.piece_rect(layout, rid)
    walls = "".join(wall_of(step, rid, side) for side in range(len(SIDES)))
    return [*laid_rect(x, y, w, h), layout.storey_of(rid), snapped(layout.floor(rid)), laid(layout.scale_of(rid)), walls,
            step.sky.sky(rid), terrain_of(step, rid), water_kind(step, rid), world_water(step, rid)]


def models_of(step, rooms):
    return sorted("%s:%s" % (rid, found["dir"]) for rid in rooms for found in step.layout.portals(rid)
                  if str(found.get("look", "")) == MODEL_LOOK and str(found.get("dir", "")) in SIDES)


def gate_model(step, record):
    model = door_models.ring_gate_model(door_models.settlement_culture(step, record), boundary.ring_gate(step, record))
    path = str(model["path"])
    path = path[len(ASSETS):] if path.startswith(ASSETS) else path
    path = path[:-len(MODEL_FILE)] if path.endswith(MODEL_FILE) else path
    return {"path": path, "width": model["width"], "height": model["height"], "depth": model["depth"]}


def rings_of(step, frame, rows):
    floors = {}
    for row in rows.values():
        floors[row[ROW_STOREY]] = min(floors.get(row[ROW_STOREY], float("inf")), row[ROW_FLOOR])
    record = step.layout.space(frame)
    found = []
    for storey in sorted(floors):
        ring = boundary.ring_inside(step, frame, storey)
        if not ring:
            continue
        found.append({"storey": storey, "rect": laid_rect(*ring["rect"]), "gate": ring["gate"],
                      "at": [laid(part) for part in ring["at"]], "key": boundary.ring_key(frame, ring["room"], storey),
                      "floor": snapped(floors[storey]), "gate_model": gate_model(step, record)})
    return found


def front_of(step, frame):
    way = step.layout.space(frame).get("front_way") or {}
    room = str(way.get("room", ""))
    if not room or room not in step.catalogue.rooms:
        return {}
    direction = str(way.get("dir", ""))
    return {"room": room, "dir": direction, "in": str(way.get("to", "")) in step.catalogue.targets(room, direction)}


def pooled(step, rid):
    return step.layout.grounds_differ(rid) and water.pool_shape(step, rid) != NO_POOL


def trunks_of(step, rooms):
    found = {rid: p.trunk_of(step, rid) for rid in rooms}
    return {rid: {"lying": trunk.lying, "axis": [snapped(part) for part in trunk.line(rid) or ()]} for rid, trunk in found.items() if trunk is not None}


def frame(step, frame):
    layout = step.layout
    rooms = [rid for rid in layout.frame_rooms(frame) if rid in step.catalogue.rooms]
    if not rooms:
        return {}
    record = layout.space(frame)
    held = {"kind": str(record.get("display", "")) if record.get("has_display") else NO_DISPLAY, "rooms": {}}
    if str(record.get("icon", "")) == VESSEL_ICON:
        held["vessel"] = True
    for rid in rooms:
        held["rooms"][rid] = row_of(step, rid)
    hollows = trunks_of(step, rooms)
    if hollows:
        held["trunks"] = hollows
    if p.trunk_space(step, frame):
        held["hollow"] = trunks.HOLLOW
    held["models"] = models_of(step, held["rooms"])
    rings = rings_of(step, frame, held["rooms"])
    if rings:
        held["rings"] = rings
    for rid, row in held["rooms"].items():
        if row[ROW_WATER] and pooled(step, rid):
            row[ROW_WATER] = POOL
    front = front_of(step, frame)
    if front:
        held["front"] = front
    if bool(record.get("legend_house", False)) and str(record.get("front_to", "")):
        held["entrance"] = str(record.get("front_to", ""))
    return held


def frames(step):
    found = {name: frame(step, name) for name in step.layout.frames()}
    return {name: held for name, held in found.items() if held}


def on_its_cell(rect, coord):
    cell = (coord[0] - CELL_HALF, coord[1] - CELL_HALF, CELL_SIZE, CELL_SIZE)
    return all(geometry.is_equal_approx32(drawn, authored) for drawn, authored in zip(rect, cell))


def moved(step, rid):
    layout = step.layout
    if layout.frame_of(rid) != layout.WORLD:
        return None
    rect = geometry.piece_rect(layout, rid)
    storey = layout.storey_of(rid)
    coord = step.catalogue.rooms[rid]["coord"]
    scale = layout.scale_of(rid)
    if storey == coord[2] and on_its_cell(rect, coord) and scale >= FULL_SCALE - RECT_EPSILON:
        return None
    return laid_rect(*rect) + [storey, laid(min(scale, FULL_SCALE))]


def world_moved(step):
    found = {rid: moved(step, rid) for rid in sorted(step.catalogue.rooms)}
    return {rid: row for rid, row in found.items() if row is not None}
