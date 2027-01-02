"""The hand's layers the bake reads (BAKE.8): one reader for data/overlays' heights_hand.json, land_hand.json, rivers_hand.json and
sea_sides_hand.json, data/world/terrain_facts_hand.json (and the `elevation` the story takes from layout_hand.json and readings.json), the only module of tools/ that names those files (tests/test_hand_layers.py fails on a second reader).

  read(path)          the file's JSON, opened once per bake (cached by path, size and time); {} when the file is missing (by design:
                      a trial folder or a test may have none) or is os.devnull. A file that is there but not JSON, not an object, with a key twice in
                      one object, or with an id twice, or an entry without one, in its id-carrying lists (ID_LISTS: one registry per
                      file, across kinds and lists) stops the bake with the file, the line and the error (a SystemExit): before
                      BAKE.8 a broken heights_hand.json baked as if the user had stated nothing.
  provenance_ok(e)    an entry's reason, author and date, the one check every hand entry is held to (refused without them).
  statements(path)    heights_hand.json's statements (any kind; the story, the floors, the side facts and the planes take views of it).
  landmarks(path)     the landmark registry's entries (landmarks_hand.json, FEAT.137; [] without the file).
  gems(path)          the special places' rows (gems_hand.json, FEAT.287), each held by gem_fault() when the file is read.
  solve_rows(path)    per room entry of a layer, only the fields the height solve takes (SOLVE_FIELDS).
  path_of(layer)      the shipped file of a layer (LAYERS: "heights", "land", "rivers", "sea_sides", "facts", "layout", "readings", "landmarks", "instances", "gems"); the bake passes its own --statements
                      path on (ctx), so a trial given another file reads no heights_hand.json.
"""
from __future__ import annotations

import contextlib
import json
import os

from bake.shared import keys
from bake.inputs import bed_cells_fault, ditch_spec, curtain_spec, waterway_spec
from bake.shared.hand_layer_files import LAYERS, path_of
from bake.shared import code_ran

STATEMENT_KINDS = ("above", "level", "share", "at", "top", "storey", "set_in", "ledge")
FACT_KINDS = ("summit", "above", "level", "fall", "deck", "uses", "label")
LANDMARK_STATUSES = ("draft", "accepted")
# FEAT.287: a gem row's vocabulary (OverlaySchema.SOCKET_KINDS, GEM_KINDS, GEM_PLACES, GEM_BASES, GEM_REPLACES hold the same words)
SOCKET_KINDS = ("land", "floor", "surface", "span")
GEM_KINDS = ("room_model", "object_model", "surround", "instance_front", "miniature", "mural")
GEM_PLACES = ("on", "atop", "under", "away", "inside")
GEM_BASES = ("pad", "sunk", "set_in")
# a row's height class (tools/gem_spec.py HEIGHT_MIN): what the model is. Natural rock (rock, hill: a crag or a mountain shoulder with a cave
# mouth, no masonry) on the land stands `set_in`: on a pad it is a square block lying on the slope (the user, 2026-11-24, of the Wolf's
# Gate: "dip into the mountain, only the tip showing and the door being visible"; the Troll Caves' mouth came out the same way)
GEM_HEIGHT_CLASSES = ("building", "tower", "city", "camp", "prop", "rock", "hill")
GEM_NATURAL = ("rock", "hill")
GEM_REPLACES = ("sides", "props", "ceiling")
GEM_SHARE = (0.5, 1.0)
# FEAT.348: the exit table of a gem row (GemSchema.EXIT_* hold the same words); `key` is "<room> <direction>", the form found.json portals use
EXIT_SIDES = ("N", "E", "S", "W", "top", "bottom")
EXIT_WAYS = ("gate", "door", "opening", "stair", "ramp", "hole", "climb")
EXIT_SIZES = ("small", "large", "cart", "great")
EXIT_LEAVES = ("none", "single", "double", "planks", "stone", "portcullis")
EXIT_DIRECTIONS = ("north", "east", "south", "west", "up", "down")
LANDMARK_KINDS = ("settlement", "fortress", "ruin", "peak", "hill", "range", "river", "forest", "lake", "region", "falls", "bridge", "gorge")


