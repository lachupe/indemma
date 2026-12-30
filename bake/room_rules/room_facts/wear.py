"""What a room's walls wear (fact wall.wears): the kit, the look and the room whose materials tint them, decided once for the room's
building or space and read by every room of it (ADR 0104; the user, 2026-12-09: "broken walls (mixed type)").

A hand's wall kit (a room patch's `wall_kit`, layout_hand.json: no other layer states one) wins, always: the room keeps it whatever its
group says, and the group takes the hand's kit over any count of readings, unless wall_kits.json says the kit `keeps_to_room` (a finish from one room's own
words): that room wears it and states nothing to the others. A kit whose row names the looks it is itself made of (`made_of`)
shows its own pieces where the hand's room says that look, not the plain wall of the look. A room's own reading (own()) is one vote. The group is the building (layout.house(), two rooms or more) or, for a room of a space in
no such building, the space's rooms in no such building; a room of the world in no building is its own group. Of the group's rooms of
the asker's masonry family and hewn state, the wear most of them state wins (the lowest room breaks a tie); a room with no reading of
its own (the plain default kit) states nothing and takes the group's. A room indoors or in a hollow whose own words call its walls wood, earth or stone
(words.walls_said()) keeps its own wear where the group, unless it wears a people's kit, would draw another of the three; dressed stone and marble it states
stay against a group's timber, and no people's timber look is drawn over them. Each room keeps its own roof: the chosen kit stands under the
room's roof as wall_kits.under_roof() gives it.

A hewn or rock kit is never lent by a building: it casts no ballot in the building's vote, and the rock walls and rock words another room
lends draw none. A room that would take one that way is read from its own words alone, and one that states no masonry keeps a cave face.

Last, the place: wall_kits.json `places` says which kit stands in for a roofed people's kit in a space and the spaces inside it, the
nearest space with a row deciding (an empty row keeps the people's kit). A row that names one of `stand_ins` takes that set of kits, one set
for many places; a set with `open` stands in the rooms under the open sky too (yards, wall walks), and a kit with `rough` takes the rooms of
rough stone. The `streets` row dresses a town's own space only, never a space inside it (its dungeons, a warehouse): a wall of a room of that space, the closed side of an open room or a
house's own wall (its lone wall, and the wall it owns in a paired edge: kit_face.read_owner()), takes the people's kit from the row, the house kit where a house named by it stands
behind or beside the wall and the plain wall kit elsewhere; `keeps` names rooms whose walls stay as they are. A town without a row there keeps the people's kit. A hand's kit, hewn and natural rooms and a room whose own words
name another material keep what they have; only its own words count, never a neighbour's or a derived reading.
Wood in a room's own words is the lining of a place's kit that has an inside partner, unless they say the room or its walls are built of
it (says_built_of_wood()) and its own terrain is INDOORS, a home and not a room of a larger building: a group whose wear is wood and of whose rooms more than half say so stands in wood outside too."""
from __future__ import annotations

import re
from collections import Counter

from bake.room_rules import wall_kits
from bake.room_rules.room_facts import look, sky, words
from bake.room_rules.room_facts.layout import WORLD
from bake.shared import code_ran

WALL_VOTE = "wall_vote"
STONE_PLACE = "stone_place"
BUILDING_FIRST = "building_first"
BUILDING_WEAR = "building_wear"
PLACE_SAID = "place_said"
PLACE_STONES = ("dressed_stone", "marble")
ROCK_WALLS = ("hewn_rock", "living_rock")
BORROWED_WALLS = re.compile(r'walls \w+ \(building\) as (.+?), (\d+) steps? away, (.+?: "[^"]*")')
WALL_MATERIALS = {"timber": "wood", "earth": "earth", "rough_stone": "stone"}
LOOK_MATERIALS = {look.TIMBER: "wood", look.LOGS: "wood", look.EARTH: "earth", look.ROUGH: "stone", "": "stone"}


