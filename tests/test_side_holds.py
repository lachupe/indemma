"""Block B5: a side another drawer holds (side_pieces.bin's header `held`: "model", "twin") is held only by a closer a body in the room sees,
standing at the room's floor (bake/side_checks.py holder_stands(), read by side_pieces.run(), side_frames.lay_storey(), T0 and
tools/side_closers_census.py). Rules on made-up rooms, never the map's numbers.

    python3 -m unittest tests.test_side_holds
"""
import unittest

from bake import side_checks as chk
from bake import side_kits as sk
from bake import side_miniature as smi
from bake import side_pieces as sp
from bake import side_small as sm


class Holds(unittest.TestCase):
    def test_a_model_holds_only_where_a_body_sees_it(self):
        for kind in chk.TAKEN_OFF:      # the model is taken off with the body inside its building, its way-in room, its storey
            self.assertFalse(chk.holder_stands("model", "r", kind), kind)
            self.assertTrue(chk.holder_stands("model", "r", kind, air=True), kind)      # a battlement, a ledge: the land's
        self.assertTrue(chk.holder_stands("model", "r", "inside"))          # the model is the room's inside (ADR 0093)
        self.assertTrue(chk.holder_stands("model", "r", None, beside=True))     # the street before the house sees the house
        self.assertFalse(chk.holder_stands("model", "r", None))             # no model on this side at all

    def test_a_twin_holds_only_where_its_walls_stand_and_show(self):
        self.assertTrue(chk.holder_stands("twin", "r", twin_laid=True))
        self.assertFalse(chk.holder_stands("twin", "r", twin_laid=False))
        self.assertFalse(chk.holder_stands("twin", "r", twin_laid=True, shown_to=["house"]))      # a building model's wall shown in other rooms
        self.assertTrue(chk.holder_stands("twin", "r", twin_laid=True, shown_to=["house", "r"]))
        self.assertFalse(chk.holder_stands("twin", "r", twin_laid=True, share=0.3))
        self.assertTrue(chk.holder_stands("twin", "r", twin_laid=False, air=True))

    def test_a_twin_on_another_storey_of_its_miniature_holds_nothing(self):
        self.assertFalse(chk.holder_stands("twin", "r", twin_laid=True, drawn=False))
        # Storeys.shown_storeys(): from the entrance's storey up to the body's; a cellar alone
        self.assertTrue(chk.storey_drawn(0, 0))
        self.assertTrue(chk.storey_drawn(2, 1))
        self.assertFalse(chk.storey_drawn(0, 1))
        self.assertFalse(chk.storey_drawn(0, -1))
        self.assertFalse(chk.storey_drawn(-1, 0))
        self.assertTrue(chk.storey_drawn(-1, -1))
        self.assertTrue(chk.storey_drawn(None, 3))

    def test_storeys_of_a_miniature_off_its_entrance(self):
        found = {"bake": {"spaces": {"space:house": {"family": "house", "portals": [{"front": True, "to": "hall"}]},
                                     "space:perch": {"family": "perch", "portals": [{"front": True, "to": "foot"}]}},
                          "levels": {"hall": {"space": "space:house", "offset": 0.0}, "cellar": {"space": "space:house", "offset": -4.6},
                                     "loft": {"space": "space:house", "offset": 2.3}, "odd": {"space": "space:house", "offset": 1.0},
                                     "foot": {"space": "space:perch", "offset": 0.0}, "top": {"space": "space:perch", "offset": 4.6}},
                          "realised": {r: [0, 0, 1, 1, 0] for r in ("hall", "cellar", "odd", "foot", "top")}}}
        table = {"world": {"loft": [0, 0, 0.5, 0.5, 0, 0.5]}}
        st = smi.storeys_of(table, found)
        self.assertEqual(st, {"hall": ("space:house", 0), "cellar": ("space:house", -1), "loft": ("space:house", 1)})   # odd: no whole storey; a perch's lifts are the land's
        self.assertFalse(smi.drawn_with(st, "hall", "cellar"))
        self.assertFalse(smi.drawn_with(st, "cellar", "hall"))
        self.assertTrue(smi.drawn_with(st, "hall", "loft"))
        self.assertTrue(smi.drawn_with(st, "top", "foot"))

    def test_other_reasons_name_no_drawer(self):
        for why in ("fall_air", "drop", "open", "bridge"):
            self.assertTrue(chk.holder_stands(why, "r"))

    def test_open_air(self):
        self.assertTrue(chk.open_air("FIELD"))
        self.assertFalse(chk.open_air("INDOORS"))
        self.assertFalse(chk.open_air("FOREST", "roofed"))
        self.assertFalse(chk.open_air("CITY", "open"))


