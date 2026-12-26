"""Block B5: a side another drawer holds (side_pieces.bin's header `held`: "model", "twin") is held only by a closer a body in the room sees,
standing at the room's floor (bake/side_pieces/hold_proofs.py holder_stands(), read by side_pieces.run(), side_frames.lay_storey(), T0 and
tools/side_closers_census.py). Rules on made-up rooms, never the map's numbers.

    python3 -m unittest tests.test_side_holds
"""
import unittest

from bake.side_pieces import closer_band
from bake.side_pieces import hold_proofs
from bake.side_pieces import side_kits as sk
from bake.side_pieces import side_miniature as smi
from bake.side_pieces import side_pieces as sp
from bake.side_pieces import side_small as sm
from tests import test_side_kits as tk


class HoldProofs(unittest.TestCase):
    """FIX.799 E4 (night plan 2026-12-03): every held reason has its proof, or it is no hold."""

    def test_a_reason_with_no_proof_holds_nothing(self):
        self.assertFalse(hold_proofs.holder_stands("anything_new", "r"))
        self.assertFalse(hold_proofs.header_proof("anything_new", {"key": "1:north|2:south", "exit_a": True}))

    def test_a_way_reason_holds_only_a_ways_face(self):
        way = {"key": "1:north|2:south", "kind": "opening", "exit_a": True}
        self.assertTrue(hold_proofs.header_proof("open", way))
        self.assertFalse(hold_proofs.header_proof("open", {"key": "1:north|2:south", "kind": "closed"}))

    def test_an_open_by_reason_holds_only_a_stated_opening(self):
        self.assertTrue(hold_proofs.header_proof("unstated", {"kind": "closed", "closure_a": {"open_by": "waterfront"}}))
        self.assertFalse(hold_proofs.header_proof("unstated", {"kind": "closed", "closure_a": {}}))

    def test_a_closed_side_a_gate_tower_stands_in_says_so_and_its_way_does_not(self):
        import numpy as np

        from bake.side_pieces import side_frames as sf
        from bake.tools import taken_walls_census
        kit = {"kit": "numenorean"}
        shut = {"key": "1:east|", "a": "1", "dir_a": "east", "kind": "closed", "kit_a": kit}
        gate = {"key": "1:north|2:south", "a": "1", "b": "2", "dir_a": "north", "dir_b": "south", "kind": "drawn", "exit_a": True, "exit_b": True}
        result = {"held": {}, "pieces": {}}
        head, rec = {"edges": [], "held": result["held"]}, {"edge": np.zeros(0, np.int64)}
        self.assertEqual(taken_walls_census.unanswered({"edges": [shut, gate]}, head, rec), ["1:east|"])
        for e in (shut, gate):
            sf.state_tower(result, e["key"], e)
        self.assertEqual(result["held"], {"1:east|": "gate_tower"})
        self.assertEqual(taken_walls_census.unanswered({"edges": [shut, gate]}, head, rec), [])
        self.assertEqual(sf.unproven_holds({}, [{"result": result}], [shut, gate]), {})

    def test_the_stages_and_the_census_proofs_are_theirs(self):
        for reason in ("mouth", "bridge", "model", "twin", "stretch", "miniature"):
            self.assertIsNone(hold_proofs.header_proof(reason, {"kind": "closed"}), reason)

    def test_no_hold_says_the_rooms_own_builders_keep_it_but_the_room_drawn_list(self):
        """FIX.799 E4: a side nobody lays is no hold the client stands down for: the "room keeps it" reasons are gone; the reasons the room's own
        builder draws are hold_proofs.ROOM_DRAWN alone (the header's `room_drawn`, the client's one list)."""
        for reason in ("frame_left", "kit_client", "kit_in_way"):
            self.assertNotIn(reason, hold_proofs.HOLD_PROOFS)
            self.assertFalse(hold_proofs.header_proof(reason, {"kind": "closed"}), reason)
        self.assertEqual([r for r, kind in hold_proofs.HOLD_PROOFS.items() if kind == hold_proofs.DRAWER], ["miniature", "flet", "crown"])
        self.assertTrue(set(hold_proofs.ROOM_DRAWN) <= set(hold_proofs.HOLD_PROOFS))

    def test_a_bridge_holds_its_side_by_its_decks_spans(self):
        g = sp.Geo("1:north|", (0.0, 8.0), (16.0, 8.0), (0.0, 1.0), -1.0, 1.0, {"wave": 10.0, "swell": 30.0, "phase": 0.0, "amp": 0.0})
        deck = {"key": "bridge:1", "cx": 8.0, "cy": 0.0, "ax": 1.0, "ay": 0.0, "hl": 16.0}
        e = {"key": "1:north|", "a": "1", "dir_a": "north"}
        self.assertTrue(hold_proofs.holds_cover(sm.deck_spans([deck], e, g), g.L))
        self.assertFalse(hold_proofs.holds_cover(sm.deck_spans([dict(deck, hl=2.0)], e, g), g.L))      # a deck short of the line
        self.assertEqual(sm.deck_spans([dict(deck, ax=0.0, ay=1.0)], e, g), [])                 # a deck across the line: not this side's parapet
        self.assertEqual(sm.deck_spans([dict(deck, approach="north")], e, g), [])