def own(w, rid, patch, family, side=""):
    t = w.catalogue.field(rid, "terrain", "FIELD")
    roofed = look.roofed(t, patch) or w.sky.look_sky(rid) != "open"
    hand_side = str((patch.get("wall_kits_by_side") or {}).get(side, ""))
    kit = hand_side or str(patch.get("wall_kit", ""))
    if roofed:
        kit = look.under_roof(kit)
    hand = bool(hand_side or look.hand_kit(w.overlay.data["rooms"].get(rid)))
    wall = look.wall_look(patch.get("materials"))
    if hand and wall in wall_kits.made_of(kit):
        wall = ""
    if wall and hand and wall_kits.base(kit) == family:
        place = wall_kits.place_row(w.layout.spaces_round(rid))
        if isinstance(place, str) and wall_kits.part("stand_ins")[place].get("hand_panels"):
            wall = ""
    culture = look.kit_culture(w.catalogue, w.overlay, w.people, w.sky, rid)
    stated, default = "", False
    fallback = family == "worked" and not kit and not wall
    if fallback:
        stated = w.layout.space_walls(rid)
        under = w.sky.look_sky(rid) == sky.UNDERGROUND
        stone = bool(own_walls(patch)) or (not under and stone_place(w, rid)) if culture == "orcish" else t == "INDOORS" and own_walls(patch) in PLACE_STONES
        kit, wall = look.built_of(culture, roofed, stated, under, stone)
        default = bool(kit) or (culture == "orcish" and not stone)
    return {"kit": kit, "look": wall, "roofed": roofed, "walls": stated, "culture": culture, "default": default, "fallback": fallback, "from": rid,
            "hand": hand}


def stone_place(w, rid):
    return w.facts.of(STONE_PLACE, rid, lambda: stone_roofed(w, w.layout.space_of(rid)))


def stone_roofed(w, space):
    if space == WORLD:
        return False
    rooms = w.layout.space_rooms(space)
    materials = [w.resolve(rid).get("materials") for rid in rooms]
    return 2 * sum(isinstance(m, dict) and str(m.get("roof", "")) == "stone" for m in materials) > len(rooms)


def open_kit(kit):
    for bare, roofed in wall_kits.part("roofed").items():
        if roofed == kit:
            return str(bare)
    return kit


def rock_kit(kit):
    return wall_kits.row(open_kit(kit)).get("stone") in ("hewn", "rock")


def family_of(w, rid, patch):
    return str(patch.get("masonry", "natural" if look.hollow_room(w, rid) else "worked"))


def group_of(w, rid):
    house = w.layout.house(rid)
    if len(house) > 1:
        return ("house", min(house, key=by_id))
    space = w.layout.space_of(rid)
    if space == WORLD or house:
        return None
    return ("space", space)


def members(w, group):
    if group is None:
        return []
    kind, key = group
    if kind == "house":
        return w.layout.house(key)
    return [r for r in w.layout.space_rooms(key) if not w.layout.house(r)]


def by_id(rid):
    return (int(rid), rid) if rid.isdigit() else (0, rid)


def tint(w, rid):
    return tuple(look.wall_tint(w.resolve(rid).get("materials"), ""))


def vote(w, members, family, hewn):
    said = Counter()
    first = {}
    for rid in sorted(members, key=by_id):
        patch = w.resolve(rid)
        if family_of(w, rid, patch) != family or bool(patch.get("hewn", False)) != hewn:
            continue
        mine = own(w, rid, patch, family)
        if mine["hand"]:
            if wall_kits.keeps_to_room(mine["kit"]):
                continue
            return rid
        if mine["default"]:
            continue
        key = (sound_kit(open_kit(mine["kit"])), mine["look"], mine["walls"], tint(w, rid))
        said[key] += 1
        first.setdefault(key, rid)
    if not said:
        return None
    best = max(said.values())
    return min((first[key] for key, n in said.items() if n == best), key=by_id)


def first_member(w, group):
    kind, key = group
    if kind == "house":
        return key
    return next(rid for rid in w.layout.space_rooms(key) if not w.layout.house(rid))


def voted(w, first, family, hewn):
    return w.facts.of("%s.%s.%d" % (WALL_VOTE, family, hewn), first, lambda: vote(w, members(w, group_of(w, first)), family, hewn))


def chosen(w, rid, family, hewn):
    group = group_of(w, rid)
    if group is None:
        return None
    return voted(w, first_member(w, group), family, hewn)


