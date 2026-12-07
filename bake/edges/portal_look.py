from __future__ import annotations

import functools
import json
import os

from bake import model_pool
from bake.common import PROJECT
from bake.edges import door_look, doors
from bake.room_facts import words
from bake.sides import boundary

HOLLOW = r"\b(?:(?:hollow|hole|opening|cavity|knothole)s? (?:in|of|at the (?:foot|base) of) (?:a|an|the|its)? ?(?:\w+ ){0,3}(?:tree|trunk)s?|hollow (?:tree|trunk)s?|(?:inside|within|into) (?:a|an|the) (?:\w+ ){0,3}(?:tree|trunk))\b"
TREE = r"\b(?:trees?|trunks?|roots)\b"
HOLE = r"\b(?:holes?|knotholes?|cavit(?:y|ies))\b"
GAP = r"\b(?:(?:gap|break|hole|opening) (?:in|through) (?:a|an|the) (?:\w+ ){0,2}(?:hedges?|bush(?:es)?|thickets?|brambles?|undergrowth)|through (?:a|an|the) (?:\w+ ){0,2}(?:hedges?|bush(?:es)?|thickets?|brambles?|undergrowth))\b"
TRACK = r"\b(?:(?:path|track|trail) (?:in)?to (?:a|the) (?:\w+ ){0,2}(?:wood|woods|forest|trees|grove))\b"
BUILDINGS = (
    ("tower", r"\b(?:towers?|turrets?|keeps?|spires?|lighthouses?)\b"),
    ("gate", r"\b(?:gates?|gateways?|archways?)\b"),
    ("cave", r"\b(?:caves?|caverns?|grottos?|grottoes|burrows?|lairs?)\b"),
    ("hut", r"\b(?:huts?|cabins?|shacks?|hovels?|sheds?)\b"),
    ("house", r"\b(?:houses?|cottages?|inns?|taverns?|barns?|lodges?|homes?|buildings?)\b"),
    ("door", r"\b(?:doors?|doorways?)\b"),
)
DOWN_INTO = r"\b(?:crawl|crawls|crawling|climb|climbs|climbing|squeeze|squeezes|squeezing|scramble|scrambles|slide|slides|slip|slips|wriggle|wriggles) down into\b"

PIECE_CUT = "cut"
PIECE_INSET = "inset"
PIECE_COURSE = "course"
COURSE_GATE_LEAVES = ("field_gate", "palisade_gate")
MOUTH_KINDS = ("cave", "mine")
IN_PIECE_PROPS = ("cairn_chamber", "hut", "roofless_watchtower", "timber_outlook")
GRID_SIZE = 16.0
DARK_KEEP_LEAST = GRID_SIZE * 2.5
FORT_GATE = "fort_gate"
ENTRANCE_ICONS = {
    "ruin": ("door", "gate", "house", "hut", "stair"), "evil": ("door", "gate"), "guardpost": ("gate", "house", "hut"),
    "tower": ("tower",), "cottage": ("house",), "chapel": ("chapel",), "dwarf_portal": ("cave", "door", "gate"), "arch_natural": ("cave",),
    "arch_mannish": ("door", "gate"), "wall_door": ("door",),
}
OWN_SHAPE_KINDS = ("barrow", "cave", "mine")
EVIL_REGIONS = ("angmar", "dol_guldur", "goblin_caves", "isengard", "mordor")
WHITE_TOWER_REGIONS = ("grey_havens", "lindon", "rivendell", "lorien", "valinor")
HOUSE_ICONS = ("house", "hut")
CITY_OWN_SHAPE = ("cottage", "cabin")
TOWN_REGIONS = ("bree",)
DUNLAND_REGIONS = ("dunland",)
HOUSE_FAMILIES = (
    ("entrance_models.SMIAL_WORDS", "smial"), ("entrance_models.CAVE_WORDS", "cave_door"), ("entrance_models.TENT_WORDS", "tent"),
    ("entrance_models.TREE_WORDS", "tree"), ("entrance_models.MILL_WORDS", "mill"), ("entrance_models.BOATHOUSE_WORDS", "boathouse"),
    ("entrance_models.FARM_WORDS", "farm"), ("entrance_models.BARN_WORDS", "barn"), ("entrance_models.INN_WORDS", "inn"),
    ("entrance_models.SHELTER_WORDS", "shelter"), ("entrance_models.CABIN_WORDS", "cabin"),
)
SHIRE_REGIONS = ("shire", "buckland")
HOBBIT_HOUSE = "hobbit_house"
TEMPLE = "temple"
SHIRE_HOUSE_LOOKS = ("smial", "inn", "cabin")
MOUTH_WATER = ("WATER", "SHALLOW", "RAPIDS")
MOUTH_READING_CONFIDENT = 0.5
MOUTH_READING_VALUES = {"rock_face": "rock_face", "outcrop": "outcrop", "arch": "outcrop", "hillside": "hump", "fissure": "fissure"}
MOUTH_HAND_VALUES = ("outcrop", "rock_face", "hump", "fissure", "hole", "bank")
MOUTH_SEATED = ("outcrop", "rock_face", "hump", "fissure", "bank")
MOUTH_ROCK_SIDES = ("rock", "cliff")
MOUTH_CLOSED_TERRAINS = ("INDOORS", "CITY", "CAVERN", "TUNNEL")
HAND_SITES = "data/overlays/instances_hand.json"
SHORT_SIDES = {"north": "n", "east": "e", "south": "s", "west": "w", "up": "u", "down": "d"}


