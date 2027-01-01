"""What a room is, by itself and beside its neighbours (MapPresentation's room predicates, Settlements' and RoomFacts' that the room
facts read). Each function reads a World (world.py)."""
from __future__ import annotations

import re

from bake.shared import crossing_words, keyed_table, vocab
from bake.shared import words as shared_words
from bake.shared.grid import LEVEL_HEIGHT
from bake.room_rules import model_doors
from bake.room_rules.room_facts import look, sky as sky_mod, words
from bake.room_rules.room_facts.world import is_span, kind_of, prop_rules

SENTENCE = re.compile(r"(?<=[.!?])\s")
SIDES = ("west", "north", "east", "south")
OPPOSITE = {"west": "east", "east": "west", "north": "south", "south": "north", "up": "down", "down": "up"}
WATERY = sky_mod.WATER_TERRAIN
WATER_STILL = tuple(vocab.terrain("water_still"))
WATER_AND_UNDER = tuple(vocab.terrain("water_and_under"))
ROCK_LOOK = ("HILLS", "MOUNTAINS", "TUNNEL", "CAVERN", "WATER", "RAPIDS", "SHALLOW", "UNDERWATER")
SEA_EDGE, OPEN_WATER = "sea_edge", "open_water"
RAILING = "railing"
PARAPET = "parapet"
DECK_FRONTS = ("pier", "jetty", "dock", "landing", "vessel")
INLAID_LOOKS = ("inlay", "rockdoor")
LAID_STONE = (*look.STONE_FLOORS, "broken")
BARE_FLOORS = ("", "rock")
ROAD_WIDTH = {"trail": 1.6, "dirt": 3.6, "gravel": 2.8, "paved": 3.8}
TRAIL = {"classification": "trail", "style": "trail", "width": 1.6}
CLIMB_RISE = 0.75
SHOP_TRADES = (("WEAPON_SHOP", "weapon shop"), ("ARMOUR_SHOP", "armour shop"), ("FOOD_SHOP", "food shop"), ("PET_SHOP", "pet shop"))
SHOP_FLAGS = ("SHOP", "WEAPON_SHOP", "ARMOUR_SHOP", "FOOD_SHOP", "PET_SHOP")
GUILD_KINDS = (("MAGE_GUILD", "mage"), ("CLERIC_GUILD", "cleric"), ("WARRIOR_GUILD", "warrior"), ("RANGER_GUILD", "ranger"), ("SCOUT_GUILD", "scout"))
GUILD_HINTS = (("scout", "GUILD_SCOUT"), ("mage", "GUILD_MAGE"), ("ranger", "GUILD_RANGER"), ("cleric", "GUILD_CLERIC"), ("warrior", "GUILD_WARRIOR"))
WALL_TOP_WORDS = ("city wall", "town wall", "battlement", "battlements", "rampart", "ramparts", "parapet", "parapets", "wall walk", "wall-walk")
EARTH_WALL_REGIONS = ("lorien",)
EARTH_WALL_WORDS = ("wall", "walls", "bulwark", "bulwarks")
RAIL_WORDS = ("balcony", "balconies", "balustrade", "balustrades", "railing", "railings")
RAIL_OWN_WORDS = ("iron", "steel", "bronze", "wood", "wooden", "oak")
WATCH_WORDS = ("outlook", "lookout", "look-out", "watchtower", "watch-tower", "watch post", "watchpost")
WATCH_TIMBER = ("timber", "timbers", "log", "logs", "plank", "planks", "wooden", "boards", "thatch", "thatched", "poles", "posts", "hides")
WATCH_CLOSED = ("window", "windows", "crenellations", "crenellated", "battlement", "battlements", "stone walls", "walls of stone", "enclosed",
                "tree", "branches", "leaves", "crumbled")
ABOVE_BATTLEMENTS = re.compile(r"\babove\s+(?:the\s+)?(?:\w+\s+)?battlements?\b", re.I)
PLACE_STEPS = 6
REGION_STEPS = 6
SMIAL_REGIONS = ("shire",)
SMALL_HOUSE = 3
OPEN_PLACE_NAMES = ("balcony", "terrace", "terrasse", "patio", "battlements", "battlement", "rampart", "ramparts", "rooftop", "rooftops", "roof",
                    "roofs", "tower-roof", "top of", "atop", "platform", "veranda", "porch", "portico", "ledge", "garden", "gardens", "park", "lawn",
                    "orchard", "grove", "beach", "overlook", "lookout", "look-out", "gazebo", "deck", "promenade", "pavilion")
ROOFLESS_BUILDING_NAMES = ("hut", "huts", "house", "houses", "home", "cottage", "cabin", "shack", "shed", "hovel", "barn", "stable", "stables",
                           "storeroom", "store room", "storage", "building", "farmhouse", "watchtower", "watchroom", "watch room", "guardroom",
                           "guard room", "tower", "shelter", "cellar", "quarters", "inn", "tavern", "shop", "chapel", "temple", "mill", "smithy", "workshop")
