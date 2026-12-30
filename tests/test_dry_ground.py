import copy
import os
import sys
import unittest
from types import SimpleNamespace
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake.land import knowledge, sea_rules, settle, side_ground, water_levels, water_rules  # noqa: E402
from bake.land.fine import attach_natural  # noqa: E402
from bake.land.knowledge import LAYER_DEFAULTS  # noqa: E402
from bake.land.room_heights import room_heights  # noqa: E402
from bake.room_rules import settle_input  # noqa: E402
from bake.shared import dry_ground  # noqa: E402
from bake.side_pieces import side_compose  # noqa: E402
from bake.surface import cover_stage, land_compile, land_trench, paint_classes  # noqa: E402
from bake.surface.land_world import Room  # noqa: E402
from bake.water import marsh  # noqa: E402

SETTINGS = {"prior_weight": 0.12, "step_max": 2.4, "rough_step_max": 4.6, "climb_max": 6.9, "terrain_lift": {}, "water_below": 0.6,
            "water_drop": 8.0}
WET = 2
SIZE = 8


def room(name, terrain, x, y, exits=()):
    return {"name": name, "server": "", "terrain": terrain, "x": x, "y": y, "z": 0, "area": "", "desc": "",
            "exits": [(way, [to], list(flags)) for way, to, *flags in exits]}


def ford():
    return {"1": room("River", "WATER", 0, 1, [("south", "2", "FLOW")]),
            "2": room("Dried-up Ford", "SHALLOW", 0, 0, [("south", "3", "FLOW"), ("north", "1"), ("east", "4")]),
            "3": room("River", "SHALLOW", 0, -1, [("north", "2")]),
            "4": room("Bridge", "ROAD", 1, 0, [("west", "2"), ("east", "5")]),
            "5": room("Bank", "FIELD", 2, 0, [("west", "4")])}


def settled(natural, beds=()):
    return {"natural": natural, "dry": {rid: "bed" if rid in beds else "land" for rid in natural}}


def settling(rooms):
    cells = {i: [r["x"], r["y"], 0] for i, r in rooms.items()}
    return settle.Settling(rooms, cells, {"surface_ids": list(rooms), "bridges": ["4"]}, lambda x, y: 0.0)


FLOORS = {"1": 0.0, "2": 0.0, "3": 0.0, "4": 4.0, "5": 4.0}


