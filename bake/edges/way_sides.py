from __future__ import annotations

import numpy as np

from bake.shared import edge_way, gate_tower, hand_front, outer_crowns, vocab, walk_opening
from bake.room_rules import wall_kits
from bake.inputs import folk
from bake.edges import door_look, doorway_openings, doors, kit_face, portal_look, portals, way_opening
from bake.room_rules.room_facts.catalogue import SIDES
from bake.room_rules.room_facts.layout import WORLD
from bake.room_rules.room_facts import words
from bake.room_rules.side_records import door_models, geometry
from bake.water import mouth_water

SCHEMA = 1
KINDS = {"door": "door", "hidden": "door", "gate": "gate", "gateway": "arch", "arch": "arch", "portal": "portal", "ford": "ford",
         "cleft": "cleft"}
WINDOWS = {"gate": [3.0, 3.2], "arch": [2.8, 3.4], "portal": [2.4, 3.2], "mouth": [walk_opening.CLEAR_WAY, 3.0], "ford": [3.0, 3.0], "cleft": [walk_opening.CLEAR_WAY, 3.0],
           "open": [walk_opening.CLEAR_WAY, 3.0]}
GATE_TOWERS_FROM = 2
GATE_TOWER_PIECE = "outpost_watchtower_low"
FACES = ("a", "b")
SEATED = ("kit", "slab", "inlay", "rockdoor")
PICTURED = ("inlay", "rockdoor")
GROWN = ("thicket", "branches", "growth")
CARVED = ("slab", "furniture", "cloth")
COVERINGS = (("moss", door_look.SURFACE_GROWTH), ("vines", r"\b(?:vines?|ivy|ivied|creepers?|overgrown)"))
GATE_PIECES = "gate"
LAND_PIECES = (portal_look.PIECE_CUT, portal_look.PIECE_INSET)
WINDOW_STEP = 0.001
TOUCHING = 0.001
MEASURED_LATER = "WayObject; a model whose face has a measured leaf takes it (way_records.set_walls())"


def part(e, name):
    found = e.get(name)
    return found if isinstance(found, dict) else {}


def snapped(value):
    return kit_face.written(np.floor(float(value) / WINDOW_STEP + 0.5) * WINDOW_STEP)


def opening_of(e):
    opening = part(part(e, "doorway"), "opening")
    return opening if float(opening.get("width", 0.0)) > 0.0 and float(opening.get("height", 0.0)) > 0.0 else {}


def named_of(door):
    return str(door.get("called", "")) or str(door.get("named", ""))


def folk_of(e, door):
    f = str(door["face"]) if door.get("face") in FACES else "a"
    wear = part(e, "kit_" + f)
    by_culture = folk.folk_of(str(wear.get("culture", "")))
    if by_culture:
        return by_culture
    word = str(wear.get("kit", ""))
    return folk.folk_of(word) or folk.folk_of(word.split("_")[0])


def door_window(e, door):
    size = folk.size_of(folk_of(e, door))
    return [size["door_wide"][0], size["door_tall"][0]]


def kind_of(e, by):
    way = str(e["way_kind"]) if e.get("way_kind") is not None else ""
    for f in FACES:
        if bool(part(e, "closure_" + f).get("mouth", False)) and way not in KINDS:
            by["kind"] = "closure_%s mouth (a cave's mouth)" % f
            return "mouth"
    by["kind"] = "way_kind %s (MapPresentation)" % (way or "none")
    return KINDS.get(way, "open")


def far_of(e, f):
    if not (bool(e.get("exit_" + f, False)) or e.get("flight_" + f)):
        return ""
    return str(e.get("b" if f == "a" else "a", "")) or str(e.get("far", ""))


def secret_on(e, f):
    return bool(part(e, "discovery").get("secret_" + f, False))


def covered_on(e, f):
    return bool(part(e, "discovery").get("covered_" + f, secret_on(e, f)))


def side_length(layout, rid, direction):
    if not layout.of(rid):
        return 1.0
    start, end = geometry.side_span(geometry.piece_rect(layout, rid), SIDES.index(direction))
    return float(end - start)


