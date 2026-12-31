"""The model a room's building is drawn as (DoorLook.building_model): the one the hand names, the house in place its words make, or a
Dunland hut of a palisaded settlement (Settlements.hut_model)."""
from __future__ import annotations

import os

from bake.room_rules import model_doors, model_pool, wall_kits
from bake.room_rules.side_records import kit_house, plot_house
from bake.shared.common import PROJECT
from bake.room_rules.room_facts import overlay, presentation as p, words
from bake.shared import keyed_table

PIECES = keyed_table.PIECES
DUNLAND_HUT = "res://assets/props/meshy-next/Dunland_Round_House.glb"
DUNLAND_LODGE = "res://assets/props/meshy-next/Dunland_Longhouse.glb"
DUNLAND_HALL = "res://assets/props/meshy-next/Dunland_Chiefs_Hall.glb"
DUNLAND_CULTURE = "dunlending"
PALISADE_RING_FAMILIES = ("patch", "enclosed")
PALISADE_RING_MAX_ROOMS = 40
ENTRANCE_ICONS = {"ruin": ("door", "gate", "house", "hut", "stair"), "evil": ("door", "gate"), "guardpost": ("gate", "house", "hut"),
                  "tower": ("tower",), "cottage": ("house",), "chapel": ("chapel",), "dwarf_portal": ("cave", "door", "gate"),
                  "arch_natural": ("cave",), "arch_mannish": ("door", "gate"), "wall_door": ("door",)}
OWN_SHAPE_KINDS = ("barrow", "cave", "mine")
EVIL_REGIONS = ("angmar", "dol_guldur", "goblin_caves", "isengard", "mordor")
WHITE_TOWER_REGIONS = ("grey_havens", "lindon", "rivendell", "lorien", "valinor")
HOUSE_ICONS = ("house", "hut")
INSTANCE_LOOKS = {"tent": "tent", "inn": "inn", "temple": "temple", "elven_home": "elven_house", "tree_house": "tree",
                  "ent_house": "tree", "farm": "farm", "barn": "barn", "mill": "mill"}
TOWN_REGIONS = ("bree",)
DUNLAND_REGIONS = ("dunland",)
HOUSE_FAMILIES = (("SMIAL_WORDS", "smial"), ("CAVE_WORDS", "cave_door"), ("TENT_WORDS", "tent"), ("TREE_WORDS", "tree"),
                  ("MILL_WORDS", "mill"), ("BOATHOUSE_WORDS", "boathouse"), ("FARM_WORDS", "farm"), ("BARN_WORDS", "barn"),
                  ("INN_WORDS", "inn"), ("SHELTER_WORDS", "shelter"), ("CABIN_WORDS", "cabin"))
SHIRE_REGIONS = ("shire", "buckland")
HOBBIT_HOUSE = "hobbit_house"
TEMPLE = "temple"
SHIRE_HOUSE_LOOKS = ("smial", "inn", "cabin")


def exists(path, project=PROJECT):
    return path.startswith("res://") and os.path.exists(os.path.join(project, path[len("res://"):]))


def pieces(project=PROJECT):
    return keyed_table.load(os.path.join(project, PIECES))["pieces"]


def said(key, text):
    return words.rx("entrance_models." + key).search(text) is not None


def named_house(region, text):
    shire = region in SHIRE_REGIONS
    if shire and words.rx("smial.HOLE_WORDS").search(text):
        return "smial"
    for key, family in HOUSE_FAMILIES:
        if said(key, text):
            return HOBBIT_HOUSE if shire and family in SHIRE_HOUSE_LOOKS else family
    return ""


