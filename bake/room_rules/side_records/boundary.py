"""What closes a room's side (MapPresentation.local_boundary and boundary), the drawn style of a side (side_style) and the quay sides.

The land questions (a bank, land or sea across, a raised face) go to `land`; NO_LAND answers them as a bake with no land does. The
edge port passes the land it reads."""
from __future__ import annotations

from bake.shared import vocab
from bake.room_rules.room_facts import look, presentation as p, words
from bake.room_rules.room_facts.layout import WORLD
from bake.room_rules.side_records import door_models, geometry

SIDES = p.SIDES
OFFSETS = ((-1, 0), (0, 1), (1, 0), (0, -1))
BOUNDARY_RANK = {"none": 0, "fence": 1, "hedge": 2, "rock": 3, "stone": 4}
WATER = tuple(vocab.terrain("water"))
WET = tuple(vocab.terrain("water_and_under"))
WORDS_ROCK = ("cliff", "crag")
DUG = ("TUNNEL", "CAVERN")
TOWN_FENCE = "fence"
TOWN_FENCE_KIND = "hedge"
TOWN_FENCE_EVIDENCE = "town_edge fence of its area (FIX.57)"
TOWN_WALLS = ("low_wall", "town_wall")
TOWN_WALL_EVIDENCE = "town_edge %s of its area (FIX.57)"
TOWN_SIDE = {"CITY": "stone", "TUNNEL": "rock", "CAVERN": "rock"}
WALL_TOP_EVIDENCE = "a wall top: open town room over its town, its words name the wall (FIX.71)"
EARTH_WALL_EVIDENCE = "the top of a green earth wall: open town room of Lorien a storey up, its words name the wall"
WATCH_EVIDENCE = "an open timber watch platform: built room under the open sky, its words a timber lookout (the user, 98356, 2026-10-25)"
SEA_EDGE = "sea_edge"
OPEN_WATER = "open_water"
CLOSED = "closed"
PALISADE_RING_GATE = 3
PALISADE_RING_FAMILIES = ("patch", "enclosed")
PALISADE_RING_MAX_ROOMS = 40
RING_DISPLAYS = ("miniature", "instance", "portal")
FOOTPRINT_DISPLAY = "miniature"
F = geometry.F
RING_GROW = F(0.5)
CORRIDOR_NOUNS = ("corridor", "passage", "passageway", "hallway", "gallery")
NATURAL_NAMES = ("cave", "caves", "cavern", "grotto", "lair", "den", "pit", "crevice", "cleft", "chasm", "mine")
GROUND_DOOR_WORDS = ("burrow", "hole", "den", "lair", "warren", "tunnel", "underhill", "hollow", "dirtclump")
BUILT_DOOR_WORDS = ("gate", "door", "portcullis", "fence", "palisade", "stockade", "plank", "board", "wicket", "stile", "grate", "bars",
                    "lattice", "shutter")
WORD_FAMILIES = (("barred", "map_presentation.BARS_WAY_WORDS"), ("cloth", "map_presentation.CLOTH_WAY_WORDS"),
                 ("rock", "map_presentation.SLAB_WAY_WORDS"))
SIDE_STYLES = ("hedge", "bank", "brush", "thorns", "wood_edge", "fence", "scree", "crag", "ruin_wall", "cliff", "low_wall", "parapet",
               "earth_wall", "palisade", "town_wall")
SIDE_STYLE_KIND = {"hedge": "hedge", "bank": "hedge", "brush": "hedge", "thorns": "hedge", "wood_edge": "hedge", "fence": "hedge",
                   "scree": "rock", "crag": "rock", "ruin_wall": "stone", "cliff": "rock", "low_wall": "stone", "parapet": "stone",
                   "earth_wall": "stone", "palisade": "stone", "town_wall": "stone"}
DIRECTION = words.compile_pattern(r"(?<![a-z-])(north|south|east|west)(?:ern|wards?)?(?![a-z-])")


class NoLand:
    def has_elevation(self, w):
        return w.layout.has_elevation

    def land_at(self, w, rid, side, cell):
        return False

    def sea_at(self, w, rid, side, cell):
        return False

    def bank(self, w, rid, side):
        return ""

    def face(self, w, rid, side):
        return w.layout.raised_face(rid, side)


NO_LAND = NoLand()


def piece(w, rid):
    return w.layout.of(rid)


def per_side(w, rid, key, side, fallback):
    found = piece(w, rid).get(key)
    return found[side] if found else fallback


def terrain(w, rid):
    return w.catalogue.field(rid, "terrain", "")


def exit_entry(w, rid, side):
    return w.catalogue.exits_of(rid).get(SIDES[side], {})


def boundaries(w, rid):
    return w.resolve(rid).get("boundaries") or {}


def look_sky(w, rid):
    return w.sky.look_sky(rid)


def cell_beside(w, rid, side):
    x, y, z = w.layout.cell_of(rid)
    return (x + OFFSETS[side][0], y + OFFSETS[side][1], z)


def door_only(w, rid, side):
    return w.layout.door_only(rid, side)


def home_record(w, rid, side):
    return per_side(w, rid, "homes", side, {}) or {}


def clause_of(text, start, finish):
    begin = text.rfind(".", 0, start + 1) + 1
    stop = text.find(".", finish)
    if stop < 0:
        stop = len(text)
    for cut in (", ", "; ", " while ", " whereas ", " but "):
        before = text.rfind(cut, 0, start + len(cut))
        if before >= begin and before + len(cut) <= start:
            begin = before + len(cut)
        after = text.find(cut, finish)
        if 0 <= after < stop:
            stop = after
    return begin, stop


def clause_sides(text, found):
    """The sides the words round `found` name; a direction that measures how far off something is ("a bit to the east") names none."""
    begin, stop = clause_of(text, found.start(), found.end())
    named, offset = [], words.rx("map_presentation.SIDE_OFFSET")
    for seen in DIRECTION.finditer(text[begin:stop]):
        if seen.group(1) not in named and not offset.search(text[begin:begin + seen.start()]):
            named.append(seen.group(1))
    return named