def front_along(e, f, length=1.0):
    portal = part(e, "portal")
    if portal.get("face") == f and "hill_flank" in portal:
        low, high = portal["hill_flank"]
        return ((low + high) * 0.5 - 0.5) * float(geometry.GRID_SIZE)
    front = part(portal, "hand_front")
    if str(portal.get("face", "")) != f or "along" not in front or portal.get("gated", False):
        return None
    door = outer_crowns.door_along(portal.get("space"), str(e.get(f, "")), str(e.get("dir_" + f, "")))
    return hand_front.along(float(front["along"]) + (door or 0.0), length)


def reaches_over(rect, other, side):
    k = side % 2
    past = rect[k] - other[k] if side in (0, 3) else geometry.end(other)[k] - geometry.end(rect)[k]
    return float(past) > TOUCHING


def hill_neighbours(step, faces):
    layout = step.layout
    if len(faces) != 2 or faces["a"]["frame"] == "world" or faces["a"]["frame"] != faces["b"]["frame"]:
        return False
    a, b = faces["a"]["room"], faces["b"]["room"]
    if layout.storey_of(a) == layout.storey_of(b):
        return False
    side = SIDES.index(faces["a"]["dir"])
    back = (side + 2) % 4
    if faces["b"]["dir"] != SIDES[back]:
        return False
    if b in layout.beside(a, side) and a in layout.beside(b, back):
        return True
    lower, toward = (a, side) if layout.storey_of(a) < layout.storey_of(b) else (b, back)
    asked = step.overlay.rooms().get(lower, {}).get("ways") or {}
    return asked.get(SIDES[toward]) == "stairs" and geometry.stair_across(layout, a, b, side)


def shared_stretch(step, faces, passage=False):
    if len(faces) != 2 or faces["a"]["frame"] != faces["b"]["frame"]:
        return None
    layout = step.layout
    side = SIDES.index(faces["a"]["dir"])
    rooms = [faces[f]["room"] for f in FACES]
    if SIDES.index(faces["b"]["dir"]) != (side + 2) % 4 or not all(layout.of(r) for r in rooms):
        return None
    climb = abs(layout.storey_of(rooms[0]) - layout.storey_of(rooms[1]))
    if climb and not faces["a"].get("hill_join") and not (passage and climb == 1):
        return None
    rects = [geometry.piece_rect(layout, r) for r in rooms]
    if not geometry.intersects(rects[1], geometry.side_strip(rects[0], side)) or not reaches_over(*rects, side):
        return None
    return side, rects, geometry.overlap_along(*rects, side)


def hand_placed(edge, faces, shuts):
    return not shuts and any(front_along(edge, f) is not None for f in faces)


def hand_holds(step, edge, f, faces, rect, side, stretch):
    if front_along(edge, f) is None:
        return False
    if not edge.get("side_kit"):
        return True
    start, end = (float(value) for value in geometry.side_span(rect, side))
    window = faces[f]["window"]
    middle = (start + end) * 0.5 + float(window["at"][1 - side % 2]) * (end - start) / float(geometry.GRID_SIZE)
    half = float(window["width"]) * step.layout.scale_of(faces[f]["room"]) * 0.5 / float(geometry.GRID_SIZE)
    low, high = (float(value) for value in stretch)
    return low - TOUCHING <= middle - half and middle + half <= high + TOUCHING


def dry_stretch(step, faces, side, rects, low, high):
    spans = [(low, high)]
    for f, rect in zip(FACES, rects, strict=True):
        rid = faces[f]["room"]
        if not (step.overlay.rooms().get(rid) or {}).get("open_over_water"):
            continue
        toward = SIDES.index(faces[f]["dir"])
        line = (rect if toward in (0, 3) else geometry.end(rect))[side % 2]
        for below in step.layout.under(rid):
            if step.floors.water_terrain(below) not in vocab.terrain("water"):
                continue
            water = geometry.piece_rect(step.layout, below)
            near, far = geometry.side_span(water, 1 - side % 2)
            if not near <= line <= far:
                continue
            a, b = geometry.side_span(water, side)
            spans = [(x, y) for lo, hi in spans for x, y in ((lo, min(hi, a)), (max(lo, b), hi)) if x < y]
    return max(spans, key=lambda span: span[1] - span[0], default=(low, high))