def own_walls(patch):
    materials = patch.get("materials")
    how = materials.get("how") if isinstance(materials, dict) else None
    if not isinstance(how, dict) or str(how.get("walls", "")) not in look.OWN_WORDS:
        return ""
    return str(materials.get("walls", ""))


def keeps_own_wall(patch, kit):
    walls = own_walls(patch)
    if not walls:
        return False
    if look.LOOK_OF_WALLS.get(walls) == "timber":
        return not wall_kits.inside_kit(kit)
    if walls == "rough_stone" and wall_kits.rough(kit):
        return False
    return walls not in PLACE_STONES or str(patch["materials"].get("tone") or "pale") != "pale"


def says_built_of_wood(w, rid, patch):
    if look.LOOK_OF_WALLS.get(own_walls(patch)) != "timber":
        return False
    return words.rx("material_rule.BUILT_OF_WOOD").search(w.catalogue.field(rid, "description", "")) is not None


def stands_in_wood(w, rid, patch, family):
    if w.catalogue.field(rid, "terrain", "") != "INDOORS":
        return False
    if in_group(w, rid, patch, family)["look"] != "timber":
        return False
    group = group_of(w, rid)
    if group is None:
        return says_built_of_wood(w, rid, patch)
    rooms = members(w, group)
    return 2 * sum(says_built_of_wood(w, r, w.resolve(r)) for r in rooms) > len(rooms)


def place_kits(w, rid):
    return wall_kits.placed_kits(w.layout.spaces_round(rid))


def street_kits(w, rid, street):
    return wall_kits.street_kits([w.layout.frame_of(rid)], street)


def all_street_kits(w, rid):
    return wall_kits.all_street_kits([w.layout.frame_of(rid)])


def street_houses(w, rid):
    return wall_kits.street_houses([w.layout.frame_of(rid)])


def street_keeps(w, rid):
    return frozenset(str(room) for room in wall_kits.street_row([w.layout.frame_of(rid)]).get("keeps", ()))


def lowest_alike(w, house, rid):
    def worn(room):
        patch = w.resolve(room)
        family = family_of(w, room, patch)
        found = in_group(w, room, patch, family)
        return family, found["kit"], found["look"], found["from"] == room and not found["hand"]

    mine = worn(rid)
    if not mine[3]:
        return rid
    return next((room for room in sorted(house, key=by_id) if worn(room) == mine), rid)


def state_of(w, room):
    materials = w.resolve(room).get("materials")
    if not isinstance(materials, dict) or not words.damage_said(w.catalogue.name(room), w.catalogue.field(room, "description", "")):
        return ""
    return str(materials.get("state") or "")


def lender(w, rid, kinds=ROCK_WALLS):
    materials = w.resolve(rid).get("materials")
    if not isinstance(materials, dict) or (materials.get("how") or {}).get("walls") != "building" or materials.get("walls") not in kinds:
        return ""
    lent = BORROWED_WALLS.search(str(materials.get("evidence", "")))
    if not lent:
        return ""
    name, steps, words_of_it = lent.group(1), int(lent.group(2)), lent.group(3)
    seen, frontier = {rid}, [rid]
    for _step in range(steps):
        frontier = sorted({target for room in frontier for direction in w.catalogue.exits_of(room) for target in w.catalogue.targets(room, direction)} - seen, key=by_id)
        seen.update(frontier)
    for room in frontier:
        theirs = w.resolve(room).get("materials")
        if w.catalogue.name(room) == name and isinstance(theirs, dict) and words_of_it in str(theirs.get("evidence", "")) \
                and (theirs.get("how") or {}).get("walls") != "building":
            return room
    return ""


def fitted_hall(w, rid):
    """True where the client hangs its fitted dwarven hall on room `rid` (dwarven_hall.gd selected())."""
    held, space = wall_kits.row("dwarven"), w.layout.space_of(rid)
    if space in held.get("fitted_halls", ()):
        return True
    return any(w.catalogue.room_of_key(key) == rid for key in held.get("fitted_rooms", {}).get(space, ()))


def place_words(w, rid):
    return w.facts.of(PLACE_SAID, rid, lambda: place_said(w, rid))