ROOFLESS_OPEN_NAMES = ("top", "under", "beneath", "below", "above", "before", "outside", "in front of", "yard", "courtyard", "path to", "path towards", "trail to",
                       "trail towards", "lane to", "lane towards")
ENCLOSURE_NAMES = ("pen", "pens", "corral", "corrals", "stall", "stalls", "sty", "pigsty", "kennel", "kennels")
BESIDE_NAMES = ("by", "beside", "near", "behind", "path", "trail")
WOOD_TERRAINS = ("FOREST", "BRUSH")
OPEN_TERRAINS = ("FIELD", "HILLS", "ROAD")
EXIT_FLAG_WORDS = (("CLIMB", "climb"), ("RANDOM", "random"), ("SPECIAL", "special"), ("FLOW", "flow"), ("NO_FLEE", "noflee"),
                   ("DAMAGE", "damage"), ("FALL", "fall"), ("GUARDED", "guarded"), ("UNMAPPED", "unmapped"))
DOOR_FLAG_WORDS = (("HIDDEN", "hidden"), ("NEED_KEY", "needkey"), ("NO_BLOCK", "noblock"), ("NO_BREAK", "nobreak"), ("NO_PICK", "nopick"),
                   ("NO_BASH", "nobash"), ("DELAYED", "delayed"), ("ACTION", "action"), ("CALLABLE", "callable"), ("KNOCKABLE", "knockable"),
                   ("MAGIC", "magic"))


def terrain(w, rid, fallback=""):
    return w.catalogue.field(rid, "terrain", fallback)


def water_terrain(w, rid):
    return w.floors.water_terrain(rid)


def text(w, rid):
    return words.joined(w.catalogue, rid)


def visible_exit(entry):
    return "EXIT" in (entry or {}).get("flags", ())


def way_unknown(catalogue, rid, direction):
    return catalogue.discovery is not None and catalogue.discovery.way_unknown(catalogue, rid, direction)


def secret_door(entry):
    return "HIDDEN" in entry.get("door_flags", ())


SEAMLESS_DOOR = ("NO_BLOCK", "NO_BREAK", "NO_PICK")
SECRET_MARK = "\u25c7 "


def door_flags_both(entry):
    return entry.get("flags_both", entry.get("door_flags", ()))


def seamless_door(entry):
    flags = door_flags_both(entry)
    return all(flag in flags for flag in SEAMLESS_DOOR)


def delayed_door(entry):
    return "DELAYED" in door_flags_both(entry)


def named_door(w, rid, direction, entry):
    if not entry or str(entry.get("door_name", "")):
        return entry
    source = name_from(w, rid, direction)
    if not source:
        return entry
    return dict(entry, door_name=str(w.catalogue.exits_of(source[0])[source[1]]["door_name"]), name_from=source)


def door_label(entry):
    name = str(entry.get("door_name", ""))
    return SECRET_MARK + name if name and secret_door(entry) else name


def shifting_exit(entry):
    flags = entry.get("flags", ())
    return "RANDOM" in flags or "SPECIAL" in flags


def is_indoor(w, rid):
    return w.sky.indoor(rid)


def built_room(w, rid):
    return terrain(w, rid) in ("CITY", "INDOORS") or is_indoor(w, rid)


def walled_in(w, rid):
    return terrain(w, rid) in ("TUNNEL", "CAVERN") or is_indoor(w, rid)


def natural_city(w, rid):
    if terrain(w, rid) != "CITY":
        return False
    name = w.catalogue.name(rid)
    if not words.rx("map_presentation.NATURAL_CITY_NAME").search(name):
        return False
    said = w.catalogue.field(rid, "description")
    return words.rx("map_presentation.NATURAL_CITY_WORDS").search(said) is not None \
        and words.rx("map_presentation.BUILT_CITY_WORDS").search(name + ". " + said) is None


def roofed_city(w, rid):
    return w.sky.roofed_words(rid)


def many_buildings(w, rid):
    return words.rx("map_presentation.BUILDINGS").search(words.room_words(w.catalogue, rid)["description"]) is not None


def street_like(w, rid):
    return words.rx("map_presentation.STREET_NAME").search(words.room_words(w.catalogue, rid)["name"]) is not None or many_buildings(w, rid)


def over_lava(w, rid):
    return words.rx("map_presentation.LAVA").search(text(w, rid)) is not None


def over_water(w, rid):
    if water_terrain(w, rid) in WATERY:
        return True
    if any(water_terrain(w, n) in WATERY for side in range(4) for n in w.layout.beside(rid, side)):
        return True
    return is_bridge(w, rid) and crossing_words.crosses_water(words.room_words(w.catalogue, rid)["description"])


