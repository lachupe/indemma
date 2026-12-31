from __future__ import annotations

from bake.room_rules.model_pool import godot_hash
from bake.room_rules.room_facts import words
from bake.room_rules.room_facts.catalogue import OFFSETS
from bake.room_rules.side_records import boundary
from bake.shared import vocab

ACCENT_OF_STYLE = {"fence": "fence", "hedge": "hedge", "bank": "hedge", "brush": "hedge", "thorns": "hedge", "wood_edge": "trees",
                   "scree": "rocks", "crag": "lip", "cliff": "lip", "ruin_wall": "wall", "low_wall": "wall", "town_wall": "wall"}
GROWTH_STYLES = ("brush", "thorns")
STYLED_KINDS = ("rock", "hedge")
PLACE_OF = {"CITY": "town", "MOUNTAINS": "mountains", "HILLS": "hills", "FOREST": "forest", "FIELD": "field", "BRUSH": "field",
            "ROAD": "field", "SHALLOW": "swamp", "WATER": "water", "RAPIDS": "water"}
SIDE_WORDS = ("room_borders.SIDE_WEST", "room_borders.SIDE_NORTH", "room_borders.SIDE_EAST", "room_borders.SIDE_SOUTH")
BUILT_TERRAIN = vocab.terrain("town")


def border_place_of(terrain):
    return PLACE_OF.get(terrain, "")


def sentences(text):
    return [part for part in words.rx("room_borders.SENTENCE_MARKS").sub("|", text).split("|") if part]


def sides_in(clause):
    said = words.normalize(clause)
    return [side for side in range(4) if words.rx(SIDE_WORDS[side]).search(said)]


def palisade_side(w, rid, text, side):
    palisade = words.rx("map_presentation.PALISADE_WORDS")
    if not palisade.search(text):
        return False
    named = []
    for sentence in sentences(text):
        if palisade.search(sentence):
            named.extend(sides_in(sentence))
    if named:
        return side in named
    x, y, z = w.catalogue.rooms[rid]["coord"]
    dx, dy, dz = OFFSETS[side]
    for other in w.catalogue.cells.get((x + dx, y + dy, z + dz), ()):
        if other in w.catalogue.rooms and w.catalogue.field(other, "terrain", "") in BUILT_TERRAIN:
            return True
    return False


def side_words_accent(text, side):
    corner = words.rx("room_borders.CORNER_WORDS").search(text)
    wall = words.rx("room_borders.CITY_WALL_WORDS")
    cliff = words.rx("room_borders.CLIFF_FACE_WORDS")
    before = []
    for sentence in sentences(text):
        named = sides_in(sentence)
        for clause in (part for part in sentence.split(",") if part):
            sides = sides_in(clause)
            if wall.search(clause):
                if corner is not None and wall.search(text):
                    two = (1 if corner.group(1).lower() == "north" else 3, 2 if corner.group(2).lower() == "east" else 0)
                    if side in two:
                        return "city_wall"
                    continue
                if side in (sides or before):
                    return "city_wall"
            if cliff.search(clause) and side in sides:
                return "lip"
        if named:
            before = named
    return ""


def natural_walls(text, terrain):
    return terrain not in BUILT_TERRAIN and bool(words.rx("room_borders.NATURAL_WALLS").search(text)) \
        and bool(words.rx("room_borders.NATURAL_LAND").search(text)) and not words.rx("room_borders.BUILT_WORDS").search(text)


def accent_of_words(text, terrain, name=""):
    land_walls = natural_walls(words.normalize(name + words.SEAM + text), terrain)
    for found in words.rx("room_borders.ACCENT_WORDS").finditer(text):
        word = found.group(1).lower()
        if word.startswith("hedge"):
            return "hedge"
        if word.startswith("fence"):
            return "fence"
        if not land_walls:
            return "wall"
    return ""


def mountain_hills_of(w, rid):
    return w.facts.of("mountain_hills", rid, lambda: hills_of_mountains(w, rid))