def place_said(w, rid):
    if own_walls(w.resolve(rid)) not in ("", *PLACE_STONES):
        return []
    group = group_of(w, lender(w, rid, ROCK_WALLS + PLACE_STONES) or rid)
    said = tuple(wall_kits.place_words())
    return [room for room in members(w, group) if names_any(w.catalogue.field(room, "description", ""), said)]


@code_ran.memo()
def names_any(description, patterns):
    told = description.lower().replace("\n", " ")
    return any(re.search(pattern, told) for pattern in patterns)


def renewal(w, rid, source, family, kit, wall_look, people):
    alone = renewed_alone(w, rid, source, family, kit, wall_look, people)
    if not alone[0] or "rock" in wall_family(alone[0]) or not joins_building(w, rid, alone[0]):
        return alone
    theirs, material = building_wear(w, rid)
    if "dwarven" in (wall_kits.people_of(alone[0]), wall_kits.people_of(theirs)):
        return alone
    if not theirs or finish_kit(theirs) or wall_family(theirs) == wall_family(alone[0]) or material_class(house_walls(w, rid)) not in ("", material):
        return alone
    if re.search("board|timber|log", alone[0]) and ("rock" in wall_family(theirs) or rock_in_building(w, rid)):
        return alone
    return wall_kits.state_form(theirs, state_of(w, rid)), alone[1], alone[2]


def rock_in_building(w, rid):
    return any(built_wall(w, room) and rock_kit(kit_alone(w, room)) for room in building_rooms(w, building_first(w, rid)))


def kit_alone(w, rid):
    patch = w.resolve(rid)
    family = family_of(w, rid, patch)
    wears = of(w, rid, patch, family)
    return renewed_alone(w, rid, wears["from"], family, wears["kit"], wears["look"], wears["culture"])[0]


def house_walls(w, rid):
    mates = sorted(w.layout.house(rid) or [], key=by_id)
    return next((walls for walls in (own_walls(w.resolve(room)) for room in (rid, *mates)) if walls), "")


def wall_family(kit):
    return re.sub(r"_(blind|ruined|mended)(?=_|$)", "", sound_kit(open_kit(kit)))


def material_class(walls):
    if not walls:
        return ""
    return {"timber": "wood", "earth": "earth", "brick": "brick", "hewn_rock": "rock", "living_rock": "rock"}.get(walls, "stone")


def finish_kit(kit):
    return wall_kits.keeps_to_room(kit) or wall_kits.inside_kit(kit) or wall_kits.is_inside(kit)


def built_wall(w, rid):
    patch = w.resolve(rid)
    return family_of(w, rid, patch) == "worked" and not patch.get("hewn", False)


def joins_building(w, rid, kit):
    patch = w.resolve(rid)
    if not built_wall(w, rid) or patch.get("wall_kits_by_side") or look.hand_kit(w.overlay.data["rooms"].get(rid)) or finish_kit(kit) or str(rid) in street_houses(w, rid):
        return False
    city = set(place_kits(w, rid).values()) | set(all_street_kits(w, rid)) | set(street_houses(w, rid))
    return kit not in city


def roofed_room(w, rid):
    if rid not in w.catalogue.rooms or w.catalogue.field(rid, "area", "") == "Moria":
        return False
    return w.sky.indoor(rid) and not look.hollow_room(w, rid)


def building_links(w, rid):
    if not roofed_room(w, rid):
        return []
    space = w.layout.space_of(rid)
    met = [target for direction in w.catalogue.exits_of(rid) for target in w.catalogue.targets(rid, direction)]
    met.extend(w.layout.incoming(rid))
    return [target for target in dict.fromkeys(met) if target != rid and roofed_room(w, target) and w.layout.space_of(target) == space]


def building_rooms(w, rid):
    seen, queue = {rid}, [rid]
    while queue:
        for target in building_links(w, queue.pop()):
            if target not in seen:
                seen.add(target)
                queue.append(target)
    return sorted(seen, key=by_id)


def building_first(w, rid):
    return w.facts.of(BUILDING_FIRST, rid, lambda: building_rooms(w, rid)[0])


def building_voted(w, first):
    return w.facts.of(BUILDING_WEAR, first, lambda: building_vote(w, building_rooms(w, first)))


def fronts(w, rid):
    return any(not roofed_room(w, target) for direction in w.catalogue.exits_of(rid) for target in w.catalogue.targets(rid, direction) if target in w.catalogue.rooms)


