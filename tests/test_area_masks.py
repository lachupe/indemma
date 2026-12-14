"""Release step 1m (bake/inputs/area_masks.py, FEAT.607): an area of pandora_areas.json resolved on MMapper's graph alone, as pieces.
Made-up graphs: anchors and the traversal, the stop rules, the hand list, the border and the ways in; the faults that stop the step
(an empty mask, a room the map has not, an anchor's exit that does not lead there, a check the traversal does not reach) and a draft
that keeps them; a graph edit and a changed stop rule move only their area's piece; masks of another map are found; the matcher tool
traverses the same way; the seed layer stays under the hand layout.

    python3 -m unittest tests.test_area_masks
"""
import os
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.inputs import area_masks  # noqa: E402
from bake.shared import overlay_defaults  # noqa: E402
from bake.shared.store import Store  # noqa: E402


def room(name, x, exits, area="Hills", terrain="FIELD", flags=None):
    return {"name": name, "desc": name + ".", "area": area, "server": "", "terrain": terrain, "x": x, "y": 0, "z": 0,
            "exs": exits, "xf": flags or {}}


def graph():
    """0 outside, 1-2-3-4 a line east, 5 a cave off 3 (another MMapper area), 6 a room 4 reaches only through a NO_EXIT."""
    return {
        0: room("Road", 0, {"e": [1]}, area="Road"),
        1: room("Gate", 1, {"w": [0], "e": [2]}),
        2: room("Meadow", 2, {"w": [1], "e": [3]}),
        3: room("Ridge", 3, {"w": [2], "e": [4], "d": [5]}),
        4: room("Top", 4, {"w": [3], "e": [6]}, flags={"e": {"NO_EXIT"}}),
        5: room("Cave", 3, {"u": [3]}, area="Caves", terrain="CAVERN"),
        6: room("Beyond", 5, {"w": [4]}, flags={"w": {"NO_EXIT"}}),
    }


def keys_of(mm):
    return {i: "mm:%d" % i for i in mm}


ANCHOR = {"id": "gate", "from": "mm:0", "exit": "e", "room": "mm:1"}


def area(name="hills", **more):
    return dict({"name": name, "anchors": [ANCHOR]}, **more)


class Traversal(unittest.TestCase):
    def build(self, *areas, mm=None):
        mm = mm or graph()
        return area_masks.build(mm, keys_of(mm), list(areas))

    def test_the_traversal_from_the_anchor_its_border_and_its_way_in(self):
        piece = self.build(area())["hills"]
        self.assertEqual(piece["mask"], ["mm:1", "mm:2", "mm:3", "mm:4", "mm:5"])
        self.assertEqual(piece["border"], ["mm:0"])
        self.assertEqual(piece["entries"], [{"from": "mm:0", "exit": "e", "room": "mm:1"}])
        self.assertTrue(piece["ok"])

    def test_an_exit_that_is_no_exit_is_not_walked(self):
        self.assertNotIn("mm:6", self.build(area())["hills"]["mask"])

    def test_the_stop_rules(self):
        cases = {"areas": ({"areas": ["Hills"]}, ["mm:1", "mm:2", "mm:3", "mm:4"]),
                 "terrain": ({"terrain": ["CAVERN"]}, ["mm:1", "mm:2", "mm:3", "mm:4"]),
                 "rooms": ({"rooms": ["mm:3"]}, ["mm:1", "mm:2"]),
                 "exits": ({"exits": [{"room": "mm:2", "exit": "e"}]}, ["mm:1", "mm:2"]),
                 "box": ({"box": [0, 2, -1, 1]}, ["mm:1", "mm:2"]),
                 "max_rooms": ({"max_rooms": 2}, ["mm:1", "mm:2"]),
                 "max_hops": ({"max_hops": 1}, ["mm:1", "mm:2"])}
        for name, (stop, mask) in cases.items():
            with self.subTest(name):
                self.assertEqual(self.build(area(stop=stop))["hills"]["mask"], mask)

    def test_the_hand_list_comes_after_the_traversal(self):
        piece = self.build(area(stop={"max_rooms": 1}, rooms=["mm:6", "mm:1"]))["hills"]
        self.assertEqual(piece["mask"], ["mm:1", "mm:6"])

    def test_the_matcher_tool_traverses_the_same_way(self):
        from bake.inputs import pandora_match
        mm = graph()
        self.assertEqual(pandora_match.Areas(mm, pandora_match.Side(mm), keys_of(mm)).mask(area()), area_masks.AreaGraph(mm, keys_of(mm)).mask(area()))