class Settled(unittest.TestCase):
    def test_unstated_it_is_water_and_no_bank(self):
        rooms = ford()
        attach_natural(rooms, settled({}))
        self.assertTrue(water_rules.water_room(rooms["2"]))
        self.assertNotIn(("4", "2"), list(settle.deck_banks(settling(rooms), FLOORS)))

    def test_stated_dry_it_has_no_reach_and_the_deck_lands_on_it(self):
        rooms = ford()
        attach_natural(rooms, settled({"2": "FIELD"}))
        water = {i: {"rect": (r["x"] - 0.5, r["y"] - 0.5, 1.0, 1.0), "cx": r["x"], "cy": r["y"], "name": r["name"], "terrain": r["terrain"], "exits": r["exits"]}
                 for i, r in rooms.items() if water_rules.water_room(r)}
        self.assertEqual(sorted(water), ["1", "3"])
        self.assertEqual(water_rules.channel_pairs([("1", "2"), ("2", "3")], rooms), [])
        self.assertNotIn("2", water_levels.water_levels(water, {i: 0.0 for i in water}, {}, set(), []))
        floors = dict(FLOORS)
        self.assertIn(("4", "2"), list(settle.deck_banks(settling(rooms), floors)))
        moved, unmet = settle.bank_steps(settling(rooms), floors)
        self.assertEqual((list(moved), unmet), (["2"], []))
        self.assertLessEqual(abs(floors["4"] - floors["2"]), settle.STEP_MAX + 1e-6)

    def test_the_record_names_the_dry_rooms_alone_and_the_map_keeps_its_terrain(self):
        rooms, own = ford(), ford()
        attach_natural(rooms, settled({"2": "FIELD", "5": "HILLS"}, ["2"]))
        record = dry_ground.record_of(rooms)
        self.assertEqual(record, {"2": {"terrain": "FIELD", "ground": "bed"}})
        self.assertEqual(rooms["5"]["terrain"], "FIELD", "a natural place on land keeps the map's terrain")
        before = copy.deepcopy(own)
        laid = dry_ground.laid(own, record)
        self.assertEqual((laid["2"]["terrain"], laid["2"]["dry_ground"], own), ("FIELD", "bed", before))
        self.assertEqual(dry_ground.laid({2: dict(own["2"])}, record)[2]["terrain"], "FIELD", "whole-number ids too")

    def test_water_over_a_natural_place_on_land_that_no_line_states_dry_keeps_its_terrain(self):
        rooms = ford()
        settle_document = {"natural": {"2": "FIELD"}, "dry": {}}
        attach_natural(rooms, settle_document)
        self.assertEqual((rooms["2"]["terrain"], rooms["2"]["natural"], dry_ground.record_of(rooms)), ("SHALLOW", "FIELD", {}))
        self.assertFalse(water_rules.water_room(rooms["2"]))
        world = {2: Room(2, "k2", "Ford", "A", 0, {}, None, None, None, "SHALLOW", 0, 0)}
        self.assertEqual(land_compile.dry_laid(world, settle_document), (world, {}))

    def test_a_relief_reading_of_a_room_dried_since_still_fits_the_map(self):
        rooms = ford()
        attach_natural(rooms, settled({"2": "FIELD"}))
        read = {"height": 1.0, "at": [0, 0], "name": "Dried-up Ford", "terrain": "SHALLOW"}
        reading = {"area": "a", "rooms": {"k2": read}, "ring": []}
        self.assertEqual(knowledge.relief_problem(reading, "r", "a", {"k2": rooms["2"]}), "")
        self.assertIn("k2 terrain", knowledge.relief_problem(dict(reading, rooms={"k2": dict(read, terrain="FIELD")}), "r", "a", {"k2": rooms["2"]}))

    def test_a_land_room_stated_wet_is_water_to_the_bake_and_keeps_its_map_terrain_and_exits(self):
        rooms, own = ford(), ford()
        attach_natural(rooms, {"natural": {}, "dry": {"5": "water", "1": "water"}})
        self.assertEqual((rooms["5"]["terrain"], rooms["5"]["map_terrain"], rooms["5"]["exits"]), ("WATER", "FIELD", own["5"]["exits"]))
        self.assertTrue(water_rules.water_room(rooms["5"]))
        record = dry_ground.record_of(rooms)
        self.assertEqual(record, {"5": {"terrain": "WATER", "ground": "water"}})
        self.assertEqual(dry_ground.laid(own, record)["5"]["terrain"], "WATER")
        self.assertEqual(rooms["1"].get("dry_ground"), None, "on a room of water the line takes a reading back")
        world = {5: Room(5, "k5", "Pond", "A", 0, {}, None, None, None, "FIELD", 0, 0)}
        self.assertEqual(land_compile.dry_laid(world, {"dry": {"5": "water"}})[0][5].terrain, "WATER")

    def test_an_old_settle_input_stops_the_bake(self):
        with self.assertRaises(ValueError):
            attach_natural(ford(), {"natural": {"2": "FIELD"}})


class SettleDocument(unittest.TestCase):
    def test_the_document_tells_a_bed_from_land_and_drops_the_dry_room_from_the_sea(self):
        rooms = {"1": {"name": "The Sea"}, "2": {"name": "Beach by the Sea"}, "3": {"name": "Dry Bed"}, "4": {"name": "A Washed-out Trail"}}
        terrain = {"1": "WATER", "2": "SHALLOW", "3": "WATER", "4": "SHALLOW"}
        catalogue = SimpleNamespace(rooms=rooms, field=lambda rid, key, unsaid="": terrain[rid] if key == "terrain" else "The sea and its waves.")
        layout = {rid: {"frame": "", "cell": [0, 0, 0]} for rid in rooms}
        facts = {"1": {"look": {}}, "2": {"natural_terrain": "FIELD", "look": {"water_dry": {"ground": "land"}}},
                 "3": {"natural_terrain": "FIELD", "look": {"water_dry": {"ground": "bed"}}}, "4": {"natural_terrain": "FIELD", "look": {}}}
        rooms["5"], terrain["5"], layout["5"] = {"name": "A Pond"}, "FIELD", {"frame": "", "cell": [0, 0, 0]}
        facts["5"] = {"look": {"water_dry": {"ground": "water"}}}
        facts["1"] = {"look": {"water_dry": {"ground": "water"}}}
        made = settle_input.build(catalogue, layout, facts, dict.fromkeys(settle_input.STOREY_SECTIONS), dict.fromkeys(settle_input.LAND_SECTIONS), "map")
        self.assertEqual((made["natural"], made["dry"], made["sea_rooms"]), ({"2": "FIELD", "3": "FIELD", "4": "FIELD"}, {"2": "land", "3": "bed", "5": "water"}, ["1"]))


