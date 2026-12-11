"""The waterfalls the bake keeps (FEAT.137 P3, steps F1 and F2), on made-up rooms:
  - water_falls.fall_facts(): every `fall` fact of the registry, whatever its status, with its landmark as the basis;
  - water_falls.water_falls_of(): the hand's waterfall readings at the default drop and the registry's facts at theirs, a fact winning on its pair;
  - story_begin(water_falls=...): the top over the foot by the drop, an edge of the solve; refused where an exit says the foot is above
    (fall_vs_exit); skipped off the land; a pair named twice keeps its larger drop; none given, none made;
  - water_falls.story_fall_rows(): heights.json `falls` with the rise the story left and whether it holds;
  - water_bake.room_reaches(drops=...): a fall parts a river into two reaches, the foot's its drop under the top's, the water downstream no
    higher than the foot; without a drop the old HAND_FALL; a top a bank took down keeps its foot the drop under it (rise=False);
  - water_joins.fall_links(): a fall between two rooms of water is a channel of the planes stage, whatever their exits;
  - water_model.paints_room(): only the tile whose own cells hold a room's middle names its reach in water.json `rooms` (a later tile
    whose window only reaches the room mapped the Glanduin's foot to a reach of 0 points);
  - water_joins.lip_banks(): the land beside a fall's top water near its foot stands over the top (R2 at the lip);
  - water_joins.real_fall(): a registry pair is a named fall (a curtain from FALL_LEAST) though no name says falls.

    python3 -m unittest tests.test_water_falls
"""
import json
import os
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from bake.water import water_model
from bake.water import water_bake
from bake.land.bank_levels import bank_levels
from bake.land import water_falls
from bake.land import story  # noqa: E402
from bake.water.water_joins import fall_links, real_fall, lip_banks as fall_lip_banks  # noqa: E402


def room(x, y, name, exits=(), terrain="WATER"):
    return {"x": x, "y": y, "z": 0, "name": name, "desc": "", "terrain": terrain, "exits": list(exits)}


def river():
    """Four rooms of a river running east, 1 to 4; 2 and 3 side by side (the fall between them)."""
    return {"1": room(0, 0, "A River", [("east", ["2"], [])]),
            "2": room(1, 0, "Top of the Water", [("west", ["1"], []), ("east", ["3"], [])]),
            "3": room(2, 0, "A Deep Basin", [("west", ["2"], []), ("east", ["4"], [])]),
            "4": room(3, 0, "A River", [("west", ["3"], [])])}


def water_rooms(rooms):
    """water_bake's room records: a unit rect at each room's cell."""
    return {i: {"rect": (r["x"], r["y"], 1.0, 1.0), "cx": r["x"] + 0.5, "cy": r["y"] + 0.5, "name": r["name"], "terrain": r["terrain"],
                "exits": r["exits"]} for i, r in rooms.items()}


LINKS = [("1", "2"), ("2", "3"), ("3", "4")]
FLOORS = {"1": 10.2, "2": 10.1, "3": 10.0, "4": 9.9}     # all within SAME_LEVEL: one reach without a fall


class Facts(unittest.TestCase):
    def test_every_fall_fact_whatever_its_status(self):
        registry = {"schema": 1, "landmarks": [
            {"id": "LM.a", "status": "draft", "tier": 1, "facts": [{"kind": "fall", "top": "2", "foot": "3", "drop": 8.0}, {"kind": "label", "at": {"room": "2"}}]},
            {"id": "LM.b", "status": "accepted", "tier": 2, "facts": [{"kind": "fall", "top": 5, "foot": 6, "drop": 3}]},
            {"id": "LM.c", "status": "draft", "tier": 3, "facts": [{"kind": "summit", "at": {"room": "1"}}]}]}
        with tempfile.TemporaryDirectory() as folder:
            path = os.path.join(folder, "landmarks_hand.json")
            with open(path, "w") as handle:
                json.dump(registry, handle)
            self.assertEqual(water_falls.fall_facts(path), [{"top": "2", "foot": "3", "drop": 8.0, "basis": "LM.a"},
                                                          {"top": "5", "foot": "6", "drop": 3.0, "basis": "LM.b"}])

    def test_a_fact_wins_over_the_reading_on_its_pair(self):
        rooms = river()
        hand = [{"top": "2", "foot": "3", "side": "east"}, {"top": "1", "foot": "2", "side": "east"}]
        facts = [{"top": "2", "foot": "3", "drop": 8.0, "basis": "LM.a"}, {"top": "3", "foot": "4", "drop": 3.0, "basis": "LM.b"},
                 {"top": "3", "foot": "99", "drop": 3.0, "basis": "LM.gone"}]
        merged = water_falls.water_falls_of(hand, facts, rooms, 1.6)
        self.assertEqual(merged, [{"top": "2", "foot": "3", "side": "east", "drop": 8.0, "basis": "LM.a"},
                                  {"top": "1", "foot": "2", "side": "east", "drop": 1.6, "basis": "reading:1"},
                                  {"top": "3", "foot": "4", "side": "east", "drop": 3.0, "basis": "LM.b"}],
                         "the reading's drop at the default, the fact's own, a fact on a room the map lacks left out")