def house_look(region, text, building=False, evidence=None):
    evidence = evidence or {}
    primary = named_house(region, text)
    if primary:
        return primary
    inside = str(evidence.get("inside_name", "")).lower()
    subject = words.rx("entrance_models.BUILDING_SUBJECT").search(str(evidence.get("description", "")))
    for local in (inside, subject[1].lower() if subject else ""):
        family = named_house(region, local)
        if family:
            return family
    instance = evidence.get("instance_look", "")
    if instance:
        return HOBBIT_HOUSE if region in SHIRE_REGIONS and instance in SHIRE_HOUSE_LOOKS else instance
    if not building and said("NOT_BUILDING_WORDS", text):
        return ""
    names = str(evidence.get("own_names", "")).lower().split(" . ")
    if all(said("RUIN_WORDS", part) or said("HOUSE_RUIN_WORDS", part) for part in names):
        return "ruined_house"
    if not building and all(said("NOT_BUILDING_WORDS", part) for part in names):
        return ""
    members = {named_house(region, part) for part in names}
    if len(members) == 1 and "" not in members:
        return next(iter(members))
    door = named_house(region, str(evidence.get("named", "")).lower())
    if door and door != "tree":
        return door
    if region in SHIRE_REGIONS:
        return HOBBIT_HOUSE
    if region in TOWN_REGIONS:
        return "cottage"
    if region in DUNLAND_REGIONS:
        return "dunland_house"
    if region in WHITE_TOWER_REGIONS:
        return "elven_house"
    return "cabin"


def entrance_model(icon, kind, dark, evil, region, name, said_words, own="", evidence=None):
    if kind in OWN_SHAPE_KINDS:
        return ""
    if icon in ENTRANCE_ICONS["chapel"]:
        return "chapel"
    text = (name + " " + said_words).lower()
    home = (name + " " + own).lower() if own else text
    if icon in HOUSE_ICONS and evidence:
        text = name.lower()
        if not named_house(region, text):
            text += " " + str(evidence.get("inside_name", "")).lower()
        home = text
    if evil or kind == "dark tower" or region in EVIL_REGIONS or said("EVIL_WORDS", text):
        return "evil" if icon in ENTRANCE_ICONS["evil"] else ""
    if icon in HOUSE_ICONS and (said("RUIN_WORDS", home) or said("HOUSE_RUIN_WORDS", home)):
        return "ruined_house"
    if said("RUIN_WORDS", text) and icon in ENTRANCE_ICONS["ruin"] and icon not in HOUSE_ICONS:
        return "ruin"
    if icon in ENTRANCE_ICONS["dwarf_portal"] and said("DWARF_WORDS", text):
        return "dwarf_portal"
    if icon in ENTRANCE_ICONS["arch_natural"] and said("ARCH_WORDS", text):
        return "arch_natural"
    if icon in ENTRANCE_ICONS["arch_mannish"] and said("ARCH_WORDS", text):
        return "arch_elven" if region in WHITE_TOWER_REGIONS or said("ELVEN_WORDS", text) else "arch_mannish"
    if icon in ENTRANCE_ICONS["wall_door"] and said("WALL_DOOR_WORDS", text):
        return "wall_door"
    if region in SHIRE_REGIONS and (icon in ENTRANCE_ICONS["tower"] or (icon in ENTRANCE_ICONS["guardpost"] and said("GUARD_WORDS", text))):
        return "cottage"
    if icon in ENTRANCE_ICONS["guardpost"] and said("GUARD_WORDS", text):
        return "guardpost"
    if icon in ENTRANCE_ICONS["tower"] and not dark and not said("NOT_TOWER_WORDS", text):
        if said("RUIN_WORDS", text):
            return "ruined_tower"
        return "white_tower" if region in WHITE_TOWER_REGIONS or said("WHITE_TOWER_WORDS", name.lower()) else "tower"
    if icon in HOUSE_ICONS:
        if kind == TEMPLE:
            return TEMPLE
        if not evidence:
            evidence = {"own_names": own or said_words}
        return house_look(region, name.lower(), bool(evidence.get("in_place")), evidence)
    return ""


def pieces_of(look):
    if not look:
        return []
    table = pieces()
    return [name for name in keyed_table.holding(table, look, "entrance", "looks") if exists(str(table[name].get("path", "")))]


def in_place_model(icon, region, name, said_words, seed, storeys=0):
    evidence = {"description": said_words, "in_place": True}
    look = entrance_model(icon, "", False, False, region, name, "", evidence=evidence)
    if not look:
        look = house_look(region, name.lower(), True, evidence)
    table = pieces()
    piece = model_pool.pool_pick(model_pool.fitting(pieces_of(look), storeys, table), seed)
    return str(table[piece].get("path", "")) if piece else ""


def in_place_rooms(w, rid, building):
    found, queue = {rid: True}, [rid]
    while queue:
        at = queue.pop()
        for direction in w.catalogue.rooms[at]["exits"]:
            for nxt in w.catalogue.targets(at, direction):
                if nxt in found:
                    continue
                if str((w.resolve(nxt).get("house_in_place") or {}).get("with", "")) == building:
                    found[nxt] = True
                    queue.append(nxt)
    return sorted(found)