class HandLayerError(SystemExit):
    """A hand layer the bake cannot trust: the bake stops (a SystemExit whose message names the file and the error)."""


def _id_lists(path):
    base = os.path.basename(path)
    for name, lists in LAYERS.values():
        if name == base:
            return lists
    return tuple(field for _name, lists in LAYERS.values() for field in lists)     # another file (a trial's, a test's): every list


def _refuse(path, message):
    raise HandLayerError("hand layer %s: %s" % (path, message))      # uncaught, Python prints it and the bake exits 1


def room_rows(path, rows, metadata=()):
    """Validate keys of a room table before its caller binds them to a map."""
    if not isinstance(rows, dict):
        _refuse(path, "room rows must be an object")
    for key in rows:
        if key not in metadata and not keys.is_room_key(key):
            _refuse(path, "expected a portable room key, got %r" % key)
    return rows


def _no_repeated_keys(path):
    def hook(pairs):
        seen = set()
        for key, _value in pairs:
            if key in seen:
                _refuse(path, "the key %r twice in one object" % key)
            seen.add(key)
        return dict(pairs)
    return hook


def _check_ids(path, data, lists):
    """One registry per file: every entry of an id-carrying list has an id, and no id stands twice (across kinds and lists)."""
    where = {}
    for field in lists:
        rows = data.get(field)
        if rows is None:
            continue
        if not isinstance(rows, list):
            _refuse(path, "`%s` is not a list" % field)
        for n, raw in enumerate(rows):
            if not isinstance(raw, dict):
                _refuse(path, "`%s`[%d] is not an object" % (field, n))
            ident = str(raw.get("id") or "").strip()
            if not ident:
                _refuse(path, "`%s`[%d] has no id" % (field, n))
            if ident in where:
                _refuse(path, "the id %s twice (%s and `%s`[%d])" % (ident, where[ident], field, n))
            where[ident] = "`%s`[%d]" % (field, n)
            if field == "statements" and raw.get("kind") not in STATEMENT_KINDS:
                _refuse(path, "statement %s: unknown kind %r (known: %s)" % (ident, raw.get("kind"), ", ".join(STATEMENT_KINDS)))
            if field == "landmarks":
                _check_landmark(path, ident, raw)
            if field == "gems":
                why = gem_fault(raw)
                if why:
                    _refuse(path, "gem %s: %s" % (ident, why))


def _check_landmark(path, ident, raw):
    if raw.get("status") not in LANDMARK_STATUSES:
        _refuse(path, "landmark %s: status %r is not one of %s" % (ident, raw.get("status"), ", ".join(LANDMARK_STATUSES)))
    tier = raw.get("tier")
    if isinstance(tier, bool) or tier not in (1, 2, 3):
        _refuse(path, "landmark %s: tier %r is not 1, 2 or 3" % (ident, tier))
    facts = raw.get("facts")
    if facts is None:
        facts = []
    if not isinstance(facts, list):
        _refuse(path, "landmark %s: `facts` is not a list" % ident)
    for n, fact in enumerate(facts):
        if not isinstance(fact, dict):
            _refuse(path, "landmark %s: fact %d is not an object" % (ident, n))
        if fact.get("kind") not in FACT_KINDS:
            _refuse(path, "landmark %s: fact %d has unknown kind %r (known: %s)" % (ident, n, fact.get("kind"), ", ".join(FACT_KINDS)))
        if fact["kind"] == "fall":
            drop = fact.get("drop")
            if isinstance(drop, bool) or not isinstance(drop, (int, float)) or drop < 1.2:
                _refuse(path, "landmark %s: fall fact %d has drop %r under 1.2" % (ident, n, drop))


def _number(value):
    return isinstance(value, (int, float)) and not isinstance(value, bool) and value == value and abs(value) != float("inf")


def hedge_open_ok(open_):
    """Whether `open` is a hedge ring's list of spans left out, [side, from, to] (units along the side, east for a north or south one, north
    for an east or west one). The same rule as GemSchema.hedge_open_ok()."""
    return isinstance(open_, list) and all(isinstance(s, list) and len(s) == 3 and s[0] in ("north", "east", "south", "west") and _number(s[1]) and _number(s[2])
                                           for s in open_)