class Story(unittest.TestCase):
    def begin(self, rooms, falls, left_out=()):
        return story.story_begin(rooms, set(rooms), set(left_out), hand_path=os.devnull, water_falls=falls)

    def test_the_fall_is_an_edge_with_its_drop_and_basis(self):
        begun = self.begin(river(), [("2", "3", 8.0, "LM.a")])
        self.assertEqual(begun["water_fall_edges"], [("2", "3", 8.0, "LM.a")])
        self.assertEqual(begun["water_falls"], [{"top": "2", "foot": "3", "drop": 8.0, "basis": "LM.a", "held": None, "why": ""}])
        self.assertNotIn(("2", "3", 8.0, "LM.a"), begun["statement_edges"], "not a statement: keep_statements() would raise the top")

    def test_an_exit_saying_the_foot_is_above_refuses_it(self):
        rooms = river()
        rooms["2"]["exits"].append(("up", ["3"], []))
        rooms["3"]["exits"].append(("down", ["2"], []))
        begun = self.begin(rooms, [("2", "3", 8.0, "LM.a")])
        self.assertEqual(begun["water_fall_edges"], [])
        self.assertEqual((begun["water_falls"][0]["held"], begun["water_falls"][0]["why"]), (False, "fall_vs_exit"))

    def test_a_room_off_the_land_is_skipped(self):
        begun = self.begin(river(), [("2", "3", 8.0, "LM.a")], left_out=["3"])
        self.assertEqual(begun["water_fall_edges"], [])
        self.assertEqual(begun["water_falls"][0]["held"], False)

    def test_a_pair_named_twice_keeps_the_larger_drop(self):
        begun = self.begin(river(), [("2", "3", 1.6, "reading:2"), ("2", "3", 8.0, "LM.a"), ("2", "3", 3.0, "LM.b")])
        self.assertEqual(begun["water_fall_edges"], [("2", "3", 8.0, "LM.a")])

    def test_no_falls_no_edges(self):
        begun = story.story_begin(river(), set(river()), set(), hand_path=os.devnull)
        self.assertEqual((begun["water_fall_edges"], begun["water_falls"]), ([], []))

    def test_the_rows_say_what_the_floors_hold(self):
        rows = self.begin(river(), [("2", "3", 8.0, "LM.a"), ("3", "4", 1.6, "reading:3")])["water_falls"]
        out = water_falls.story_fall_rows(rows, {"2": 18.0, "3": 10.0, "4": 9.0})
        self.assertEqual([(r["got"], r["held"], r["why"]) for r in out], [(8.0, True, ""), (1.0, False, "short")])
        self.assertEqual(out[0]["rooms"], ["2", "3"], "the planes stage holds a fall's rooms")
        refused = water_falls.story_fall_rows([dict(rows[0], held=False, why="fall_vs_exit")], {"2": 18.0, "3": 10.0})
        self.assertNotIn("rooms", refused[0], "a refused fall holds nothing")