def only_side(named, side):
    return len(named) == 1 and named[0] == SIDES[side]


def named_opening(w, rid, side, built=True, inside=False, gaps=True):
    if rid not in w.catalogue.rooms:
        return ""
    text = p.text(w, rid)
    for found in words.settings_rx("gap_words").finditer(text) if gaps else ():
        if only_side(clause_sides(text, found), side):
            through = found.group(1)
            return "hedge" if through.startswith("hedge") else CLOSED if through.startswith("fence") else "stone"
    if not built:
        return ""
    away, far = words.settings_rx("opening_away"), words.settings_rx("opening_far")
    for found in words.settings_rx("opening_words").finditer(text):
        if away.search(text[:found.start()]):
            continue
        if inside and found.group(0) in ("gate", "gates"):
            continue
        begin, stop = clause_of(text, found.start(), found.end())
        if far.search(text[begin:stop]):
            continue
        if only_side(clause_sides(text, found), side):
            return CLOSED
    return ""


def doorway_into(w, rid, side, inner):
    if named_opening(w, rid, side, True, False):
        return True
    return bool(inner) and named_opening(w, inner, (side + 2) % 4, True, False) != ""


def is_doorway(w, rid, side):
    return doorway_into(w, rid, side, str(home_record(w, rid, side).get("front_to", "")))


def is_door(w, rid, side):
    return bool(door_only(w, rid, side)) and not is_doorway(w, rid, side)


def back_door(w, rid, side, entry):
    if "HIDDEN" not in entry.get("door_flags", ()):
        return entry
    home = w.layout.space_of(rid)
    if not home or home == WORLD or not piece(w, rid).get("space_door_only", False):
        return entry
    front = piece(w, rid).get("front_way") or {}
    if str(front.get("to", "")) != rid or SIDES[side] != p.OPPOSITE.get(str(front.get("dir", "")), ""):
        return entry
    if p.secret_door(w.catalogue.exits_of(str(front.get("room", ""))).get(str(front.get("dir", "")), {})):
        return entry
    opened = dict(entry)
    opened["door_flags"] = [f for f in entry.get("door_flags", ()) if f != "HIDDEN"]
    return opened


def small_building_across(w, rid, other):
    if other not in w.catalogue.rooms or p.built_room(w, rid) or not p.built_room(w, other) or w.encloses(rid):
        return False
    return w.layout.scale_of(other) < w.layout.scale_of(rid) - 0.001


def town_room(w, other, area):
    return w.catalogue.drawn(other) and (p.built_room(w, other) or w.catalogue.field(other, "area", "") == area)


def outer_side(w, rid, side):
    area = w.catalogue.field(rid, "area", "")
    if any(town_room(w, other, area) for other in w.layout.beside(rid, side)):
        return False
    return not any(town_room(w, other, area) for other in per_side(w, rid, "stacked", side, []))


def town_open(w, rid):
    if p.waterfront(w, rid):
        return "waterfront"
    if piece(w, rid).get("is_deck", False):
        return "bridge"
    from bake.room_rules.room_facts.world import is_span, kind_of
    if any(is_span(kind_of(prop)) for prop in w.room_props(rid)):
        return "bridge"
    return ""


def over_open_water(w, rid):
    return any(p.water_terrain(w, other) in WATER for other in w.layout.under(rid))


def open_span(w, rid):
    sky = look_sky(w, rid)
    return (sky == "open" or (sky == "underground" and over_open_water(w, rid))) and town_open(w, rid) == "bridge"


def own_side(w, rid, t, kind):
    if kind == "none" and open_span(w, rid):
        return {"kind": "none", "open_by": "bridge"}
    if kind == "none" and w.floors.city_lawn(rid):
        return {"kind": "none", "open_by": "lawn"}
    if kind != "none" or t not in TOWN_SIDE:
        return {}
    why = town_open(w, rid)
    if why:
        return {"kind": "none", "open_by": why}
    return {"kind": TOWN_SIDE[t], "town_side": t == "CITY"}


def ring_on_footprint(record):
    return str(record.get("display", "")) in RING_DISPLAYS


def palisaded_space(w, record):
    return str(record.get("family", "")) in PALISADE_RING_FAMILIES and door_models.palisaded(w, record)


def ring_space(w, rid, side):
    record = w.layout.settlement(rid)
    if not record:
        return {}
    frame = w.layout.frame_of(rid)
    if frame != WORLD and frame != record["space"]:
        return {}
    if len(record.get("members") or []) > PALISADE_RING_MAX_ROOMS:
        return {}
    claimed = record["claimed"] if record.get("has_claimed") else record.get("members") or []
    if any(other in claimed for other in w.layout.beside(rid, side)):
        return {}
    return record if str(record.get("family", "")) in PALISADE_RING_FAMILIES and door_models.palisaded_round(w, rid) else {}


def palisade_inner(w, rid, side):
    record = ring_space(w, rid, side)
    return bool(record) and ring_on_footprint(record)


def palisade_ring(w, rid, side):
    record = ring_space(w, rid, side)
    return bool(record) and not ring_on_footprint(record)


def ring_key(space, room, storey):
    return "ring:%s/%s#%d" % (space, room, storey)


def ring_gate(w, record):
    c = w.catalogue
    bronze = words.rx("settlements.BRONZE_GATE")
    rooms = list(record.get("members") or []) + [str((record.get("front_way") or {}).get("room", ""))]
    return "bronze" if any(room in c.rooms and bronze.search(c.field(room, "description", "")) for room in rooms) else ""


def settlement_culture(w, members):
    return door_models.settlement_culture(w, {"members": members})


def merged(bounds, rect):
    if bounds is None:
        return rect
    x, y = min(bounds[0], rect[0]), min(bounds[1], rect[1])
    ex, ey = geometry.end(bounds)
    ox, oy = geometry.end(rect)
    return (x, y, max(ex, ox) - x, max(ey, oy) - y)