def water_kind(w, rid):
    t = water_terrain(w, rid)
    return "swim" if t in vocab.terrain("open_water") else "dive" if t == "UNDERWATER" else ""


def water_kinds(w, rid):
    result = [0.0, 0.0, 0.0, 0.0]
    for side in range(4):
        for n in w.layout.beside(rid, side):
            kind = {"SHALLOW": 1.0, "WATER": 2.0, "RAPIDS": 2.0, "UNDERWATER": 3.0}.get(water_terrain(w, n), 0.0)
            if kind == 2.0 or (kind > 0.0 and result[side] == 0.0):
                result[side] = kind
    return result


def side_kind(patch, side):
    kinds = patch.get("side_kinds", {})
    if not isinstance(kinds, dict) or not isinstance(kinds.get(SIDES[side]), dict):
        return ""
    return str(kinds[SIDES[side]].get("kind", ""))


def hand_rail(patch, side):
    """The balustrade a hand set on `side` of a room (its `side_kinds` railing: the wall kits' `rail` its `make` names), "" for none."""
    if side_kind(patch, side) != RAILING:
        return ""
    return str(patch["side_kinds"][SIDES[side]].get("make", ""))


def hand_parapet(patch, side):
    return side_kind(patch, side) == PARAPET and patch["side_kinds"][SIDES[side]].get("height") == "low"


def sea_edge(w, rid, side):
    return side_kind(w.resolve(rid), side) == SEA_EDGE


def sea_cliff(w, rid, side):
    kinds = w.resolve(rid).get("side_kinds", {})
    if not isinstance(kinds, dict) or not isinstance(kinds.get(SIDES[side]), dict):
        return False
    entry = kinds[SIDES[side]]
    return str(entry.get("kind", "")) == SEA_EDGE and bool(entry.get("cliff", False))


def inlaid_door(patch, side):
    looks = patch.get("door_looks", {})
    return isinstance(looks, dict) and str(looks.get(SIDES[side], "")) in INLAID_LOOKS


def water_edges(w, rid, with_overlay=True):
    result = [0.0, 0.0, 0.0, 0.0]
    wet = with_overlay and (water_terrain(w, rid) in WATER_STILL or bool(waterfront_deck(w, rid)))
    for side in range(4):
        beside = w.layout.beside(rid, side)
        if any(water_terrain(w, n) in WATER_AND_UNDER for n in beside):
            result[side] = 1.0
        if wet and result[side] == 0.0 and not beside and (sea_edge(w, rid, side) or side_kind(w.resolve(rid), side) == OPEN_WATER):
            result[side] = 1.0
    return result


def waterfront(w, rid):
    front = w.resolve(rid).get("waterfront", {})
    return front if isinstance(front, dict) else {}


def spanned(w, rid):
    return any(is_span(kind_of(prop)) for prop in w.room_props(rid))


def waterfront_deck(w, rid):
    front = waterfront(w, rid)
    if str(front.get("kind", "")) not in DECK_FRONTS or terrain(w, rid) == "UNDERWATER" or is_indoor(w, rid):
        return {}
    return front


def wharf(w, rid):
    front = waterfront(w, rid)
    return str(front.get("kind", "")) == "quay" and str(front.get("deck", "")) == "planks" and water_terrain(w, rid) not in WATERY \
        and not is_indoor(w, rid)


def inside_landing(w, rid):
    front = waterfront(w, rid)
    if not front or water_terrain(w, rid) in WATERY or not is_indoor(w, rid):
        return {}
    water = front.get("water_sides", [])
    side = -1
    for at in range(4):
        if SIDES[at] not in water:
            continue
        if side < 0:
            side = at
        for target in w.catalogue.targets(rid, SIDES[at]):
            if water_terrain(w, target) in WATERY:
                return {"side": at, "deck": str(front.get("deck", "planks"))}
    return {} if side < 0 else {"side": side, "deck": str(front.get("deck", "planks"))}


def wall_top_under(w, rid):
    if terrain(w, rid) != "CITY" or not words.names_word(text(w, rid).lower(), WALL_TOP_WORDS):
        return []
    if is_indoor(w, rid) or w.encloses(rid):
        return []
    layout = w.layout
    under = layout.under(rid)
    found = [o for o in under if w.catalogue.drawn(o)]
    own = layout.floor(rid)
    found.extend(o for o, f in layout.level(rid) if w.catalogue.drawn(o) and float(f) < own - 0.01)
    if found or under:
        return found
    lower = far_end(w, rid, "down")
    if not lower or far_end(w, lower, "up") != rid or not w.catalogue.drawn(lower) or not w.encloses(lower):
        return []
    x, y, z = layout.cell_of(rid)
    if layout.cell_of(lower) != (x, y, z - 2) or layout.frame_of(lower) != layout.frame_of(rid):
        return []
    if any(layout.of(rid).get(field) != layout.of(lower).get(field) for field in ("centre", "size")):
        return []
    return [lower] if layout.way(rid, "down")["kind"] == "ladder" else []