def hills_of_mountains(w, rid):
    said = words.normalize(words.SEAM.join((words.room_words(w.catalogue, rid)["name"], w.catalogue.field(rid, "area", ""))))
    if words.rx("room_borders.MOUNTAIN_WORDS").search(said):
        return True
    return any(w.catalogue.field(other, "terrain", "") == "MOUNTAINS" for side in range(4) for other in w.layout.beside(rid, side))


def accent_of_style(kind, style):
    return ACCENT_OF_STYLE.get(style, "") if kind in STYLED_KINDS else ""


def accent_of_room_words(w, rid, side, place):
    if rid not in w.catalogue.rooms:
        return ""
    description = w.catalogue.field(rid, "description")
    if place in ("field", "ruins") and palisade_side(w, rid, description, side):
        return "palisade"
    if place in ("field", "ruins", "hills", "mountains"):
        by_side = side_words_accent(description, side)
        if by_side:
            return by_side
    named = accent_of_words(description, w.floors.terrain_of(rid), w.catalogue.name(rid))
    if named:
        return named
    if place == "ruins" and words.rx("room_borders.GROVE_WORDS").search(description):
        return "trees"
    return ""


def accent_of_place(w, rid, said, place, drop, edge):
    if said:
        return said
    hashed = godot_hash(edge + ":accent")
    if place == "mountains":
        return "lip" if drop else "rocks"
    if place == "hills":
        if drop:
            return "lip"
        if mountain_hills_of(w, rid):
            return "rocks" if hashed % 2 == 0 else "cairns"
        return "wall" if hashed % 3 == 0 else "cairns"
    if place == "field":
        return "fence" if hashed % 4 == 0 else "hedge"
    if place == "ruins":
        return "cairns" if hashed % 3 == 0 else "wall"
    return {"forest": "trees", "swamp": "reeds", "water": "rocks"}.get(place, "")


def accent_at(w, rid, side, kind, place, drop, edge, beside):
    style = str(boundary.side_style(w, rid, side, beside, kind, w.land).get("kind", "")) if kind in STYLED_KINDS else ""
    return accent_of_style(kind, style) or accent_of_place(w, rid, accent_of_room_words(w, rid, side, place), place, drop, edge)


def edge_key(w, rid, side):
    x, y, z = w.layout.cell_of(rid)
    if side == 0:
        return "v:%d:%d:%d" % (x, y, z)
    if side == 2:
        return "v:%d:%d:%d" % (x + 1, y, z)
    if side == 1:
        return "h:%d:%d:%d" % (x, y + 1, z)
    return "h:%d:%d:%d" % (x, y, z)


def closure(w, rid, side):
    said = boundary.boundary(w, rid, side, w.land)
    kind = str(said.get("kind", "none"))
    out = {"kind": kind, "opening": bool(said.get("opening", False)), "door": bool(said.get("door", False)),
           "mouth": bool(said.get("mouth", False)), "named": bool(said.get("named", False)), "bank": str(said.get("bank", "")),
           "sea": bool(said.get("sea", False))}
    if said.get("town_side", False):
        out["town_side"] = True
    named = boundary.named_opening(w, rid, side)
    if named:
        out["named_opening"] = named
    if "open_by" in said:
        out["open_by"] = str(said["open_by"])
    for name in ("by", "over"):
        if name in said:
            out[name] = str(said[name])
    terrain = w.floors.terrain_of(rid)
    outdoor = not w.sky.indoor(rid) or bool(w.floors.natural_terrain(rid))
    place = border_place_of(terrain)
    if outdoor and place and kind in ("rock", "hedge"):
        beside = w.layout.beside(rid, side)
        accent = accent_at(w, rid, side, kind, place, False, edge_key(w, rid, side), beside)
        if accent == "hedge" and (terrain == "BRUSH" or str(boundary.side_style(w, rid, side, beside, kind, w.land).get("kind", "")) in GROWTH_STYLES):
            accent = "growth"
        out["accent"] = accent
    return out