def settlement_fault(row):
    inset = (row.get("enclosure") or {}).get("inset")
    size = row.get("size")
    if not isinstance(row["settlement"], bool) or row["gem"] != "instance_front" or not isinstance(size, list) or not _number(inset):
        return "settlement is not true or false on an instance_front with a size and an enclosure inset"
    for n, part in enumerate(row.get("parts") or []):
        if row["settlement"] and "at" not in part:
            return "part %d of the settlement has no at" % n
    return ""


def gem_fault(row):
    """Why a gems_hand.json row is refused ("" when it is sound): its kinds in their vocabularies, a piece or a size, a space for an instance
    front or a miniature, rooms each with a known place, cells a size or a list of cells, a turn, a share, a base, what it replaces, the parts
    and the provenance. The same rule as GemSchema.gem_fault() (the game's), held to the same rows by tests/test_gems.py."""
    if not isinstance(row, dict):
        return "not an object"
    if row.get("socket") not in SOCKET_KINDS:
        return "socket %r is not one of %s" % (row.get("socket"), ", ".join(SOCKET_KINDS))
    if row.get("gem") not in GEM_KINDS:
        return "gem %r is not one of %s" % (row.get("gem"), ", ".join(GEM_KINDS))
    if "at" in row and not (isinstance(row["at"], list) and len(row["at"]) == 2 and all(_number(v) for v in row["at"])):
        return "at is not [east, north] units from the room's middle"
    piece = row.get("piece")
    if piece is not None and (not isinstance(piece, str) or not piece):
        return "piece is not a name"
    over = row.get("over", [])
    if "over" in row and (row["socket"] != "floor" or not isinstance(over, list) or not over or any(not isinstance(v, str) or not v for v in over)):
        return "over is not a list of rooms a floor model may stand over"
    past = row.get("past", [])
    if "past" in row and ("over" not in row or not isinstance(past, list) or not past or any(
            not isinstance(c, list) or len(c) != 2 or any(not isinstance(v, int) or isinstance(v, bool) for v in c) for c in past)):
        return "past is not a list of the [east, north] cells without a room that a floor model with `over` reaches"
    floors = row.get("floor_of", [])
    if "floor_of" in row and (row["socket"] != "floor" or not isinstance(floors, list) or not floors or any(not isinstance(v, str) or ":" not in v for v in floors)):
        return "floor_of is not a list of rooms whose whole floor a floor model is"
    size = row.get("size")
    if size is not None and size != "auto" and (not isinstance(size, list) or len(size) != 2 or not all(_number(v) and v > 0 for v in size)):
        return "size is neither auto nor [width, depth] in units"
    if piece is None and size is None:
        return "neither a piece nor a size"
    if row["gem"] in ("room_model", "object_model", "surround") and piece is None:
        return "a %s needs its piece" % row["gem"]
    if "plan" in row and (row["plan"] is not True or piece is not None or row.get("parts") or row.get("kit") or row.get("curtain")):
        return "plan is not true on a gem with no piece, parts, kit or curtain of its own"
    if piece is None and not row.get("parts") and not row.get("kit") and "plan" not in row:
        return "a composed gem names its parts or a kit"
    if row["gem"] in ("instance_front", "miniature") and (not isinstance(row.get("space"), str) or ":" not in row["space"]):
        return "a %s names its space" % row["gem"]
    plugs = row.get("plug", [])
    if not isinstance(plugs, list) or not all(isinstance(pl, dict) and (isinstance(pl.get("door"), str) and pl["door"] or _number(pl.get("bearing")) and _number(pl.get("width")) and pl["width"] > 0)
                                              and all(_number(pl[k]) and pl[k] > 0 for k in ("width", "height") if k in pl)
                                              and (isinstance(pl.get("piece"), str) and pl["piece"] if "piece" in pl else True) for pl in plugs):
        return "plug is not a list of {door} or {bearing, at, width} (piece, height, tint optional)"
    if row.get("is_way", "up") not in ("up", "down"):
        return "is_way is neither up nor down"
    also = row.get("also", [])
    if not isinstance(also, list) or not all(isinstance(v, str) and ":" in v for v in also) or (also and not isinstance(row.get("space"), str)):
        return "also is not a list of spaces beside the row's space"
    rooms = row.get("rooms")
    if not isinstance(rooms, dict) or not rooms:
        return "no rooms"
    for key, place in rooms.items():
        if not isinstance(key, str) or ":" not in key:
            return "room %r is not an overlay key" % (key,)
        if place not in GEM_PLACES:
            return "room %s: place %r is not one of %s" % (key, place, ", ".join(GEM_PLACES))
    cells = row.get("cells")
    whole = isinstance(cells, list) and len(cells) == 2 and all(isinstance(v, int) and not isinstance(v, bool) and v >= 1 for v in cells)
    listed = isinstance(cells, list) and cells and all(isinstance(c, list) and len(c) == 2 and all(isinstance(v, int) and not isinstance(v, bool)
                                                                                                    for v in c) for c in cells)
    if not (whole or listed):
        return "cells is neither [w, h] cells nor a list of [x, y] cells"
    if row.get("turn", 0) != "auto" and not _number(row.get("turn", 0)):
        return "turn is neither auto nor a number of degrees"
    scale = row.get("scale", 1.0)
    if scale != "auto" and not (_number(scale) and scale > 0):
        return "scale is neither auto nor a number over 0"
    if "level" in row and row["level"] not in ("highest", "lowest", "way") and not _number(row["level"]):
        return "level is neither a number, highest, lowest nor way"
    if "told" in row and not (_number(row["told"]) and row["told"] > 0):
        return "told is not a size in units"
    if "kit" in row and row["kit"] not in KIT_NAMES:
        return "kit is not one of %s" % ", ".join(KIT_NAMES)
    why = hints_fault(row)
    if why:
        return why
    share = row.get("share", "auto")
    if share != "auto" and (not _number(share) or not GEM_SHARE[0] <= share <= GEM_SHARE[1]):
        return "share %r is neither auto nor %.1f-%.1f" % (share, GEM_SHARE[0], GEM_SHARE[1])
    if row.get("base", "pad") not in GEM_BASES:
        return "base %r is not one of %s" % (row.get("base"), ", ".join(GEM_BASES))
    if "height_class" in row and row["height_class"] not in GEM_HEIGHT_CLASSES:
        return "height_class %r is not one of %s" % (row["height_class"], ", ".join(GEM_HEIGHT_CLASSES))
    if row.get("socket") == "land" and row.get("height_class") in GEM_NATURAL and row.get("base", "pad") != "set_in":
        return "a natural rock model (height_class %s) on the land is set_in: on a %s it stands as a block on the slope" % (
            row["height_class"], row.get("base", "pad"))
    replaces = row.get("replaces", [])
    if not isinstance(replaces, list) or any(v not in GEM_REPLACES for v in replaces):
        return "replaces is not a list of %s" % ", ".join(GEM_REPLACES)
    enclosure = row.get("enclosure")
    if enclosure is not None and (not isinstance(enclosure, dict) or not isinstance(enclosure.get("kind"), str) or not enclosure["kind"]):
        return "enclosure is not {kind, ...}"
    if enclosure is not None and enclosure["kind"] == "hedge" and not hedge_open_ok(enclosure.get("open", [])):
        return "hedge open is not a list of [side, from, to]"
    if enclosure is not None and "height" in enclosure and not (_number(enclosure["height"]) and enclosure["height"] > 0):
        return "enclosure height is not a number over 0"
    for n, part in enumerate(row.get("parts") or []):
        if not part_ok(part):
            return "part %d is not {piece[, at [east, north], turn, scale, count, corner, near, role]}" % n
    if "settlement" in row:
        why = settlement_fault(row)
        if why:
            return why
    if "seen_only" in row and (not isinstance(row["seen_only"], bool) or (row["seen_only"] and (
            set(row["rooms"].values()) != {"away"} or row.get("exits") or row.get("space") or not _number(row.get("level"))))):
        return "seen_only is not true or false on a row of away rooms with a number level and no exits or space"
    if "exits" in row:
        why = exits_fault(row["exits"])
        if why:
            return why
    if not provenance_ok(row):
        return "no reason, author or made"
    return ""