def wall_top(w, rid):
    return bool(wall_top_under(w, rid))


def place_room(w, rid):
    seen, ring = {rid}, [rid]
    for _ in range(PLACE_STEPS + 1):
        nxt = []
        for room in ring:
            if w.overlay.region_of(w.catalogue, room):
                return room
            for direction in w.catalogue.rooms[room]["exits"]:
                for target in w.catalogue.targets(room, direction):
                    if target not in seen:
                        seen.add(target)
                        nxt.append(target)
        ring = nxt
    return ""


def earth_wall_top(w, rid):
    if terrain(w, rid) != "CITY":
        return False
    height = w.layout.cell_of(rid)[2] * LEVEL_HEIGHT + w.layout.floor(rid)
    if height <= 0.01 or height > LEVEL_HEIGHT + 0.01:
        return False
    if not words.names_word(text(w, rid).lower(), EARTH_WALL_WORDS):
        return False
    place = place_room(w, rid)
    if not place or w.overlay.region_of(w.catalogue, place) not in EARTH_WALL_REGIONS:
        return False
    return not is_indoor(w, rid) and not w.encloses(rid)


def railed(w, rid):
    if is_indoor(w, rid) or w.encloses(rid):
        return False
    said = [part for part in SENTENCE.split(text(w, rid).lower()) if words.names_word(part, RAIL_WORDS)]
    return bool(said) and not any(words.names_word(part, RAIL_OWN_WORDS) for part in said)


def watch_platform(w, rid):
    if terrain(w, rid) != "INDOORS":
        return False
    said = text(w, rid).lower()
    closed_check = ABOVE_BATTLEMENTS.sub("", said)
    if not words.names_word(said, WATCH_WORDS) or not words.names_word(said, WATCH_TIMBER) or words.names_word(closed_check, WATCH_CLOSED):
        return False
    return w.sky.look_sky(rid) == sky_mod.OPEN and not w.catalogue.undrawn(rid)


def stands_aloft(w, rid):
    if is_indoor(w, rid) and w.sky.look_sky(rid) != sky_mod.OPEN:
        return False
    if spanned(w, rid):
        return False
    return w.up_a_tree(rid)


def roofless_building(w, rid):
    if terrain(w, rid) != "INDOORS":
        return False
    if w.catalogue.undrawn(rid) or is_indoor(w, rid) or stands_aloft(w, rid):
        return False
    name = words.room_words(w.catalogue, rid)["name"].lower()
    return (words.names_word(name, ROOFLESS_BUILDING_NAMES) or enclosure_name(name)) and not words.names_word(name, OPEN_PLACE_NAMES) \
        and not words.names_word(name, ROOFLESS_OPEN_NAMES)


def enclosure_name(name):
    return words.names_word(name, ENCLOSURE_NAMES) and not words.names_word(name, BESIDE_NAMES) and not words.names_word(name, ROOFLESS_OPEN_NAMES)


def walled_building(w, rid):
    return is_indoor(w, rid) or roofless_building(w, rid) or bool(look.hand_kit(w.overlay.data["rooms"].get(rid)))


def stated_kind(w, rid):
    t = terrain(w, rid, "FIELD")
    if is_indoor(w, rid):
        return "rock" if look.hollow_room(w, rid) else "stone"
    return "stone" if t in ("CITY", "INDOORS") else "rock" if t in ROCK_LOOK else "hedge"


def closed_kind(w, rid):
    return stated_kind(w, rid) if walled_building(w, rid) else "none"


def stated_boundary(w, rid, side):
    if SIDES[side] in (w.resolve(rid).get("boundaries") or {}):
        return True
    back = SIDES[(side + 2) % 4]
    return any(back in (w.resolve(n).get("boundaries") or {}) for n in w.layout.beside(rid, side))


def climb_side(w, rid, side):
    entry = w.catalogue.exits_of(rid).get(SIDES[side], {})
    if visible_exit(entry) and "CLIMB" in entry.get("flags", ()):
        return True
    back = SIDES[(side + 2) % 4]
    for n in w.layout.beside(rid, side):
        other = w.catalogue.exits_of(n).get(back, {})
        if visible_exit(other) and rid in other.get("outgoing", ()) and "CLIMB" in other.get("flags", ()):
            return True
    return False


def in_rock(w, rid):
    if look.hollow_room(w, rid):
        return True
    entry = w.overlay.rooms().get(rid)
    return isinstance(entry, dict) and (str(entry.get("masonry", "")) in ("natural", "hewn") or terrain(w, rid) == "INDOORS"
                                        and isinstance(entry.get("materials"), dict) and str(entry["materials"].get("family", "")) == "natural")