def palisaded_round(w, rid):
    return w.facts.of("palisaded", rid, lambda: palisaded(w, w.layout.settlement(rid)))


def palisaded(w, settlement):
    members = settlement.get("members") or []
    if not members or len(members) > PALISADE_RING_MAX_ROOMS:
        return False
    c = w.catalogue
    palisade = words.rx("map_presentation.PALISADE_WORDS")
    open_rooms = named = 0
    for room in members:
        if room not in c.rooms:
            continue
        if c.field(room, "terrain") not in ("INDOORS", "TUNNEL", "CAVERN"):
            open_rooms += 1
        if palisade.search(p.text(w, room)):
            named += 1
    if open_rooms < 2:
        return False
    if named >= 2:
        return True
    front = settlement.get("front", "")
    if front in c.rooms and palisade.search(p.text(w, front)):
        return True
    return any(n not in members and n in c.rooms and palisade.search(p.text(w, n)) for n in settlement.get("claimed") or [])


def ring_gate_model(culture, named):
    gates = wall_kits.ring_gates()
    models = gates["models"]
    if named in gates["named"] and exists(str(models[gates["named"][named]]["path"])):
        return models[gates["named"][named]]
    return models[gates["cultures"].get(culture, gates["plain"])]


def settlement_culture(w, settlement):
    read, given = {}, {}
    for member in settlement.get("members") or []:
        if member not in w.catalogue.rooms:
            continue
        tally = read if w.people.read_culture(member) else given
        culture = w.people.kit_culture(member)
        if culture:
            tally[culture] = tally.get(culture, 0) + 1
    tally = read if read else given
    most = ""
    for culture in tally:
        if not most or tally[culture] > tally[most]:
            most = culture
    return most


def dunland_hut(w, rid):
    c = w.catalogue
    if c.field(rid, "terrain") != "INDOORS":
        return False
    name = c.name(rid)
    if words.rx("settlements.TENT").search(name):
        return False
    own = w.people.kit_culture(rid) == DUNLAND_CULTURE
    if own and words.rx("settlements.DUNLAND_BUILDING").search(name):
        return True
    settlement = w.layout.settlement(rid)
    return bool(settlement) and palisaded_round(w, rid) and (own or settlement_culture(w, settlement) == DUNLAND_CULTURE)


def hut_model(w, rooms):
    for rid in rooms:
        if rid not in w.catalogue.rooms or not dunland_hut(w, rid):
            continue
        name = w.catalogue.name(rid)
        path = DUNLAND_HALL if words.rx("settlements.DUNLAND_HALL").search(name) else \
            DUNLAND_LODGE if words.rx("settlements.DUNLAND_LODGE").search(name) else DUNLAND_HUT
        return path if exists(path) else ""
    return ""


def storey_span(w, rooms):
    levels = [w.layout.storey_of(room) for room in rooms]
    return max(levels) - min(levels) + 1 if levels else 0


def building_model(w, rid):
    resolved = w.resolve(rid)
    path = str(resolved.get("house_model", ""))
    if path and exists(path):
        return path
    in_place = resolved.get("house_in_place") if isinstance(resolved.get("house_in_place"), dict) else {}
    if in_place:
        rooms = in_place_rooms(w, rid, str(in_place.get("with", "")))
        names = " ".join(w.catalogue.field(r, "name") for r in rooms)
        said_words = " ".join(w.catalogue.field(r, "description") for r in rooms)
        return in_place_model(str(in_place.get("icon", "")), p.region_around(w, rooms), names, said_words,
                              str(in_place.get("with", "")), storey_span(w, rooms))
    return hut_model(w, [rid])


def offers(model, front_side, sides):
    doorways = model_doors.doorways(model)
    return all(model_doors.model_face(front_side, side) in doorways for side in sides)


def looks_of(model):
    table = pieces()
    return {look for name, path in keyed_table.column(table, "path").items() if str(path) == model
            for look in keyed_table.value(table, name, "entrance", "looks", default=()) or ()}


def family(model):
    table, looks = pieces(), looks_of(model)
    return sorted({str(table[name].get("path", "")) for look in looks for name in pieces_of(look)} - {model})