KIT_NAMES = ("orc-camp", "dunlending-village")        # bake/sockets/gem_layout.py KITS (tests/test_gem_layout.py holds the two to one list)
PART_CORNERS = ("ne", "nw", "se", "sw")
PART_NEAR = ("north", "east", "south", "west", "middle")
PART_ROLES = ("centre",)
RISE_MOST = 2.4     # GemSchema.RISE_MOST: a part's `rise` over the bed, a house on its terrace (FIX.308)


def part_ok(part):
    """Whether a row's part is {piece[, at [east, north], turn, scale, count, corner, near, role, rise]} (bake/sockets/gem_layout.py: a part with no `at`
    is placed by the kit layout; `corner`, `near` and `turn` are its hints). The same rule as GemSchema._gem_part_ok()."""
    if not isinstance(part, dict) or not isinstance(part.get("piece"), str) or not part["piece"]:
        return False
    if "at" in part and (not isinstance(part["at"], list) or len(part["at"]) != 2 or not all(_number(v) for v in part["at"])):
        return False
    if not _number(part.get("turn", 0)) or not (_number(part.get("scale", 1.0)) and part.get("scale", 1.0) > 0):
        return False
    rise = part.get("rise", 0.0)
    if not _number(rise) or not 0.0 <= rise <= RISE_MOST or ("rise" in part and "at" not in part):
        return False
    if "over_water" in part and (not _number(part["over_water"]) or "at" not in part or "rise" in part):
        return False
    count = part.get("count", 1)
    if not isinstance(count, int) or isinstance(count, bool) or count < 1:
        return False
    return part.get("corner", "ne") in PART_CORNERS and part.get("near", "middle") in PART_NEAR and part.get("role", "centre") in PART_ROLES


