"""A room's look: the layers' patches of its terrain, region and room merged, and the decided half of the resolve (RoomLook.resolve():
masonry by MasonryRule and ComplexRule, the street floor by MaterialRule, the builders' culture, the wall kit by WallKitRule).

A house's inside whose own words say nothing of its walls takes them from its read row (the room field `house_words`: the outside room
that says it and the quote), outside_walls(); its roof the same way, kit_house.roof_state()."""
from __future__ import annotations

import copy

from bake.room_rules import wall_kits
from bake.shared import vocab
from bake.room_rules.room_facts import overlay as overlay_mod, sky as sky_mod, trees, words

MASONRY = ("natural", "worked", "hewn")
FAMILY_OF_WALLS = {"dressed_stone": "worked", "rough_stone": "worked", "hewn_rock": "worked", "living_rock": "natural", "marble": "worked",
                   "brick": "worked"}
UNCUT_SAID_WALLS = {"earth": "natural", "living_rock": "natural", "rough_stone": "worked"}
OWN_WORDS = ("stated", "desc")
DENIES_WALLS = {"timber": ("stone", "earth"), "dressed_stone": ("wood", "earth"), "brick": ("wood", "earth")}
CULTURE_MASONRY = {"dwarven": "worked", "numenorean": "worked", "elven": "worked", "orcish": "natural", "trollish": "natural"}
TIMBER, ROUGH, EARTH, CANVAS, LEATHER = "timber", "rough", "earth", "canvas", "leather"
LOGS = "logs"
LOOK_OF_WALLS = {"timber": TIMBER, "living_wood": TIMBER, "rough_stone": ROUGH, "earth": EARTH}
TONE_TINTS = {"pale": (1.12, 1.10, 1.06), "dark": (0.98, 1.0, 1.05), "grey": (0.98, 1.0, 1.03), "green": (0.95, 1.04, 0.97),
              "red": (1.10, 0.99, 0.94), "warm": (1.06, 1.01, 0.94)}
KIND_TINTS = {"marble": (1.16, 1.15, 1.12), "brick": (1.12, 0.98, 0.90), "wattle": (1.14, 1.11, 1.02)}
CULTURE_TINTS = {"elven": (1.06, 1.06, 1.04)}
WHITE = (1.0, 1.0, 1.0)
STONE_FLOORS = ("flagstones", "cobbles", "tiles", "marble")
BUILT_FLOORS = STONE_FLOORS + ("planks", "rushes", "broken")
STREET_WORDS = ("earth", "sand", "gravel", "cobbles", "broken")
STREET_COLOURS = {"earth": "7d705b", "sand": "9c957e", "gravel": "8e8a80"}
STREET_ROADS = {"earth": "dirt", "sand": "gravel", "gravel": "gravel"}
TIMBER_CULTURES = ("dunlending",)

COMPLEX, NATURAL, OWN = "complex", "natural", "own"
WALLED = vocab.terrain("walled")
UNCUT_WALLS = ("living_rock", "earth")
OTHER_WALLS = ("timber", "living_wood", "wattle", "hide")
KIT_WALLS = ("dressed_stone", "hewn_rock", "marble", "brick")
ROCK_FLOORS = ("rock",)

CULTURE_KITS = {"dwarven": "dwarven", "elven": "elven", "numenorean": "numenorean", "orcish": "orcish", "mannish": "mannish",
                "dunlending": "mannish"}
MASONRY_KITS = {"orcish": {"worked": "orcish_hewn"}}
HEWN_WALLS = ("hewn_rock",)
KIT_UNCUT_WALLS = ("living_rock",)
STATE_KITS = {"defiled": {"dwarven": "dwarven_defiled"},
              "ruined": {"dwarven": "dwarven_ruined", "elven": "elven_ruined", "numenorean": "numenorean_ruined", "mannish": "mannish_ruined"},
              "abandoned": {"dwarven": "dwarven_ruined"}, "neglected": {"dwarven": "dwarven_ruined"}}
RURAL_WORDS = ("orchard", "farm", "farms", "farmyard", "farmstead", "pasture", "paddock", "meadow", "croft", "vineyard", "barnyard", "sheepfold")
COUNTRY_TERRAINS = ("FIELD", "BRUSH", "FOREST", "HILLS")
TOWN_CARVED_KITS = ("elven", "elven_house", "elven_ruined", "elven_house_ruined", "numenorean", "numenorean_ruined", "dwarven", "dwarven_ruined",
                    "dwarven_defiled", "dwarven_cut")