def said(text, pattern):
    return words.compiled(pattern).search(text) is not None


def listed(key, text):
    return words.rx(key).search(text) is not None


def front_of(told, open_inside):
    if said(told, HOLLOW) or (said(told, TREE) and said(told, HOLE)):
        return "hollow"
    if said(told, GAP):
        return "gap"
    if said(told, TRACK):
        return ""
    if open_inside:
        for name, pattern in BUILDINGS:
            if said(told, pattern):
                return name
    return ""


def portal_leaf(door, named, family):
    if not door:
        return ""
    lowered = named.lower()
    if doors.material_door(named) and not boundary.stone_door(named):
        return "timber" if door_look.wooden_name(lowered) else "iron"
    if lowered and listed(door_look.IRON_KEY, lowered):
        return "iron"
    return "roots" if family == "growth" else "stone"


def natural_mouth(cave, under, mouth_words):
    return cave and not under and not listed("cave_mouth.NOT_WORDS", mouth_words.lower())


def mine_of(told):
    return bool(told) and listed("way_openings.MINE_WORDS", told)


def fort_gate(kind, name, inside_name, outside_name):
    if kind in OWN_SHAPE_KINDS:
        return False
    if kind != "keep" and not listed("entrance_models.CASTLE_WORDS", name.lower()):
        return False
    return listed("entrance_models.FORT_DOOR_WORDS", (inside_name + " " + outside_name).lower())


def house_look(region, told, building=False):
    shire = region in SHIRE_REGIONS
    if shire and listed("smial.HOLE_WORDS", told):
        return "smial"
    for key, look in HOUSE_FAMILIES:
        if listed(key, told):
            return HOBBIT_HOUSE if shire and look in SHIRE_HOUSE_LOOKS else look
    if not building and listed("entrance_models.NOT_BUILDING_WORDS", told):
        return ""
    if shire:
        return HOBBIT_HOUSE
    if region in TOWN_REGIONS:
        return "cottage"
    if region in DUNLAND_REGIONS:
        return "dunland_house"
    if region in WHITE_TOWER_REGIONS:
        return "elven_house"
    return "cabin"


def entrance_model(icon, kind, dark, evil, region, name, told, own=""):
    if kind in OWN_SHAPE_KINDS:
        return ""
    if icon in ENTRANCE_ICONS["chapel"]:
        return "chapel"
    both = (name + " " + told).lower()
    home = (name + " " + own).lower() if own else both
    if evil or kind == "dark tower" or region in EVIL_REGIONS or listed("entrance_models.EVIL_WORDS", both):
        return "evil" if icon in ENTRANCE_ICONS["evil"] else ""
    if icon in HOUSE_ICONS and (listed("entrance_models.RUIN_WORDS", home) or listed("entrance_models.HOUSE_RUIN_WORDS", home)):
        return "ruined_house"
    if listed("entrance_models.RUIN_WORDS", both) and icon in ENTRANCE_ICONS["ruin"] and icon not in HOUSE_ICONS:
        return "ruin"
    if icon in ENTRANCE_ICONS["dwarf_portal"] and listed("entrance_models.DWARF_WORDS", both):
        return "dwarf_portal"
    if icon in ENTRANCE_ICONS["arch_natural"] and listed("entrance_models.ARCH_WORDS", both):
        return "arch_natural"
    if icon in ENTRANCE_ICONS["arch_mannish"] and listed("entrance_models.ARCH_WORDS", both):
        return "arch_elven" if region in WHITE_TOWER_REGIONS or listed("entrance_models.ELVEN_WORDS", both) else "arch_mannish"
    if icon in ENTRANCE_ICONS["wall_door"] and listed("entrance_models.WALL_DOOR_WORDS", both):
        return "wall_door"
    guarded = icon in ENTRANCE_ICONS["guardpost"] and listed("entrance_models.GUARD_WORDS", both)
    if region in SHIRE_REGIONS and (icon in ENTRANCE_ICONS["tower"] or guarded):
        return "cottage"
    if guarded:
        return "guardpost"
    if icon in ENTRANCE_ICONS["tower"] and not dark and not listed("entrance_models.NOT_TOWER_WORDS", both):
        if listed("entrance_models.RUIN_WORDS", both):
            return "ruined_tower"
        return "white_tower" if region in WHITE_TOWER_REGIONS or listed("entrance_models.WHITE_TOWER_WORDS", name.lower()) else "tower"
    if icon in HOUSE_ICONS:
        return TEMPLE if kind == TEMPLE else house_look(region, home)
    return ""


