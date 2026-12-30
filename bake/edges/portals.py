from __future__ import annotations

import re

from bake.room_rules import model_pool, wall_kits
from bake.shared import edge_way, vocab
from bake.edges import accents, doors, portal_look
from bake.room_rules.room_facts import presentation as p, sky, words
from bake.room_rules.room_facts.catalogue import SIDES
from bake.room_rules.side_records import boundary, door_models, geometry

UNPLACED_TERRAIN = "FIELD"
MOUTH_HIGH_TERRAINS = ("HILLS", "MOUNTAINS")
ROW_KEYS = ("space", "look", "icon", "model", "by")
ENTERED = "entered"
WALL_COURSE = "wallkits/"
GATE_TOLD = re.compile(r"\b(?:gates?|gateways?|wickets?|arch(?:es|ed|way|ways)?)\b")


def site_type(row, key):
    sites = row.get("sites") or []
    if not sites:
        return row.get("type", "")
    matches = [site for site in sites if key in (site.get("ways") or [])]
    if len(matches) == 1:
        return matches[0].get("type") or (row.get("type", "") if len(sites) == 1 else "")
    if len(sites) == 1 and not sites[0].get("ways"):
        return sites[0].get("type") or row.get("type", "")
    return ""


def drawn_otherwise(edge):
    """Whether the way of `edge` is drawn by something of its own: its door's leaf, its doorway piece, or a side's named accent. Pure."""
    prop = edge.get("doorway_prop") or {}
    return bool(edge.get("door")) or bool(prop and not prop.get("dropped", False)) \
        or any((edge.get(side) or {}).get("accent") for side in ("closure_a", "closure_b"))


def unmodelled(edge):
    """Whether the way of `edge` into a place is an ordinary way: no model stands at it (the look "none") and nothing is drawn for it as a way
    in. "none" says no model, not nothing outside: a cave's way draws its mouth without one (fact wayin.drawn), unless something of its own
    draws the way. Pure."""
    portal = edge.get("portal") or {}
    if str(portal.get("look", "")) != "none" or edge.get("passage") == "vertical":
        return False
    return str(portal.get("icon", "")) != "cave" or drawn_otherwise(edge)


def in_wall_course(doorway):
    """Whether the way's own doorway is a piece of a built wall course (a wall kit's gate), so a wall stands beside its gate. Pure."""
    own = doorway or {}
    return str(own.get("file", "")).startswith(WALL_COURSE) or own.get("kit", "") in wall_kits.course_kits()


def no_lone_arch(portal, told, doorway=None):
    """No way in stands an arch model: the model is the whole side of its way, so no wall would stand beside it (ADR 0427). A way loses
    the arch picked for it; a gate's way with no other model than an arch (its look's pick, or the gate looks' of building_fronts.GATE_LOOK, all
    arches) is drawn by its side (PIECE_SIDE): the course the words name, with the gap, and `told`, what the entered room says of its gate. A gate standing in a built wall course (in_wall_course()) keeps its
    front."""
    if portal.get("look") != "model" or portal.get("piece") == "window":
        return
    arch = model_pool.is_arch(str(portal.get("entrance_piece", "")))
    bare = arch or not portal.get("entrance_model")
    if arch:
        portal["entrance_model"] = portal["entrance_piece"] = ""
    if portal["piece"] == "gate" and bare and portal.get("by") != "hand" and not portal.get("model") and not in_wall_course(doorway):
        portal["piece"], portal["told"] = portal_look.PIECE_SIDE, told


def gate_sentences(text):
    """The sentences of `text` that speak of its gate or arch, lower case. Pure."""
    return " ".join(part for part in re.split(r"(?<=[.!?])\s+", text.lower()) if GATE_TOLD.search(part))