def cave_masonry(w, rid, side, across=None):
    if in_rock(w, rid):
        return str(w.resolve(rid).get("masonry", "natural"))
    if natural_city(w, rid):
        return "natural"
    for n in (across if across is not None else w.layout.beside(rid, side)):
        if in_rock(w, n):
            return str(w.resolve(n).get("masonry", "natural"))
        if natural_city(w, n):
            return "natural"
    return ""


def biome_density(w, rid, own_terrain):
    count = 0
    for cell in w.layout.around(rid):
        for n in cell:
            if terrain(w, n) == own_terrain:
                count += 1
                break
    return count / 8.0


def mark_rooms(w, rid):
    found = {rid: True}
    for direction in w.catalogue.rooms[rid]["exits"]:
        for to in w.catalogue.targets(rid, direction):
            found[to] = True
    for side in range(4):
        for n in w.layout.beside(rid, side):
            found[n] = True
    for n in w.layout.incoming(rid):
        found[n] = True
    return list(found)


def path_rooms(w, rid):
    found = []
    for record in w.layout.paths_touching(rid):
        for room in (record["from"], record["to"], record["pivot"]):
            if room and room not in found:
                found.append(room)
    return found


def stands_on_laid_stone(w, rid):
    materials = w.resolve(rid).get("materials")
    return isinstance(materials, dict) and str(materials.get("floor", "")) in LAID_STONE and w.sky.look_sky(rid) != sky_mod.OPEN


def bare_rock_without_tracks(w, rid):
    materials = w.resolve(rid).get("materials")
    floor = str((materials or {}).get("floor", "")) if isinstance(materials, dict) else ""
    return floor in BARE_FLOORS and w.sky.look_sky(rid) != sky_mod.OPEN and words.rx("map_presentation.CART_TRACK_WORDS").search(text(w, rid)) is None


def way_style(w, rid, direction):
    patch = w.resolve(rid)
    said = (patch.get("trodden") or {}).get(direction, patch.get("road_style"))
    if said is not None:
        return str(said)
    own = w.floors.terrain_of(rid)
    if own in ("CITY", "INDOORS") or stands_on_laid_stone(w, rid):
        return "paved"
    if own in ("HILLS", "MOUNTAINS", "TUNNEL", "CAVERN"):
        return "gravel"
    if own == "ROAD":
        return "trail" if bare_rock_without_tracks(w, rid) else "dirt"
    return "trail"


def road(w, rid, direction):
    entry = w.catalogue.rooms[rid]["exits"].get(direction, {})
    if not visible_exit(entry):
        return {}
    own = w.floors.terrain_of(rid)
    road_to_road = any(t in w.catalogue.rooms and own == "ROAD" and w.catalogue.field(t, "terrain") == "ROAD" for t in entry["outgoing"])
    if not road_to_road and "ROAD" not in entry["flags"] and direction not in (w.resolve(rid).get("trodden") or {}):
        return {}
    style = way_style(w, rid, direction)
    return {"classification": "road" if own == "ROAD" else "trail", "style": style, "width": float(ROAD_WIDTH[style])}


def path_arms(w, rid):
    arms = []
    for record in w.layout.paths_touching(rid):
        crossings = record["crossings"]
        if record["river"] or record["kind"] == "UNDER" or not crossings:
            continue
        course = {"from": record["from"], "to": record["to"], "dir": record["dir"]}
        if rid == record["from"]:
            add_path_arm(w, arms, rid, crossings[0][2], crossings[0], record, True, course, True)
        if rid == record["to"]:
            back = next((r for r in w.layout.paths_touching(rid) if r["from"] == rid and r["dir"] == SIDES[record["enter_side"]]), None) \
                if 0 <= record["enter_side"] < 4 else None
            add_path_arm(w, arms, rid, record["enter_side"], crossings[-1], record, back is record, course, False)
        if rid == record["pivot"]:
            at = w.layout.cell_of(rid)
            for index in range(1, len(crossings)):
                crossing = crossings[index]
                if (crossing[0], crossing[1]) != (at[0], at[1]):
                    continue
                before = crossings[index - 1]
                add_path_arm(w, arms, rid, (before[2] + 2) % 4, before, record, False, course, False)
                add_path_arm(w, arms, rid, crossing[2], crossing, record, False, course, False)
    return arms


def add_path_arm(w, arms, rid, side, crossing, record, own, course, leaving):
    if side < 0:
        return
    arm = dict(TRAIL)
    arm["edge_width"] = arm["width"]
    arm["partner_style"] = arm["style"]
    arm["offset"] = w.layout.offset_on(rid, side, crossing, float(arm["width"]))
    arm["path"] = record["kind"]
    arm["own"] = own
    arms.append({"dir": SIDES[side], "arm": arm, "course": course, "leaving": leaving})