def entrance_model_of(facts):
    if facts.get("hobbit_house", False):
        return ""
    front_way = bool(facts.get("front_way", False))
    if front_way:
        if facts.get("dark_keep", False):
            return "dark_keep"
        if facts.get("cave_door", False):
            return "cave_door"
    icon, kind, name = str(facts.get("icon", "")), str(facts.get("kind", "")), str(facts.get("name", ""))
    inside, outside = str(facts.get("inside_name", "")), str(facts.get("outside_name", ""))
    told = " ".join((inside, outside)).strip()
    dark, evil, region = bool(facts.get("dark", False)), bool(facts.get("evil", False)), str(facts.get("region", ""))
    if front_way:
        chosen = entrance_model(icon, kind, dark, evil, region, name, told, str(facts.get("own_names", "")))
        return "" if chosen in CITY_OWN_SHAPE and facts.get("city", False) else chosen
    if icon and fort_gate(kind, name, inside, outside):
        return "evil" if entrance_model("gate", "keep", dark, evil, region, name, told) == "evil" else FORT_GATE
    return ""


def piece_of(facts):
    look = str(facts.get("look", "model"))
    if look != "model":
        return look or "none"
    icon, way_icon = str(facts.get("icon", "")), str(facts.get("way_icon", ""))
    if str(facts.get("by", "")) == "hand":
        named = way_icon or icon or "hut"
        return PIECE_CUT if named == "cave" else named
    front_way = bool(facts.get("front_way", False))
    if front_way and icon == "cave":
        return PIECE_CUT
    underground = bool(facts.get("underground", False))
    cut = bool(facts.get("dug", False)) or (underground and str(facts.get("kind", "")) in MOUTH_KINDS)
    if str(facts.get("hand", "")) in MOUTH_SEATED and not cut:
        return PIECE_INSET
    if front_way:
        return icon or "hut"
    if cut:
        return PIECE_CUT
    if underground:
        return PIECE_INSET
    if way_icon == "waymark":
        return "waymark"
    if str(facts.get("entrance_model", "")) == FORT_GATE:
        return "gate"
    return "hut"


def vertical_piece(facts):
    look = str(facts.get("look", "model"))
    if look != "model":
        return look or "none"
    if not str(facts.get("icon", "")) and (str(facts.get("by", "")) != "hand" or not str(facts.get("way_icon", ""))):
        return "stairwell"
    return piece_of(dict(facts, front_way=True))


def in_piece_of(hand_props, pieces):
    for prop in hand_props:
        if str(prop).split(":")[0] in IN_PIECE_PROPS:
            return "hand:" + str(prop)
    return str(pieces[0]) if pieces else ""


def mouth_of(facts):
    inset = bool(facts.get("inset", False))
    terrain = str(facts.get("outside_terrain", ""))
    seated = (facts.get("cave", False) and facts.get("front_way", False)) or facts.get("side_cut", False) or inset
    if not seated or facts.get("under", False) or terrain in MOUTH_CLOSED_TERRAINS:
        return ""
    picked = str(facts.get("hand", ""))
    if picked in MOUTH_HAND_VALUES:
        return picked
    if inset:
        return "bank" if terrain in MOUTH_WATER else "hump"
    if facts.get("down", False):
        return "" if terrain in MOUTH_WATER else "hole"
    if facts.get("up_down", False):
        return ""
    told = str(facts.get("words_out", "")).lower()
    reading = facts.get("reading", {})
    setting = str(reading.get("setting", ""))
    confident = float(reading.get("conf", 0.0)) >= MOUTH_READING_CONFIDENT
    if confident and setting in MOUTH_READING_VALUES:
        return MOUTH_READING_VALUES[setting]
    if terrain in MOUTH_WATER:
        return "rock_face" if listed("cave_mouth.WATER_ROCK_WORDS", str(facts.get("words", "")).lower()) else "bank"
    if not (confident and setting == "built"):
        both = told + " " + str(facts.get("mouth_words", "")).lower()
        if listed("cave_mouth.FISSURE_WORDS", both):
            return "fissure"
        if listed("cave_mouth.CLIFF_WORDS", told):
            return "rock_face"
    if listed("cave_mouth.ROCK_WORDS", told) or terrain == "MOUNTAINS" or "MOUNTAINS" in facts.get("beside_terrains", ()) \
            or facts.get("rock_side", False):
        return "outcrop"
    return "hump"