HEWN_KITS = {"": "cut_rock", "dwarven": "dwarven_cut"}
CORRIDOR_NOUNS = ("corridor", "passage", "passageway", "hallway", "gallery")
WATER_AND_UNDER = tuple(vocab.terrain("water_and_under"))
ENCLOSED = tuple(vocab.terrain("enclosed"))


def night_lamp_shown(w, rid, patch, look_sky):
    """Refuses a night light in a roofed room: such a room has a lamp of its own, which burns by day too (src/runtime/rooms/room_lamps.gd)."""
    if look_sky == sky_mod.ROOFED and bool((patch.get("lamp") or {}).get("night", False)):
        raise ValueError("room %s (%s): its lamp says `night`, but it stands under a roof, where the room's own lamp burns by day too" % (rid, w.catalogue.name(rid)))


def cave(terrain):
    return terrain in ("TUNNEL", "CAVERN")


def said_a_building(patch):
    return bool(patch.get("building", False))


def hollow(terrain, sky, up_a_tree, building):
    return cave(terrain) and not building and (up_a_tree or sky != "roofed")


def said_built_water(catalogue, overlay, rid):
    entry = overlay.data["rooms"].get(rid)
    if isinstance(entry, dict) and str(entry.get("masonry", "")) == "worked":
        return True
    return bool(words.rx("cave_rule.BUILT_WATER").search(catalogue.name(rid) + ". " + catalogue.field(rid, "description", "").replace("\n", " ")))


def water_hollow(catalogue, overlay, sky, rid):
    terrain = catalogue.field(rid, "terrain", "FIELD")
    if terrain not in WATER_AND_UNDER:
        return False
    return sky.look_sky(rid) == sky_mod.UNDERGROUND and not said_built_water(catalogue, overlay, rid)


def hollow_room(w, rid):
    terrain = w.catalogue.field(rid, "terrain", "FIELD")
    if terrain in WATER_AND_UNDER:
        return water_hollow(w.catalogue, w.overlay, w.sky, rid)
    if not cave(terrain) or cellar_house(w.catalogue, w.overlay, w.sky, rid):
        return False
    return hollow(terrain, w.sky.look_sky(rid), w.up_a_tree(rid), said_a_building(w.resolve(rid)))


def said_a_cave(catalogue, overlay, rid):
    description = catalogue.field(rid, "description").replace("\n", " ")
    if words.rx("masonry_rule.INDOOR_CAVE").search(catalogue.name(rid)):
        return True
    if words.rx("complex_rule.CAVE_NAMES").search(description) or words.rx("complex_rule.NATURAL_WORDS").search(description):
        return True
    if words.rx("cellar.DUG_WORDS").search(description):
        return True
    entry = overlay.data["rooms"].get(rid)
    if not isinstance(entry, dict):
        return False
    materials = entry.get("materials")
    if str(entry.get("masonry", "")) == "natural":
        return True
    return walls_said_uncut(materials, description) and str(materials.get("walls", "")) in UNCUT_WALLS


def house_above(catalogue, sky, rid):
    terrain = catalogue.field(rid, "terrain", "FIELD")
    name = catalogue.name(rid)
    if cave(terrain) or words.rx("masonry_rule.INDOOR_CAVE").search(name) or words.rx("cellar.NO_HOUSE").search(name):
        return False
    if terrain != "INDOORS" and (words.rx("cellar.HOUSE_NAMES").search(name) is None or words.rx("cellar.OUTSIDE_NAMES").search(name)):
        return False
    if words.rx("cellar.ROCK_HOUSE").search(catalogue.field(rid, "description").replace("\n", " ")):
        return False
    return sky.sky(rid) != sky_mod.UNDERGROUND


def cellar_house(catalogue, overlay, sky, rid):
    if not cave(catalogue.field(rid, "terrain", "FIELD")):
        return ""
    above = next((target for target in catalogue.targets(rid, "up") if house_above(catalogue, sky, target)), "")
    if not above or said_a_cave(catalogue, overlay, rid) or trees.up_a_tree(catalogue, overlay, rid):
        return ""
    return above


def default_family(terrain, sky, up_a_tree, building):
    return "natural" if hollow(terrain, sky, up_a_tree, building) else "worked"


def family_of(patch, terrain, up_a_tree):
    sky = str(patch.get("look_sky", patch.get("sky", "")))
    return str(patch.get("masonry", default_family(terrain, sky, up_a_tree, said_a_building(patch))))