def building_wear(w, rid):
    if not roofed_room(w, rid):
        return "", ""
    return building_voted(w, building_first(w, rid))


def building_vote(w, rooms):
    if len(rooms) < 2:
        return "", ""
    ballots = []
    for room in sorted(rooms, key=lambda r: (not fronts(w, r), by_id(r))):
        patch = w.resolve(room)
        kit = kit_alone(w, room)
        if kit and built_wall(w, room) and not rock_kit(kit):
            ballots.append((room, sound_kit(open_kit(kit)), material_class(own_walls(patch)), bool(state_of(w, room))))
    for heard in ([b for b in ballots if b[2] and not b[3]], [b for b in ballots if not b[3]], ballots):
        if heard:
            said = Counter(wall_family(b[1]) for b in heard)
            family = next(wall_family(b[1]) for b in heard if said[wall_family(b[1])] == max(said.values()))
            kits = Counter(b[1] for b in heard if wall_family(b[1]) == family)
            kit = kits.most_common(1)[0][0]
            material = next((b[2] for b in heard if b[2] and wall_family(b[1]) == family), "")
            return kit, material or ("wood" if re.search("board|timber|log", kit) else "stone")
    return "", ""


def renewed_alone(w, rid, source, family, kit, wall_look, people, lent=True):
    mine = w.resolve(rid)
    own = mine.get("materials") if isinstance(mine.get("materials"), dict) else {}
    house = w.layout.house(rid) or []
    if source == rid and len(house) > 1:
        source = lowest_alike(w, house, rid)
    stated = w.resolve(source).get("materials")
    materials = dict(stated) if isinstance(stated, dict) else {}
    told = [source]
    state = state_of(w, rid)
    if len(house) <= 1:
        told = list(dict.fromkeys((source, rid)))
        if own_walls(mine):
            materials["walls"] = own_walls(mine)
            materials["how"] = {**(materials.get("how") or {}), "walls": (own.get("how") or {}).get("walls", "stated")}
        elif lender(w, rid) and not own_walls(w.resolve(source)):
            materials["walls"] = own["walls"]
            materials["how"] = {**(materials.get("how") or {}), "walls": "stated"}
    told = list(dict.fromkeys((*told, *filter(None, [lender(w, room) for room in told]), *place_words(w, rid))))
    if not lent:
        told = [rid]
        how = dict(materials.get("how") or {})
        if own.get("walls") in ROCK_WALLS and (own.get("how") or {}).get("walls") != "building":
            materials["walls"] = own["walls"]
            materials["how"] = {**how, "walls": (own.get("how") or {}).get("walls", "stated")}
        elif materials.get("walls") in ROCK_WALLS:
            del materials["walls"]
            materials["how"] = {**how, "walls": "building"}
    materials.pop("state", None)
    if state == "ruined" or len(house) <= 1 or all(wall_kits.aged(state_of(w, room)) for room in house):
        materials["state"] = state
    near = [source, *sorted(house, key=by_id), rid]
    area = next((str(found) for found in (w.catalogue.field(room, "area", "") for room in near) if found), "")
    town = "" if rid in street_keeps(w, rid) else w.layout.frame_of(rid)
    if wall_kits.kept_as_main(area):
        return kit, wall_look, ""
    said = {"area": area, "town": town, "name": " ".join(str(w.catalogue.name(room)) for room in told),
            "description": " ".join(str(w.catalogue.field(room, "description", "")) for room in told)}
    speaker = source if source in house else rid
    said["own"] = {"area": area, "name": str(w.catalogue.name(speaker)), "description": str(w.catalogue.field(speaker, "description", ""))}
    said["fitted"] = fitted_hall(w, rid)
    new, wall, desolated = wall_kits.renewed(family, kit, wall_look, materials, people, said)
    if not (any(look.hand_kit(w.overlay.data["rooms"].get(room)) for room in (rid, source)) or kit in (mine.get("wall_kits_by_side") or {}).values()):
        if family == "worked" and not said["fitted"]:
            own_words = str(w.catalogue.name(rid)), str(w.catalogue.field(rid, "description", ""))
            new = wall_kits.dwarven_room_rock(new, *own_words) or new
        new = wall_kits.state_form(new, state)
    if lent and rock_kit(new):
        held = renewed_alone(w, rid, source, family, kit, wall_look, people, lent=False)
        if rock_kit(held[0]) or "masonry" in mine:
            return held
        return wall_kits.natural_face("", "cave"), held[1], held[2]
    return new, wall, desolated