def at(x, y):
    return str(100 + y * SIZE + x)


def valley(bed=True):
    rooms = {}
    for y in range(SIZE):
        for x in range(SIZE):
            exits = [(way, at(x + dx, y + dy)) for way, dx, dy in (("north", 0, 1), ("south", 0, -1), ("east", 1, 0), ("west", -1, 0))
                     if 0 <= x + dx < SIZE and 0 <= y + dy < SIZE]
            rooms[at(x, y)] = room("River" if y == WET else "Field", "WATER" if y == WET else "FIELD", x, y, exits)
    attach_natural(rooms, settled({at(3, WET): "FIELD"}, [at(3, WET)] if bed else []))
    return rooms


class Bed(unittest.TestCase):
    def solved(self, rooms):
        prior = lambda x, y: 10.0 - 0.3 * x + 0.2 * y + (2.0 if y == WET else 0.0)
        area = {"name": "made-up", "kind": "surface", "draft": False, "title": "", "mask": {at(x, y) for x in range(1, 7) for y in range(1, 7)},
                "border": set(), "facts": [], "pins": {}, "veto": set(), "settings": dict(LAYER_DEFAULTS)}
        layer = {"areas": [area], "surface": [area], "absent": set(), "key_of": {i: "mume:" + i for i in rooms}, "report": {}}
        return (room_heights(copy.deepcopy(rooms), SETTINGS, prior, set(rooms))[0],
                room_heights(copy.deepcopy(rooms), SETTINGS, prior, set(rooms), frozenset(), layer)[0])

    def test_a_bed_lies_under_its_banks_and_over_the_water_beside_it(self):
        for height in self.solved(valley()):
            bed = height[at(3, WET)]
            banks = [height[at(x, y)] for x in (2, 3, 4) for y in (WET - 1, WET + 1)]
            self.assertLess(bed, min(banks))
            for x in (2, 4):
                self.assertLessEqual(height[at(x, WET)], bed - water_rules.BANK_UNDER + 1e-6)

    def test_dry_land_is_let_down_under_nothing(self):
        rooms = valley(bed=False)
        banks = water_rules.water_banks(list(rooms), rooms, {(r["x"], r["y"]): [i] for i, r in rooms.items()}, {(r["x"], r["y"]) for r in rooms.values()},
                                        lambda x, y: 0.0, frozenset(), frozenset(), dict.fromkeys(rooms, 0.0))
        self.assertNotIn(at(3, WET), banks)
        self.assertIn(("room", at(3, WET)), banks[at(2, WET)])

    def test_the_bed_goes_down_before_the_water_beside_it(self):
        rooms = {"1": room("River", "WATER", 0, 0), "2": room("Bed", "SHALLOW", 1, 0), "3": room("Bank", "FIELD", 2, 0)}
        attach_natural(rooms, settled({"2": "FIELD"}, ["2"]))
        places = {(r["x"], r["y"]): [i] for i, r in rooms.items()}
        height = {"1": 5.0, "2": 5.0, "3": 5.0}
        banks = {i: [b for b in found if b[0] != "land"] for i, found in water_rules.water_banks(
            list(rooms), rooms, places, set(places), lambda x, y: 0.0, frozenset(), frozenset(), dict.fromkeys(rooms, 0.0)).items()}
        water_rules.let_down_water(height, banks, 0.6, 8.0)
        self.assertAlmostEqual(height["2"], 4.4)
        self.assertAlmostEqual(height["1"], 4.4 - water_rules.BANK_UNDER)

    def test_no_reach_beside_a_bed_stands_over_it(self):
        rect = lambda x, y: {"rect": (x - 0.5, y - 0.5, 1.0, 1.0), "cx": float(x), "cy": float(y)}
        water = {"1": dict(rect(0, 1), name="River", terrain="WATER", exits=[]), "3": dict(rect(0, -1), name="River", terrain="SHALLOW", exits=[])}
        for north, south in ((4.5, 5.0), (4.5, 4.5), (4.0, 5.3)):
            levels = water_levels.water_levels(water, {"1": north, "3": south}, {}, set(), [], {"2": dict(rect(0, 0), f=4.5)})
            self.assertLessEqual(max(levels.values()), 4.5 - water_rules.BANK_UNDER + 1e-3)