class HandUnlaid(unittest.TestCase):
    def test_hand_unlaid_is_no_longer_a_hold(self):
        from bake.side_pieces import side_frames as sf
        key = "1618:west|1619:east"
        self.assertNotIn("hand_unlaid", hold_proofs.HOLD_PROOFS)
        self.assertNotIn("hand_unlaid", hold_proofs.HOLD_TICKETS)
        self.assertFalse(hold_proofs.header_proof("hand_unlaid", {"key": key, "kind": "closed"}))
        result = {"held": {key: "hand_unlaid"}}
        unproven = sf.unproven_holds(result, [], [{"key": key, "a": "1618", "b": "1619", "dir_a": "west", "dir_b": "east", "kind": "closed"}])
        self.assertEqual(unproven, {key: "hand_unlaid"})


class Holds(unittest.TestCase):
    def test_a_model_holds_only_where_a_body_sees_it(self):
        for kind in hold_proofs.TAKEN_OFF:      # the model is taken off with the body inside its building, its way-in room, its storey
            self.assertFalse(hold_proofs.holder_stands("model", "r", kind), kind)
            self.assertTrue(hold_proofs.holder_stands("model", "r", kind, air=True), kind)      # a battlement, a ledge: the land's
        self.assertTrue(hold_proofs.holder_stands("model", "r", "inside"))          # the model is the room's inside (ADR 0093)
        self.assertTrue(hold_proofs.holder_stands("model", "r", None, beside=True))     # the street before the house sees the house
        self.assertFalse(hold_proofs.holder_stands("model", "r", None))             # no model on this side at all

    def test_a_twin_holds_only_where_its_walls_stand_and_show(self):
        self.assertTrue(hold_proofs.holder_stands("twin", "r", twin_laid=True))
        self.assertFalse(hold_proofs.holder_stands("twin", "r", twin_laid=False))
        self.assertFalse(hold_proofs.holder_stands("twin", "r", twin_laid=True, shown_to=["house"]))      # a building model's wall shown in other rooms
        self.assertTrue(hold_proofs.holder_stands("twin", "r", twin_laid=True, shown_to=["house", "r"]))
        self.assertFalse(hold_proofs.holder_stands("twin", "r", twin_laid=True, share=0.3))
        self.assertTrue(hold_proofs.holder_stands("twin", "r", twin_laid=False, air=True))

    def test_a_twin_on_another_storey_of_its_miniature_holds_nothing(self):
        self.assertFalse(hold_proofs.holder_stands("twin", "r", twin_laid=True, drawn=False))
        # Storeys.shown_storeys(): from the entrance's storey up to the body's; a cellar alone
        self.assertTrue(hold_proofs.storey_drawn(0, 0))
        self.assertTrue(hold_proofs.storey_drawn(2, 1))
        self.assertFalse(hold_proofs.storey_drawn(0, 1))
        self.assertFalse(hold_proofs.storey_drawn(0, -1))
        self.assertFalse(hold_proofs.storey_drawn(-1, 0))
        self.assertTrue(hold_proofs.storey_drawn(-1, -1))
        self.assertTrue(hold_proofs.storey_drawn(None, 3))

    def test_the_storeys_are_the_games_record_never_worked_out_again(self):
        # found.json's bake.levels carry each realised room's storey (bake_answer.gd: MapLayout.storey_in_space(), lifted.subs): read as written
        found = {"bake": {"levels": {"hall": {"space": "space:house", "lift": 0.0, "storey": 0},
                                     "cellar": {"space": "space:house", "lift": -4.6, "storey": -1},
                                     "loft": {"space": "space:house", "lift": 2.3, "storey": 1},
                                     "top": {"space": "space:perch", "lift": 4.6, "storey": 0}}}}
        st = smi.recorded_storeys(found)
        self.assertEqual(st, {"hall": ("space:house", 0), "cellar": ("space:house", -1), "loft": ("space:house", 1), "top": ("space:perch", 0)})
        self.assertFalse(smi.drawn_with(st, "hall", "cellar"))
        self.assertFalse(smi.drawn_with(st, "cellar", "hall"))
        self.assertTrue(smi.drawn_with(st, "hall", "loft"))
        self.assertEqual(smi.recorded_storeys({}), {})

    def test_other_reasons_name_no_drawer(self):
        for why in ("fall_air", "drop", "open", "bridge"):
            self.assertTrue(hold_proofs.holder_stands(why, "r"))

    def test_open_air(self):
        self.assertTrue(hold_proofs.open_air("FIELD"))
        self.assertFalse(hold_proofs.open_air("INDOORS"))
        self.assertFalse(hold_proofs.open_air("FOREST", "roofed"))
        self.assertFalse(hold_proofs.open_air("CITY", "open"))