def roads(w, rid):
    result = {}
    c = w.catalogue
    for side in range(4):
        direction = SIDES[side]
        if way_unknown(c, rid, direction):
            continue
        own = road(w, rid, direction)
        entry = c.exits_of(rid).get(direction, {})
        back = SIDES[(side + 2) % 4]
        for n in w.layout.beside(rid, side):
            reverse = c.exits_of(n).get(back, {})
            if not ((n in entry.get("outgoing", ()) and visible_exit(entry)) or (rid in reverse.get("outgoing", ()) and visible_exit(reverse))):
                continue
            other = road(w, n, back)
            if not own and other:
                own = dict(other)
            if own and other:
                own["edge_width"] = (float(own["width"]) + float(other["width"])) / 2
                own["partner_style"] = other["style"]
        if own:
            own.setdefault("edge_width", own["width"])
            own.setdefault("partner_style", own["style"])
            result[direction] = own
    return result


def guild_kind(w, rid):
    mobflags = w.catalogue.rooms[rid]["fields"].get("mobflag", [])
    for flag, kind in GUILD_KINDS:
        if flag in mobflags:
            return kind
    if "GUILD" not in mobflags:
        return ""
    texts = [words.room_words(w.catalogue, rid)["name"]] + [words.normalize(line) for line in w.catalogue.field(rid, "contents").split("\n")]
    for kind, key in GUILD_HINTS:
        hint = words.rx("map_presentation." + key)
        for one in texts:
            if hint.search(one):
                return kind
    return "guild"


def services(w, rid):
    fields = w.catalogue.rooms[rid]["fields"]
    mobflags, loadflags = fields.get("mobflag", []), fields.get("loadflag", [])
    found = [name for flag, name in SHOP_TRADES if flag in mobflags]
    if "SHOP" in mobflags and not found:
        found.append("shop")
    guild = guild_kind(w, rid)
    if guild:
        found.append("guild" if guild == "guild" else guild + " guild")
    if "RENT" in mobflags:
        found.append("inn")
    if "STABLE" in loadflags:
        found.append("stable")
    if "MAIL" in loadflags:
        found.append("post")
    return found


def keeper_roles(w, rid):
    mobflags = w.catalogue.rooms[rid]["fields"].get("mobflag", [])
    roles = []
    if any(flag in mobflags for flag in SHOP_FLAGS):
        roles.append("shopkeeper")
    if guild_kind(w, rid):
        roles.append("guildmaster")
    if "RENT" in mobflags:
        roles.append("innkeeper")
    return roles


def nearest_named(w, rooms, reading):
    c = w.catalogue
    seen, ring = set(), []
    for rid in rooms:
        if rid in c.rooms and rid not in seen:
            seen.add(rid)
            ring.append(rid)
    for _ in range(REGION_STEPS + 1):
        named = {}
        for room in ring:
            word = reading(room)
            if word:
                named[word] = named.get(word, 0) + 1
        if named:
            best = ""
            for word in named:
                if not best or named[word] > named[best]:
                    best = word
            return best
        nxt = []
        for room in ring:
            for direction in c.exits_of(room):
                for target in c.targets(room, direction):
                    if target not in seen:
                        seen.add(target)
                        nxt.append(target)
        ring = nxt
        if not ring:
            break
    return ""


def region_around(w, rooms):
    if len(rooms) == 1:
        return w.facts.of("region_around", rooms[0], lambda: region_near(w, rooms))
    return region_near(w, rooms)


def region_near(w, rooms):
    return nearest_named(w, rooms, lambda room: w.overlay.region_of(w.catalogue, room))


def house_inside(w, rooms):
    return any(bool(w.resolve(rid).get("house_inside", False)) for rid in rooms)


def is_home(w, rooms):
    named = any(rid in w.catalogue.rooms and shared_words.home_named(w.catalogue.name(rid)) for rid in rooms)
    return named and region_around(w, rooms) not in SMIAL_REGIONS


def named_a_built_house(w, rooms):
    return any(str(w.resolve(rid).get("house_model", "")).startswith(model_doors.PLANS) for rid in rooms)


def is_smial(w, rooms):
    if region_around(w, rooms) not in SMIAL_REGIONS:
        return False
    said = "".join(" " + text(w, rid) for rid in rooms if rid in w.catalogue.rooms)
    inn = any(rid in w.catalogue.rooms and words.rx("smial.INN_WORDS").search(w.catalogue.name(rid).lower()) for rid in rooms)
    dug = words.rx("smial.ROUND_WORDS").sub("", said) if inn else said
    if words.rx("smial.HOLE_WORDS").search(dug):
        return True
    if words.rx("smial.HOUSE_WORDS").search(said) or named_a_built_house(w, rooms):
        return False
    return len(rooms) <= SMALL_HOUSE