def kit_base(kit):
    return wall_kits.base(kit)


def under_roof(kit):
    return wall_kits.under_roof(kit)


INDOOR_LOOKS = {"hobbit": "timber", "silvan": "timber", "trollish": "rough"}
INDOOR_KIT = "mannish"


ORC_LOOK = "timber"
ORC_ROCK_KIT = "orcish_hewn"


def built_of(culture, roofed, stated="", under=False, stone=False):
    if stated == "dungeon":
        return ["", ""]
    if culture == "orcish" and not stone:
        if under:
            return [under_roof(ORC_ROCK_KIT) if roofed else ORC_ROCK_KIT, ""]
        return ["", ORC_LOOK]
    if culture in INDOOR_LOOKS and not (stone and INDOOR_LOOKS[culture] == TIMBER):
        return ["", INDOOR_LOOKS[culture]]
    return [under_roof(INDOOR_KIT) if roofed else INDOOR_KIT, ""]


def masonry_of(materials, culture, rock_or_region=True):
    if not isinstance(materials, dict):
        return ""
    family = str(materials.get("family", FAMILY_OF_WALLS.get(str(materials.get("walls", "")), "")))
    if family in MASONRY:
        return family
    by_culture = CULTURE_MASONRY.get(culture, "")
    return "" if by_culture == "natural" and not rock_or_region else by_culture


def walls_said_uncut(materials, description):
    if not isinstance(materials, dict):
        return False
    how = materials.get("how", {})
    if str(materials.get("walls", "")) not in UNCUT_SAID_WALLS or not isinstance(how, dict) or str(how.get("walls", "")) not in OWN_WORDS:
        return False
    return words.rx("material_rule.CUT_WORDS").search(description) is None


def uncut_masonry(materials, description, masonry):
    if masonry == "natural" or not walls_said_uncut(materials, description):
        return masonry
    return UNCUT_SAID_WALLS[str(materials["walls"])]


def named_walls(materials, name, terrain):
    said = materials if isinstance(materials, dict) else {}
    if str(said.get("walls", "")):
        return materials
    walls = ""
    if words.rx("material_rule.LIVING_WOOD_NAMES").search(name):
        walls = "living_wood"
    elif terrain == "INDOORS" and words.rx("material_rule.TIMBER_NAMES").search(name):
        walls = "timber"
    if not walls:
        return materials
    how = dict(said.get("how")) if isinstance(said.get("how"), dict) else {}
    how["walls"] = "name"
    return dict(said, walls=walls, how=how)


def outside_walls(materials, row, description):
    walls = str(row.get("walls", "")) if isinstance(row, dict) else ""
    if not walls:
        return materials
    said = materials if isinstance(materials, dict) else {}
    how = said.get("how") if isinstance(said.get("how"), dict) else {}
    own = bool(said.get("walls")) and str(how.get("walls", "")) in OWN_WORDS + ("name",)
    if own or any(words.walls_said(material, description) for material in DENIES_WALLS[walls]):
        return materials
    evidence = 'walls %s (stated) "%s"; %s' % (walls, row["walls_quote"], said.get("evidence", ""))
    kept = {part: value for part, value in said.items() if part != "tone"}
    return dict(kept, walls=walls, how=dict(how, walls="stated"), evidence=evidence)


def log_built(materials, people):
    said = materials if isinstance(materials, dict) else {}
    if people != "beorning" or str(said.get("walls", "")):
        return materials
    how = dict(said.get("how")) if isinstance(said.get("how"), dict) else {}
    how["walls"] = "people"
    evidence = "; ".join(part for part in (str(said.get("evidence", "")), "walls timber: logs, as the Beornings build") if part)
    return dict(said, walls="timber", how=how, evidence=evidence)


def wall_look(materials):
    if not isinstance(materials, dict):
        return ""
    if str(materials.get("walls", "")) == "hide":
        return tent_look(str(materials.get("evidence", "")))
    walls = str(materials.get("walls", ""))
    if walls == "timber" and words.rx("material_rule.LOG_WORDS").search(walls_part(str(materials.get("evidence", "")), walls)):
        return LOGS
    return LOOK_OF_WALLS.get(walls, "")


def walls_part(evidence, walls):
    said = evidence.lower()
    head = "walls " + walls
    at = said.find(head)
    return said[at + len(head):].split(";")[0] if at >= 0 else ""


