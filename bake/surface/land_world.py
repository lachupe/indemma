"""land_compile's inputs as one structure (FEAT.226): the map's rooms with the stored readings joined on.

A `Room` carries the map's cell and exits (MMapper id, letters n e s w u d), the rr-6 reading (`reading`: the record as
stored, or None), the sd-2 side record (`sides`: a list, or None) and the land reading's entry (`land`: the lc-3 entry of
data/overlays/readings_land.json.gz, or None for a room it never read). load() joins them through the overlay keys the
readings were stored under ("reading"); a missing file is an absent input, never an error.
Tests build `Room`s by hand and never touch the files.

The room's land shape and rock (FEAT.289) are read here and nowhere else in the land compiler:
  form(room)       the lc-3 form word (land_fields.FORM: hilltop, ridge, trench_floor ...), or None
  form_row(room)   {"v", "conf", "src"}: src "lc-3" (read), "earlier" (the merge filled it from the rr-6 landform verdict), or "rr-6"
                   (a room the land reading never read: its stated or implied rr-6 verdict through land_fields.EARLIER_FORM)
  rock(room)       the lc-3 rock family (land_fields.ROCK_FAMILY: granite, limestone, chalk ...), or None
  rock_row(room)   {"v", "tint", "conf", "src"}: src "lc-3", or "words" (a room never read: limestone/chalk or sandstone in its words)
The compiled room_land row carries both (bake/surface/land_sides.py room_rows()); the bake reads them there (bake/planes/face_kinds.py).
"""
import glob
import gzip
import json
import os
from typing import NamedTuple

from bake.shared import exit_rule  # noqa: E402
from bake.shared import paths as store_paths  # noqa: E402
from bake.inputs import sky as room_sky  # noqa: E402
from bake.shared import words  # noqa: E402
from bake.surface import land_fields  # noqa: E402

ROOT = store_paths.ROOT
READINGS = os.path.join(ROOT, 'data', 'world', 'readings')
CEILINGS = os.path.join(ROOT, 'data', 'overlays', 'readings_ceilings.json')
PLACES = os.path.join(ROOT, 'data', 'overlays', 'readings_places.json')
LAND = os.path.join(ROOT, 'data', 'overlays', 'readings_land.json.gz')     # the land reading (lc-3), tools/readings_land.py merge
LETTER_OF = {'north': 'n', 'east': 'e', 'south': 's', 'west': 'w', 'up': 'u', 'down': 'd'}
HORIZONTAL = 'nesw'


class Room(NamedTuple):
    id: int
    key: str
    name: str
    area: str
    z: int
    exs: dict          # letter -> sorted tuple of target ids (NO_EXIT ones left out)
    reading: dict | None
    sides: list | None
    ceiling_m: float | None = None
    terrain: str | None = None     # the map's terrain word (FOREST, FIELD, ...)
    x: int | None = None           # MMapper grid cell (north is y + 1)
    y: int | None = None
    desc: str = ''                 # the room's description (a bridge's words name the gorge under it: bake/surface/canyon_gorge.py)
    land: dict | None = None       # the land reading's (lc-3) entry, None for a room it never read
    sky: str = ''                  # the sky over the room (bake/inputs/sky.py: open, roofed, underground); '' for a room a test builds by hand
    climbs: frozenset = frozenset()


def verdict(room, field, default=None):
    """The value of a verdict of the room's reading (the first element of [value, basis, ...]), else `default`."""
    entry = ((room.reading or {}).get('verdicts') or {}).get(field)
    return entry[0] if entry else default


def features(room, category, key):
    """The rr-6 feature rows [category, key, value, basis, quote?] of the room for (category, key)."""
    return [row for row in (room.reading or {}).get('features') or () if row[0] == category and row[1] == key]


def feature_value(room, category, key, default=None):
    rows = features(room, category, key)
    return rows[0][2] if rows else default


def form_row(room):
    """{"v", "conf", "src"} of the room's land shape, or None (see the module text)."""
    if room.land is not None:
        row = room.land.get('form') or ()
        if len(row) >= 2 and row[0] in land_fields.FORM and row[0] != 'unknown':
            src = 'earlier' if (room.land.get('source') or {}).get('form') == 'earlier' else 'lc-3'
            return {'v': row[0], 'conf': row[1], 'src': src}
        return None
    entry = ((room.reading or {}).get('verdicts') or {}).get('landform')
    if entry and len(entry) > 1 and entry[0] in land_fields.EARLIER_FORM and entry[1] in land_fields.EARLIER_BASIS:
        return {'v': land_fields.EARLIER_FORM[entry[0]], 'conf': land_fields.EARLIER_BASIS[entry[1]], 'src': 'rr-6'}
    return None


def form(room):
    """The room's land shape word (land_fields.FORM), or None."""
    row = form_row(room)
    return row['v'] if row else None


def rock_row(room):
    """{"v", "tint", "conf", "src"} of the rock of the room's faces, or None (see the module text)."""
    if room.land is not None:
        row = room.land.get('rock') or ()
        if len(row) >= 3 and row[0] in land_fields.ROCK_FAMILY and row[0] != 'unknown':
            return {'v': row[0], 'tint': row[1], 'conf': row[2], 'src': 'lc-3'}
        return None
    text = room.desc or ''
    for family, pattern in (('chalk', words.CHALK), ('sandstone', words.SANDSTONE)):
        if pattern.search(text):
            return {'v': family, 'tint': None, 'conf': 0.4, 'src': 'words'}
    return None


def rock(room):
    """The rock family of the room's faces (land_fields.ROCK_FAMILY), or None."""
    row = rock_row(room)
    return row['v'] if row else None