def fitting_paths(paths, storeys):
    if storeys <= 0 or len(paths) < 2:
        return paths
    table = pieces()
    records = {path: table[key] for key, path in keyed_table.column(table, "path").items() if path in paths}
    return model_pool.fitting(paths, storeys, records)


def fit(model, front, ways, seed, kin, storeys=0):
    sides = sorted({direction for _room, direction, _to in ways})
    if not sides or not front:
        return {"model": model, "front": front, "by": "asked"}
    fronts = [front] + [{"room": room, "dir": direction, "to": to, "door": bool(front.get("door", False))}
                        for room, direction, to in ways if (room, direction) != (front["room"], front["dir"])]
    for by, pool in (("asked", [model]), ("family", kin)):
        fitting = [(candidate, faced) for candidate in pool for faced in fronts[:1] if offers(candidate, faced["dir"], sides)] or \
            [(candidate, faced) for candidate in pool for faced in fronts[1:] if offers(candidate, faced["dir"], sides)]
        if fitting:
            if by == "family":
                allowed = set(fitting_paths({path for path, _ in fitting}, storeys))
                fitting = [pair for pair in fitting if pair[0] in allowed]
            candidate, faced = fitting[model_pool.pool_pick(range(len(fitting)), seed)] if by == "family" else fitting[0]
            return {"model": candidate, "front": faced, "by": by if faced is fronts[0] else by + " turned"}
    return {"model": "", "front": front, "by": "no model offers a doorway on %s" % ", ".join(sides)}


def stand_rooms(w, rooms):
    return [str(rid) for rid in rooms if rid in w.catalogue.rooms and w.resolve(rid).get("house_stands")]


def standing(w, rid):
    return standing_for(w, w.layout.house(rid) or [rid], w.layout.house_facing(rid))


def asked_for(w, rooms):
    for room in rooms:
        model = building_model(w, room) if room in w.catalogue.rooms else ""
        if model:
            return room, model
    return "", ""


def builders(w, rooms):
    ours = p.region_around(w, rooms) in DUNLAND_REGIONS or any(w.people.kit_culture(room) == DUNLAND_CULTURE for room in rooms)
    return DUNLAND_CULTURE if ours else ""


def fitted(w, rooms, front):
    found = plot_house.asked(w, rooms)
    if found.get("footing") == plot_house.FITTED:
        design = kit_house.design_of(w, found["rooms"], [], front, found["ways"], builders(w, found["rooms"]))
        if design:
            return {"model": kit_house.file_of(design), "front": front, "by": "kit"}
    return {"model": "", "front": {}, "by": ""}


def between_buildings(w, way):
    room, _direction, to = way
    space = w.layout.space_of(room)
    return space != w.layout.WORLD and to in w.catalogue.rooms and w.layout.space_of(to) == space and w.sky.look_sky(to) != "open"


def standing_for(w, rooms, front):
    room, model = asked_for(w, rooms)
    if not model:
        return fitted(w, rooms, front)
    if bool(w.resolve(room).get(overlay.HOUSE_MODEL_BY_HAND, False)) and str(w.resolve(room).get("house_model", "")) == model:
        return {"model": model, "front": front, "by": "hand"}
    stands = stand_rooms(w, rooms) or rooms
    ways = [way for way in kit_house.exit_ways(w, rooms) if way[0] in stands]
    ground = kit_house.ground_rooms(w, stands, ways)
    ways = [way for way in ways if way[0] in ground]
    choice = fit(model, front, ways, room, family(model), storey_span(w, rooms))
    if not choice["model"]:
        if plot_house.asked(w, rooms).get("footing") == plot_house.PLOT:
            return {"model": "", "front": {}, "by": "plot"}
        design = kit_house.design_of(w, ground, sorted(looks_of(model)), front, ways, builders(w, ground))
        if design:
            return {"model": kit_house.file_of(design), "front": front, "by": "kit"}
        outward = [way for way in ways if not between_buildings(w, way)]
        choice = fit(model, front, outward, room, family(model), storey_span(w, rooms))
    if choice["front"] is not front:
        turned = choice["front"]
        entry = w.catalogue.exits_of(turned["room"]).get(turned["dir"], {})
        turned["door"] = "DOOR" in entry.get("flags", ())
    return choice


def standing_model(w, rid):
    return standing(w, rid)["model"]
