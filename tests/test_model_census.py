"""The model census (tools/model_census.py): the status rules and what counts as naming a model.

    python3 -m unittest tests.test_model_census
"""
# reads: world
import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "tools"))
import model_census as mc  # noqa: E402

PIECES = {"rock_arch": {"path": "res://assets/x/Rock_Arch.glb"}, "gate_big": {"path": "res://assets/x/Gate_Big.glb"}}


class StatusTest(unittest.TestCase):
    def test_rooms_make_it_drawn_whatever_else(self):
        self.assertEqual(mc.classify(3, {}, {}), "drawn")

    def test_baked_or_hand_or_code_pick_is_picked(self):
        for kind in ("baked", "hand", "code", "data"):
            self.assertEqual(mc.classify(0, {"x": {"kind": kind, "n": 1}}, {}), "picked", kind)

    def test_only_a_rule_names_it(self):
        self.assertEqual(mc.classify(0, {"rules kind ruins": {"kind": "rule", "n": 1}}, {"first": {}}), "named-only")

    def test_not_named_now_but_before_is_dropped(self):
        self.assertEqual(mc.classify(0, {}, {"removed": {"sha": "a"}}), "dropped")
        self.assertEqual(mc.classify(0, {}, {"first": {"sha": "a"}}), "dropped")

    def test_never_named_is_never(self):
        self.assertEqual(mc.classify(0, {}, {}), "never")


class NamingTest(unittest.TestCase):
    def setUp(self):
        self.lookup = mc.lookup_of(PIECES)

    def test_name_glb_and_stem_inside_a_string_count(self):
        for line in ('var a = "rock_arch"', "x = 'Rock_Arch.glb'", '{"model": "res://assets/x/Rock_Arch.glb"}', '"Rock_Arch"'):
            self.assertEqual(mc.line_names(line, self.lookup), {"rock_arch"}, line)

    def test_a_comment_or_bare_word_names_nothing(self):
        self.assertEqual(mc.line_names('# "rock_arch"', self.lookup), set())
        self.assertEqual(mc.line_names("var rock_arch = 1", self.lookup), set())

    def test_a_longer_name_is_not_its_prefix(self):
        self.assertEqual(mc.line_names('"gate_big_extra"', self.lookup), set())

    def test_sources_exclude_registries_and_records(self):
        for p in ("data/props/imported_pieces.json", "data/things/a.json", "docs/notes", "tests/a.py", "tools/a.py",
                  "data/props/meshy_kits/k.json", "data/meshy_texture_variants.json", "data/asset-provenance.json"):
            self.assertFalse(mc.is_source(p), p)
        for p in ("src/runtime/rooms/cave_mouth.gd", "bake/planes/building_fronts.py", "data/props/bridges.json", "data/world/edges.json.gz"):
            self.assertTrue(mc.is_source(p), p)

    def test_json_walk_labels_the_system(self):
        import collections
        out = collections.Counter()
        mc.walk_json({"spaces": {"space:x": {"model": "Gate_Big.glb"}}}, "data/overlays/layout_hand.json", self.lookup, out)
        self.assertEqual(list(out), [("gate_big", "hand line spaces:space:x")])


class UsagePartsTest(unittest.TestCase):
    def part(self, rooms, count, kit):
        tables = {table: {} for table in ("cave", "ways", "files", "kinds")}
        return {"rooms": rooms, "pieces": {"arch": {"rooms": rooms, "count": count}}, "wall_kits": {kit: rooms},
                "space_models": {"Gate.glb": 1}, **tables}

    def test_parts_add_and_whole_layout_tables_are_taken_once(self):
        second = self.part(3, 5, "orc")
        second["files"]["Only_Here.glb"] = {"rooms": 1, "count": 4}
        total = mc.added_up([self.part(2, 2, "dwarf"), second])
        self.assertEqual(total["rooms"], 5)
        self.assertEqual(total["pieces"]["arch"], {"rooms": 5, "count": 7})
        self.assertEqual(total["files"]["Only_Here.glb"], {"rooms": 1, "count": 4})
        self.assertEqual(total["wall_kits"], {"dwarf": 2, "orc": 3})
        self.assertEqual(total["space_models"], {"Gate.glb": 1})


if __name__ == "__main__":
    unittest.main()