def is_outdoor(room):
    """True when the reading says the room is not indoors (no reading: not outdoor, nothing is guessed)."""
    return verdict(room, 'indoors') is False


def _read_jsonl(pattern):
    found = {}
    for path in sorted(glob.glob(pattern)):
        with gzip.open(path, 'rt', encoding='utf-8') as handle:
            for line in handle:
                record = json.loads(line)
                found[record['key']] = record
    return found


def _json(path):
    try:
        with open(path, encoding='utf-8') as handle:
            return json.load(handle)
    except OSError:
        return {}


def ceilings_m(layer, places):
    """key -> ceiling in metres, from what is stored: a `ceiling_m` of the entry, a pr-1 `levels_m` (metres figure in the
    place reading, when one is there), else the ceilings layer's wall edge plus its `ceiling_rise`. Absent: no entry."""
    out = {}
    for key, entry in (layer.get('rooms') or {}).items():
        if isinstance(entry.get('ceiling_m'), (int, float)):
            out[key] = float(entry['ceiling_m'])
        elif isinstance(entry.get('ceiling_rise'), (int, float)):
            out[key] = WALL_EDGE_M + float(entry['ceiling_rise'])
    for key, entry in (places.get('rooms') or {}).items():
        if isinstance(entry.get('levels_m'), (int, float)):
            out[key] = float(entry['levels_m'])
    return out


WALL_EDGE_M = 3.1      # the walls' top; data/world/readings/ceilings.json `edge` (a rise is metres over it)


def load_land(path=LAND):
    """{key: lc-3 entry} of the land reading, or {} when there is none."""
    try:
        with gzip.open(path, 'rt', encoding='utf-8') as handle:
            return json.load(handle).get('rooms') or {}
    except OSError:
        return {}


def load(map_path=None, readings_dir=READINGS, found_path=None):
    """{id: Room} for the map with readings, sides, ceilings and the land reading joined; an absent file is an absent input.
    The sky is the found layer's at `found_path` (default: the shipped found.json)."""
    from bake.inputs import pandora_survey
    from bake.shared import keys as room_keys
    mm = room_sky.stamp(pandora_survey.load_mmapper(map_path or store_paths.map_path()), **({'found_path': found_path} if found_path else {}))
    keys = room_keys.overlay_keys(mm)
    readings = _read_jsonl(os.path.join(readings_dir, '*.jsonl.gz'))
    sides = _read_jsonl(os.path.join(readings_dir, 'sides', '*.jsonl.gz'))
    heights = ceilings_m(_json(CEILINGS), _json(PLACES))
    land = load_land()
    rooms = {}
    for i, raw in mm.items():
        key = keys[i]
        exs = {d: tuple(sorted(t for t in ts if t in mm)) for d, ts in raw['exs'].items()
               if exit_rule.is_exit(raw['xf'].get(d, ()))}
        side = sides.get(key)
        rooms[i] = Room(i, key, raw['name'], raw['area'], raw['z'], {d: ts for d, ts in exs.items() if ts},
                        readings.get(key), side['sides'] if side else None, heights.get(key), raw.get('terrain'),
                        raw.get('x'), raw.get('y'), raw.get('desc') or '', land.get(key), raw.get('sky') or '',
                        frozenset(d for d in exs if 'CLIMB' in raw['xf'].get(d, ())))
    return rooms


# --- The drawn layout (route A of the land faces, 2026-11-29; bake/rooms/drawn_sides.py) ----------------------------------------------
# Every reading of the land compiler that asks who stands beside a room, or where a room stands, asks the drawn layout: the rooms
# where the client draws them (a hand's moves, a squeezed strip's rectangle), never MMapper's cells. A room the hand moved has its
# faces read at its new place and toward its new neighbours; a room of a local space (drawn in its own frame) has no cell on the land.

def layout_of(rooms, rects=None):
    """A bake/drawn_sides.DrawnLayout of `rooms` ({id: Room}) as their cells stand (x, y, z), with `rects` {id: rect} where given:
    the layout of rooms already on their drawn cells (drawn()), or of rooms a test lays by hand."""
    from bake.rooms.drawn_sides import DrawnLayout
    return DrawnLayout({i: (r.x, r.y, r.z) for i, r in rooms.items() if r.x is not None and r.y is not None}, rects)


def drawn(rooms, layout):
    """`rooms` ({id: Room}) stood on their drawn cells (`layout`: x, y, z its cell()), a room not in it (a local space's) off the land
    (x and y None)."""
    out = {}
    for i, r in rooms.items():
        cell = layout.cell(i)
        out[i] = r._replace(x=cell[0], y=cell[1], z=cell[2]) if cell is not None else r._replace(x=None, y=None)
    return out


def on_layout(rooms, layout=None):
    """(rooms, layout): `rooms` on the drawn cells of `layout` (drawn()), or as they stand with their own layout (layout_of()) when
    none is given. The land compiler's one entry to the drawn layout (land_compile.compile_world(), land_sides.room_rows())."""
    if layout is None:
        return rooms, layout_of(rooms)
    return drawn(rooms, layout), layout


def read_drawn(map_path=None, spaces=None, found=None, allow_stale=True):
    """The drawn layout of the map (found.json's `bake`, or `spaces`: a `found bake-input` file, as the bake reads them), ids as
    int: what the bake stamps (bake/drawn_sides.read_drawn())."""
    from bake.rooms import drawn_sides
    layout, _rooms = drawn_sides.read_drawn(map_path or store_paths.map_path(), found, spaces, allow_stale)
    return layout.with_ids(int)