def stands_on_ground(w, rid):
    if w.catalogue.field(rid, "terrain") in ("TUNNEL", "CAVERN"):
        return False
    ways = [way for way in geometry.HORIZONTAL + ("up", "down") if w.catalogue.targets(rid, way)]
    return not ways or any(way in geometry.HORIZONTAL for way in ways)


def ring_inside(w, space, storey):
    layout = w.layout
    record = layout.space(space)
    if str(record.get("display", "")) == FOOTPRINT_DISPLAY or not ring_on_footprint(record) or not palisaded_space(w, record):
        return {}
    held = [rid for rid in record.get("members") or [] if layout.authored_storey(rid) == storey]
    if not any(stands_on_ground(w, rid) for rid in held):
        return {}
    bounds, anchor = None, ""
    for rid in held:
        anchor = anchor or rid
        bounds = merged(bounds, geometry.piece_rect(layout, rid))
    if bounds is None:
        return {}
    for x, y, z in record.get("footprints") or []:
        if z == storey:
            bounds = merged(bounds, (F(x) - F(0.5), F(y) - F(0.5), F(1.0), F(1.0)))
    front = record.get("front_way") or {}
    into = str(front.get("to", ""))
    direction = str(front.get("dir", ""))
    gated = direction in geometry.HORIZONTAL and into in w.catalogue.rooms
    at = (F(0.0), F(0.0))
    if gated:
        x, y, wide, deep = geometry.piece_rect(layout, into)
        at = (x + wide * F(0.5), y + deep * F(0.5))
    return {"rect": (bounds[0] - RING_GROW, bounds[1] - RING_GROW, bounds[2] + RING_GROW * F(2.0), bounds[3] + RING_GROW * F(2.0)),
            "gate": geometry.HORIZONTAL[(geometry.HORIZONTAL.index(direction) + 2) % 4] if gated else "", "at": at,
            "room": into if gated else anchor}


def ring_own_side(w, rid):
    if p.walled_building(w, rid):
        return "stone"
    if rid in w.catalogue.rooms and p.enclosure_name(words.room_words(w.catalogue, rid)["name"].lower()):
        return "fence"
    return ""


def faces_ring(w, rid, side):
    if rid not in w.catalogue.rooms or w.layout.frame_of(rid) != WORLD:
        return False
    record = per_side(w, rid, "footprint_beside", side, {}) or {}
    return bool(record) and ring_on_footprint(record) and palisaded_space(w, record)


def timber_village(w, rid):
    own = w.people.read_culture(rid)
    if not own and w.layout.space_of(rid) != WORLD:
        own = door_models.settlement_culture(w, piece(w, rid).get("own_space") or {})
    return own in look.TIMBER_CULTURES


def side_said(said, own, patch, side):
    if said["kind"] == "none" and "open_by" in own:
        said["open_by"] = own["open_by"]
    elif said["kind"] == "stone" and own.get("town_side", False) and SIDES[side] not in (patch.get("boundaries") or {}):
        said["town_side"] = True
    return said


def merge_side(result, other):
    weak_ours = bool(result.get("town_side", False))
    weak_theirs = bool(other.get("town_side", False))
    if weak_ours and not weak_theirs and other["kind"] != "none":
        result["kind"] = other["kind"]
        result.pop("town_side", None)
    elif weak_theirs and not weak_ours and result["kind"] != "none":
        pass
    elif BOUNDARY_RANK[other["kind"]] > BOUNDARY_RANK[result["kind"]]:
        result["kind"] = other["kind"]
        if weak_theirs:
            result["town_side"] = True
    if "open_by" in other and "open_by" not in result:
        result["open_by"] = other["open_by"]


def said_open(w, rid, side, own):
    if own["kind"] != "none" or own["opening"]:
        return ""
    if "open_by" in own:
        return str(own["open_by"])
    if SIDES[side] in boundaries(w, rid):
        return "stated"
    return "water" if p.side_kind(w.resolve(rid), side) == OPEN_WATER else ""


def closed_or_why(result):
    if result["kind"] != "none" or result["opening"]:
        result.pop("open_by", None)
    return result


def outdoor_edge(w, rid, side):
    if look_sky(w, rid) != "open" or p.is_indoor(w, rid):
        return ""
    ours = exit_entry(w, rid, side)
    for other in w.layout.beside(rid, side):
        if other not in w.catalogue.rooms:
            continue
        theirs = exit_entry(w, other, (side + 2) % 4)
        if not (other in ours.get("outgoing", ()) or rid in theirs.get("outgoing", ())):
            continue
        if look_sky(w, other) == "open" and not p.is_indoor(w, other):
            return other
    return ""


def palisade_gate(w, rid, side):
    c = w.catalogue
    across = outdoor_edge(w, rid, side)
    if not across or across not in c.rooms:
        targets = exit_entry(w, rid, side).get("outgoing", ())
        across = str(targets[0]) if targets else ""
    if not across or across not in c.rooms:
        return 0
    if palisade_ring(w, rid, side) or palisade_ring(w, across, (side + 2) % 4):
        return PALISADE_RING_GATE
    mine, theirs = p.built_room(w, rid), p.built_room(w, across)
    town = rid if mine else across if theirs else ""
    if not town or (mine and theirs):
        return 0
    if terrain(w, town) != "CITY":
        return 0
    palisade = words.rx("map_presentation.PALISADE_WORDS")
    if not palisade.search(p.text(w, rid)) and not palisade.search(p.text(w, across)):
        return 0
    return 2 if words.rx("map_presentation.GATE_NAME").search(c.name(town)) else 1


def stated_room(w, field, rid, side, across):
    for room, at in ((rid, side), (across, (side + 2) % 4)):
        said = w.resolve(room).get(field, {}) if room else {}
        if isinstance(said, dict) and SIDES[at] in said:
            return room
    return ""


def stated_side(w, field, rid, side, across, unsaid):
    room = stated_room(w, field, rid, side, across)
    if not room:
        return unsaid
    return w.resolve(room)[field][SIDES[side if room == rid else (side + 2) % 4]]