class Reaches(unittest.TestCase):
    def reaches(self, drops):
        rooms = water_rooms(river())
        reaches, reach_of = water_bake.room_reaches(rooms, dict(FLOORS), LINKS, set(), [("2", "3")], drops=drops)
        return {i: reaches[k]["level"] for i, k in reach_of.items()}, reach_of

    def test_one_reach_without_a_fall(self):
        reaches, reach_of = water_bake.room_reaches(water_rooms(river()), dict(FLOORS), LINKS, set(), [])
        self.assertEqual(len(set(reach_of.values())), 1)

    def test_the_foot_stands_the_drop_under_the_top(self):
        level, reach_of = self.reaches({("2", "3"): 4.0})
        self.assertEqual(len(set(reach_of.values())), 2, "the fall parts the river")
        self.assertEqual(reach_of["1"], reach_of["2"])
        self.assertAlmostEqual(level["2"] - level["3"], 4.0, delta=water_bake.F16_STEP)
        self.assertGreaterEqual(level["2"] - level["3"], 4.0 - 1e-6, "never short of the drop")
        self.assertLessEqual(level["4"], level["3"], "the water downstream no higher than the foot")
        self.assertLessEqual(level["2"], FLOORS["2"] + water_bake.HAND_RISE + water_bake.F16_STEP, "the top's reach rises HAND_RISE at the most")

    def test_without_a_drop_the_old_hand_fall(self):
        level, _ = self.reaches(None)
        self.assertAlmostEqual(level["2"] - level["3"], water_bake.HAND_FALL, delta=water_bake.F16_STEP)
        level, _ = self.reaches({("1", "2"): 9.0})       # a drop for another pair changes nothing here
        self.assertAlmostEqual(level["2"] - level["3"], water_bake.HAND_FALL, delta=water_bake.F16_STEP)

    def test_a_top_a_bank_took_down_keeps_the_drop(self):
        reaches = [{"level": 10.0, "rooms": ["1", "2"]}, {"level": 6.0, "rooms": ["3", "4"]}]
        reach_of = {"1": 0, "2": 0, "3": 1, "4": 1}
        water_falls.hand_fall_levels([("2", "3")], reaches, reach_of, LINKS, dict(FLOORS), {("2", "3"): 4.0}, rise=False)
        self.assertEqual([r["level"] for r in reaches], [10.0, 6.0], "the drop holds: nothing moves, the top is not raised")
        reaches[0]["level"] = 9.0          # (bank_levels() took the top down under its bank)
        water_falls.hand_fall_levels([("2", "3")], reaches, reach_of, LINKS, dict(FLOORS), {("2", "3"): 4.0}, rise=False)
        self.assertEqual([r["level"] for r in reaches], [9.0, 5.0])

    def test_a_hand_floor_on_the_top_is_not_raised(self):
        # the rise lifts a top toward the reach above it; a hand's floor there outranks it, and the foot stands the drop under the
        # stated floor (s1129n: Rivendell's 7064/7135 stated 13.90 were lifted to 13.95, the fall's foot 6969 with them)
        reaches = [{"level": 10.3, "rooms": ["1"]}, {"level": 10.0, "rooms": ["2"]}, {"level": 7.0, "rooms": ["3", "4"]}]
        reach_of = {"1": 0, "2": 1, "3": 2, "4": 2}
        water_falls.hand_fall_levels([("2", "3")], [dict(r) for r in reaches], reach_of, LINKS, dict(FLOORS), {("2", "3"): 4.0})
        held = [dict(r) for r in reaches]
        water_falls.hand_fall_levels([("2", "3")], held, reach_of, LINKS, dict(FLOORS), {("2", "3"): 4.0}, held={"2"})
        self.assertEqual(held[1]["level"], 10.0, "the hand's floor holds")
        self.assertAlmostEqual(held[1]["level"] - held[2]["level"], 4.0, delta=water_bake.F16_STEP)
        self.assertGreaterEqual(held[1]["level"] - held[2]["level"], 4.0 - 1e-6)

    def test_the_let_down_below_a_fall_stops_at_a_held_reach(self):
        # MAPEDIT.903: the great fall's foot let down every reach beside it standing no higher than it was, the Bruinen held at 2.8 beside
        # the pool among them (2.8 to -0.37); a reach holding a hand's floor is never let down, nor what lies past it
        links = [("1", "2"), ("2", "3"), ("3", "4")]
        reaches = [{"level": 10.0, "rooms": ["1"]}, {"level": 2.8, "rooms": ["2"]}, {"level": 2.8, "rooms": ["3"]}, {"level": 2.8, "rooms": ["4"]}]
        reach_of = {"1": 0, "2": 1, "3": 2, "4": 3}
        floors = {"1": 10.0, "2": 2.8, "3": 2.8, "4": 2.8}
        free = [dict(r) for r in reaches]
        water_falls.hand_fall_levels([("1", "2")], free, reach_of, links, dict(floors), {("1", "2"): 10.4}, rise=False)
        self.assertLess(free[2]["level"], 0.0, "without the hand the water beside the foot is let down with it")
        held = [dict(r) for r in reaches]
        water_falls.hand_fall_levels([("1", "2")], held, reach_of, links, dict(floors), {("1", "2"): 10.4}, rise=False, held={"3"})
        self.assertLess(held[1]["level"], 0.0, "the foot keeps the drop")
        self.assertEqual(held[2]["level"], 2.8, "the reach holding a hand's floor keeps it")
        self.assertEqual(held[3]["level"], 2.8, "and the water past it")

    def test_a_bank_never_lets_a_hand_floor_down(self):
        # HS.706: Wet Grasslands 4296, a lone reach of shallows kept by the hand at 2.96, went to 1.97 under its bank (a trail at 2.07,
        # within BANK_DROP_MOST): the hand's floors, no reach of water takes them down, by its own bank or a reach upstream
        links = [("1", "2")]
        floors = {"1": 2.96, "2": 2.96}
        for held, want in ((set(), 1.97), ({"1"}, 2.96)):
            reaches = [{"level": 2.96, "rooms": ["1"]}, {"level": 2.96, "rooms": ["2"]}]
            bank_levels(reaches, {"1": 0, "2": 1}, links, {"1": 2.07}, floors, held)
            self.assertAlmostEqual(reaches[0]["level"], want, delta=water_bake.F16_STEP, msg="held %s" % sorted(held))
        reaches = [{"level": 2.96, "rooms": ["1"]}, {"level": 2.96, "rooms": ["2"]}]
        bank_levels(reaches, {"1": 0, "2": 1}, links, {"1": 2.07}, floors, {"2"})
        self.assertAlmostEqual(reaches[0]["level"], 1.97, delta=water_bake.F16_STEP, msg="the free reach takes its bank")
        self.assertEqual(reaches[1]["level"], 2.96, "the held reach downstream is not let down with it")

    def test_a_fall_is_a_channel_whatever_its_exits(self):
        falls = [{"top": "2", "foot": "3", "drop": 8.0}, {"top": 7, "foot": 8}, {"top": "2", "foot": "9"}]
        self.assertEqual(fall_links(falls, {"2": 10.0, "3": 2.0, "7": 1.0, "8": 0.0}), [("2", "3"), ("7", "8")],
                         "a room of water the window lacks has no channel")

    def test_fall_pairs(self):
        rooms = water_rooms(river())
        pairs, drops = water_falls.fall_pairs([{"top": "2", "foot": "3", "drop": 8.0}, {"top": "3", "foot": "4"}, {"top": "4", "foot": "9"}], rooms)
        self.assertEqual(pairs, [("2", "3"), ("3", "4")])
        self.assertEqual(drops, {("2", "3"): 8.0, ("3", "4"): water_bake.HAND_FALL})

    def test_a_registry_pair_is_a_named_fall(self):
        rooms = {i: {"name": r["name"]} for i, r in river().items()}
        self.assertFalse(real_fall(["2"], ["3"], rooms), "no name says falls, one water body")
        merged = water_falls.water_falls_of([], [{"top": "2", "foot": "3", "drop": 8.0, "basis": "LM.a"}], river(), water_bake.HAND_FALL)
        pairs = {frozenset((f["top"], f["foot"])) for f in merged}
        self.assertTrue(real_fall(["2"], ["3"], rooms, pairs))