def told_of_entered(step, rid, at):
    c = step.catalogue
    ways = step.layout.portals(rid)
    entered = (ways[at].get("into") or {}) if 0 <= at < len(ways) else {}
    members = [str(member) for member in entered.get("members", ())]
    evil = sum(1 for member in members if member in c.rooms and c.field(member, "align", "") == "EVIL")
    return {"evil": bool(members) and evil * 3 >= len(members), "region": p.region_around(step, members) if members else "",
            "own_names": " . ".join(str(c.name(member)) for member in members),
            "hobbit_house": str(entered.get("icon", "")) in door_models.HOUSE_ICONS and (p.is_smial(step, members) or p.is_home(step, members))}


def drawn_as(look):
    return "door" if look == edge_way.UNSEEN_LOOK else look


def faces_of(edge, paired):
    return (("a", edge["a"], edge["dir_a"]), ("b", edge["b"], edge["dir_b"])) if paired else (("a", edge["a"], edge["dir_a"]),)


HILL_PATH_WIDTH = 4.0
HILL_FRONT_LEAST = 6.0


def hill_flank(layout, rid, far, direction):
    side = SIDES.index(direction)
    rect = geometry.piece_rect(layout, rid)
    low, high = geometry.overlap_along(rect, geometry.piece_rect(layout, far), side)
    length = float(geometry.GRID_SIZE)
    if float(high - low) * length < HILL_PATH_WIDTH + 2.0 * HILL_FRONT_LEAST:
        return None
    start, end = geometry.side_span(rect, side)
    middle = (float(low) + float(high)) * 0.5 - float(start)
    half = HILL_PATH_WIDTH * 0.5 / length
    if direction in ("north", "west"):
        return [0.0, (middle - half) / float(end - start)]
    return [(middle + half) / float(end - start), 1.0]