def portcullis_on(w, rid, side):
    from bake.room_rules.room_facts.world import kind_of, side_of
    if side < 0 or side > 3 or rid not in w.catalogue.rooms:
        return False

    def doorway(room, direction):
        for name in w.room_props(room):
            if kind_of(name) in ("archway", "portcullis") and side_of(name) == direction:
                return kind_of(name)
        return ""

    direction = SIDES[side]
    if doorway(rid, direction) == "portcullis":
        return True
    far = p.far_end(w, rid, direction)
    return bool(far) and far != rid and far in w.catalogue.rooms and doorway(far, p.OPPOSITE[direction]) == "portcullis"


def words_look(w, rid, side):
    if portcullis_on(w, rid, side):
        return "barred"
    direction = SIDES[side]
    far = p.far_end(w, rid, direction)
    heard = [(rid, direction)] + ([(far, p.OPPOSITE[direction])] if far else [])
    for family, key in WORD_FAMILIES:
        found_words = words.rx(key)
        for room, toward in heard:
            text = w.catalogue.field(room, "description", "").replace("\n", " ").lower()
            for found in found_words.finditer(text):
                named = clause_sides(text, found)
                if len(named) == 1 and named[0] == toward:
                    return family
    return ""


def door_hidden(w, rid, side):
    direction = SIDES[side]
    if p.secret_door(w.catalogue.exits_of(rid).get(direction, {})):
        return True
    far = p.far_end(w, rid, direction)
    return bool(far) and p.secret_door(w.catalogue.exits_of(far).get(p.OPPOSITE[direction], {}))


def hidden_look(w, rid, side):
    if not door_hidden(w, rid, side):
        return ""
    far = p.far_end(w, rid, SIDES[side])
    return "rock" if any(room and terrain(w, room) in DUG for room in (rid, far)) else ""


def door_family(name):
    if not name:
        return ""
    lowered = name.lower()
    if words.rx("map_presentation.MATERIAL_DOOR").search(lowered):
        return ""
    for key, family in (("GROWTH_DOOR", "growth"), ("CLOTH_DOOR", "cloth"), ("FURNITURE_DOOR", "furniture"), ("ROCK_DOOR", "rock"),
                        ("WALL_DOOR", "wall")):
        if words.rx("map_presentation." + key).search(lowered):
            return family
    return ""


def stone_door(name):
    return bool(name) and words.rx("map_presentation.MATERIAL_DOOR").search(name.lower()) is not None \
        and words.rx("map_presentation.STONE_DOOR").search(name.lower()) is not None


def built_look(name, said, lands, kitted):
    if "CITY" in lands or "INDOORS" in lands or kitted or stone_door(name):
        return ""
    if words.rx("map_presentation.STONE_WAY_WORDS").search(name + " " + said):
        return ""
    return "fence"


def ground_door(name):
    lowered = name.lower()
    return any(lowered == word or (len(word) > 3 and word in lowered) for word in GROUND_DOOR_WORDS)


def way_sentences(w, rid, direction):
    text = w.catalogue.field(rid, "description").replace("\n", " ")
    way = words.compiled(r"\b" + direction + r"(?:wards?|ern)?\b|" + words.rx("map_presentation.WAY_WORDS").pattern)
    return [s for s in text.split(".") if s and way.search(s.lower())]


def door_look(w, rid, side, named=None):
    name = p.door_name(w, rid, SIDES[side]) if named is None else named
    made = door_family(name)
    across = outdoor_edge(w, rid, side)
    stated = str(stated_side(w, "door_looks", rid, side, across, ""))
    if stated:
        return "" if stated == "stone" else stated
    if palisade_gate(w, rid, side) > 0:
        return "fence"
    built = bool(across) and (p.built_room(w, rid) or p.built_room(w, across))
    if not name and (not across or built or words_look(w, rid, side) == "barred"):
        said_look = words_look(w, rid, side)
        return said_look if said_look else hidden_look(w, rid, side)
    if not across or built:
        return made
    kitted = bool(str(w.resolve(rid).get("wall_kit", ""))) or bool(str(w.resolve(across).get("wall_kit", "")))
    lowered = name.lower()
    if ground_door(lowered):
        return "ground"
    if made in ("growth", "rock"):
        return made
    said = " ".join(way_sentences(w, rid, SIDES[side]) + way_sentences(w, across, p.OPPOSITE[SIDES[side]])).lower()
    lands = [terrain(w, rid), terrain(w, across)]
    built_in_kit = kitted and not words.rx("map_presentation.FENCE_WORDS").search(lowered + " " + said)
    if any(word in lowered for word in BUILT_DOOR_WORDS):
        return built_look(lowered, said, lands, built_in_kit)
    if made in ("wall", "furniture", "cloth"):
        return made
    if words.rx("map_presentation.BUILT_WAY_WORDS").search(said):
        return built_look(lowered, said, lands, built_in_kit)
    if kitted and not lowered:
        return ""
    for key, look in (("LOG_WAY_WORDS", "log"), ("GROWTH_DOOR", "growth"), ("ROCK_WAY_WORDS", "rock")):
        if words.rx("map_presentation." + key).search(said):
            return look
    if kitted:
        return ""
    if lands[0] in ("HILLS", "MOUNTAINS") and lands[1] in ("HILLS", "MOUNTAINS"):
        return "rock"
    return "growth"


def rocky_bank(w, rid):
    return words.rx("map_presentation.ROCKY_BANK").search(p.text(w, rid)) is not None


def shore_kind(w, rid, side, t, land):
    if t in WATER or w.layout.frame_of(rid) != WORLD or w.layout.beside(rid, side):
        return "none"
    if not land.sea_at(w, rid, side, cell_beside(w, rid, side)):
        return "none"
    return "rock" if t in p.ROCK_LOOK or rocky_bank(w, rid) else "hedge"