def centre_windows(step, edge, faces, placed, *, check_water=False):
    natural = walk_opening.natural(edge)
    if natural:
        for face in faces.values():
            walk_opening.require_width(edge, face["window"]["width"])
    passage = str(edge.get("way_kind", "")) == "open" and not edge.get("door") and not edge.get("portal")
    shared = shared_stretch(step, faces, passage)
    if shared is None:
        return False, False
    side, rects, (low, high) = shared
    on_bank = False
    if check_water and passage and not placed:
        dry = dry_stretch(step, faces, side, rects, low, high)
        if dry != (low, high) and float(dry[1] - dry[0]) * float(geometry.GRID_SIZE) >= walk_opening.CLEAR_WAY:
            low, high = dry
            on_bank = True
    held = {f for f, rect in zip(FACES, rects, strict=True) if placed and hand_holds(step, edge, f, faces, rect, side, (low, high))}
    if natural and not held:
        length = float(high - low) * float(geometry.GRID_SIZE)
        scale = min(step.layout.scale_of(face["room"]) for face in faces.values())
        for face in faces.values():
            if face["window"]["width"] * scale > length + WINDOW_STEP:
                raise BadRow(f"{edge['key']}: opening exceeds shared stretch {length}")
    for f, rect in zip(FACES, rects, strict=True):
        if f in held:
            continue
        start, end = geometry.side_span(rect, side)
        offset = ((float(low) - float(start)) + (float(high) - float(end))) * 0.5
        faces[f]["window"]["at"][1 - side % 2] = snapped(offset * float(geometry.GRID_SIZE) / float(end - start))
    return not held, on_bank


def face_of(step, e, f, rid, door, size, scale):
    direction = str(e["dir_" + f])
    east, south = (float(n) * float(geometry.GRID_SIZE) * 0.5 for n in geometry.NORMALS[SIDES.index(direction)])
    along = front_along(e, f, side_length(step.layout, rid, direction))
    if along is not None:
        east, south = (east, -along) if direction in ("east", "west") else (along, south)
    portal = part(e, "portal")
    site = outer_crowns.land_plots().get(portal.get("space"))
    if site and portal.get("face") == f:
        if (rid, direction, far_of(e, f)) != (site["front"], site["way"], site["room"]):
            raise BadRow(f"{rid}: changed pasture entrance")
        into = outer_crowns.INTO[direction]
        deep = outer_crowns.plot_deep(site) * float(geometry.GRID_SIZE)
        east, south = east - into[0] * deep, south + into[1] * deep
    frame = step.layout.frame_of(rid) if step.layout.of(rid) else WORLD
    secret = secret_on(e, f)
    made = {"room": rid, "frame": "world" if frame == WORLD else str(frame), "dir": direction, "exit": bool(e.get("exit_" + f, False) or e.get("flight_" + f)),
            "far": far_of(e, f), "secret": secret,
            "window": {"at": [snapped(east), snapped(-south)], "width": kit_face.written(float(size[0]) * scale), "height": float(size[1])},
            "covered": covered_on(e, f)}
    if e.get("flight_" + f):
        made["stands"] = str(e["flight_" + f])
    if door and doors.leafless(step, e, f):
        made["leafless"] = True
    if behind_falls(step, rid, direction):
        made["falls"] = True
    if edge_way.unseen_face(e) == f:
        made["unseen"] = True
    return made


def behind_falls(step, rid, direction):
    entry = step.overlay.rooms().get(rid)
    return isinstance(entry, dict) and mouth_water.opening_behind(entry.get("waterfall"), direction)


def leaf_of(door, portal, size, scale, by, disagree):
    if not door:
        by["leaf"] = "no door in MUME's exit"
        return {"kind": "none"}
    leaf = {"kind": str(door.get("leaf", "")), "material": str(door.get("material", "")), "look": str(door.get("look", "")),
            "family": str(door.get("family", "")), "found_leaf": str(door.get("found_leaf", "")),
            "found_material": str(door.get("found_material", "")), "cover": str(door.get("cover", "")), "pivot": "left",
            "size": [kit_face.written(float(size[0]) * scale), float(size[1])]}
    if door.get("face") in FACES:
        leaf["face"] = str(door["face"])
    by["leaf"] = "EdgeWays.door() (DoorLook): " + str(door["by"].get("leaf", "")) if isinstance(door.get("by"), dict) else "EdgeWays.door() (DoorLook)"
    said = str(portal.get("leaf", ""))
    if said and said != leaf["material"] and said != leaf["kind"]:
        disagree.append({"field": "leaf", "lost": said, "by": "the portal's leaf (edge.portal)"})
    return leaf