def installed(look):
    return model_pool.pieces_of(look, root=PROJECT)


def portal_of(facts):
    told = str(facts.get("words", ""))
    look = {"front": front_of(told, bool(facts.get("open", False))) if facts.get("front", False) else "",
            "leaf": portal_leaf(bool(facts.get("door", False)), str(facts.get("named", "")), str(facts.get("family", ""))),
            "ramp": said(told, DOWN_INTO),
            "natural": natural_mouth(bool(facts.get("cave", False)), bool(facts.get("under", False)), str(facts.get("mouth_words", ""))),
            "slab": str(facts.get("hand_look", "")) == "stone", "entrance_model": entrance_model_of(facts),
            "mine": mine_of(str(facts.get("mine_words", "")))}
    look["piece"] = piece_of(dict(facts, entrance_model=look["entrance_model"]))
    side_cut = look["piece"] == PIECE_CUT and not facts.get("front_way", False) and bool(facts.get("outside_open", False))
    look["mouth"] = mouth_of(dict(facts, ramp=look["ramp"], side_cut=side_cut, inset=look["piece"] == PIECE_INSET))
    if look["mouth"] in MOUTH_SEATED and look["entrance_model"] == "cave_door" and not facts.get("hand_icon", False):
        look["entrance_model"] = ""
    pool = installed(look["entrance_model"])
    storeys = int(facts.get("storeys", 0))
    fit = model_pool.fitting(pool, storeys)
    look["entrance_piece"] = model_pool.pool_pick(fit, str(facts.get("seed", "")))
    look["entrance_fallback"] = ""
    if pool and fit and 0 < storeys < model_pool.piece_storeys(fit[0]):
        look["entrance_fallback"] = "no piece of %s stands %d storey%s; the lowest taken" % (look["entrance_model"], storeys,
                                                                                            "" if storeys == 1 else "s")
    return look


def course_gate(portal, kind, door_leaf):
    return str(portal.get("piece", "")) == "gate" and kind != "keep" and str(portal.get("by", "")) != "hand" \
        and not str(portal.get("entrance_model", "")) and door_leaf in COURSE_GATE_LEAVES


def dark_keep(entered):
    if str(entered.get("icon", "")) != "dark_tower" or entered.get("inside", False):
        return False
    if str(entered.get("footprint_by", "")) in ("none", "inside"):
        return False
    return min(entered.get("fit", (GRID_SIZE, GRID_SIZE))) >= DARK_KEEP_LEAST


def exit_between(catalogue, origin, to):
    if origin not in catalogue.rooms:
        return {}
    for entry in catalogue.exits_of(origin).values():
        if to in entry.get("outgoing", ()):
            return entry
    return {}


def cave_door(catalogue, entered, outside, inside):
    if str(entered.get("kind", "")) != "cave" or str(entered.get("icon", "")) != "cave":
        return False
    exits = (exit_between(catalogue, outside, inside), exit_between(catalogue, inside, outside))
    if any("HIDDEN" in found.get("door_flags", ()) for found in exits):
        return False
    return any("DOOR" in found.get("flags", ()) for found in exits)


def mouth_words(catalogue, outside, inside):
    mouth = [catalogue.name(rid) for rid in (inside, outside)]
    for origin, to in ((outside, inside), (inside, outside)):
        mouth.append(str(exit_between(catalogue, origin, to).get("door_name", "")))
    return " ".join(mouth)


@functools.lru_cache(maxsize=None)
def hand_sites(project=PROJECT):
    try:
        with open(os.path.join(project, HAND_SITES), encoding="utf-8") as handle:
            parsed = json.load(handle)
    except (OSError, ValueError):
        return {}
    return parsed.get("spaces", {}) if isinstance(parsed, dict) else {}


def hand_mouth(space, rid, direction):
    row = hand_sites().get(space, {})
    if not isinstance(row, dict):
        return ""
    side = SHORT_SIDES.get(direction, direction)
    for site in row.get("sites", [row]):
        for entrance in site.get("entrances", ()) if isinstance(site, dict) else ():
            if isinstance(entrance, dict) and str(int(entrance.get("room", -1))) == rid and str(entrance.get("side", "")) == side:
                return str(entrance.get("mouth", ""))
    return ""