def sea_words(name, said):
    if words.rx("sea_level.INLAND_NAMES").search(name):
        return -1
    both = name + " " + said
    if words.rx("sea_level.SEA_WORDS").search(both):
        return 1
    if words.rx("sea_level.INLAND_WORDS").search(both):
        return -1
    return 1 if words.rx("sea_level.WAVE_WORDS").search(both) else 0


def sea_sides(resolved):
    found = []
    front = resolved.get("waterfront")
    if isinstance(front, dict):
        for side in front.get("water_sides", []):
            if str(side) in SIDES and str(side) not in found:
                found.append(str(side))
    kinds = resolved.get("side_kinds")
    if isinstance(kinds, dict):
        for side, kind in kinds.items():
            if isinstance(kind, dict) and str(kind.get("kind", "")) == SEA_EDGE and str(side) in SIDES and str(side) not in found:
                found.append(str(side))
    return found


def open_water(w, rid):
    if water_terrain(w, rid) not in WATER_STILL:
        return False
    if w.sky.sky(rid) != sky_mod.OPEN:
        return False
    verdict = sea_words(w.catalogue.name(rid), w.catalogue.field(rid, "description"))
    if verdict != 0:
        return verdict > 0
    for side in ("north", "east", "south", "west"):
        for other in w.catalogue.targets(rid, side):
            if sea_sides(w.resolve(other)):
                return True
    return False


def says_canopy(w, rid):
    said = text(w, rid)
    return words.rx("ground_canopy.CANOPY_WORDS").search(said) is not None and words.rx("ground_canopy.TREE_WORDS").search(said) is not None


def gnarled(w, rid):
    return words.rx("ground_canopy.GNARLED_WORDS").search(text(w, rid)) is not None


def one_tree(w, rid):
    return words.rx("ground_canopy.ONE_TREE_NAME").search(words.room_words(w.catalogue, rid)["name"]) is not None


def tree_model(w, rid):
    from bake.room_rules import aloft_tree
    frame = w.layout.frame_of(rid)
    if frame == w.layout.WORLD:
        aloft = aloft_tree.found_aloft()
    elif stands_aloft(w, rid):
        aloft = frozenset(str(r) for r in w.layout.frame_rooms(frame) if stands_aloft(w, r))
    else:
        return ""
    if rid not in aloft:
        return ""
    return aloft_tree.tree_model(rid, aloft, lambda r: w.layout.cell_of(r) if w.layout.frame_of(r) == frame else None,
                                 lambda r: w.catalogue.field(r, "area"))


def tree_platform(w, rid):
    from bake.room_rules import aloft_tree
    return aloft_tree.platform_of(tree_model(w, rid))


def trunk_rooms(w):
    c = w.catalogue
    out = {}
    for rid in c.rooms:
        cell = w.layout.cell_of(rid)
        exits = {d: c.targets(rid, d) for d in c.rooms[rid]["exits"]}
        out[rid] = (c.name(rid), c.field(rid, "description"), exits, (cell[0], cell[1]))
    return out


def trunk_of(w, rid):
    from bake.room_rules import trunks
    from bake.room_rules.room_facts import reads
    kept = w.catalogue.__dict__.setdefault("_trunks", {})
    if id(w.layout) not in kept:
        kept[id(w.layout)] = reads.unread(lambda: trunks.trunks_of(trunk_rooms(w)))
    trunk = kept[id(w.layout)].get(rid)
    if trunk is None:
        return None
    for member in trunk.members:
        w.catalogue.name(member)
        w.layout.cell_of(member)
        reads.touch_all(t for d in w.catalogue.rooms[member]["exits"] for t in w.catalogue.targets(member, d))
    return trunk


def trunk_space(w, frame):
    rooms = [rid for rid in w.layout.frame_rooms(frame) if rid in w.catalogue.rooms] if frame != w.layout.WORLD else []
    return bool(rooms) and all(trunk_of(w, rid) is not None and w.sky.sky(rid) != "open" for rid in rooms)


def in_trunk_space(w, rid):
    return trunk_of(w, rid) is not None and trunk_space(w, w.layout.frame_of(rid))


def trunk_outside(w, rid):
    from bake.room_rules import trunk_outside as outside
    trunk = trunk_of(w, rid)
    if trunk is None:
        return {}
    exits = lambda r: {d: w.catalogue.targets(r, d) for d in w.catalogue.rooms[r]["exits"]}
    return outside.outside(trunk, rid, w.layout.cell_of, exits, w.layout.scale_of)


def is_bridge(w, rid):
    return spanned(w, rid) or bool(waterfront_deck(w, rid))


def water_under(w, rid):
    river = str(w.layout.land(rid)["river_under"])
    if river:
        return river
    return next((other for other in w.layout.under(rid) if water_terrain(w, other) in WATER_AND_UNDER), "")