class Stage(unittest.TestCase):
    def world(self, over, terrain=None):
        rooms = {r: {"x": 0, "y": 0, "z": 0, "terrain": (terrain or {}).get(r, "INDOORS"), "floor": 0.0} for r in ("hut", "yard", "top", "low")}
        return {"rooms": rooms, "over": over}

    def test_a_built_rooms_model_side_with_no_exit_is_unseen_and_laid_as_its_inside_wall(self):
        world = self.world({"hut": "building"}, {"yard": "FIELD"})
        lone = {"key": "hut:west|", "a": "hut", "dir_a": "west", "kind": "closed"}
        self.assertEqual(sm.model_unseen(world, lone, world["over"]), ["hut"])
        rec = sk.inside_record(world, lone)
        self.assertEqual((rec["blocker"], rec["faces"]["a"]["built"]), (sk.KIT, True))      # the room's own kind: a building's wall
        pair = {"key": "hut:north|yard:south", "a": "hut", "dir_a": "north", "b": "yard", "dir_b": "south", "kind": "closed"}
        self.assertEqual(sm.model_unseen(world, pair, world["over"]), ["hut"])               # the yard sees the model
        self.assertFalse(sk.inside_record(world, pair)["faces"]["b"]["built"])

    def test_a_way_is_the_models_door_never_a_wall(self):
        world = self.world({"hut": "building"})
        way = {"key": "hut:north|yard:south", "a": "hut", "dir_a": "north", "b": "yard", "dir_b": "south", "kind": "opening", "exit_a": True, "exit_b": True}
        self.assertEqual(sm.model_unseen(world, way, world["over"]), [])
        self.assertEqual(sm.model_unseen(world, {"key": "hut:west|", "a": "hut"}, world["over"], {"entrance": {}}), [])

    def test_open_air_rooms_under_a_model_keep_the_hold(self):
        world = self.world({"top": "storey"}, {"top": "MOUNTAINS"})
        self.assertEqual(sm.model_unseen(world, {"key": "top:east|", "a": "top"}, world["over"]), [])

    def test_a_twin_under_the_rooms_floor_is_laid_as_its_own(self):
        world = self.world({})
        world["rooms"]["top"]["floor"] = 3.45
        by_key = {"top:west|": {"key": "top:west|", "a": "top"}, "low:west|": {"key": "low:west|", "a": "low"}}
        sides = {"top:west|": {"blocker": "drystone_wall", "same_as": "low:west|"}, "low:west|": {"blocker": sk.KIT}}
        self.assertEqual(sm.untwinned(sides, by_key, {}, world["rooms"]), {"top:west|": {"blocker": "drystone_wall"}})
        world["rooms"]["top"]["floor"] = 1.0       # B5 step 5: a floor 1.0 over the twin's is another floor too (side_stand.FLOOR_AGREE)
        self.assertEqual(sm.untwinned(sides, by_key, {}, world["rooms"]), {"top:west|": {"blocker": "drystone_wall"}})
        world["rooms"]["top"]["floor"] = world["rooms"]["low"]["floor"] + 0.2      # within FLOOR_AGREE: one floor, the twin serves
        self.assertEqual(sm.untwinned(sides, by_key, {}, world["rooms"]), {})

    def test_a_cellar_drawn_on_its_house_lays_its_own_walls(self):
        world = self.world({})
        by_key = {"low:west|": {"key": "low:west|", "a": "low"}, "top:west|": {"key": "top:west|", "a": "top"}}
        sides = {"low:west|": {"blocker": sk.KIT, "same_as": "top:west|"}, "top:west|": {"blocker": sk.KIT}}
        storeys = {"low": ("space:house", -1), "top": ("space:house", 0)}       # one floor, one rectangle: the cellar drawn on its house
        self.assertEqual(sm.untwinned(sides, by_key, {}, world["rooms"], storeys), {"low:west|": {"blocker": sk.KIT}})
        self.assertEqual(sm.untwinned(sides, by_key, {}, world["rooms"], {}), {})
        result = {"held": {"low:west|": "twin"}, "sides": sides, "pieces": {"top:west|": [object()]}, "inside": {}}
        self.assertEqual([k for k, _ in sp.unproven_holds(result, dict(world, mini_storeys=storeys), list(by_key.values()))], ["low:west|"])
        self.assertEqual(sp.unproven_holds(result, world, list(by_key.values())), [])

    def test_a_twins_course_at_the_rooms_floor_holds_it(self):
        """A wall shared by two floors lays a course at each (side_stand.courses()); a room over the twin's rooms whose floor one of those courses
        reaches (side_checks.stands_at(): the census's band) is held by it: the tower's top 96169 at 11.75 over its west twin, laid at 9.45 and 11.38."""
        world = self.world({})
        world["rooms"]["top"]["floor"] = 11.75
        world["rooms"]["low"]["floor"] = 9.45
        edges = [{"key": "low:west|", "a": "low", "dir_a": "west", "kind": "closed"}, {"key": "top:west|", "a": "top", "dir_a": "west", "kind": "closed"}]

        class P:
            def __init__(self, z, h):
                self.z, self.h, self.k = z, h, 1.0
        result = {"held": {"top:west|": "twin"}, "sides": {"top:west|": {"same_as": "low:west|"}}, "inside": {},
                  "pieces": {"low:west|": [P(9.45, 2.3)]}}
        self.assertEqual([k for k, _ in sp.unproven_holds(result, world, edges)], ["top:west|"])      # only the lower course: no wall at the top's floor
        result["pieces"]["low:west|"].append(P(11.38, 2.3))
        self.assertEqual(sp.unproven_holds(result, world, edges), [])
        self.assertTrue(chk.stands_at(11.38, 2.3, 11.75))
        self.assertFalse(chk.stands_at(9.45, 2.3, 11.75))

    def test_t0_names_a_hold_no_body_sees(self):
        world = self.world({"hut": "building"})
        edges = [{"key": "hut:west|", "a": "hut", "dir_a": "west", "kind": "closed"}, {"key": "low:west|", "a": "low", "dir_a": "west", "kind": "closed"},
                 {"key": "top:west|", "a": "top", "dir_a": "west", "kind": "closed"}]
        result = {"held": {"hut:west|": "model", "top:west|": "twin"}, "sides": {"top:west|": {"same_as": "low:west|"}},
                  "pieces": {"low:west|": [object()]}, "inside": {"low:west|": ["low"]}}
        self.assertEqual(sorted(k for k, _ in sp.unproven_holds(result, world, edges)), ["hut:west|", "top:west|"])
        result["inside"]["low:west|"] = ["low", "top"]
        result["held"].pop("hut:west|")
        self.assertEqual(sp.unproven_holds(result, world, edges), [])


if __name__ == "__main__":
    unittest.main()
