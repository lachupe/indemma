"""No kit wall in the open world (FEAT.271 step 5; the user, 2026-11-25: no kit walls anywhere in the open world): on the world's land and
its storeys the bake lays a kit wall only as a building model's inside (side_kits.model_inside(), side_small.under_model(): the header's
`inside_only`, seen with the model taken off); every other side with kit facts is the land's own course. A rule test on synthetic edges and
a contract on the baked side_pieces.bin (MUME_WORLD_FINE, else data/world): no kit module on the world's frame outside a building's inside,
but the rooms tools/place_by_hand/house_exceptions.json names (a ratchet at 0, it only falls).

    python3 -m unittest tests.test_open_world_kits
"""
# reads: world
import gzip
import json
import os
import unittest

import numpy as np

from bake.coarse_plan import plan_world as pw
from bake.edges import door_look, kit_face
from bake.room_rules import wall_kits
from bake.shared import kit_ways
from bake.side_pieces import side_compose as sc
from bake.side_pieces import side_kits as sk
from bake.side_pieces import side_pieces as sp
from tests.old_bake_support import needs_bake
from tests.test_side_kits import KIT_TABLE, closed, face, ground_of, room, stone

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
# The kit modules (side_kits: a cave kit's rock, a worked stone kit, a culture's wall kit, a wall look's built piece); a town's wall modules
# (props), a ring's and a row's house models (town) are not kit walls.
MODULES = ("kit:cavekit/", "kit:dungeonkit/", "kit:wallkits/", "kit:look/")
CEILING = 0      # only falls


def open_world(over=None, **rooms):
    return {"rooms": rooms, "open_world": True, "over": over or {}}


class Rule(unittest.TestCase):
    def test_no_kit_wall_on_the_open_world_but_under_a_model(self):
        world = open_world(f=room(0, 0), h=room(1, 0, "INDOORS"))
        for e in (closed("f", "east", "h", "west", kit_a=face(), kit_b=face()),           # a cave's rock on the land
                  closed("h", "east", kit_a=stone("building")),                           # a house's wall with nobody across
                  closed("f", "east", "h", "west", kit_a=stone(), kit_b=stone("building")),
                  closed("f", "east", "h", "west", kit_a=face())):                        # a face its room's builders kept
            self.assertIsNone(sk.decide(world, e), e["key"])
        world["over"] = {"h": "building"}
        self.assertEqual(sk.decide(world, closed("h", "east", kit_a=stone("building"))), "lay")      # the building's inside
        self.assertEqual(sk.decide(world, closed("f", "east", "h", "west", kit_a=face())), "client")    # its lone face (side_kits.lone_face())

    def test_a_field_wall_stays_a_course(self):
        world = open_world(f=room(0, 0), g=room(0, 1))
        self.assertEqual(sk.decide(world, closed("f", "north", "g", "south", kit_a=stone(), kit_b=stone())), "field")

    def test_a_frame_keeps_its_kit_walls(self):
        world = {"rooms": {"f": room(0, 0), "c": room(1, 0)}, "framed": True}
        self.assertEqual(sk.decide(world, closed("f", "east", "c", "west", kit_a=face(), kit_b=face())), "lay")

    def test_an_indoors_room_of_the_open_world_takes_the_land_its_name_says(self):
        world = open_world()
        self.assertEqual(sc.land_terrain(world, "1", {"terrain": "INDOORS", "name": "Utterly Dark Forest"}), "FOREST")
        self.assertEqual(sc.land_terrain(world, "1", {"terrain": "INDOORS", "name": "On High Branches"}), "FOREST")
        self.assertEqual(sc.land_terrain(world, "1", {"terrain": "INDOORS", "name": "A Very Dark Misty Place"}), "INDOORS")
        world["over"] = {"1": "building"}
        self.assertEqual(sc.land_terrain(world, "1", {"terrain": "INDOORS", "name": "Forest Shelter"}), "INDOORS")     # a model's room is its building
        self.assertEqual(sc.land_terrain({"rooms": {}}, "1", {"terrain": "INDOORS", "name": "Dark Forest"}), "INDOORS")   # a frame's room


ELVEN = dict(KIT_TABLE, elven={"base": "worked", "files": {"wall": "elven/wall", "wall_detail": "elven/wall", "corner": "elven/corner",
                                                       "gate": "elven/gate-open", "gate_open": "elven/gate-open", "wall_half": "elven/wall-half"},
                            "variants": {}, "share": 1.0, "own": [1.0, 1.0, 1.0]})
GATE = {"piece": "gate_open", "file": "wallkits/elven/gate-open", "family": "worked", "opening": {"width": 1.7, "height": 3.6, "shape": "arch"}}


def lane(named):
    rooms = {"s": room(0, 0, "CITY"), "n": room(0, 1, "CITY")}
    way = closed("s", "north", "n", "south", kind="opening", way_kind="open", doorway=dict(GATE), exit_a=True, exit_b=True, discovery={"secret": False},
                 kit_a=stone(kit="elven"), kit_b=stone(kit="elven"))
    world = pw.make_world(rooms)
    world.update(plates={}, open_world=True, over={}, kit_ways={way["key"]} if named else set())
    return world, [way]