STONE_MATERIALS = ("rock", "stone", "marble", "granite")
TIMBER_MATERIALS = ("timber", "")
SQUARE_LEAST_HEIGHT, SQUARE_LEAST_WIDTH = 2.4, 1.4
SQUARE_SHAPE = "square"


def door_kit(door, wear):
    return str(door.get("kit", wear.get("kit", "")))


def gate_of(e):
    return str(part(e, "doorway").get("of", ""))


def finish_of(step, e, leaf):
    said = [str(doors.door_read(step, str(e.get(f, "")), str(e.get("flight_" + f) or e.get("dir_" + f, ""))).get("material", "")) for f in FACES]
    return next((leaf["finishes"][metal] for metal in said if metal in leaf.get("finishes", {})), leaf.get("finish"))


def in_cave(e):
    for f in FACES:
        wear = part(e, "kit_" + f)
        if wear.get("cause") == "cave" or wear.get("family") == "natural":
            return True
    return str(part(e, "doorway").get("file", "")) in wall_kits.natural_gates()


def way_people(step, e):
    found = set()
    people = getattr(step, "people", None)
    for f in FACES:
        rid = str(e.get(f, ""))
        if rid and people is not None:
            said = str(people.of(rid))
            if said:
                found.add(said)
        wear = part(e, "kit_" + f)
        for word in (str(wear.get("culture", "")), str(wear.get("kit", "")), str(wear.get("kit", "")).split("_")[0]):
            got = folk.folk_of(word)
            if got:
                found.add(got)
    return found


def kit_matches_material(kit, material):
    stone = wall_kits.stone_leaf(kit)
    if material in STONE_MATERIALS:
        return stone
    if material in TIMBER_MATERIALS:
        return not stone
    return False


def hung_in(step, e, opening):
    if str(opening.get("shape", "")) != doorway_openings.STEPPED:
        return opening
    kept = wall_kits.part("stepped_heads")["arched_in"]
    for f in FACES:
        rid = str(e.get(f, ""))
        if rid and (str(step.catalogue.field(rid, "area", "")) in kept["areas"] or step.layout.space_of(rid) in kept["spaces"]):
            return dict(opening, shape=doorway_openings.ARCH)
    return opening


def other_stuff(kit, named, gate, material):
    said = material in STONE_MATERIALS or material == "timber"
    return said and not kit_matches_material(kit, material) and wall_kits.leaf_of(kit, named, gate) == wall_kits.leaf_of(kit, "", gate)


def plain_leaf(step, leaf, opening, door, e):
    if not opening:
        return None
    named = named_of(door)
    gate = gate_of(e)
    material = str(leaf.get("material", ""))
    for f in FACES:
        if not str(e.get(f, "")):
            continue
        kit = door_kit(door, part(e, "kit_" + f))
        if not kit or not kit_matches_material(kit, material):
            continue
        own = wall_kits.leaf_of(kit, named, gate)
        if own is not None and way_opening.model_fits(way_opening.model_name(own), bool(own.get("pair", False)), True, opening):
            return {"kit": kit, "leaf": own, "gate": gate if gate in wall_kits.row(kit).get("gate_leaves", {}) else "",
                    "by": "WallKits.leaf_of() of the walled face's kit fitted to the opening"}
    cave = in_cave(e)
    peoples = way_people(step, e)
    for entry in wall_kits.plain_leaves():
        if entry.get("cave") and not cave:
            continue
        if entry.get("people") and not (set(entry["people"]) & peoples):
            continue
        if entry.get("materials") and material not in entry["materials"]:
            continue
        own = wall_kits.leaf_from(entry)
        if own is not None and way_opening.model_fits(way_opening.model_name(own), bool(own.get("pair", False)), True, opening):
            return {"kit": "", "leaf": own, "gate": "", "by": "WallKits.plain_leaves() by people and material"}
    return None


