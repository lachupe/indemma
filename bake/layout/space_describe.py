"""A space described from its rooms and its entry (LayoutPlacement.describe, take_kind, forest_entrance, forest_variant, space_words,
legend_placed): its name, terrain, darkness and icon guess from its rooms, the hand's model fields, its kind and icon, a way in through the
wood drawn as a thicket, a bower, roots or a web, and a legend's home shown as its door alone."""
from __future__ import annotations

from bake.layout.map_state import VERTICAL
from bake.layout.space_groups import most_common
from bake.layout.space_kind import kind_of, wood_takes
from bake.layout.space_said import LEGEND_HOME, door_only, legend_house, said_nothing_outside, said_stands, said_ways
from bake.room_rules.room_facts import words
from bake.room_rules.side_records.geometry import F

FOREST_GROUND = ("FOREST", "BRUSH")
UNDERGROUND = ("TUNNEL", "CAVERN")
COPIED = ("footing", "model_rim", "model_ruins", "town_gate")


def _says(key, text):
    return words.rx("layout_placement." + key).search(text) is not None


def space_words(state, members):
    parts = []
    for room in members:
        data = state.rooms.get(room, {})
        parts.append(str(data.get("name", "")))
        said = data.get("fields", {}).get("description", [])
        if said:
            parts.append(str(said[0]))
    return " . ".join(parts).lower()


def _names(state, members):
    return " . ".join(str(state.rooms.get(room, {}).get("name", "")) for room in members).lower()


def forest_variant(terrain, underground, said, names=""):
    if not underground and _says("SHELTER_WORDS", names):
        return "lean_to"
    if not underground and terrain not in FOREST_GROUND:
        return ""
    order = (("web", "WEB_WORDS"), ("bower", "BOWER_WORDS"), ("roots", "ROOT_WORDS")) if underground else (
        ("bower", "BOWER_WORDS"), ("willows", "WILLOW_WORDS"), ("fallen_trunk", "TRUNK_WORDS"), ("web", "WEB_WORDS"))
    for variant, key in order:
        if _says(key, names):
            return variant
    for variant, key in order:
        if underground and variant == "roots" and _says("STONE_WORDS", said):
            return ""
        if _says(key, said):
            return variant
    return "" if underground else "thicket"


def take_kind(record, display):
    entry = record["entry"]
    found = record.get("found", {})
    path = "model" not in entry and ((str(record.get("family", "")) == "path" and str(record.get("origin", "")) == "hand")
                                     or str(entry.get("kind", "")) == "path")
    said = str(entry.get("kind", found.get("kind", "")))
    made = kind_of(record.get("hand", entry), found, str(record["name"]), str(record.get("icon_guess", "house")), legend=door_only(record),
                   path=path, forest=bool(record.get("forest_way", False)), display=display, said=said)
    record["icon"] = made["icon"]
    record["icon_by"] = made["by"]
    record["icon_rung"] = made["rung"]
    record["kind"] = made["kind"]
    if made["rung"] == "forest":
        record["icon_rooms"] = made["under"]
    else:
        record.pop("icon_rooms", None)
        if not (made["rung"] == "hand" and made["icon"] == "thicket"):
            record.pop("variant", None)
            record.pop("ruin", None)
    return made


def forest_entrance(state, record, underground, made):
    record.pop("variant", None)
    record.pop("ruin", None)
    hand_thicket = made["rung"] == "hand" and made["icon"] == "thicket"
    members = record["members"]
    if not hand_thicket:
        front = state.front_ways.get(record["id"], {})
        if made["rung"] in ("legend", "path") or not wood_takes(made) or str(front.get("dir", "")) in VERTICAL:
            return
        front_room = str(front.get("room", ""))
        if not front_room or front_room not in state.rooms:
            return
        if state.terrain_of(front_room) not in (("FOREST",) if underground else FOREST_GROUND):
            return
        entrance = str(front.get("to", ""))
        built = words.normalize(words.SEAM.join([str(record.get("name", "")),
                                                 space_words(state, [entrance] if entrance in state.rooms else [])]))
        if _says("BUILT_WORDS", built):
            return
    said = space_words(state, members)
    variant = forest_variant(str(record.get("terrain", "")), underground, said, _names(state, members))
    if not variant:
        if not hand_thicket:
            return
        variant = "thicket"
    if not hand_thicket:
        record["forest_way"] = True
        take_kind(record, "")
    record["variant"] = variant
    record["ruin"] = variant in ("thicket", "fallen_trunk") and _says("RUIN_WORDS", said)


def _icon_guess(levels, underground, members):
    widest = max(levels.values(), default=0)
    if len(levels) >= 3 and widest <= 2:
        return "tower"
    if underground * 2 > members:
        return "cave"
    if members >= 12:
        return "gate"
    return "house"


def _copy(record, entry, key, convert):
    if key in entry:
        record[key] = convert(entry[key])
    else:
        record.pop(key, None)


def describe(state, record):
    entry = record["entry"]
    names, terrains, levels = {}, {}, {}
    underground = 0
    dark = False
    for room in record["members"]:
        name = str(state.rooms[room].get("name", ""))
        names[name] = names.get(name, 0) + 1
        fields = state.rooms[room]["fields"]
        terrain = str(fields["terrain"][0]) if "terrain" in fields else "FIELD"
        terrains[terrain] = terrains.get(terrain, 0) + 1
        underground += terrain in UNDERGROUND
        level = state.local[room][2]
        levels[level] = levels.get(level, 0) + 1
        dark = dark or ("align" in fields and str(fields["align"][0]) == "EVIL")
    members = len(record["members"])
    record["name"] = str(entry.get("name", most_common(names)))
    record["terrain"] = most_common(terrains)
    lowered = record["name"].lower()
    record["dark"] = dark or "dark" in lowered or "black" in lowered
    record["icon_guess"] = _icon_guess(levels, underground, members)
    found = record.get("found", {})
    record["forest_way"] = False
    forest_entrance(state, record, underground * 2 > members, take_kind(record, ""))
    _copy(record, entry, "model", str)
    _copy(record, entry, "model_height", float)
    _copy(record, entry, "model_scale", float)
    _copy(record, entry, "model_shift", lambda value: (F(float(value[0])), F(float(value[1]))))
    for key in COPIED:
        _copy(record, entry, key, lambda value: value)
    _copy(record, entry, "stairwell_model", str)
    if said_stands(entry):
        record["stands"] = "room"
    else:
        record.pop("stands", None)
    if said_nothing_outside(entry) or door_only(record):
        record["outside"] = "none"
    else:
        record.pop("outside", None)
    if door_only(record):
        record["door_look"] = "garden" if _says("GARDEN_WORDS", _names(state, record["members"])) else "house"
    else:
        record.pop("door_look", None)
    hand_ways = said_ways(entry)
    if hand_ways:
        record["hand_ways"] = hand_ways
    else:
        record.pop("hand_ways", None)
    if "dark" in found:
        record["dark"] = bool(found["dark"])
    if record["icon"] == "dark_tower":
        record["dark"] = True
    elif record["icon"] == "tower" and record["icon_by"] == "hand":
        record["dark"] = False


def legend_placed(record):
    if not door_only(record):
        return
    record["display"] = LEGEND_HOME
    record["display_by"] = "hand"
    if legend_house(record):
        record.pop("outside", None)
        return
    fit = dict(record.get("front_fit", {}))
    fit["size"] = (F(0.0), F(0.0))
    record["front_fit"] = fit
    record["footprint_by"] = "none"
    record["inside"] = True