class Stage(unittest.TestCase):
    def world(self, over, terrain=None):
        rooms = {r: {"x": 0, "y": 0, "z": 0, "terrain": (terrain or {}).get(r, "INDOORS"), "floor": 0.0} for r in ("hut", "yard", "top", "low")}
        return {"rooms": rooms, "over": over}

    def test_a_built_rooms_model_side_with_no_exit_is_unseen_and_laid_as_its_inside_wall(self):
        world = self.world({"hut": "building"}, {"yard": "FIELD"})
        lone = {"key": "hut:west|", "a": "hut", "dir_a": "west", "kind": "closed", "kit_a": tk.stone("building", "dwarven", roofed=True)}
        self.assertEqual(sm.model_unseen(world, lone, world["over"]), ["hut"])
        rec = sk.inside_record(world, lone)
        self.assertEqual((rec["blocker"], rec["faces"]["a"]["built"], rec["faces"]["a"]["kit"]), (sk.KIT, True, "dwarven"))
        pair = {"key": "hut:north|yard:south", "a": "hut", "dir_a": "north", "b": "yard", "dir_b": "south", "kind": "closed",
                "kit_a": tk.stone("building", "dwarven", roofed=True)}
        self.assertEqual(sm.model_unseen(world, pair, world["over"]), ["hut"])
        yard = sk.inside_record(world, pair)["faces"]["b"]
        self.assertEqual((yard["built"], yard.get("outer")), (False, True))
        across = {"key": "yard:north|hut:south", "a": "yard", "dir_a": "north", "b": "hut", "dir_b": "south", "kind": "closed",
                  "kit_b": tk.stone("building", "dwarven", roofed=True)}
        faces = sk.inside_record(world, across)["faces"]
        self.assertEqual((faces["a"].get("outer"), faces["b"]["built"]), (True, True))

    def test_a_way_of_a_taken_off_building_is_unseen_inside_and_laid_with_its_doorway(self):
        world = self.world({"hut": "building"}, {"yard": "FIELD"})
        way = {"key": "hut:north|yard:south", "a": "hut", "dir_a": "north", "b": "yard", "dir_b": "south", "kind": "opening", "exit_a": True, "exit_b": True}
        plan = {"entrance": {"type": "doorway", "width": 1.2, "at": [0.0, 0.0], "along": 0.0}, "secret": False, "frame": "land"}
        self.assertEqual(sm.model_unseen(world, way, world["over"], plan), ["hut"])
        given = dict(way, kit_a=tk.stone("building", "dwarven", roofed=True), doorway={"piece": "gate", "file": "wallkits/dwarven/gate"})
        rec = sk.inside_record(world, given, plan)
        self.assertEqual((rec["blocker"], rec["faces"]["a"]["built"], rec["doorway"]), (sk.KIT, True, given["doorway"]))
        self.assertEqual(rec["entrance"]["width"], sk.WAY_GAP)
        result = {"held": {way["key"]: "model"}, "sides": {way["key"]: plan}, "pieces": {}, "inside": {}}
        self.assertEqual([k for k, _ in sp.unproven_holds(result, world, [way])], [way["key"]])

    def test_a_legend_homes_street_face_sees_the_house(self):
        world = self.world({"hut": "building"})
        face = {"key": "yard:north|", "a": "yard", "dir_a": "north", "kind": "opening", "exit_a": True, "edge": "hut:south|yard:north",
                "home": {"house": "model", "face": "a"}}
        self.assertEqual(sm.model_unseen(world, face, world["over"], {"entrance": {}}), [])

    def test_open_air_rooms_under_a_model_keep_the_hold(self):
        world = self.world({"top": "storey"}, {"top": "MOUNTAINS"})
        self.assertEqual(sm.model_unseen(world, {"key": "top:east|", "a": "top"}, world["over"]), [])

    def test_an_open_sheds_side_with_no_wall_is_the_lands_and_keeps_the_hold(self):
        world = self.world({"hut": "building"})
        side = {"key": "hut:east|", "a": "hut", "dir_a": "east", "kind": "closed", "outdoors_a": True}
        self.assertEqual(sm.model_unseen(world, side, world["over"]), [])
        walled = dict(side, kit_a=tk.stone("building", "dwarven", roofed=True))
        self.assertEqual(sm.model_unseen(world, walled, world["over"]), ["hut"])
        roofed = {k: v for k, v in side.items() if k != "outdoors_a"}
        self.assertEqual(sm.model_unseen(world, roofed, world["over"]), ["hut"])
        far = {"key": "yard:west|hut:east", "a": "yard", "dir_a": "west", "b": "hut", "dir_b": "east", "kind": "closed", "outdoors_a": True}
        self.assertEqual(sm.model_unseen(world, far, world["over"]), ["hut"])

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
        reaches (closer_band.stands_at(): the census's band) is held by it: the tower's top 96169 at 11.75 over its west twin, laid at 9.45 and 11.38."""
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
        self.assertTrue(closer_band.stands_at(11.38, 2.3, 11.75))
        self.assertFalse(closer_band.stands_at(9.45, 2.3, 11.75))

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