def local_face(frame, family, kit):
    row = wall_kits.place_row([frame])
    if not isinstance(row, str):
        return ""
    return wall_kits.part("stand_ins")[row].get("faces", {}).get(family, {}).get(kit, "")


def of(w, rid, patch, family, street="", side=""):
    named = (patch.get("wall_kits_by_side") or {}).get(side)
    wears = own(w, rid, patch, family, side) if named else in_group(w, rid, patch, family)
    if wall_kits.kept_as_main(w.catalogue.field(rid, "area", "")):
        named = named or wears
    if not wears["look"]:
        local = local_face(w.layout.frame_of(rid), family, wears["kit"])
        if local:
            return dict(wears, kit=local)
    if named:
        return wears
    if wears["roofed"] or wall_kits.placed_open(w.layout.spaces_round(rid)):
        kit = placed(w, rid, patch, family, wears["kit"], wears["culture"])
    elif street:
        kit = placed(w, rid, patch, family, wears["kit"], wears["culture"], street_kits(w, rid, street))
    else:
        kit = ""
    if not kit or stands_in_wood(w, rid, patch, family):
        return wears
    return dict(wears, kit=kit, look="", walls="")


def placed(w, rid, patch, family, kit, culture, kits=None):
    if family != "worked" or patch.get("hewn", False) or look.hand_kit(w.overlay.data["rooms"].get(rid)):
        return ""
    people = kit or look.under_roof(look.CULTURE_KITS.get(culture, ""))
    instead = (place_kits(w, rid) if kits is None else kits).get(people, "")
    return "" if keeps_own_wall(patch, instead) else instead


def peoples_kit(kit):
    return open_kit(kit).split("_")[0] in set(look.CULTURE_KITS.values()) - {look.INDOOR_KIT}


def says_its_walls(w, rid, patch, mine, theirs):
    material = WALL_MATERIALS.get(own_walls(patch))
    if not material or LOOK_MATERIALS.get(mine) != material or LOOK_MATERIALS.get(theirs) == material:
        return False
    terrain = w.catalogue.field(rid, "terrain", "")
    if family_of(w, rid, patch) != "natural" and terrain != "INDOORS" and not look.roofed(terrain, patch):
        return False
    how = (patch.get("materials") or {}).get("how") or {}
    described = w.catalogue.field(rid, "description", "")
    if words.walls_said(material, described) is not None:
        return True
    broken = how.get("walls") == "stated" and material == "wood" and family_of(w, rid, patch) != "natural"
    return broken and words.damage_said(w.catalogue.name(rid), described)


def sound_kit(kit):
    return {worse: base for forms in look.STATE_KITS.values() for base, worse in forms.items()}.get(kit, kit)


def in_group(w, rid, patch, family):
    mine = own(w, rid, patch, family)
    source = chosen(w, rid, family, bool(patch.get("hewn", False)))
    if source is None or source == rid or mine["hand"]:
        return mine
    theirs = own(w, source, w.resolve(source), family)
    said_stone = PLACE_STONES if w.catalogue.field(rid, "terrain", "") == "INDOORS" else PLACE_STONES[:1]
    if own_walls(patch) in said_stone and theirs["look"] and not mine["look"]:
        return mine
    if wall_kits.town_stone_beyond(w.layout.spaces_round(rid), w.layout.frame_of(rid), theirs["kit"]):
        return mine
    if not peoples_kit(theirs["kit"]) and says_its_walls(w, rid, patch, mine["look"], theirs["look"]):
        return mine
    kit = open_kit(theirs["kit"])
    if not theirs["hand"] and not state_of(w, rid):
        kit = sound_kit(kit)
    return dict(mine, kit=look.under_roof(kit) if mine["roofed"] else kit, look=theirs["look"], walls=theirs["walls"],
                default=False, fallback=theirs["fallback"], **{"from": source})