def local_boundary(w, rid, side, ignore_exit=False, land=NO_LAND):
    c = w.catalogue
    patch = w.resolve(rid)
    entry = {} if ignore_exit else exit_entry(w, rid, side)
    if not ignore_exit and entry:
        entry = back_door(w, rid, side, entry)
    inlaid = not ignore_exit and p.inlaid_door(patch, side)
    if not ignore_exit and not p.visible_exit(entry) and rid in c.rooms and inlaid:
        entry = c.rooms[rid]["exits"].get(SIDES[side], {})
    layout = w.layout
    has_side_door = layout.side_door(rid, side)
    door_inside = bool(per_side(w, rid, "side_door_inside", side, False))
    home = door_only(w, rid, side) if p.visible_exit(entry) else ""
    stated_kind = str((patch.get("boundaries") or {}).get(SIDES[side], "none"))
    if inlaid:
        pass
    elif not home and p.visible_exit(entry) and (layout.inner_footprint(rid, side) or door_inside):
        entry = {}
    elif not home and p.visible_exit(entry) and (layout.outer_portal(rid, side) or has_side_door):
        return {"kind": stated_kind, "opening": True, "door": False}
    elif not home and p.visible_exit(entry) and entry.get("outgoing") and all(small_building_across(w, rid, t) for t in entry["outgoing"]):
        return {"kind": stated_kind, "opening": True, "door": False}
    doorway_home = bool(home) and "DOOR" not in entry.get("flags", ()) and is_doorway(w, rid, side)
    opening = p.visible_exit(entry)
    door = opening and ("DOOR" in entry.get("flags", ()) or is_door(w, rid, side))
    t = w.floors.water_terrain(rid, "FIELD")
    kind = "none"
    town_edge = False
    unstated = False
    own = {}
    indoor = p.is_indoor(w, rid)
    if door:
        made = w.look_on(rid, side)
        if made == "ground":
            made = "rock" if t in ("HILLS", "MOUNTAINS") else "growth"
        roofed = indoor and t not in DUG
        kind = "hedge" if made in ("growth", "log") and not indoor else "rock" if made == "rock" and not roofed \
            else "fence" if made == "fence" else "stone"
    elif not opening and p.walled_building(w, rid) and not open_span(w, rid):
        kind = "rock" if t in DUG else p.stated_kind(w, rid)
    elif not opening:
        kind = "rock" if t == "CITY" and p.natural_city(w, rid) else shore_kind(w, rid, side, t, land)
        unstated = kind == "none"
        if t == "CITY":
            edge = w.overlay.town_edge(c, rid)
            if edge and outer_side(w, rid, side):
                kind = TOWN_FENCE_KIND if edge == TOWN_FENCE else "stone" if edge in TOWN_WALLS else edge
                town_edge = True
        own = own_side(w, rid, t, kind)
        kind = str(own.get("kind", kind))
        unstated = unstated and kind == "none"
        if t in WATER and not rocky_bank(w, rid):
            across = layout.beside(rid, side)
            for n in across:
                if p.water_terrain(w, n) not in p.WATERY and not rocky_bank(w, n) and not town_open(w, n):
                    kind = "hedge"
            if not across and layout.frame_of(rid) == WORLD and land.land_at(w, rid, side, cell_beside(w, rid, side)):
                kind = "hedge"
    if not opening and not indoor and palisade_inner(w, rid, side):
        kept = ring_own_side(w, rid)
        if not kept:
            return {"kind": "none", "opening": False, "door": False, "open_by": "palisade"}
        if kind == "none":
            kind = kept
            unstated = False
    elif not opening and faces_ring(w, rid, side):
        return {"kind": "none", "opening": False, "door": False, "open_by": "palisade"}
    if home and (doorway_home or not indoor) and t not in DUG:
        kind = "hedge" if str(home_record(w, rid, side).get("door_look", "")) == "garden" else "stone"
    timbered = kind == "stone" and not town_edge and not indoor and timber_village(w, rid)
    kind = str((patch.get("boundaries") or {}).get(SIDES[side], "fence" if timbered else kind))
    said_kind = p.side_kind(patch, side)
    if said_kind == SEA_EDGE:
        return {"kind": kind, "opening": opening, "door": door, "sea": True, "cliff": p.sea_cliff(w, rid, side)}
    if said_kind == OPEN_WATER and not door:
        return {"kind": "none", "opening": opening, "door": door}
    if town_edge and SIDES[side] not in (patch.get("boundaries") or {}):
        return {"kind": kind, "opening": opening, "door": door, "town_edge": True}
    if doorway_home:
        return {"kind": kind, "opening": opening, "door": door, "named": True}
    if unstated and kind == "none":
        return side_said({"kind": kind, "opening": opening, "door": door, "unstated": True}, own, patch, side)
    return side_said({"kind": kind, "opening": opening, "door": door}, own, patch, side)


def stray_way(w, rid, side, neighbours):
    entry = exit_entry(w, rid, side)
    if not p.visible_exit(entry) or "DOOR" in entry.get("flags", ()):
        return False
    targets = entry.get("outgoing", ())
    if not targets:
        return False
    drawn = []
    for other in neighbours:
        if other in targets:
            return False
        if w.catalogue.drawn(other):
            drawn.append(other)
    if not drawn:
        return False
    layout = w.layout
    if layout.outer_portal(rid, side) or layout.inner_footprint(rid, side) or layout.side_door(rid, side) or door_only(w, rid, side) \
            or side in layout.side_models(rid):
        return False
    town = p.built_room(w, rid)
    for other in drawn:
        reverse = exit_entry(w, other, (side + 2) % 4)
        if p.visible_exit(reverse) and rid in reverse.get("outgoing", ()):
            return False
        town = town or p.built_room(w, other)
    return town


def elsewhere_way(w, neighbour, back, rid):
    way = exit_entry(w, neighbour, back)
    if not p.visible_exit(way) or rid in way.get("outgoing", ()):
        return False
    across = w.layout.beside(neighbour, back)
    return len(across) > 1 and any(t in across for t in way.get("outgoing", ()))


def hall_name(w, rid):
    name = w.catalogue.name(rid).strip().lower()
    for article in ("a ", "an ", "the "):
        if name.startswith(article):
            return name[len(article):].strip()
    return name