def model_entry(step, kit, own, gate, e):
    model = {"kit": kit, "file": wall_kits.leaf_path(own), "size": [kit_face.written(float(np.float32(v))) for v in own["size"]],
             "pair": bool(own.get("pair", False))}
    if gate:
        model["gate"] = gate
    finish = finish_of(step, e, own)
    if finish:
        model["finish"] = finish
    return model


def fitted(step, leaf, opening, door, e, by):
    if str(leaf.get("kind", "none")) == "none":
        return leaf, None
    owns = []
    named = named_of(door)
    gate = gate_of(e)
    stepped = str(opening.get("shape", "")) == doorway_openings.STEPPED
    material = str(leaf.get("material", ""))
    for f in FACES:
        if not str(e.get(f, "")):
            continue
        kit = door_kit(door, part(e, "kit_" + f))
        unfit = not kit or (stepped and other_stuff(kit, named, gate, material))
        owns.append(None if unfit else wall_kits.leaf_of(kit, named, gate))
    chosen = way_opening.fitted_leaf(str(leaf["kind"]), opening, owns)
    if chosen["kind"] != str(leaf["kind"]) or chosen["why"]:
        by["leaf"] = str(by.get("leaf", "")) + "; %s: a %s (WayOpening.fitted_leaf(), FIX.922)" % (chosen["why"], chosen["kind"])
    leaf["kind"] = chosen["kind"]
    fallback = None
    if leaf["kind"] == way_opening.ARCHED_LEAF and not chosen["own"]:
        fallback = plain_leaf(step, leaf, opening, door, e)
        if fallback is None and stepped:
            leaf["kind"] = "slab" if material in STONE_MATERIALS else way_opening.PLANK
            by["leaf"] = str(by.get("leaf", "")) + "; no square model leaf of this shape and material: a %s" % leaf["kind"]
        elif fallback is None:
            leaf["plain"] = True
    if opening:
        leaf["opening"] = dict(opening)
    return leaf, fallback


def square_leaf(step, leaf, opening, e):
    """{opening, model, by}: the square opening and the leaf of a door the cave shell draws, where no kit doorway stands: the first plain_leaves row
    of the way's people and the door's material whose model is square, scaled evenly to the arch's height. None where no row has one, or the opening
    would be lower than SQUARE_LEAST_HEIGHT or narrower than SQUARE_LEAST_WIDTH. way_records.set_walls() takes it by fact side.shell_take."""
    peoples = way_people(step, e)
    material = str(leaf.get("material", ""))
    height = float(opening.get("height", 0.0))
    for entry in wall_kits.plain_leaves():
        if entry.get("people") and not (set(entry["people"]) & peoples):
            continue
        if entry.get("materials") and material not in entry["materials"]:
            continue
        own = wall_kits.leaf_from(entry)
        got = doorway_openings.leaves().get(way_opening.model_name(own)) if own is not None else None
        if not got or str(got["shape"]) == doorway_openings.ARCH or bool(own.get("pair", False)):
            continue
        width = kit_face.written(round(height * float(got["width"]) / float(got["height"]), 2))
        if height >= SQUARE_LEAST_HEIGHT and width >= SQUARE_LEAST_WIDTH:
            return {"opening": dict(opening, shape=SQUARE_SHAPE, width=width), "model": model_entry(step, "", own, "", e),
                    "by": "WallKits.plain_leaves() by people and material: a square leaf where the cave shell draws the door"}
    return None


def seat_details(step, kind, named, door, e, f, by, fallback=None):
    wear = part(e, "kit_" + f)
    got = {}
    if kind == "kit":
        if fallback is not None:
            got["model"] = model_entry(step, fallback["kit"], fallback["leaf"], fallback["gate"], e)
            by["leaf_model"] = fallback["by"]
        else:
            kit = door_kit(door, wear)
            gate = gate_of(e)
            own = wall_kits.leaf_of(kit, named, gate)
            if own is not None:
                got["model"] = model_entry(step, kit, own, gate if gate in wall_kits.row(kit).get("gate_leaves", {}) else "", e)
                by["leaf_model"] = "WallKits.leaf_of() of the kit and the door's name, per face"
    elif kind == "slab":
        got["slab"] = {"kit": str(wear.get("kit", "")), "family": str(wear.get("family", ""))}
    elif kind in PICTURED:
        got["pictured"] = door_look.pictured(step.catalogue, str(e.get(f, "")), str(e.get("dir_" + f, "")))
    return got