class Portals:
    def __init__(self, step):
        self.step = step

    def of(self, edge, paired):
        entries = []
        for face, rid, direction in faces_of(edge, paired):
            for found in self.step.layout.portals(rid):
                if str(found.get("dir", "")) == direction:
                    entry = {"face": face}
                    entry.update((key, str(found.get(key, ""))) for key in ROW_KEYS)
                    if "hand_front" in found:
                        entry["hand_front"] = dict(found["hand_front"])
                    if "hill_across" in found:
                        flank = hill_flank(self.step.layout, rid, found["hill_across"], direction)
                        if flank:
                            entry["hill_flank"] = flank
                    entries.append(entry)
        if not entries:
            return {}
        return dict(entries[0], spaces=[entry for entry in entries[1:] if entry["space"] != entries[0]["space"]])

    def face(self, edge, entry):
        rid = edge["a"] if str(entry.get("face", "a")) == "a" else edge["b"]
        return rid, edge["dir_a"] if rid == edge["a"] else edge["dir_b"]

    def entered(self, rid, direction, space):
        for found in self.step.layout.portals(rid):
            if str(found.get("dir", "")) == direction and str(found.get("space", "")) == space:
                return found.get("into") or {}
        return {}

    def entered_at(self, rid, direction, space):
        for at, found in enumerate(self.step.layout.portals(rid)):
            if str(found.get("dir", "")) == direction and str(found.get("space", "")) == space:
                return at
        return -1

    def of_entered(self, rid, at):
        return self.step.facts.of("%s.%d" % (ENTERED, at), rid, lambda: told_of_entered(self.step, rid, at))

    def hobbit_house(self, edge):
        portal = edge["portal"]
        rid, direction = self.face(edge, portal)
        space = str(portal.get("space", ""))
        front = self.entered(rid, direction, space).get("front", {})
        return (str(front.get("room", "")), str(front.get("dir", ""))) == (rid, direction) \
            and self.of_entered(rid, self.entered_at(rid, direction, space))["hobbit_house"]

    def name(self, rid):
        return str(self.step.catalogue.name(rid))

    def terrain(self, rid, unsaid=""):
        c = self.step.catalogue
        return c.field(rid, "terrain", unsaid) if rid in c.rooms else unsaid

    def told(self, rid):
        c = self.step.catalogue
        return words.joined(c, rid) if rid in c.rooms else ""

    def mouth_facts(self, rid, direction, inside):
        step = self.step
        layout = step.layout
        side = SIDES.index(direction) if direction in SIDES else -1
        terrain = self.terrain(rid)
        placed = rid in layout.rooms
        beside = []
        rock_side = False
        for around in range(4):
            if placed:
                beside.extend(self.terrain(other) for other in layout.beside(rid, around))
            if around != side and placed and terrain not in vocab.terrain("rock_look") and terrain not in MOUTH_HIGH_TERRAINS \
                    and str(accents.closure(step, rid, around).get("kind", "")) in portal_look.MOUTH_ROCK_SIDES:
                rock_side = True
        return {"up_down": direction not in SIDES, "down": direction == "down", "outside_terrain": terrain, "words_out": self.told(rid),
                "words": " . ".join((self.told(rid), self.told(inside))), "beside_terrains": beside, "rock_side": rock_side}

    def facts(self, edge, entry):
        step = self.step
        c = step.catalogue
        layout = step.layout
        rid, direction = self.face(edge, entry)
        space = str(entry.get("space", ""))
        entered = self.entered(rid, direction, space)
        at = self.entered_at(rid, direction, space)
        front = entered.get("front", {})
        outside, inside = str(front.get("room", "")), str(front.get("to", ""))
        front_way = outside == rid and str(front.get("dir", "")) == direction
        icon, kind = str(entered.get("icon", "")), str(entered.get("kind", ""))
        wants = str(entered.get("display", "")) == "miniature" and str(entered.get("icon_by", "")) not in ("hand", "rule") \
            and kind != "path" and not entered.get("has_model", False) and front_way
        door = False
        named = str(edge["door"].get("named", ""))
        for face, way in ((edge["a"], edge["dir_a"]), (edge["b"], edge["dir_b"])):
            if face and "DOOR" in c.exits_of(face).get(way, {}).get("flags", ()):
                door = True
                named = named or doors.door_name(step, face, way)
        into = inside if front_way else (edge["b"] if rid == edge["a"] else edge["a"])
        told = self.of_entered(rid, at)
        way_out = outside if front_way else rid
        side_out = SIDES.index(str(front.get("dir", ""))) if str(front.get("dir", "")) in SIDES else -1
        facts = {"icon": icon, "kind": kind, "dark": bool(entered.get("dark", False)), "name": str(entered.get("name", "")),
                 "evil": told["evil"], "front_way": front_way,
                 "region": told["region"] or p.region_around(step, [rid]), "inside_name": self.name(into),
                 "own_names": told["own_names"], "outside_name": self.name(rid),
                 "mine_words": self.told(into), "dark_keep": front_way and portal_look.dark_keep(entered),
                 "cave_door": front_way and portal_look.cave_door(c, entered, outside, inside),
                 "hand_icon": str(entered.get("icon_by", "")) == "hand", "city": c.city_street(way_out),
                 "hobbit_house": told["hobbit_house"]}
        if front_way and icon in door_models.HOUSE_ICONS:
            facts["description"] = words.room_words(c, inside)["description"] if inside in c.rooms else ""
            if not (facts["hand_icon"] or entered.get("has_model") or entry.get("by") == "hand"):
                row = step.instance_readings.get(space, {})
                facts["instance_look"] = door_models.INSTANCE_LOOKS.get(site_type(row, edge["key"]), "")
        facts["inside"] = at >= 0 and bool(layout.portals(rid)[at].get("inside", False))
        facts.update(self.mouth_facts(rid, direction, inside if front_way else into))
        facts.update({"hand": portal_look.hand_mouth(space, rid, direction), "seed": str(entered.get("seed", space)),
                      "storeys": int(entered.get("storeys", 0)), "look": drawn_as(str(entry.get("look", ""))), "by": str(entry.get("by", "")),
                      "way_icon": str(entry.get("icon", "")), "dug": into in layout.rooms and self.terrain(into, UNPLACED_TERRAIN) in boundary.DUG,
                      "underground": into in c.rooms and step.sky.sky(into) == "underground",
                      "outside_open": rid in c.rooms and step.sky.sky(rid) == "open",
                      "open": inside in layout.rooms and self.terrain(inside, UNPLACED_TERRAIN) not in vocab.terrain("built_or_dug"), "front": wants,
                      "door": door, "named": named, "family": boundary.door_family(named),
                      "cave": kind in portal_look.MOUTH_KINDS and icon == "cave", "under": self.terrain(way_out) in sky.INDOOR_TERRAIN,
                      "mouth_words": portal_look.mouth_words(c, outside, inside) if front_way else portal_look.mouth_words(c, rid, into),
                      "hand_look": str(boundary.stated_side(step, "door_looks", outside, side_out, inside if inside in c.rooms else "", ""))
                      if side_out >= 0 and outside in c.rooms else ""})
        return facts

    def vertical_look(self, edge):
        step = self.step
        portal = edge["portal"]
        rid, direction = self.face(edge, portal)
        space = str(portal.get("space", ""))
        hand_props = []
        stated = step.overlay.rooms().get(rid)
        if isinstance(stated, dict):
            for value in stated.get("hand", ()):
                hand_props.append(str(value.get("prop", "")) if isinstance(value, dict) else str(value))
        pieces = ["%s %s" % (rid, found["dir"]) for found in step.layout.portals(rid)
                  if str(found.get("space", "")) == space and str(found.get("dir", "")) in SIDES and str(found.get("look", "")) == "model"]
        return {"piece": portal_look.vertical_piece({"look": str(portal.get("look", "")), "by": str(portal.get("by", "")),
                                                     "way_icon": str(portal.get("icon", "")),
                                                     "icon": str(self.entered(rid, direction, space).get("icon", ""))}),
                "in_piece": portal_look.in_piece_of(hand_props, pieces)}

    def lay(self, edge):
        portal = edge["portal"]
        if not portal:
            return
        if edge["dir_a"] not in SIDES:
            portal.update(self.vertical_look(edge))
            return
        portal.update(portal_look.portal_of(self.facts(edge, portal)))
        portal["by_space"] = {str(entry["space"]): portal_look.portal_of(self.facts(edge, entry)) for entry in portal.get("spaces", ())}
        portal["hole"] = self.hobbit_house(edge)

    def bare_arch(self, edge, doorway):
        portal = edge["portal"]
        if not portal or edge["dir_a"] not in SIDES:
            return
        rid, _ = self.face(edge, portal)
        into = edge["b"] if rid == edge["a"] else edge["a"]
        c = self.step.catalogue
        told = gate_sentences(words.room_words(c, into)["description"]) if into in c.rooms else ""
        given = dict(portal)
        no_lone_arch(portal, told, doorway)
        for entry in portal.get("spaces", ()):
            own = portal.get("by_space", {}).get(str(entry["space"]))
            if own is not None:
                merged = dict(given, **own)
                no_lone_arch(merged, told, doorway)
                own.update({key: merged[key] for key in ("piece", "entrance_model", "entrance_piece") if key in own})

    def course(self, edge, leaf):
        portal = edge["portal"]
        if not portal:
            return
        rid, direction = self.face(edge, portal)
        if portal_look.course_gate(portal, str(self.entered(rid, direction, str(portal.get("space", ""))).get("kind", "")), leaf):
            portal["piece"] = portal_look.PIECE_COURSE
        elif portal_look.fence_gate(portal, str(self.entered(rid, direction, str(portal.get("space", ""))).get("kind", "")), leaf):
            portal["gated"] = True
        for entry in portal.get("spaces", ()):
            own = portal.get("by_space", {}).get(str(entry["space"]))
            rid, direction = self.face(edge, entry)
            if own is not None and portal_look.course_gate(dict(portal, **own), str(self.entered(rid, direction, str(entry["space"])).get("kind", "")), leaf):
                own["piece"] = portal_look.PIECE_COURSE