def last_word(w, rid):
    name = hall_name(w, rid).strip().lower()
    bracket = name.find("(")
    if bracket > 0:
        name = name[:bracket].strip()
    found = [part for part in name.rstrip(".!?").split(" ") if part]
    return found[-1] if found else ""


def open_way(w, rid):
    if terrain(w, rid) == "ROAD":
        return True
    name = w.catalogue.name(rid).lower()
    if words.settings_rx("building_names").search(name):
        return False
    if words.settings_rx("open_way_names").search(name):
        return True
    return words.settings_rx("open_way_words").search(w.catalogue.field(rid, "description").lower()) is not None


def built_inside(w, rid):
    if open_way(w, rid) or terrain(w, rid) in DUG:
        return False
    if w.encloses(rid):
        return True
    return terrain(w, rid) == "INDOORS" and not any(part in NATURAL_NAMES for part in hall_name(w, rid).split(" ") if part)


def one_space(w, rid, other):
    if hall_name(w, rid) == hall_name(w, other):
        return True
    noun = last_word(w, rid)
    return noun in CORRIDOR_NOUNS and noun == last_word(w, other) \
        and w.catalogue.field(rid, "area", "") == w.catalogue.field(other, "area", "")


def doorless_wall(w, rid, other, side):
    c = w.catalogue
    if rid not in c.rooms or other not in c.rooms:
        return ""
    if other not in c.targets(rid, SIDES[side]) and rid not in c.targets(other, SIDES[(side + 2) % 4]):
        return ""
    mine, theirs = w.encloses(rid), w.encloses(other)
    if (mine and open_way(w, rid)) or (theirs and open_way(w, other)):
        return ""
    if (terrain(w, rid) in DUG and look_sky(w, rid) != "open" and built_inside(w, other)) \
            or (terrain(w, other) in DUG and look_sky(w, other) != "open" and built_inside(w, rid)):
        return "stone"
    if built_inside(w, rid) and built_inside(w, other):
        if one_space(w, rid, other):
            return ""
        if mine and theirs or last_word(w, rid) in CORRIDOR_NOUNS or last_word(w, other) in CORRIDOR_NOUNS:
            return "stone"
        return ""
    if mine == theirs:
        return ""
    outside = other if mine else rid
    return "stone" if look_sky(w, outside) == "open" else ""


def water_one_way(w, rid, land_room):
    return p.water_terrain(w, rid) in p.WATERY and p.water_terrain(w, land_room) not in p.WATERY


def hand_none(w, rid, side, neighbours):
    stated = []
    ours = boundaries(w, rid)
    if SIDES[side] in ours:
        stated.append(str(ours[SIDES[side]]))
    for n in neighbours:
        theirs = boundaries(w, n)
        if SIDES[(side + 2) % 4] in theirs:
            stated.append(str(theirs[SIDES[(side + 2) % 4]]))
    return bool(stated) and all(kind == "none" for kind in stated)


def encloses_frame(w, rid, outer, frame):
    if frame == WORLD:
        return False
    return outer in w.layout.frame_parents(rid)


def across_side(w, rid, side):
    found = list(w.layout.beside(rid, side))
    entry = exit_entry(w, rid, side)
    frame = w.layout.frame_of(rid)
    if p.visible_exit(entry) and frame != WORLD:
        for target in entry.get("outgoing", ()):
            if target in w.catalogue.rooms and target not in found and encloses_frame(w, rid, w.layout.frame_of(target), frame):
                found.append(target)
    return found


def cave_mouth(w, rid, side):
    layout = w.layout
    if layout.outer_portal(rid, side) or layout.inner_footprint(rid, side) or layout.side_door(rid, side):
        return False
    others = across_side(w, rid, side)
    mine = look.cave(terrain(w, rid))
    if not (mine or any(look.cave(terrain(w, o)) for o in others)):
        return False
    sky = look_sky(w, rid)
    for other in others:
        theirs = look_sky(w, other)
        if mine and sky == "underground" and theirs == "open":
            return True
        if sky == "open" and theirs == "underground" and look.cave(terrain(w, other)):
            return True
    return False


def edge_of_space(w, rid, side):
    layout = w.layout
    if layout.space_of(rid) == WORLD or layout.beside(rid, side):
        return False
    return not layout.outer_portal(rid, side) and not layout.inner_footprint(rid, side) and not layout.side_door(rid, side)


def open_space_edge(w, rid):
    if w.layout.realised(rid):
        return False
    return not p.walled_in(w, rid) and not p.built_room(w, rid) and terrain(w, rid) != "UNDERWATER"


def named_wall(w, rid, side, neighbours):
    rooms, faces = [rid], [side]
    for other in neighbours:
        if other == rid or not w.catalogue.drawn(other):
            continue
        rooms.append(other)
        faces.append((side + 2) % 4)
    if any(p.water_terrain(w, r) in WET for r in rooms):
        return ""
    inside = any(p.is_indoor(w, r) or look_sky(w, r) != "open" for r in rooms)
    built = any(p.built_room(w, r) for r in rooms)
    kind = ""
    for room, face in zip(rooms, faces):
        named = named_opening(w, room, face, built or inside, inside)
        if named == CLOSED:
            named = p.stated_kind(w, room)
        if named and (not kind or BOUNDARY_RANK[named] > BOUNDARY_RANK[kind]):
            kind = named
    return kind


def envelope_door(w, rid, side):
    envelope = w.resolve(rid).get("envelope")
    if not isinstance(envelope, dict) or not isinstance(envelope.get("sides"), dict):
        return ""
    entry = envelope["sides"].get(SIDES[side])
    return str(entry.get("door", "")) if isinstance(entry, dict) else ""


def boulder_door(w, rid, side, neighbours):
    if envelope_door(w, rid, side) == "boulder":
        return True
    return any(w.catalogue.drawn(o) and envelope_door(w, o, (side + 2) % 4) == "boulder" for o in neighbours)