def covering_of(step, door, e):
    said = [str(door.get("called", "")), str(door.get("named", ""))]
    said += [str(doors.door_read(step, str(e.get(f, "")), str(e.get("dir_" + f, ""))).get("look", "")) for f in FACES]
    text = " ".join(said).lower()
    return [name for name, pattern in COVERINGS if words.compiled(pattern).search(text)]


def leaf_details(step, leaf, door, e, by, fallback=None):
    kind = str(leaf.get("kind", "none"))
    named = named_of(door)
    if kind == "furniture":
        piece = door_look.furniture_of(named)
        leaf["furniture"] = {name: piece[name] for name in ("piece", "width", "height", "depth", "lie")}
    elif kind == "cloth":
        leaf["cloth"] = door_look.cloth_of(named)
    elif kind in GROWN:
        growth = door.get("growth")
        if isinstance(growth, dict):
            leaf["growth"] = {"style": str(growth.get("style", "")), "tall": growth.get("tall", 0.0), "thorny": bool(growth.get("thorny", False))}
    if kind in SEATED:
        plain = bool(leaf.get("plain", False))
        leaf["per_face"] = {f: {} if plain else seat_details(step, kind, named, door, e, f, by, fallback) for f in FACES if str(e.get(f, ""))}
    if kind in CARVED and str(door.get("model", "")):
        leaf["carved"] = {"file": str(door["model"]), "named": named}
        by["leaf_carved"] = "data/door_models.json by the door's name (EdgeWays' door record `model`)"
    if str(door.get("carving", "")):
        leaf["carving"] = str(door["carving"])
        by["leaf_carving"] = "door_look.carving_of() (EdgeWays' door record `carving`)"
    if kind in door_look.BANK_LEAVES:
        covering = covering_of(step, door, e)
        if covering:
            leaf["covering"] = covering
            by["leaf_covering"] = "the door's name and read words name a covering of the boulder (COVERINGS), drawn on it by WayLooks.hang_boulder_leaf()"
    if kind != "none":
        leaf["scale"] = float(door["size"]) if door.get("size") is not None else 1.0
    return leaf


def rock_face(e, leaf, faces):
    if leaf.get("found_leaf") != "rock" and leaf.get("kind") not in door_look.INLAID_LOOKS:
        return ""
    if len(faces) != 2 or faces["a"]["frame"] != faces["b"]["frame"]:
        return ""
    outside = [f for f in FACES if edge_way.class_of(e, f) in edge_way.OPEN_CLASSES + edge_way.WATER_CLASSES]
    return outside[0] if len(outside) == 1 else ""


def frame_of(e, portal, own_gate, by, disagree):
    if own_gate:
        by["frame"] = "the arch of the town's own ring gate, laid with the ring (doors.town_gate())"
        return {"kind": "none", "file": "", "piece": ""}
    doorway, arch, prop, door = part(e, "doorway"), part(e, "arch"), part(e, "doorway_prop"), part(e, "door")
    named = []
    if doorway.get("piece") == gate_tower.KIND:
        named.append((gate_tower.frame(gate_tower.held_by(e)), "the gate tower over the way (bake/shared/gate_tower.py)"))
    elif str(doorway.get("piece", "")).startswith(GATE_PIECES):
        named.append(({"kind": "kit_gate", "file": str(doorway.get("file", "")), "piece": str(doorway["piece"])}, "the kit's doorway (edge.doorway)"))
    if arch or bool(prop.get("loose_arch", False)):
        named.append(({"kind": "arch", "file": "", "piece": str(arch.get("kind", prop.get("kind", "")))},
                      "edge.arch" if arch else "edge.doorway_prop loose_arch"))
    if int(door.get("palisade", 0)) >= GATE_TOWERS_FROM:
        named.append(({"kind": "gate_towers", "file": "", "piece": GATE_TOWER_PIECE}, "the palisade's gate (door.palisade)"))
    if portal:
        named.append(({"kind": "portal", "file": str(portal.get("entrance_model", "")), "piece": str(portal.get("piece", ""))},
                      "the portal (edge.portal)"))
    if not named:
        by["frame"] = "nothing names a frame"
        return {"kind": "none", "file": "", "piece": ""}
    by["frame"] = named[0][1]
    for lost, why in named[1:]:
        disagree.append({"field": "frame", "lost": lost["kind"], "by": why})
    return named[0][0]