def canopy(w, rid):
    t = terrain(w, rid)
    if t not in WOOD_TERRAINS and t not in OPEN_TERRAINS:
        return ""
    if w.layout.frame_of(rid) != w.layout.WORLD:
        return ""
    if float(w.resolve(rid).get("canopy", 0.0)) > 0.0:
        return ""
    if is_indoor(w, rid) or w.sky.look_sky(rid) != sky_mod.OPEN:
        return ""
    if stands_aloft(w, rid) or is_bridge(w, rid):
        return ""
    worded = says_canopy(w, rid)
    if t in OPEN_TERRAINS:
        return "lone" if worded else ""
    sunless = w.catalogue.field(rid, "sundeath") == "NO_SUNDEATH"
    if worded or (sunless and w.catalogue.field(rid, "light") == "DARK"):
        return "closed"
    return "shaded" if sunless else ""


def ceiling_only(description):
    said = words.normalize(description)
    overhead = words.rx("prop_wall_art.CEILING_ART")
    if not overhead.search(said):
        return False
    walls = keyed_table.value(prop_rules()["rules"], "mural-desc", "description")
    return walls is None or words.compiled(walls).search(overhead.sub(" ", said)) is None


def flag_words(entry):
    flags = entry.get("flags", [])
    found = [word for flag, word in EXIT_FLAG_WORDS if flag in flags]
    if "DOOR" in flags:
        found.extend(word for flag, word in DOOR_FLAG_WORDS if flag in entry.get("door_flags", []))
    return found


def exit_manner(entry):
    flags = entry.get("flags", [])
    if "EXIT" not in flags:
        return ""
    climb = "CLIMB" in flags
    if "FALL" in flags:
        return "climb, may fall" if climb else "fall"
    if "DAMAGE" in flags:
        return "climb, hurts" if climb else "hurts"
    return "climb" if climb else ""




def name_from(w, rid, direction):
    entry = w.catalogue.exits_of(rid).get(direction, {})
    if str(entry.get("door_name", "")):
        return []
    back = OPPOSITE[direction]
    for target in entry.get("outgoing", ()):
        if target not in w.catalogue.rooms:
            continue
        reverse = w.catalogue.exits_of(target).get(back, {})
        if rid in reverse.get("outgoing", ()) and str(reverse.get("door_name", "")):
            return [target, back]
    return []


def door_name(w, rid, direction):
    source = name_from(w, rid, direction)
    if source:
        return str(w.catalogue.exits_of(source[0])[source[1]]["door_name"])
    return str(w.catalogue.exits_of(rid).get(direction, {}).get("door_name", ""))



def one_way(w, rid, direction, target):
    return rid not in w.catalogue.targets(target, OPPOSITE[direction])


def back_unmapped(w, direction, target):
    back = OPPOSITE.get(direction, "")
    if not back or target not in w.catalogue.rooms:
        return False
    return visible_exit(w.catalogue.rooms[target]["exits"].get(back, {})) and not w.catalogue.targets(target, back)


def says_one_way(w, rid, direction, target):
    return one_way(w, rid, direction, target) and not back_unmapped(w, direction, target) \
        and not shifting_exit(w.catalogue.rooms[rid]["exits"].get(direction, {})) and not w.maze.is_maze(rid)


def target_rank(w, rid, direction, target):
    rank = 0 if w.catalogue.deathtrap(target) else 4
    if not one_way(w, rid, direction, target):
        rank += 2
    if w.layout.step(rid, direction, target).get("adjacent", False):
        rank += 1
    return rank


def ranked_targets(w, rid, direction):
    ranked = w.catalogue.targets(rid, direction)
    if len(ranked) < 2:
        return ranked
    ranks = {t: target_rank(w, rid, direction, t) for t in ranked}
    order = {t: i for i, t in enumerate(ranked)}
    return sorted(ranked, key=lambda t: (-ranks[t], order[t]))


def step_tied(w, rid, direction):
    ranked = ranked_targets(w, rid, direction)
    return len(ranked) > 1 and target_rank(w, rid, direction, ranked[0]) == target_rank(w, rid, direction, ranked[1])


def climb_way(w, rid, direction):
    if direction in ("up", "down"):
        return direction
    ranked = [] if way_unknown(w.catalogue, rid, direction) else ranked_targets(w, rid, direction)
    if not ranked:
        return ""
    rise = float(w.layout.step(rid, direction, ranked[0]).get("rise", 0.0))
    return "up" if rise >= CLIMB_RISE else "down" if rise <= -CLIMB_RISE else ""


def rides_into_noride(w, rid, taken):
    return w.catalogue.field(rid, "ridable") == "RIDABLE" and w.catalogue.field(taken, "ridable") == "NOT_RIDABLE"


def far_end(w, rid, direction):
    found = w.catalogue.entry_targets(w.catalogue.exits_of(rid).get(direction, {}))
    if len(found) > 1:
        back = OPPOSITE.get(direction, "")
        for target in found:
            if back and rid in w.catalogue.targets(target, back):
                return target
    return found[0] if found else ""