def tent_look(evidence):
    said = walls_part(evidence, "hide") or evidence.lower().split(";")[0]
    if "padded" in said or "upholster" in said:
        return ""
    for word in ("canvas", "cloth", "linen", "sailcloth"):
        if word in said:
            return CANVAS
    for word in ("leather", "skin", "hide", "fur", "pelt"):
        if word in said:
            return LEATHER
    return CANVAS


def wall_tint(materials, culture):
    if not isinstance(materials, dict):
        return WHITE
    tint = KIND_TINTS.get(str(materials.get("walls", "")), WHITE)
    tone = str(materials.get("tone", ""))
    if tone in TONE_TINTS:
        tint = tuple(a * b for a, b in zip(tint, TONE_TINTS[tone]))
    elif tint == WHITE:
        tint = CULTURE_TINTS.get(culture, WHITE)
    return tint


def tint_by_culture(materials):
    if not isinstance(materials, dict):
        return False
    return str(materials.get("tone", "")) not in TONE_TINTS and KIND_TINTS.get(str(materials.get("walls", "")), WHITE) == WHITE


def street_floor(terrain, area, room, culture):
    if terrain != "CITY":
        return ""
    own = room if isinstance(room, dict) else {}
    floor_said = str(own["materials"].get("floor", "")) if isinstance(own.get("materials"), dict) else ""
    if "streets" in own:
        if str(own["streets"]) == "paved":
            return "cobbles" if floor_said == "cobbles" else ""
        return str(own["streets"])
    if floor_said in STREET_WORDS:
        return floor_said
    if floor_said in STONE_FLOORS:
        return ""
    stated = str(area.get("streets", "")) if isinstance(area, dict) else ""
    if not stated and culture in TIMBER_CULTURES:
        return "earth"
    return "" if stated == "paved" else stated


def street_patch(floor, stated):
    if not floor:
        return {}
    result = {"street_floor": floor}
    if floor in STREET_COLOURS and "ground_color_own" not in stated:
        result["ground_color"] = STREET_COLOURS[floor]
    if floor in STREET_ROADS and "road_style_own" not in stated:
        result["road_style"] = STREET_ROADS[floor]
    return result


def complex_culture(area_patch):
    if not isinstance(area_patch, dict) or not area_patch.get("complex", False):
        return ""
    culture = str(area_patch.get("culture", ""))
    return culture if culture in CULTURE_KITS else ""


def complex_masonry(culture):
    return kit_base(CULTURE_KITS.get(culture, ""))


def verdict(culture, terrain, name, description, materials, stated_masonry="", builders=""):
    said = materials if isinstance(materials, dict) else {}
    how = said.get("how") if isinstance(said.get("how"), dict) else {}
    walls = str(said.get("walls", ""))
    walls_own = str(how.get("walls", "")) in OWN_WORDS
    if builders and builders != culture and str(how.get("culture", "")) in OWN_WORDS:
        return {"wears": OWN, "why": "built by %s in its own words" % builders}
    if walls_own and walls in OTHER_WALLS:
        return {"wears": OWN, "why": "walls of %s in its own words" % walls}
    if stated_masonry == "natural":
        return {"wears": NATURAL, "why": "stated natural by hand"}
    text = description.replace("\n", " ")
    found = words.rx("complex_rule.UNFINISHED_WORDS").search(text)
    if found:
        return {"wears": COMPLEX, "cut": True, "why": "its words say unfinished work: \"%s\"" % found.group(0)}
    found = words.rx("complex_rule.WORKED_WORDS").search(text)
    if found:
        return {"wears": COMPLEX, "why": "its words say work: \"%s\"" % found.group(0)}
    if walls_own and walls in UNCUT_WALLS:
        return {"wears": NATURAL, "why": "its own words: walls of %s" % walls}
    found = words.rx("complex_rule.NATURAL_WORDS").search(text)
    if found:
        return {"wears": NATURAL, "why": "its words: \"%s\"" % found.group(0)}
    if not builders:
        found = words.rx("complex_rule.CAVE_NAMES").search(name)
        if found:
            return {"wears": NATURAL, "why": "a %s by its name, no builder read" % found.group(0).lower()}
        if terrain == "CAVERN":
            return {"wears": NATURAL, "why": "a cavern, no builder read"}
        return {"wears": NATURAL, "why": "no builder read, no word of work"}
    return {"wears": COMPLEX, "why": "the complex's" if builders == culture else "a weak reading of %s does not switch it" % builders}