def within(layout, e, space):
    return all(layout.frame_of(str(e.get(f, ""))) == space for f in FACES if e.get(f))


def hobbit_door(step, e, portal):
    return str(portal.get("piece", "")) in door_models.HOUSE_ICONS and str(part(e, "door").get("leaf", "")) in door_look.BUILT_LEAVES \
        and portals.Portals(step).hobbit_house(e)


def model_of(step, e, portal):
    if portal.get("gated", False):
        return "", ""
    model = "" if portal.get("piece") == "window" else str(portal.get("entrance_model", ""))
    if not model and portal and str(portal.get("piece", "")) not in LAND_PIECES:
        model = str(portal.get("model", ""))
    if model:
        return "model:" + str(portal.get("space", "")), "the portal's entrance model draws leaf, cover and frame"
    if any(outer_crowns.own_leaf(portal.get("space"), str(e.get(f, "")), str(e.get("dir_" + f, ""))) for f in FACES):
        return "model:" + str(portal.get("space", "")), "the outer plan of the place hangs a leaf of its own on this way (outer_crowns.own_leaf())"
    if hobbit_door(step, e, portal):
        return "model:" + str(portal.get("space", "")), "the hobbit's house at this front has a round door of its own (SmialModel, FIX.1539)"
    layout = step.layout
    spaces = {f: layout.space_of(str(e.get(f, ""))) for f in FACES if e.get(f) and layout.of(str(e.get(f, "")))}
    home = part(e, "home")
    own_door = home.get("face") if home.get("house") == "model" and str(part(e, "door").get("leaf", "")) not in GROWN else None
    for f, space in spaces.items():
        if space == WORLD or spaces.get("b" if f == "a" else "a") == space or within(layout, e, space):
            continue
        if layout.house_model(str(e.get(f, ""))):
            return "model:" + str(space), "SpaceRead.house_model(): the house model's own leaves (HouseDoor)"
        if f == own_door:
            return "model:" + str(space), "the legend home's model house has a door of its own (edge.home.house)"
    return "", ""


def drawer_of(step, e, portal, faces, shuts):
    one_frame = len(faces) == 2 and faces["a"]["frame"] == faces["b"]["frame"]
    model, by_model = model_of(step, e, portal)
    at_marker = str(portal.get("piece", "")) in portal_look.MARKER_PIECES
    if model and not (shuts and (one_frame or at_marker)):
        return model, by_model
    doorway = part(e, "doorway")
    kit = str(doorway.get("kit", ""))
    if str(doorway.get("piece", "")).startswith(GATE_PIECES) and kit and not wall_kits.hangs_leaf(kit):
        return "model:kit:" + kit, "WallKits.hangs_leaf() false: the kit's doorway carries its own doors (DoorArch)"
    return "way_object", MEASURED_LATER if model else "WayObject"


def window_by(e, door, kind, opening, shared, placed):
    if opening:
        cut = "the doorway piece's opening (edge.doorway.opening, WayOpening, FIX.922)"
    else:
        cut = ("door_window(): data/folk_sizes.json, the least door of %s" % folk_of(e, door) if kind == "door" else "WaySides.WINDOWS[kind]") \
            + " x the door's size"
    centre = "shared stretch midpoint" if shared else "the hand's front (edge.portal.hand_front.along)" if placed else "the middle of the room's own side"
    if "hill_flank" in part(e, "portal"):
        centre = "outer face on the flank of the hillside path, inside face centred"
    return cut + "; at: " + centre + "; its depth the side stage's (face.wall)"


