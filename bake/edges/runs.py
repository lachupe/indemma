from __future__ import annotations

from bake.edges import accents, doors, kinds
from bake.room_rules.room_facts import presentation as p, words
from bake.room_rules.room_facts.secrets_hidden import SecretsHidden
from bake.room_rules.side_records import boundary, geometry

SIDES = ("west", "north", "east", "south")
WHOLE_SIDE = "*"
CLASSES = ("rock", "hedge", "stone")
FORCED = ("cairns", "hedge")
RUIN_NEIGHBOURS = 2
DEBUG_KEYS = ("evidence",)
ALONG_EPSILON = 0.0001


def cut_points(cuts, start, stop):
    points = [start]
    for at in sorted(at for at in cuts if start + ALONG_EPSILON < at < stop - ALONG_EPSILON):
        if at - points[-1] > ALONG_EPSILON:
            points.append(at)
    points.append(stop)
    return points


def side_runs(span, others):
    cuts = cut_points([float(at) for _room, shared in others for at in shared], float(span[0]), float(span[1]))
    runs = []
    for start, stop in zip(cuts, cuts[1:]):
        middle = (start + stop) * 0.5
        rooms = [room for room, shared in others if float(shared[0]) <= middle <= float(shared[1])]
        if runs and runs[-1]["rooms"] == rooms:
            runs[-1]["to"] = stop
        else:
            runs.append({"from": start, "to": stop, "rooms": rooms})
    return runs


def run_sets(w, rid, side, beside):
    rect = geometry.piece_rect(w.layout, rid)
    others = [(other, geometry.overlap_along(rect, geometry.piece_rect(w.layout, other), side)) for other in beside]
    sets = []
    for run in side_runs(geometry.side_span(rect, side), others):
        if run["rooms"] not in sets:
            sets.append(run["rooms"])
    return sets


def ruin_words(w, rid):
    return rid in w.catalogue.rooms and words.rx("room_borders.RUIN_WORDS").search(words.joined(w.catalogue, rid)) is not None


def in_ruins(w, rid):
    return w.facts.of("in_ruins", rid, lambda: among_ruins(w, rid))


def among_ruins(w, rid):
    if ruin_words(w, rid):
        return True
    near = sum(1 for side in range(4) if any(ruin_words(w, other) for other in w.layout.beside(rid, side)))
    return near >= RUIN_NEIGHBOURS


def place_of(w, rid):
    terrain = w.floors.water_terrain(rid)
    if terrain == "CITY" and p.natural_city(w, rid):
        return "mountains"
    place = accents.border_place_of(terrain)
    return "ruins" if place == "field" and in_ruins(w, rid) else place


def style_of(w, rid, side, rooms, kind):
    found = dict(boundary.side_style(w, rid, side, rooms, kind, w.land))
    if not found:
        return found
    if str(found.get("evidence", "")) == boundary.TOWN_FENCE_EVIDENCE:
        found["town_fence"] = True
    for key in DEBUG_KEYS:
        found.pop(key, None)
    return found


def has_way(w, rid, side):
    exits = w.catalogue.exits_of(rid)
    return any(bool(exits.get(direction)) and p.visible_exit(exits[direction]) for direction in (SIDES[side], "up", "down"))


def doorway_named(w, rid, direction):
    found = doors.prop_opening(w, rid, direction)
    return bool(found) and not found["dropped"]


def doorway_on(w, rid, side):
    direction = SIDES[side]
    if doorway_named(w, rid, direction):
        return True
    far = p.far_end(w, rid, direction)
    return bool(far) and far != rid and far in w.catalogue.rooms and doorway_named(w, far, p.OPPOSITE.get(direction, ""))


def opening(w, rid, side, barrier, door_class):
    far = p.far_end(w, rid, SIDES[side])
    water = bool(far) and far in w.catalogue.rooms and kinds.crosses_water(w.floors.terrain_of(rid), w.floors.terrain_of(far))
    return kinds.way_kind_of(barrier, water, door_class, w.portal_way(rid, side), doorway_on(w, rid, side))