class RoomsMap(unittest.TestCase):
    def test_the_tile_that_paints_a_room_names_its_reach(self):
        box = {"west": 0, "north": 9}
        west_core, east_core = (0, 80, 0, 40), (0, 80, 40, 80)          # two tiles side by side, cells 0..4 and 5..9 (8 points a cell)
        room = {"cx": 3.0, "cy": 5.0}                                 # in the west tile's cells, within the east tile's window
        self.assertTrue(water_model.paints_room(room, box, west_core))
        self.assertFalse(water_model.paints_room(room, box, east_core))
        rooms_map = {}
        for core, reach in ((west_core, 7), (east_core, 12)):         # the east tile comes later, its reach of the room unpainted
            if water_model.paints_room(room, box, core):
                rooms_map["r"] = reach
        self.assertEqual(rooms_map, {"r": 7}, "the later tile no longer takes the room")
        for x in (0.0, 4.4, 4.6, 9.0):                                # every middle is painted by exactly one of two tiles that share an edge
            self.assertEqual(sum(water_model.paints_room({"cx": x, "cy": 2.0}, box, c) for c in (west_core, east_core)), 1, x)



class Lips(unittest.TestCase):
    def test_the_land_beside_a_lip_stands_over_the_top(self):
        import numpy as np
        label = np.zeros((6, 9), np.int64)
        label[:, :3] = 1                     # the foot's water (index 0, level -3) west, a dry strip, the top's (index 1, level 0) east
        label[:2, 3:] = 2                    # ... the top's water meets the foot's on the north rows (the face, a step)
        label[:, 6:] = 2
        land = np.full(label.shape, -2.0)
        out = fall_lip_banks(land, label, np.array([np.nan, -3.0, 0.0]), label > 0, [(1, 0)], 0.15)
        self.assertTrue((out[label > 0] == -2.0).all(), "the water is not touched")
        self.assertEqual(out[3, 5], 0.15, "beside the top's water, near the foot's: over the top")
        self.assertEqual(out[3, 3], -2.0, "beside the foot's water: the face, as the step draws it")
        self.assertEqual(out[2, 3], -2.0, "beside the top's water but also the foot's: left")
        self.assertTrue((fall_lip_banks(land, label, np.array([np.nan, -3.0, 0.0]), label > 0, [(None, 0)], 0.15) == land).all())


if __name__ == "__main__":
    unittest.main()