def row(step, e):
    if not any(e.get(field) for field in ("exit_a", "exit_b", "flight_a", "flight_b")):
        return {}
    if str(e.get("dir_a", "")) not in SIDES:
        return {}
    door, portal = part(e, "door"), part(e, "portal")
    by, disagree = {}, []
    kind = kind_of(e, by)
    opening = hung_in(step, e, opening_of(e))
    size = [opening["width"], opening["height"]] if opening else door_window(e, door) if kind == "door" else WINDOWS[kind]
    scale = float(door.get("size", 1.0)) if door and not opening else 1.0
    faces = {}
    for f in FACES:
        rid = str(e.get(f, ""))
        if rid and str(e.get("dir_" + f, "")) in SIDES:
            faces[f] = face_of(step, e, f, rid, door, size, scale)
    shuts = bool(door) and doors.mume_door(step, e)
    placed = hand_placed(e, faces, shuts)
    if not placed and hill_neighbours(step, faces):
        faces["a"]["hill_join"] = True
    shared, on_bank = centre_windows(step, e, faces, placed, check_water=True)
    by["window"] = window_by(e, door, kind, opening, shared, placed)
    if on_bank:
        by["window"] += " above the dry bank"
    if any(face.get("falls") for face in faces.values()):
        by["falls"] = ("the room's waterfall comes down on the side with its dark opening behind (mouth_water.opening_behind()): the falling "
                       "water and its opening are the way in, never a rock or a door piece (MAPEDIT.25, FIX.1095); WayObject draws nothing there")
    by["cover"] = "Doors.covers(): a secret the face's own room does not describe openly (ADR 0504, FIX.1508); its look the side stage's (face.cover)"
    own_gate = bool(door) and doors.town_gate(step, e) != ""
    leaf = leaf_of(door, portal, size, scale, by, disagree)
    leaf, fallback = (leaf, None) if own_gate or doors.on_course_gate(step, e) else fitted(step, leaf, opening, door, e, by)
    leaf = leaf_details(step, leaf, door, e, by, fallback)
    seen_from = rock_face(e, leaf, faces)
    if seen_from:
        leaf["rock_face"] = seen_from
        by["rock_face"] = "the one face under the sky or on water (edge.class_pair): a door in the rock is laid toward it, whichever room hangs it"
    if kind == "door" and leaf["kind"] == way_opening.ARCHED_LEAF and str(opening.get("shape", "")) == doorway_openings.ARCH \
            and (leaf.get("plain") or fallback is not None):
        square = square_leaf(step, leaf, opening, e)
        if square:
            leaf["square"] = square
    frame = frame_of(e, portal, own_gate, by, disagree)
    drawer, by_drawer = drawer_of(step, e, portal, faces, shuts)
    made = {"key": str(e.get("key", "")), "faces": faces, "kind": kind, "leaf": leaf, "frame": frame, "opening": dict(opening),
            "states": ["open", "closed"] if shuts else ["open"], "drawer": drawer, "by": dict(by, drawer=by_drawer)}
    if on_bank:
        made["on_bank"] = True
    if walk_opening.natural(e):
        made["way_kind"] = e["way_kind"]
    if disagree:
        made["disagree"] = disagree
    refuse(made)
    return made


class BadRow(ValueError):
    pass


def refuse(made):
    key, faces = made["key"], made["faces"]
    room = next((str(faces[f].get("room", "")) for f in FACES if f in faces), key)
    if "a" not in faces:
        raise BadRow("room %s: the way %s has no side of its own room (no face a)" % (room, key))
    for f, face in faces.items():
        if not face.get("room") or face.get("dir") not in SIDES:
            raise BadRow("room %s: face %s of the way %s names no room or no side" % (room, f, key))
        if not face.get("window"):
            raise BadRow("room %s: face %s of the way %s has no window" % (face["room"], f, key))
    named = "|".join("%s:%s" % (faces[f]["room"], faces[f]["dir"]) if f in faces else "" for f in FACES)
    if named != key:
        raise BadRow("room %s: the way %s is keyed by other faces than its own (%s)" % (room, key, named))
    if not made["kind"] or not made["drawer"]:
        raise BadRow("room %s: the way %s has no kind or no drawer" % (room, key))


def section(step, edges):
    rows = {}
    for e in edges:
        made = row(step, e)
        if made:
            rows[str(e["key"])] = made
    return {"schema": SCHEMA, "rows": rows}