def hints_fault(row):
    """Why a row's layout hints are refused ("" when sound): `offset` [east, north] units, `keep_clear` [[x0, y0, x1, y1]], `lane_width` a
    width over 0, `drop` [piece], `add` [part]. The same rule as GemSchema.hints_fault()."""
    off = row.get("offset", [0, 0])
    if not isinstance(off, list) or len(off) != 2 or not all(_number(v) for v in off):
        return "offset is not [east, north] in units"
    if "bed_cells" in row:
        if bed_cells_fault.fault(row):
            return bed_cells_fault.fault(row)
    if "curtain" in row:
        if curtain_spec.fault(row["curtain"]):
            return curtain_spec.fault(row["curtain"])
    if "waterway" in row and waterway_spec.fault(row):
        return waterway_spec.fault(row)
    if "ditch" in row:
        if ditch_spec.ditch_fault(row["ditch"]):
            return ditch_spec.ditch_fault(row["ditch"])
    zones = row.get("keep_clear", [])
    if not isinstance(zones, list) or any(not isinstance(z, list) or len(z) != 4 or not all(_number(v) for v in z) for z in zones):
        return "keep_clear is not a list of [x0, y0, x1, y1]"
    if "lane_width" in row and not (_number(row["lane_width"]) and row["lane_width"] > 0):
        return "lane_width is not a width in units"
    drop = row.get("drop", [])
    if not isinstance(drop, list) or any(not isinstance(v, str) or not v for v in drop):
        return "drop is not a list of pieces"
    add = row.get("add", [])
    if not isinstance(add, list) or any(not part_ok(p) for p in add):
        return "add is not a list of parts"
    return ""


def exit_key(key):
    """(room, direction) of an exit table key "<room> <direction>" (room the map's own room id, as found.json portals and tickets say it), None when it is not one."""
    parts = key.split(" ") if isinstance(key, str) else []
    if len(parts) != 2 or not parts[0] or ":" in parts[0] or parts[1] not in EXIT_DIRECTIONS:
        return None
    return parts[0], parts[1]


