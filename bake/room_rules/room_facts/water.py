"""A water room's ground and pool (WaterRooms, GroundEdges' ground kinds): the kinds of its nine grounds, whether it is waded, its pool."""
from __future__ import annotations

import math

from bake.room_rules.room_facts import look, presentation as p, words

TYPES = {"FOREST": 1, "BRUSH": 1, "HILLS": 0, "MOUNTAINS": 2, "TUNNEL": 2, "CAVERN": 2, "CITY": 3, "INDOORS": 3, "WATER": 4, "SHALLOW": 5,
         "RAPIDS": 6, "UNDERWATER": 7}
BLENDED_TYPES = (0, 1, 2, 4, 5, 6)
PAVING, BARE_EARTH, BARE_SAND = 3, 8, 9
LAND_TYPES = (0, 1, 2)
WATER_TYPES = (TYPES["WATER"], TYPES["RAPIDS"])
COURSE_WET = (4, 5, 6)


def ground_type(w, rid):
    kind = TYPES.get(w.floors.terrain_of(rid), 0)
    if kind in LAND_TYPES and w.layout.under_bridge(rid):
        return TYPES["SHALLOW"]
    return kind


def street_kind(w, rid):
    c = w.catalogue
    own = w.overlay.rooms().get(rid)
    area = w.overlay.data["areas"].get(c.field(rid, "area"))
    found = look.street_floor(c.field(rid, "terrain"), area, own, w.people.read_culture(rid))
    return BARE_EARTH if found == "earth" else BARE_SAND if found in ("sand", "gravel") else PAVING


def blend_kind(w, rid):
    if not rid:
        return -1
    kind = ground_type(w, rid)
    street = kind == PAVING and w.catalogue.field(rid, "terrain") == "CITY" and not p.is_indoor(w, rid) and not p.spanned(w, rid)
    if not (kind in BLENDED_TYPES or street) or w.catalogue.undrawn(rid) or w.sky.look_sky(rid) != "open":
        return -1
    return street_kind(w, rid) if street else kind


def course_kinds(w, rid):
    if not w.layout.by_cell(rid):
        return []
    return [blend_kind(w, other) for other in w.layout.cell_rooms(rid)]


def pool_shape(w, rid):
    c = w.catalogue
    kind = ground_type(w, rid)
    shallow = kind == TYPES["SHALLOW"] and w.floors.water_terrain(rid) == "SHALLOW"
    if kind not in WATER_TYPES and not shallow:
        return [0.0, 0.0, 0.0, 0.0]
    kinds = course_kinds(w, rid)
    if not kinds:
        return [0.0, 0.0, 0.0, 0.0]
    if any(kinds[(3, 1, 5, 7)[side]] in COURSE_WET for side in range(4)):
        return [0.0, 0.0, 0.0, 0.0]
    if p.water_edges(w, rid, False) != [0.0, 0.0, 0.0, 0.0]:
        return [0.0, 0.0, 0.0, 0.0]
    name = c.name(rid).lower()
    said = c.field(rid, "description").lower()
    stream, pond = words.rx("ground_edges.STREAM_WORDS"), words.rx("ground_edges.POND_WORDS")
    if pond.search(name):
        run = False
    elif stream.search(name):
        run = True
    elif shallow:
        return [0.0, 0.0, 0.0, 0.0]
    else:
        run = stream.search(said) is not None and pond.search(said) is None
    if not run:
        return [1.0, 0.0, 0.0, 0.0]
    x, y = (float(v) for v in w.layout.of(rid).get("flow", (0.0, 0.0)))
    length = math.hypot(x, y)
    if length > 0.05:
        x, y = x / length, y / length
    else:
        east_west = len(words.rx("map_terrain.EAST_WEST_WORDS").findall(said)) > len(words.rx("map_terrain.NORTH_SOUTH_WORDS").findall(said))
        x, y = (1.0, 0.0) if east_west else (0.0, 1.0)
    return [2.0, x, y, 0.0]


def waded(w, rid):
    return p.water_kind(w, rid) == "swim" and pool_shape(w, rid) != [0.0, 0.0, 0.0, 0.0]