def words_over_bar(w, rid, side, neighbours, land):
    if land.bank(w, rid, side) != "bar":
        return False
    if p.side_kind(w.resolve(rid), side) in WORDS_ROCK:
        return True
    return any(p.side_kind(w.resolve(n), (side + 2) % 4) in WORDS_ROCK for n in neighbours)


def open_space_room(w, rid):
    return rid in w.catalogue.rooms and w.layout.space_of(rid) != WORLD and look_sky(w, rid) == "open" and not p.walled_building(w, rid) \
        and not p.is_indoor(w, rid)


def way_out(w, rid, side, neighbours):
    targets = set(neighbours) | set(w.catalogue.targets(rid, SIDES[side]))
    rooms = [t for t in targets if t in w.catalogue.rooms]
    mine = w.layout.space_of(rid)
    for other in rooms:
        theirs = w.layout.space_of(other)
        if mine == theirs or WORLD not in (mine, theirs):
            continue
        inside = rid if theirs == WORLD else other
        if open_space_room(w, inside):
            return True
    return False


def gate_named(w, rid, side, neighbours):
    faces = [(rid, side)] + [(n, (side + 2) % 4) for n in neighbours if n in w.catalogue.rooms]
    return any(named_opening(w, room, face, True, False, gaps=False) == CLOSED for room, face in faces)


def open_way_out(w, rid, side, neighbours, result):
    if not result["opening"] or result["door"] or result["mouth"] or result["kind"] == "none" or p.stated_boundary(w, rid, side):
        return False
    return way_out(w, rid, side, neighbours) and not gate_named(w, rid, side, neighbours)


FLIGHTS = ("stairs", "winding", "slope")


def flight_ends(w, rid, neighbours):
    for other in neighbours:
        if not w.catalogue.drawn(other) or not (p.is_indoor(w, rid) and p.is_indoor(w, other)):
            continue
        for mine, theirs in ((rid, other), (other, rid)):
            for direction in ("up", "down"):
                entry = w.catalogue.exits_of(mine).get(direction, {})
                if theirs not in entry.get("outgoing", ()) or not p.visible_exit(entry):
                    continue
                said = (w.layout.of(mine).get("ways") or {}).get(direction) or {}
                walked = said.get("kind") in FLIGHTS and said.get("origin") != "terrain"
                yield mine, direction, "DOOR" in entry.get("flags", ()), walked


def open_flight(w, rid, neighbours):
    ends = list(flight_ends(w, rid, neighbours))
    if any(doored for _, _, doored, _ in ends) or not any(walked for _, _, _, walked in ends):
        return {}
    return {mine: direction for mine, direction, _, _ in ends}


def flight_beside(w, rid, neighbours):
    return bool(open_flight(w, rid, neighbours))


def doored_flight(w, rid, neighbours):
    ends = list(flight_ends(w, rid, neighbours))
    if not any(walked for _, _, _, walked in ends):
        return {}
    return {mine: direction for mine, direction, doored, _ in ends if doored}


def flight_side(w, rid, far):
    for side in (side for side in range(4) if far in w.layout.beside(rid, side)):
        doored = bool(doored_flight(w, rid, [far]))
        if not doored and not open_flight(w, rid, [far]):
            return -1
        back = (side + 2) % 4
        if far in exit_entry(w, rid, side).get("outgoing", ()) or rid in exit_entry(w, far, back).get("outgoing", ()):
            continue
        faces = [boundary(w, rid, side), boundary(w, far, back)]
        if all(face["opening"] and bool(face["door"]) == doored and face["kind"] != "none" for face in faces):
            return side
    return -1