def exits_fault(exits):
    """Why a gem row's exit table is refused ("" when sound): a list of {key, side, way, size, leaf[, main, road, at, sill]}, each key the map's own
    "<room> <direction>" once. The same rule as GemSchema.exits_fault()."""
    if not isinstance(exits, list):
        return "exits is not a list"
    seen = set()
    for n, entry in enumerate(exits):
        if not isinstance(entry, dict):
            return "exit %d is not {key, side, way, size, leaf}" % n
        if exit_key(entry.get("key")) is None:
            return "exit %d: key is not \"<room> <direction>\"" % n
        for field, words in (("side", EXIT_SIDES), ("way", EXIT_WAYS), ("size", EXIT_SIZES), ("leaf", EXIT_LEAVES)):
            if entry.get(field) not in words:
                return "exit %d: %s is not one of %s" % (n, field, ", ".join(words))
        for field in ("main", "road"):
            if field in entry and not isinstance(entry[field], bool):
                return "exit %d: %s is not true or false" % (n, field)
        for field in ("at", "sill"):
            if field in entry and not _number(entry[field]):
                return "exit %d: %s is not a number" % (n, field)
        if entry["key"] in seen:
            return "exit %d: key is a duplicate" % n
        seen.add(entry["key"])
    return ""


def gems(path=None):
    """The special places' rows (gems_hand.json, FEAT.287; [] without the file), each checked by gem_fault() on reading."""
    return list(read(path or "gems").get("gems") or [])


def read(path):
    """The hand layer at `path` (a LAYERS name or a file), checked; {} when there is no such file."""
    if path in LAYERS:
        path = path_of(path)
    if path == os.devnull:
        return {}                                      # os.devnull: no layer at all, said on purpose (a test's or a trial's --statements)
    try:
        stat = os.stat(path)
    except OSError:
        with contextlib.suppress(OSError):
            open(path).close()
        return {}
    return _read_at(os.path.realpath(path), stat.st_size, stat.st_mtime_ns, path)


@code_ran.memo(key=lambda real, size, mtime, path: (real, size, mtime))
def _read_at(real, size, mtime, path):
    try:
        with open(path, encoding="utf-8") as handle:
            text = handle.read()
    except (OSError, UnicodeDecodeError) as error:
        _refuse(path, "unreadable: %s" % error)
    try:
        data = json.loads(text, object_pairs_hook=_no_repeated_keys(path))
    except ValueError as error:
        _refuse(path, "not JSON: %s" % error)          # json.JSONDecodeError's message carries the line and column
    if not isinstance(data, dict):
        _refuse(path, "not a JSON object")
    _check_ids(path, data, _id_lists(path))
    if os.path.basename(path) in (LAYERS["sea_sides"][0], LAYERS["survey_curated"][0]):
        room_rows(path, data.get("rooms", {}))
    if "open_water_sides" in data:
        room_rows(path, data["open_water_sides"], metadata=("_comment",))
    for field in ("play_zones", "open_floors"):
        for row in data.get(field) or ():
            room_rows(path, row.get("rooms", {}))
    return data


SOLVE_FIELDS = ("elevation", "waterfall", "side_kinds")
SOLVE_LAYERS = ("layout", "readings")


def solve_rows(path="readings"):
    """{overlay key: {field: value}} of a layer's room entries, each holding only the fields the height solve takes (SOLVE_FIELDS: the story's
    elevation steps, the hand's waterfalls, the sea cliffs' side kinds), sorted by key; entries without one are left out. The one reader of
    those fields for the solve's readers (story.read_elevation_entries(), water_falls.hand_falls())."""
    out = {}
    for key, room in sorted((read(path).get("rooms") or {}).items()):
        if isinstance(room, dict):
            row = {field: room[field] for field in SOLVE_FIELDS if field in room}
            if row:
                out[key] = row
    return out


def provenance_ok(entry):
    """Whether a hand entry says why, who and when (reason, author, made): every hand entry without them is refused."""
    return isinstance(entry, dict) and all(str(entry.get(field) or "").strip() for field in ("reason", "author", "made"))


def statements(path):
    """heights_hand.json's statements at `path` ([] without the file)."""
    return list(read(path).get("statements") or [])


def landmarks(path=None):
    """The landmark registry's entries at `path` (the shipped file by default; [] without the file)."""
    return list(read(path or "landmarks").get("landmarks") or [])
