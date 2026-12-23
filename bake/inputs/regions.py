"""The regions of data/overlays/regions.json as the bake reads them: the one place a room's area is turned into its region, its
rock and its mountains' form (FEAT.91 package 14). bake/planes/face_kinds.py reads a room's region here (the dry regions' hills),
bake/mountain/field.py its form knobs (MountainField.build(), `forms`; a room's own over its area's, form_of_room()); the client reads the same file through MapOverlay
(region_of(), land_of()).

A region's `land` (or an area's, over its region's where the area is unlike its region):
  rock              the rock's colour (sRGB hex), the land shader's (its paler heights follow in the palette's proportion)
  strata_dip        how far the strata tilt: 1 as everywhere, 2 twice, 0 level
  form              {ridge, spires, knolls: scales, 1 as everywhere; terrace: 0..1 steps the mountainsides; relief: 0..1 the whole relief
                    (ridges, crags, profile, erosion), 0 a valley floor among mountains: Mirrormere's dale}
  evidence          the area's own words, counted
"""
from __future__ import annotations

import os
from bake.shared import code_ran, keyed_table, keys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
REGIONS = os.path.join(ROOT, "data", "overlays", "regions.json")
## The form knobs where no region says (mountain.py as it was).
FORM_DEFAULT = {"ridge": 1.0, "spires": 1.0, "knolls": 1.0, "terrace": 0.0, "relief": 1.0}
## The range each knob may take.
FORM_RANGE = {"ridge": (0.0, 2.0), "spires": (0.0, 2.0), "knolls": (0.0, 2.0), "terrace": (0.0, 1.0), "relief": (0.0, 1.0)}

@code_ran.memo()
def load(path=REGIONS):
    """What the bake takes of regions.json, one read a column, once a path ({} where it is missing): the terrains' ground colours, the regions'
    `land`, and the region and `land` of each area and room that states one."""
    try:
        doc = keyed_table.load(path)
    except FileNotFoundError:
        return {}
    return {"terrain": keyed_table.columns(doc["terrain"], "ground_color"), "regions": keyed_table.columns(doc["regions"], "land"),
            "areas": keyed_table.columns(doc["areas"], "region", "land"), "rooms": keyed_table.columns(doc["rooms"], "region", "land")}


def region_of_areas(data=None):
    """{area name: its region} of the areas that name one."""
    data = load() if data is None else data
    return {name: str(a["region"]) for name, a in (data.get("areas") or {}).items() if a.get("region")}


def land_of_room(area, key, data=None):
    """The `land` of a room (its overlay key `key`, mume:<server>): its region's (its own `region`, else its area's) with its area's and
    then its own `land` over it, key by key."""
    data = load() if data is None else data
    room = (data.get("rooms") or {}).get(key or "") or {}
    land = land_of_area(area, data, room.get("region"))
    for name, value in (room.get("land") or {}).items():
        land[name] = value
    return land


def land_of_area(area, data=None, region_name=None):
    """The `land` of an area: its region's (`region_name`, else the area's) with the area's own over it, key by key ({} where neither says)."""
    data = load() if data is None else data
    own = (data.get("areas") or {}).get(area or "") or {}
    region = (data.get("regions") or {}).get(str(region_name if region_name is not None else (own.get("region") or ""))) or {}
    land = dict(region.get("land") or {})
    for key, value in (own.get("land") or {}).items():
        land[key] = value
    return land


def form_of_room(room, data=None, *, key=None):
    """The room's land.form over its area's form knobs, with each knob held to FORM_RANGE."""
    data = load() if data is None else data
    form = form_of_area(room.get("area") or "", data)
    if key is None:
        key = keys.room_key(None, room.get("server"))
    own = (data.get("rooms") or {}).get(key) or {}
    for key, value in ((own.get("land") or {}).get("form") or {}).items():
        if key in FORM_RANGE:
            form[key] = min(max(float(value), FORM_RANGE[key][0]), FORM_RANGE[key][1])
    return form


def forms_for_rooms(rooms, ids, data=None):
    data = load() if data is None else data
    resolve = keys.resolver(rooms)
    key_of = {}
    for key in data.get("rooms") or {}:
        room_id = resolve(key)
        if room_id is not None and (room_id not in key_of or keys.server_id_of(key)):
            key_of[room_id] = key
    return [form_of_room(rooms[room_id], data, key=key_of.get(room_id, "")) for room_id in ids]


def form_of_area(area, data=None):
    """The form knobs of an area (FORM_DEFAULT where its land says none), each held to FORM_RANGE."""
    said = land_of_area(area, data).get("form") or {}
    form = {}
    for key, default in FORM_DEFAULT.items():
        low, high = FORM_RANGE[key]
        form[key] = min(max(float(said.get(key, default)), low), high)
    return form