def boundary(w, rid, side, land=NO_LAND, across=None, own_way=True):
    c, layout = w.catalogue, w.layout
    neighbours = across if across is not None else layout.beside(rid, side)
    back = (side + 2) % 4
    result = local_boundary(w, rid, side, not own_way or stray_way(w, rid, side, neighbours), land)
    by = rid if result["kind"] != "none" else ""
    open_said = said_open(w, rid, side, result)
    doorless = ""
    sea_across = cliff_across = False
    for n in neighbours:
        if not c.drawn(n):
            continue
        if small_building_across(w, rid, n):
            continue
        other = local_boundary(w, n, back, elsewhere_way(w, n, back, rid) or stray_way(w, n, back, layout.beside(n, back)), land)
        reverse = exit_entry(w, n, back)
        connects = rid in reverse.get("outgoing", ()) and p.visible_exit(reverse) and not (not result["opening"] and water_one_way(w, rid, n))
        result["opening"] = result["opening"] or connects
        result["door"] = result["door"] or (connects and other["door"])
        if result["opening"] and not result["door"]:
            result["kind"] = str(boundaries(w, rid).get(SIDES[side], "none"))
            by = rid if result["kind"] != "none" else ""
            other["kind"] = str(boundaries(w, n).get(SIDES[back], "none"))
            if not doorless:
                doorless = doorless_wall(w, rid, n, side)
        if not result["opening"] and (p.natural_city(w, rid) or p.natural_city(w, n)):
            if p.waterfront_deck(w, n) and other["kind"] == "stone":
                other["kind"] = "rock"
            if p.waterfront_deck(w, rid) and result["kind"] == "stone":
                result["kind"] = "rock"
        held = result["kind"]
        merge_side(result, other)
        if result["kind"] != held:
            by = n
        result["unstated"] = bool(result.get("unstated", False)) and (other["kind"] != "none" or bool(other.get("unstated", False)))
        if other.get("town_edge", False):
            result["town_edge"] = True
        sea_across = sea_across or bool(other.get("sea", False))
        cliff_across = cliff_across or bool(other.get("cliff", False))
    if not result["door"] and result["kind"] != "none" and flight_beside(w, rid, neighbours):
        result["opening"] = True
    if not result["opening"] and not result["door"] and result["kind"] != "none" and doored_flight(w, rid, neighbours):
        result.update({"opening": True, "door": True})
    closed = not result["opening"] and not result["door"]
    if closed and hand_none(w, rid, side, neighbours):
        result.update({"kind": "none", "unstated": False, "open_by": "hand"})
    if not result["opening"] and not result["door"] and result["kind"] == "rock" and land.bank(w, rid, side) \
            and not p.walled_in(w, rid) and not any(p.walled_in(w, n) for n in neighbours) \
            and not words_over_bar(w, rid, side, neighbours, land):
        result.update({"kind": "none", "bank": land.bank(w, rid, side), "open_by": "bank"})
    if result["door"] and not p.stated_boundary(w, rid, side) and palisade_gate(w, rid, side) > 0:
        result["kind"], by = "fence", rid
    if doorless and result["kind"] == "none" and result["opening"] and not result["door"] and not p.stated_boundary(w, rid, side):
        result["kind"], by = doorless, rid
    result["mouth"] = bool(result["opening"]) and cave_mouth(w, rid, side)
    if result["door"] and boulder_door(w, rid, side, neighbours) and not p.stated_boundary(w, rid, side):
        result["mouth"] = True
        result["kind"], by = "rock", rid
    if result["mouth"] and result["kind"] == "none" and not p.stated_boundary(w, rid, side):
        result["kind"], by = "rock", rid
    if result["kind"] == "none" and result["opening"] and not result["door"] and not result["mouth"] and not p.stated_boundary(w, rid, side):
        walled = named_wall(w, rid, side, neighbours)
        if walled:
            result["kind"], by = walled, rid
            result["named"] = True
    if result["kind"] == "none" and result["opening"] and edge_of_space(w, rid, side) and not p.stated_boundary(w, rid, side) \
            and not open_space_edge(w, rid):
        result["kind"], by = p.stated_kind(w, rid), rid
    if open_way_out(w, rid, side, neighbours, result):
        result.update({"kind": "none", "named": False, "open_by": "way out"})
    unstated = result["kind"] == "none" and bool(result.get("unstated", False))
    result.pop("unstated", None)
    if (result["kind"] == "hedge" or unstated) and not result["opening"] and land.has_elevation(w) and not result.get("town_edge", False) \
            and SIDES[side] not in boundaries(w, rid) and not open_span(w, rid):
        if land.face(w, rid, side):
            result["kind"], by = "rock", rid
    if result.get("sea", False) or sea_across:
        result.pop("sea", None)
        waterfront = not (result.pop("cliff", False) or cliff_across)
        if not result["door"]:
            result.update({"kind": "none", "sea": waterfront, "open_by": "sea"})
    if result["kind"] != "none" and by:
        result["by"] = by
        if by != rid and open_said:
            result["over"] = open_said
    return closed_or_why(result)


def quay_sides(w, rid, land=NO_LAND):
    front = p.waterfront(w, rid)
    if str(front.get("kind", "")) != "quay" or p.water_terrain(w, rid) in p.WATERY or p.is_indoor(w, rid):
        return []
    found = []
    for side in range(4):
        if SIDES[side] not in front.get("water_sides", ()):
            continue
        edge = boundary(w, rid, side, land)
        if str(edge["kind"]) == "none" and not edge["opening"]:
            found.append(side)
    return found


def town_fence(w, rid, side, land):
    if rid not in w.catalogue.rooms or w.overlay.town_edge(w.catalogue, rid) != TOWN_FENCE:
        return False
    return bool(local_boundary(w, rid, side, False, land).get("town_edge", False))


def town_wall_kind(w, rid, side, land):
    if rid not in w.catalogue.rooms:
        return ""
    edge = w.overlay.town_edge(w.catalogue, rid)
    if edge not in TOWN_WALLS:
        return ""
    return edge if local_boundary(w, rid, side, False, land).get("town_edge", False) else ""


def parapet_make(w, rid):
    culture = w.people.kit_culture(rid)
    if not culture:
        place = p.place_room(w, rid)
        culture = w.people.kit_culture(place) if place else ""
    return "elven" if culture == "elven" else ""


def side_style(w, rid, side, neighbours, kind, land=NO_LAND):
    best, best_rank, best_room = {}, -1, ""
    pairs = [(rid, side)] + [(o, (side + 2) % 4) for o in neighbours if o in w.catalogue.rooms]
    for room, at in pairs:
        kinds = w.resolve(room).get("side_kinds", {})
        if not isinstance(kinds, dict):
            continue
        entry = kinds.get(SIDES[at])
        if not isinstance(entry, dict):
            continue
        style = str(entry.get("kind", ""))
        if SIDE_STYLE_KIND.get(style, "") != kind and not (style == "ruin_wall" and kind == "rock"):
            continue
        rank = (SIDE_STYLES.index(style) if style in SIDE_STYLES else -1) * 2 + (1 if entry.get("gate", False) else 0)
        if rank > best_rank or (rank == best_rank and room < best_room):
            best, best_rank, best_room = entry, rank, room
    if not best and kind == TOWN_FENCE_KIND:
        for room, at in pairs:
            if town_fence(w, room, at, land):
                return {"kind": "fence", "evidence": TOWN_FENCE_EVIDENCE}
    if not best and kind == "stone":
        if p.wall_top(w, rid):
            return {"kind": "parapet", "make": parapet_make(w, rid), "evidence": WALL_TOP_EVIDENCE}
        if p.earth_wall_top(w, rid):
            return {"kind": "earth_wall", "evidence": EARTH_WALL_EVIDENCE}
        if p.watch_platform(w, rid):
            return {"kind": "parapet", "make": "timber", "evidence": WATCH_EVIDENCE}
        for room, at in pairs:
            walled = town_wall_kind(w, room, at, land)
            if walled:
                return {"kind": walled, "evidence": TOWN_WALL_EVIDENCE % walled}
    return best


def edge_styles(w, rid, land=NO_LAND):
    drawn = []
    for kind in SIDE_STYLE_KIND.values():
        if kind not in drawn:
            drawn.append(kind)
    found = []
    for side in range(4):
        across = w.layout.beside(rid, side)
        found.append([style for style in (str(side_style(w, rid, side, across, kind, land).get("kind", "")) for kind in drawn) if style])
    return found