class NamedWay(unittest.TestCase):
    def setUp(self):
        sk.use({"edges": [], "kit_table": ELVEN})
        self.addCleanup(sk.use, {"edges": []})

    def test_an_unnamed_way_of_the_open_land_is_never_a_kit_wall(self):
        world, edges = lane(False)
        self.assertEqual(sk.decide(world, edges[0]), "field")
        world["rooms"]["n"]["terrain"] = "INDOORS"
        self.assertIsNone(sk.decide(world, dict(edges[0], kit_a=stone("building", "elven"), kit_b=stone("building", "elven"))))

    def test_a_named_way_is_laid_in_a_whole_kit_wall_with_the_kits_gate(self):
        world, edges = lane(True)
        self.assertEqual(sk.decide(world, edges[0]), "lay")
        composed = sc.compose(world, edges)
        result = sp.verify(sp.run(world, edges, {"sides": composed["sides"], "runs": composed["runs"]}, ground_of(lambda X, Y: np.full(X.shape, 10.0))),
                           world, edges, {"sides": composed["sides"], "runs": composed["runs"]}, ground_of(lambda X, Y: np.full(X.shape, 10.0)))
        pieces = result["pieces"][edges[0]["key"]]
        meshes = {p.mesh for p in pieces}
        self.assertTrue(any(m.startswith("kit:wallkits/elven/gate-open") for m in meshes), meshes)
        self.assertTrue(any(m.startswith("kit:wallkits/elven/wall") for m in meshes), meshes)
        self.assertFalse(any("town_wall" in m for m in meshes), meshes)

    def test_a_named_way_needs_its_doorway(self):
        world, edges = lane(True)
        edge = {k: v for k, v in edges[0].items() if k != "doorway"}
        self.assertNotEqual(sk.decide(world, edge), "lay")

    def test_each_named_way_gives_the_wall_kit_of_its_city(self):
        self.assertEqual(kit_ways.kits(), {"1685:north|1686:south": "havens_wall", "8050:north|105212:south": "rivendell_wall"})
        self.assertEqual(kit_ways.kit_of({"a": "105212", "dir_a": "south", "b": "8050", "dir_b": "north"}), "rivendell_wall")
        self.assertEqual(kit_ways.kit_of({"a": "8045", "dir_a": "west", "b": "8013", "dir_b": "east"}), "")

    def test_the_hand_data_names_the_two_elven_archways_with_the_users_words(self):
        with open(os.path.join(ROOT, "tools", "place_by_hand", "house_exceptions.json"), encoding="utf-8") as handle:
            ways = json.load(handle)["kit_ways"]
        self.assertEqual(sorted(ways), ["1685:north|1686:south", "8050:north|105212:south"])
        self.assertEqual(sk.named_ways(), frozenset(ways))
        for row in ways.values():
            self.assertIn("They should be elven. Send to house kit anyways.", row["words"])


@needs_bake
def kit_sides(folder):
    """{edge key: kit modules} laid on the world's frame (frame 0, any storey) of folder's side_pieces.bin outside the header's `inside_only`;
    None where there is no baked file, or one baked before the rule."""
    path = os.path.join(folder, "side_pieces.bin")
    if not os.path.exists(path):
        return None
    from bake.side_pieces import side_pieces_file
    header, body = side_pieces_file.read(path)
    if header.get("open_world_kits") != "model_inside":
        return None         # baked before the rule (bake/side_pieces/side_frames.py encode()): the next bake is held to it
    world = np.zeros(len(body), bool)
    for _, _, first, count, frame, _ in header.get("tiles") or ():
        world[first:first + count] = frame == 0
    modules = np.array([str(m).startswith(MODULES) for m in header["meshes"]] or [False])
    inside = set(header.get("inside_only") or ())
    out = {}
    for i in np.nonzero(world & modules[body["mesh"]])[0]:
        key = header["edges"][int(body["edge"][i])]
        if key not in inside:
            out[key] = out.get(key, 0) + 1
    return out


def real_words(*ids):
    """The description of each room id, as data/map/rooms holds it."""
    found, taken = {}, None
    folder = os.path.join(ROOT, "data", "map", "rooms")
    for name in sorted(os.listdir(folder)):
        with open(os.path.join(folder, name), encoding="utf-8") as handle:
            reading = False
            for line in handle:
                line = line.rstrip("\n")
                if line.startswith("id "):
                    taken = line[3:].strip() if line[3:].strip() in ids else None
                    reading = False
                elif line == "description":
                    reading = taken is not None
                elif reading and line.startswith("|"):
                    found[taken] = found.get(taken, "") + " " + line[1:]
                elif not line.startswith("|"):
                    reading = False
    return found