def lay(resolved, culture, found):
    resolved["dressing"] = found
    wears = str(found.get("wears", OWN))
    if wears == OWN:
        return
    said = copy.deepcopy(resolved["materials"]) if isinstance(resolved.get("materials"), dict) else {}
    how = said.get("how") if isinstance(said.get("how"), dict) else {}
    walls = str(said.get("walls", ""))
    if wears == COMPLEX:
        if walls and walls not in KIT_WALLS:
            said["walls"] = "dressed_stone"
            how["walls"] = COMPLEX
        if walls or "family" in said:
            said["family"] = complex_masonry(culture)
        if str(said.get("floor", "")) in ROCK_FLOORS:
            said.pop("floor", None)
            how.pop("floor", None)
    else:
        if walls and walls not in UNCUT_WALLS:
            said["walls"] = "living_rock"
            how["walls"] = COMPLEX
        if walls or "family" in said:
            said["family"] = "natural"
    if not said:
        return
    if how:
        said["how"] = how
    resolved["materials"] = said


def last_word_of(given):
    name = given.strip().lower()
    bracket = name.find("(")
    if bracket > 0:
        name = name[:bracket].strip()
    parts = name.rstrip(".!?").split()
    return parts[-1] if parts else ""


def corridor_name(name):
    return last_word_of(name) in CORRIDOR_NOUNS


def passage_named(name):
    return words.rx("masonry_rule.PASSAGE_NAME").search(name) is not None and words.rx("masonry_rule.CHAMBER_NAME").search(name) is None


def way_through(name):
    return passage_named(name) or corridor_name(name) or words.rx("masonry_rule.DUG_WORDS").search(name) is not None


def in_rock(terrain, place_states, name):
    return cave(terrain) and (not place_states or way_through(name))


def cut_in_rock(family, materials, description):
    if family != "worked" or not isinstance(materials, dict):
        return family
    walls = str(materials.get("walls", ""))
    if walls in HEWN_WALLS:
        return "hewn"
    return "hewn" if not walls and words.rx("masonry_rule.DUG_WORDS").search(description) else family


def cuts_caves(complex_, room_stated):
    return room_stated != "natural" and complex_masonry(complex_) == "worked"


def masonry_answer(merged, room_stated, room_materials, materials, description, rock_or_region, found, complex_, builders, read_builders,
                   rock=False):
    masonry = merged
    cut_rock = False
    if room_materials is not None and not room_stated:
        family = masonry_of(room_materials, read_builders, rock_or_region)
        if family:
            masonry = cut_in_rock(family, room_materials, description) if rock else family
            cut_rock = rock and masonry == "hewn"
    masonry = uncut_masonry(materials, description, masonry)
    cut_rock = cut_rock and masonry == "hewn"
    wears = str(found.get("wears", OWN))
    if wears == COMPLEX:
        masonry = "hewn" if found.get("cut", False) or room_stated == "hewn" or cut_rock else complex_masonry(complex_)
    elif wears == NATURAL:
        masonry = "hewn" if cuts_caves(complex_, room_stated) else "natural"
    answer = {"masonry": masonry, "hewn": False, "cut_kit": "", "stated": masonry}
    if masonry != "hewn":
        return answer
    cut_kit = MASONRY_KITS.get(CULTURE_KITS.get(builders, ""), {}).get("worked", "")
    answer["masonry"] = "worked" if cut_kit else "natural"
    answer["hewn"] = True
    answer["cut_kit"] = cut_kit
    return answer


def roofed(terrain, patch):
    if "look_sky" in patch:
        return str(patch["look_sky"]) != "open"
    if "sky" in patch:
        return str(patch["sky"]) != "open"
    return sky_mod.terrain_sky(terrain) != sky_mod.OPEN or bool(patch.get("building", False))


def kit_for(culture, state, masonry, is_roofed, look="", walls=""):
    kit = CULTURE_KITS.get(culture, "")
    if not kit or look:
        return ""
    if kit_base(kit) != masonry:
        kit = MASONRY_KITS.get(kit, {}).get(masonry, "") if walls in HEWN_WALLS else ""
        if not kit:
            return ""
    elif kit_base(kit) == "natural" and walls in KIT_UNCUT_WALLS:
        return ""
    kit = STATE_KITS.get(state, {}).get(kit, kit)
    return under_roof(kit) if is_roofed else kit


def rural(name, terrain):
    if terrain not in COUNTRY_TERRAINS:
        return False
    return any(word in RURAL_WORDS for word in name.lower().replace("-", " ").replace("'", " ").split(" ") if word)


def rural_kit(kit, name, terrain):
    return "mannish" if kit in TOWN_CARVED_KITS and rural(name, terrain) else kit