class Faults(unittest.TestCase):
    def piece(self, cfg):
        mm = graph()
        return area_masks.build(mm, keys_of(mm), [cfg])[cfg["name"]]

    def test_each_fault_is_named_and_fails_an_area_that_is_no_draft(self):
        cases = {"empty": (dict(area(), anchors=[]), "the mask is empty"),
                 "unknown room": (area(rooms=["mm:99"]), "no room keyed mm:99"),
                 "anchor exit": (dict(area(), anchors=[dict(ANCHOR, exit="n")]), "does not lead to mm:1"),
                 "unreached check": (area(stop={"max_rooms": 2}, checks=[{"id": "top", "from": "mm:3", "exit": "e", "room": "mm:4"}]),
                                     "top: the traversal does not reach mm:4")}
        for name, (cfg, why) in cases.items():
            with self.subTest(name):
                piece = self.piece(cfg)
                self.assertFalse(piece["ok"])
                self.assertIn(why, piece["message"])
                self.assertTrue(area_masks.failures({"hills": piece}))

    def test_a_check_without_its_room_names_the_one_room_its_exit_leads_to(self):
        piece = self.piece(area(stop={"max_rooms": 2}, checks=[{"id": "top", "from": "mm:3", "exit": "e"}]))
        self.assertIn("top: the traversal does not reach mm:4", piece["message"])

    def test_a_draft_keeps_its_faults_and_fails_nothing(self):
        piece = self.piece(dict(area(), anchors=[], draft=True))
        self.assertEqual((piece["ok"], piece["draft"]), (False, True))
        self.assertEqual(area_masks.failures({"hills": piece}), [])

    def test_masks_of_another_map_are_found(self):
        mm = graph()
        pieces = area_masks.build(mm, keys_of(mm), [area()])
        self.assertEqual(area_masks.unknown_rooms(pieces, keys_of(mm).values()), [])
        self.assertEqual(area_masks.unknown_rooms(pieces, ["mm:0", "mm:1"]), ["hills"])
        self.assertEqual(area_masks.unknown_rooms(pieces, [k for k in keys_of(mm).values() if k != "mm:0"]), ["hills"])
        self.assertEqual(area_masks.unknown_rooms({"partial": {"mask": ["mm:1"]}}, ["mm:1"]), [])
        self.assertEqual(area_masks.unknown_rooms({"partial": {"mask": ["mm:9"]}}, ["mm:1"]), ["partial"])

    def test_a_dangling_exit_target_is_a_fault_not_a_crash(self):
        mm = graph()
        mm[0]["exs"]["n"] = [999]
        piece = area_masks.build(mm, keys_of(mm), [dict(area(), anchors=[{"id": "dangling", "from": "mm:0", "exit": "n"}])])["hills"]
        self.assertFalse(piece["ok"])
        self.assertIn("does not lead", piece["message"])


class Pieces(unittest.TestCase):
    def setUp(self):
        scratch = tempfile.TemporaryDirectory()
        self.addCleanup(scratch.cleanup)
        self.store = Store(os.path.join(scratch.name, "pieces.sqlite"))
        self.addCleanup(self.store.close)

    def ingest(self, mm):
        with self.store.tx() as tx:
            for i, record in mm.items():
                tx.put("room.pm", "mm:%d" % i, dict(record, id=i), "ingest")

    def run_step(self, areas):
        return area_masks.run(self.store, areas, say=lambda line: None)

    def changed_since(self, seq):
        with self.store.tx() as tx:
            return sorted(key for kind, key in tx.changed([area_masks.KIND], seq))

    def seq(self):
        with self.store.tx() as tx:
            return tx.seq_now()

    def test_a_graph_edit_and_a_stop_rule_move_only_their_area(self):
        self.ingest(graph())
        areas = [area("hills"), area("road", anchors=[{"from": "mm:1", "exit": "w", "room": "mm:0"}])]
        self.run_step(areas)
        self.assertEqual(sorted(area_masks.read(self.store.reader())), ["hills", "road"])
        before = self.seq()
        self.run_step(areas)
        self.assertEqual(self.changed_since(before), [])
        edited = graph()
        edited[4]["xf"] = {}
        self.ingest(edited)
        before = self.seq()
        self.run_step(areas)
        self.assertEqual(self.changed_since(before), ["hills"])
        self.assertIn("mm:6", area_masks.read(self.store.reader())["hills"]["mask"])
        before = self.seq()
        self.run_step([area("hills", stop={"max_rooms": 2}), areas[1]])
        self.assertEqual(self.changed_since(before), ["hills"])

    def test_an_area_gone_from_the_config_loses_its_piece(self):
        self.ingest(graph())
        self.run_step([area("hills"), area("road", anchors=[{"from": "mm:1", "exit": "w", "room": "mm:0"}])])
        self.run_step([area("hills")])
        self.assertEqual(sorted(area_masks.read(self.store.reader())), ["hills"])

    def test_the_bakes_begin_keeps_the_pieces_of_a_recipe_writer(self):
        from bake import bake_store_driver
        self.assertTrue(bake_store_driver.recipe_writer(area_masks.NAME))
        self.ingest(graph())
        self.run_step([area("hills")])
        with self.store.tx() as tx:
            tx.drop_orphan_kinds(bake_store_driver.recipe_writer)
        self.assertEqual(sorted(area_masks.read(self.store.reader())), ["hills"])

    def test_a_fault_puts_nothing(self):
        self.ingest(graph())
        with self.assertRaisesRegex(SystemExit, "the mask is empty"):
            self.run_step([dict(area(), anchors=[])])
        self.assertEqual(area_masks.read(self.store.reader()), {})

    def test_load_for_map_catches_room_additions_exit_edits_and_missing_store(self):
        mm = graph()
        self.ingest(mm)
        self.run_step([area("hills")])
        pieces, problem = area_masks.load_for_map(mm, keys_of(mm), self.store.path)
        self.assertEqual(problem, "")
        self.assertIn("hills", pieces)
        added = graph()
        added[7] = room("New", 6, {})
        self.assertIn("another map", area_masks.load_for_map(added, keys_of(added), self.store.path)[1])
        edited = graph()
        edited[4]["xf"] = {}
        self.assertIn("another map", area_masks.load_for_map(edited, keys_of(edited), self.store.path)[1])
        self.assertIn("release step 1m", area_masks.load_for_map(mm, keys_of(mm), self.store.path + ".missing")[1])


class SeedLayer(unittest.TestCase):
    def test_the_seed_layer_stays_under_the_readings_and_the_hand_layout(self):
        order = overlay_defaults.DEFAULTS
        seed = order.index("data/overlays/pandora_seed.json")
        self.assertLess(seed, order.index(overlay_defaults.HAND))
        self.assertLess(seed, order.index("data/overlays/readings.json"))


if __name__ == "__main__":
    unittest.main()