def side_facts(w, rid, side, rooms, edge, door_class):
    place = place_of(w, rid)
    brush = w.floors.terrain_of(rid) == "BRUSH"
    style, accent, lip, growth, walled = {}, {}, {}, [], []
    said = accents.accent_of_room_words(w, rid, side, place)
    unplaced = accents.accent_of_place(w, rid, accents.accent_of_room_words(w, rid, side, ""), "", False, edge)
    level_here = accents.accent_of_place(w, rid, said, place, False, edge)
    dropped_here = accents.accent_of_place(w, rid, said, place, True, edge)
    for kind in CLASSES:
        found = style_of(w, rid, side, rooms, kind)
        if found:
            style[kind] = found
        if brush or str(found.get("kind", "")) in accents.GROWTH_STYLES:
            growth.append(kind)
        styled = accents.accent_of_style(kind, str(found.get("kind", "")))
        if (styled or unplaced) == "wall":
            walled.append(kind)
        accent[kind] = styled or level_here
        if (styled or dropped_here) != accent[kind]:
            lip[kind] = styled or dropped_here
    out = {"place": place, "accent": accent}
    for name, held in (("style", style), ("lip", lip), ("growth", growth), ("named_wall", walled)):
        if held:
            out[name] = held
    if not place or not has_way(w, rid, side):
        return out
    barriers = list(FORCED)
    for held in (accent, lip):
        barriers.extend(value for value in held.values() if value not in barriers)
    out["openings"] = {}
    for barrier in barriers:
        out["openings"].setdefault(barrier, opening(w, rid, side, barrier, door_class))
    return out


def secret_on(w, rid, side, beside):
    c = w.catalogue
    if p.secret_door(c.rooms[rid]["exits"].get(SIDES[side], {})):
        return True
    back = SIDES[(side + 2) % 4]
    if any(p.secret_door(c.rooms[mine]["exits"].get(direction, {})) for mine, direction in boundary.doored_flight(w, rid, beside).items()):
        return True
    return any(other in c.rooms and p.secret_door(c.rooms[other]["exits"].get(back, {})) for other in beside)


def secret_of_another(w, rid, side, beside):
    """Whether a room beside this side that the side's own way does not lead to has a secret door here: the hand's open mouth is not its."""
    c, back, far = w.catalogue, SIDES[(side + 2) % 4], p.far_end(w, rid, SIDES[side])
    return any(other != far and other in c.rooms and p.secret_door(c.rooms[other]["exits"].get(back, {})) for other in beside)


def door_class_of(held, rid, side):
    door = held.door_of(rid, SIDES[side]) or held.flight_door(rid, SIDES[side])
    return "" if not door else "hidden" if str(door.get("cover", "")) else "door"


def segments(w, held, rid, direction):
    if direction not in SIDES or rid not in w.catalogue.rooms:
        return {}
    side = SIDES.index(direction)
    beside = list(w.layout.beside(rid, side))
    door_class = door_class_of(held, rid, side)
    key = accents.edge_key(w, rid, side)
    made = {}

    def facts(rooms):
        name = ",".join(rooms)
        if name not in made:
            made[name] = side_facts(w, rid, side, rooms, key, door_class)
        return made[name]

    out = {WHOLE_SIDE: {"side": facts(beside)}}
    sets = run_sets(w, rid, side, beside)
    for rooms in sets:
        way = boundary.boundary(w, rid, side, w.land, across=rooms, own_way=True)
        still = boundary.boundary(w, rid, side, w.land, across=rooms, own_way=False)
        entry = {"way": way, "side": facts(rooms)}
        if still != way:
            entry["still"] = still
        out[",".join(rooms)] = entry
    if secret_on(w, rid, side, beside) and not (doors.hand_open(w, rid, side) and not secret_of_another(w, rid, side, beside)):
        SecretsHidden.asking(w.catalogue, lambda: unfound(w, out, rid, side, sets, beside))
    return out


def unfound(w, out, rid, side, sets, beside):
    for rooms in sets:
        entry = out[",".join(rooms)]
        hidden = boundary.boundary(w, rid, side, w.land, across=rooms, own_way=True)
        hidden_still = boundary.boundary(w, rid, side, w.land, across=rooms, own_way=False)
        if hidden != entry["way"]:
            entry["hidden"] = hidden
        if hidden_still != entry.get("still", entry["way"]):
            entry["hidden_still"] = hidden_still
    out[WHOLE_SIDE]["hidden"] = boundary.boundary(w, rid, side, w.land, across=beside, own_way=True)