class CityArches(unittest.TestCase):
    """The words pick the small or the carved arch of a city's wall kit, once, where the arch is made."""

    def test_the_words_give_the_form(self):
        self.assertEqual(door_look.arch_form(["A small arch leads on."]), "small")
        self.assertEqual(door_look.arch_form(["A low archway leads on."]), "small")
        self.assertEqual(door_look.arch_form(["", "An archway with leaf carvings."]), "carved")
        self.assertEqual(door_look.arch_form(["A plain archway."]), "")

    def test_the_form_is_set_on_an_open_elven_arch_only_and_once(self):
        self.assertEqual(door_look.with_form({"kind": "elven_open", "kit": "elven"}, ["A small arch."])["form"], "small")
        self.assertEqual(door_look.with_form({"kind": "elven_open", "kit": "elven", "form": "carved"}, ["A small arch."])["form"], "carved")
        self.assertNotIn("form", door_look.with_form({"kind": "timber", "kit": "timber"}, ["A small arch."]))
        self.assertEqual(door_look.with_form({}, ["A small arch."]), {})

    def test_the_form_picks_the_piece_and_falls_back(self):
        self.assertEqual(kit_face.wanted_pieces({"arch": {"form": "small"}}, "gate_open"), ("gate_small", "gate_open"))
        self.assertEqual(kit_face.wanted_pieces({"arch": {}}, "gate_open"), ("gate_open",))
        self.assertEqual(kit_face.wanted_pieces({"arch": {"form": "small"}}, "gate"), ("gate",))
        self.assertEqual(kit_face.wanted_pieces({}, "gate_rock"), ("gate_rock", "gate"))


class CityArchChain(unittest.TestCase):
    """The real words of the two named archways, through the edge step, the place rule and the doorway, to the piece laid."""

    WORDS = real_words("1685", "1686", "8050", "105212", "8045", "8013")

    def laid(self, first, second, direction, space, culture="elven"):
        from bake.room_rules.room_facts.people import People
        from tests.test_edges_doors import emitted, piece, way, world
        back = {"north": "south", "south": "north", "east": "west", "west": "east"}[direction]
        rooms = {first: {direction: way([second])}, second: {back: way([first])}}
        step = world(rooms, [(first, direction, second)], said={first: self.WORDS[first], second: self.WORDS[second]}, terrain="CITY")
        for rid in (first, second):
            piece(step, rid)["space"] = space
        step.people = People({first: [culture, "test"], second: [culture, "test"]})
        made = emitted(step)
        record = made.get("%s:%s|%s:%s" % (first, direction, second, back)) or made["%s:%s|%s:%s" % (second, back, first, direction)]
        return record, kit_face.doorway(record)

    def test_crab_lane_to_the_back_yard_lays_the_small_havens_arch(self):
        record, doorway = self.laid("1685", "1686", "north", "space:the-grey-havens")
        self.assertEqual(record["arch"]["form"], "small")
        self.assertEqual((doorway["kit"], doorway["file"]), ("havens_wall", "house_parts/grey_havens/gate-small"))

    def test_the_stairway_to_the_graceful_archway_lays_the_carved_rivendell_arch(self):
        record, doorway = self.laid("8050", "105212", "north", "space:rivendell-2")
        self.assertEqual(record["arch"]["form"], "carved")
        self.assertEqual((doorway["kit"], doorway["file"]), ("rivendell_wall", "house_parts/rivendell/gate-carved"))

    def test_a_small_arch_no_one_named_keeps_its_own_wall_and_gate(self):
        record, doorway = self.laid("8045", "8013", "west", "space:rivendell-2")
        self.assertEqual(record["arch"]["form"], "small")
        self.assertEqual((doorway["kit"], doorway["file"]), ("rivendell_wall", "house_parts/rivendell/gate"))


class CityKitRows(unittest.TestCase):
    def test_no_place_row_gives_a_kit_with_a_small_or_carved_gate(self):
        with open(os.path.join(ROOT, "data", "props", "wall_kits.json"), encoding="utf-8") as handle:
            data = json.load(handle)
        formed = {name for name, kit in data["kits"].items() if {"gate_small", "gate_carved"} & set(kit.get("files", {})) and not kit.get("keeps_to_room")}
        self.assertEqual(formed, {"rivendell_wall", "havens_wall"})
        given = {kit for row in data["places"].values() for kit in wall_kits.stands_for(row).values()}
        self.assertEqual(given & formed, set())
        self.assertEqual(formed, {kit_ways.kits()[key] for key in kit_ways.kits()})


class Baked(unittest.TestCase):
    def test_no_kit_module_on_the_world_outside_a_buildings_inside(self):
        folder = os.environ.get("MUME_WORLD_FINE") or os.path.join(ROOT, "data", "world")
        sides = kit_sides(folder)
        if sides is None:
            self.skipTest("no side_pieces.bin baked with the rule in " + folder)
        with open(os.path.join(ROOT, "tools", "place_by_hand", "house_exceptions.json"), encoding="utf-8") as handle:
            hand = json.load(handle)
        excepted, named = set(hand["rooms"]), set(hand.get("kit_ways") or ())
        left = sorted(k for k in sides if k not in named and not {h.split(":")[0] for h in k.split("|") if h} & excepted)
        self.assertLessEqual(len(left), CEILING, "kit walls in the open world, seen from outside: %s" % left[:12])


if __name__ == "__main__":
    unittest.main()