def hewn_kit(culture):
    return HEWN_KITS.get(culture, HEWN_KITS[""])


def hand_kit(room_patch):
    return str(room_patch.get("wall_kit", "")) if isinstance(room_patch, dict) else ""


def own_or_house(said, catalogue, overlay, sky, rid):
    own = said(rid)
    if own:
        return own
    house = cellar_house(catalogue, overlay, sky, rid)
    return said(house) if house else ""


def kit_culture(catalogue, overlay, people, sky, rid):
    return own_or_house(people.kit_culture, catalogue, overlay, sky, rid)


def read_culture(catalogue, overlay, people, sky, rid):
    return own_or_house(people.read_culture, catalogue, overlay, sky, rid)


def resolve(catalogue, overlay, people, floors, sky, rid):
    data = overlay.data
    terrain = floors.terrain_of(rid)
    area = catalogue.field(rid, "area")
    name = catalogue.name(rid)
    patches = overlay_mod.look_patches(data, rid, area, terrain)
    region_patch, room_patch = patches[1], patches[2]
    house = cellar_house(catalogue, overlay, sky, rid)
    builders = kit_culture(catalogue, overlay, people, sky, rid)
    read_builders = read_culture(catalogue, overlay, people, sky, rid)
    area_patch = data["areas"].get(area)
    street = street_floor(terrain, area_patch, room_patch, read_builders)
    complex_ = complex_culture(area_patch) if terrain in WALLED else ""
    result = overlay_mod.inherited(patches)
    merged_masonry = str(result.get("masonry", ""))
    before_lay = copy.deepcopy(result.get("materials"))
    description = catalogue.field(rid, "description")
    stated = str(room_patch.get("masonry", "")) if isinstance(room_patch, dict) else ""
    found = {}
    if complex_:
        found = verdict(complex_, terrain, name, description, result.get("materials"), stated, read_builders)
        if house and found["wears"] == NATURAL:
            found = {}
        else:
            lay(result, complex_, found)
    region_states = isinstance(region_patch, dict) and "masonry" in region_patch
    masonry = masonry_answer(merged_masonry, stated, room_patch.get("materials") if isinstance(room_patch, dict) else None, before_lay,
                             description, cave(terrain) or region_states, found, complex_, builders, read_builders,
                             in_rock(terrain, bool(complex_) or region_states, name))
    if house and found.get("wears") != COMPLEX:
        masonry = {"masonry": "worked", "hewn": False, "cut_kit": "", "stated": "worked"}
    if not stated and water_hollow(catalogue, overlay, sky, rid):
        masonry = {"masonry": "natural", "hewn": False, "cut_kit": "", "stated": "natural"}
    if not masonry["masonry"]:
        result.pop("masonry", None)
    else:
        result["masonry"] = masonry["masonry"]
    if masonry["hewn"]:
        result["hewn"] = True
    cut_kit = masonry["cut_kit"]
    if street and not roofed(terrain, result):
        own_said = {}
        if isinstance(room_patch, dict) and "ground_color" in room_patch:
            own_said["ground_color_own"] = True
        if isinstance(room_patch, dict) and "road_style" in room_patch:
            own_said["road_style_own"] = True
        result.update(street_patch(street, own_said))
    if not builders:
        result.pop("culture", None)
    else:
        result["culture"] = builders
    said = named_walls(result.get("materials"), name, terrain)
    said = outside_walls(said, room_patch.get("house_words") if isinstance(room_patch, dict) else None, description)
    if said is not result.get("materials"):
        result["materials"] = said
    state = str(said.get("state", "")) if isinstance(said, dict) and words.damage_said(name, description) else ""
    kit = kit_for(str(result.get("culture", "")), state,
                  family_of(result, terrain, trees.up_a_tree(catalogue, overlay, rid)),
                  roofed(terrain, result), wall_look(said),
                  str(said.get("walls", "")) if isinstance(said, dict) else "")
    if cut_kit:
        kit = cut_kit
    kit = rural_kit(kit, name, terrain)
    if not kit and result.get("hewn", False):
        kit = hewn_kit(str(result.get("culture", "")))
    if kit and not hand_kit(room_patch):
        logs = log_built(said, own_or_house(people.of, catalogue, overlay, sky, rid))
        if logs is not said and wall_look(logs):
            result["materials"] = logs
            kit = ""
    kit = hand_kit(room_patch) or kit
    if kit:
        result["wall_kit"] = kit
    return result