class IslandInTheSea(unittest.TestCase):
    def test_a_dry_island_at_sea_level_rises_and_its_water_stays_the_sea(self):
        rect = lambda x: {"rect": (x - 0.5, -0.5, 1.0, 1.0), "cx": float(x), "cy": 0.0}
        way = lambda x: [("west", [str(x - 1)], []), ("east", [str(x + 1)], [])]
        water = {str(x): dict(rect(x), name="Mouth of the River", terrain="WATER", exits=way(x)) for x in range(6)}
        land = {"6": dict(rect(6), f=0.0)}
        sea_water = set()
        levels = water_levels.water_levels(water, dict.fromkeys(water, 0.0), {}, set(), [], land, ({"0"}, 0.0), sea_water)
        self.assertEqual((set(levels.values()), sea_water), ({0.0}, set(water)))
        raised = sea_rules.sea_shore_floors(water, land, sea_water, 0.0)
        self.assertGreaterEqual(raised["6"], water_rules.BANK_UNDER - 1e-3)


class Asked(Exception):
    pass


class Readers(unittest.TestCase):
    def test_the_side_plan_is_handed_the_dry_rooms_with_the_ground(self):
        row = {"terrain": "FIELD", "ground": "land"}
        ground = side_ground.ground_of({"1": 0.0, "2": 0.0}, {}, {"2"}, set(), {"1": row})
        with mock.patch.object(side_compose.pw, "load_world", side_effect=Asked) as asked, self.assertRaises(Asked):
            side_compose.land_world("map", ground, "overlays", {})
        self.assertEqual(asked.call_args.args[4:], ({"2"}, {"1": row}))

    def test_a_dry_room_is_no_marsh_whatever_its_name(self):
        rooms = {"1": room("Marshy Rise", "SHALLOW", 0, 0), "2": room("Marsh", "SHALLOW", 1, 0)}
        self.assertEqual(marsh.marsh_rooms(rooms), {"1", "2"})
        laid = dry_ground.laid(rooms, {"1": {"terrain": "FIELD", "ground": "land"}})
        self.assertEqual((marsh.marsh_rooms(laid), set(marsh.marshiness(laid)), marsh.marsh_land(laid)), ({"2"}, {"2"}, []))
        self.assertTrue(paint_classes.wet_room(rooms["1"]))
        self.assertFalse(paint_classes.wet_room(laid["1"]))

    def test_a_dry_bed_is_gravel_and_dry_land_its_neighbours_ground(self):
        place = lambda ground: {"terrain": "FIELD", "area": "A", "exits": ["9"], "name": "", "dry_ground": ground}
        rooms = {"1": place("bed"), "2": place("land"), "9": {"terrain": "FIELD", "area": "A", "exits": ["1", "2"], "name": ""}}
        meadow = {"base": [("meadow", 1.0)], "accents": [], "state": "unknown", "variant": 0, "conf": 0.9}
        records = cover_stage.fill(rooms, {"1": None, "2": None, "9": meadow})
        self.assertEqual((records["1"]["base"][0][0], records["2"]["base"][0][0]), ("gravel", "meadow"))
        self.assertEqual(cover_stage.fill(rooms, {"1": dict(meadow, base=[("mud", 1.0)]), "2": None, "9": None})["1"]["base"][0][0], "mud")

    def test_a_canyon_member_stated_dry_has_no_water(self):
        def member(i, terrain, x):
            return Room(i, "k%d" % i, "A Gully", "A", 0, {}, None, None, None, terrain, x, 0)
        rooms = {1: member(1, "FIELD", 0), 2: member(2, "SHALLOW", 1)}
        dry, record = land_compile.dry_laid(rooms, settled({"2": "FIELD"}))
        self.assertEqual(record, {"2": {"terrain": "FIELD", "ground": "land"}})
        cells = {(0, 0, 0): [1], (1, 0, 0): [2]}
        walls = lambda found: land_trench._walls(found[1], {1}, found, cells, False)["e"]
        self.assertEqual((walls(rooms), walls(dry)), ("water", "wall"))
        self.assertIsNotNone(land_trench.bank_of(rooms[2], "gully", rooms, cells))
        self.assertIsNone(land_trench.bank_of(dry[2], "gully", dry, cells))
        self.assertEqual(land_compile.dry_laid(rooms, None), (rooms, {}))


if __name__ == "__main__":
    unittest.main()
