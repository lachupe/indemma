"""bake/surface/desolation.py (FEAT.318 step 1): the merge order, the ignore list, the strong-basis yield of the cover state, burned and blighted never
lent, the road condition floor by surface family, lc3_state kept, the vocab closed. Made-up rooms, no map numbers."""
import gzip
import json
import os
import shutil
import sys
import tempfile
import unittest
from unittest import mock

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.shared import code_ran  # noqa: E402
from bake.shared import cover_codecs as cc  # noqa: E402
from bake.surface import cover_stage as cs  # noqa: E402
from bake.surface import desolation as d  # noqa: E402
from bake.surface import road_surfaces as rs  # noqa: E402

W = d.load_words()


def rec(material=None, lc3=None, text="", name=""):
    return d.own_record(material, lc3, text, W, name)


class Merge(unittest.TestCase):
    def test_materials_come_first_and_map_to_the_line(self):
        self.assertEqual(rec("ruined", text="a tidy lived-in cottage")["state"], "ruined")
        for said, state in (("abandoned", "overgrown"), ("neglected", "overgrown"), ("forgotten", "overgrown"), ("worn", "worn")):
            r = rec(said)
            self.assertEqual((r["state"], r["basis"]), (state, "materials"))

    def test_materials_beat_words(self):
        self.assertEqual(rec("worn", text="the walls were razed")["state"], "worn")

    def test_lc3_gives_marks_not_a_state(self):
        r = rec(lc3="burnt")
        self.assertEqual((r["state"], r["marks"], r["basis"]), ("kept", ["burned"], "land"))
        self.assertEqual(rec(lc3="withered")["marks"], ["blighted"])
        for farming in ("fallow", "harvested", "growing"):
            self.assertEqual(rec(lc3=farming)["basis"], "none")

    def test_words_order_razed_ruined_overgrown(self):
        self.assertEqual(rec(text="the farm was razed and the walls are ruined")["state"], "razed")
        self.assertEqual(rec(text="ruined walls, overgrown with weeds")["state"], "ruined")
        self.assertEqual(rec(text="an abandoned field")["state"], "overgrown")

    def test_nothing_said_is_kept(self):
        r = rec(text="a green meadow")
        self.assertEqual((r["state"], r["basis"], r["marks"]), ("kept", "none", []))

    def test_marks_are_orthogonal_to_the_line(self):
        r = rec("ruined", text="blackened stones under the weeds")
        self.assertEqual((r["state"], r["marks"]), ("ruined", ["burned"]))
        self.assertEqual(rec(text="dead grass in clumps")["marks"], ["blighted"])


class Words(unittest.TestCase):
    def test_ignore_list(self):
        for text in ("You see ruins in the distance.", "A silent, empty plain.", "Your blood chills your bones.", "The road leads to the ruins.",
                     "Burning torches line the way.", "A once mighty hall.", "Ashes and oaks grow here."):
            self.assertEqual(rec(text=text)["basis"], "none", text)

    def test_a_kept_word_cancels_a_weak_overgrown_word(self):
        self.assertEqual(rec(text="a well-tended yard, no longer abandoned-looking, thriving")["state"], "kept")

    def test_a_negated_kept_word_cancels_nothing(self):
        self.assertEqual(rec(text="abandoned wheat fields, not well-tended for years")["state"], "overgrown")
        self.assertEqual(rec(text="well-kept, but the barn is a ruin")["state"], "ruined")


class Rot(unittest.TestCase):
    """FEAT.318 word list: rot and decay of BUILT things is overgrown; leaf, log, smell and carcass rot is nature, no desolation."""

    def test_rot_of_built_things_is_overgrown(self):
        for text in ("The fence is rotting away.", "A decaying road leads on.", "Rotten planks lie by the old hut.", "The roof has rotted and the beams are decayed.",
                     "A rotting wagon stands in the yard."):
            self.assertEqual(rec(text=text)["state"], "overgrown", text)

    def test_rot_with_a_ruin_word_stays_ruined(self):
        self.assertEqual(rec(text="The rotting walls of a ruined hut.")["state"], "ruined")

    def test_rot_of_leaves_logs_and_smells_is_nothing(self):
        for text in ("Rotting leaves and rotten logs cover the ground.", "The smell of decay hangs in the air.", "Decaying vegetation fills the pool.",
                     "A rotting carcass lies by the trail."):
            r = rec(text=text)
            self.assertEqual((r["state"], r["basis"], r["marks"]), ("kept", "none", []), text)

    def test_a_land_of_decay_is_blighted(self):
        self.assertEqual(rec(text="This is a land of decay and death.")["marks"], ["blighted"])


def mini_map(terrain, text, name="A place"):
    return {1: {"terrain": terrain, "name": name, "desc": text, "exs": {}}}


class Census(unittest.TestCase):
    def run_one(self, terrain, text):
        return d.run(mini_map(terrain, text), {1: "k"}, {}, {})

    def test_forest_overgrown_by_nature_is_kept_and_not_counted(self):
        records, census = self.run_one("FOREST", "The trees are overgrown with moss and vines.")
        self.assertEqual((records["1"]["state"], census["unmapped"]), ("kept", 0))

    def test_forest_overgrown_built_thing_is_overgrown(self):
        for text in ("An overgrown road winds through the trees.", "An overgrown hut stands among the trees.", "The old fence is overgrown."):
            self.assertEqual(self.run_one("FOREST", text)[0]["1"]["state"], "overgrown", text)

    def test_unmapped_counts_the_word_of_the_cut_text(self):
        records, census = self.run_one("FIELD", "Burning torches line the way, and only desolation lies beyond.")
        self.assertEqual(records["1"]["basis"], "none")
        self.assertEqual(census["unmapped_words"], {"desolation": 1})


def rooms_of(**kw):
    return {rid: dict(state=s, marks=[], basis=b, mark_basis={}, quote="", strong=b in ("materials",)) for rid, (s, b) in kw.items()}


class Neighbours(unittest.TestCase):
    def setUp(self):
        self.rooms = {"1": {"text": "A farmyard", "sides": ["2", "3"]}, "2": {"text": "ruin", "sides": ["1", "4"]},
                      "3": {"text": "A field", "sides": ["1"]}, "4": {"text": "A hall", "sides": ["2"]}}

    def test_one_ring_farm_parts_only_and_never_marks(self):
        rec_ = rooms_of(**{"1": ("kept", "none"), "2": ("ruined", "materials"), "3": ("kept", "none"), "4": ("kept", "none")})
        rec_["2"]["marks"] = ["burned"]
        d.lend(rec_, self.rooms, W)
        self.assertEqual((rec_["1"]["state"], rec_["1"]["basis"]), ("overgrown", "neighbour"))
        self.assertEqual(rec_["1"]["marks"], [])
        self.assertEqual(rec_["4"]["state"], "kept")          # not a farm part
        self.assertEqual(rec_["3"]["state"], "kept")          # two rings away: a lent state never lends
        self.assertFalse(rec_["1"].get("strong"))


class Yield(unittest.TestCase):
    def cover(self, lc3, state, basis="materials", strong=True, marks=(), base="crop_grain"):
        records = {"1": {"base": [(base, 1.0)], "accents": [], "state": lc3, "variant": cc.VARIANT_PLAIN}}
        desol = {"1": {"state": state, "marks": list(marks), "basis": basis, "quote": "", "strong": strong}}
        cs.apply_desolation(records, desol, {})
        return records["1"]

    def test_strong_record_beats_tended_states(self):
        for lc3 in ("growing", "harvested", "fallow"):
            r = self.cover(lc3, "overgrown")
            self.assertEqual(r["state"], "fallow")
            self.assertIn(("weeds", "whole"), r["accents"])
            self.assertEqual(r["variant"], cc.VARIANT_WILD)
            self.assertEqual(r["lc3_state"], lc3)

    def test_a_kept_room_takes_its_fallen_tree_once(self):
        desol = {"1": {"state": "kept", "marks": [], "basis": "none", "quote": "", "strong": False, "pieces": [("fallen_trees", "few")]}}
        for drawn, want in ((set(), 1), ({"1"}, 0)):
            records = {"1": {"base": [("grass", 1.0)], "accents": [], "state": "unknown", "variant": cc.VARIANT_PLAIN}}
            cs.apply_desolation(records, desol, {}, drawn)
            self.assertEqual(len([a for a in records["1"]["accents"] if a[0] == "fallen_trees"]), want)
            self.assertEqual(records["1"]["state"], "unknown")

    def test_a_water_room_takes_the_trees_its_words_lay_on_its_banks(self):
        desol = {"1": {"state": "kept", "marks": [], "basis": "none", "quote": "", "strong": False, "pieces": [("fallen_trees", "few")]},
                 "2": {"state": "kept", "marks": [], "basis": "none", "quote": "", "strong": False, "pieces": []}}
        shores = {"1": {"cell": (1, 0)}, "2": {"cell": (2, 0)}}
        banks = cs.bank_pieces(shores, desol)
        self.assertEqual(banks, {"1": [("fallen_trees", "few")]})
        self.assertEqual(cs.bank_pieces(shores, desol, {"1"}), {}, "a room whose props draw a trunk takes no second one")
        for taken, want in (({}, ["1"]), ({(1, 0): "9"}, [])):
            tex = np.zeros((1, 3 * cc.TEXELS_PER_CELL, 4), np.uint8)
            self.assertEqual(sorted(cs.lay_banks(tex, taken, shores, banks)), want)
            self.assertEqual(int(tex[0, cc.TEXELS_PER_CELL + 1, 0]) == cc.accent_byte(cc.A["fallen_trees"], cc.S["few"], True), bool(want))

    def test_a_tree_that_is_the_bridge_lays_no_trunk(self):
        for text in ("An ancient oak looms overhead, laid across the river. The fallen tree forms a natural bridge across the river.",):
            self.assertNotIn("fallen_trees", [a for a, _s in d.pieces_of(rec(text=text), text, "WATER", W)])
        bank = "Remains of fallen trees lie along the rocky banks of the stream."
        self.assertIn("fallen_trees", [a for a, _s in d.pieces_of(rec(text=bank), bank, "WATER", W)])

    def test_a_trunk_the_props_draw_is_known(self):
        for prop, evidence, drawn in (("log", "", True), ("log@west", "", True), ("bridge:log", "", True),
                                      ("tree", 'leaning, fallen over "the trees have fallen"', True),
                                      ("tree", '"a fallen leaf" tall oaks', False), ("bush", "", False)):
            entry = {"baked_props": [{"prop": prop, "evidence": evidence}]}
            self.assertEqual(cs.trunk_drawn(entry, W), drawn, prop + evidence)
        self.assertFalse(cs.trunk_drawn(None, W))

    def test_razed_field_is_burnt(self):
        self.assertEqual(self.cover("growing", "razed")["state"], "burnt")

    def test_stronger_lc3_states_win(self):
        for lc3 in ("burnt", "withered"):
            r = self.cover(lc3, "ruined")
            self.assertEqual((r["state"], r["lc3_state"]), (lc3, lc3))

    def test_weak_records_never_override(self):
        self.assertEqual(self.cover("growing", "overgrown", basis="words", strong=False)["state"], "growing")
        self.assertEqual(self.cover("growing", "overgrown", basis="neighbour", strong=False)["state"], "growing")

    def test_unknown_takes_the_record_and_marks(self):
        self.assertEqual(self.cover("unknown", "overgrown", "words", False)["state"], "fallow")
        self.assertEqual(self.cover("unknown", "kept", "land", False, ["burned"])["state"], "burnt")
        self.assertEqual(self.cover("unknown", "kept", "land", False, ["blighted"])["state"], "withered")

    def test_kept_changes_nothing(self):
        r = self.cover("growing", "kept", "none", False)
        self.assertEqual((r["state"], r["accents"]), ("growing", []))


class Roads(unittest.TestCase):
    def test_floor_by_surface_family(self):
        self.assertEqual(rs.floor_condition("flagstones", "kept", "ruined"), "ruined")
        self.assertEqual(rs.floor_condition("setts", "worn", "razed"), "ruined")
        self.assertEqual(rs.floor_condition("dirt", "worn", "ruined"), "overgrown")
        self.assertEqual(rs.floor_condition("grassy", "kept", "razed"), "overgrown")
        self.assertEqual(rs.floor_condition("gravel", "worn", "overgrown"), "overgrown")

    def test_never_kinder_and_kept_rooms_untouched(self):
        self.assertEqual(rs.floor_condition("dirt", "ruined", "overgrown"), "ruined")
        self.assertEqual(rs.floor_condition("paved", "worn", "kept"), "worn")
        self.assertEqual(rs.floor_condition("paved", "worn", "worn"), "worn")


class Pieces(unittest.TestCase):
    """FEAT.318 step 3: the desolation pieces a room lays; a building named only elsewhere gives none of its own."""

    def accents(self, state, text, marks=(), terrain="FIELD"):
        return [a for a, _s in d.pieces_of({"state": state, "marks": list(marks)}, text, terrain, W)]

    def test_the_rooms_own_building_gives_its_piece(self):
        self.assertIn("burned_house", self.accents("ruined", "The burnt shell of a farmhouse stands here.", ["burned"]))
        self.assertIn("ruined_barn", self.accents("ruined", "A collapsed barn lies in the yard."))

    def test_a_building_placed_elsewhere_gives_no_own_piece(self):
        for text in ("To the north a farmhouse burns.", "A barn stands nearby.", "The old barn lies to the east."):
            got = self.accents("ruined", text, ["burned"])
            self.assertNotIn("burned_house", got, text)
            self.assertNotIn("ruined_barn", got, text)

    def test_a_kept_room_without_marks_has_none(self):
        self.assertEqual(self.accents("kept", "A barn and a farmhouse."), [])

    def test_a_tree_the_words_lay_down_is_a_fallen_one_not_a_standing_trunk(self):
        for text in ("The remains of a tall tree lie among the ashes.", "A fallen trunk smoulders here.",
                     "Charred remains of a young tree lie as a lone sign.", "Scattered trunks still lie\nrotten on the ground.",
                     "Here are the remains of a tree torn from the ground.",
                     "A few scattered trunks still lie\nrotten on the ground as in memory of an old fire."):
            got = self.accents("kept", text, ["burned"])
            self.assertIn("fallen_trees", got, text)
            self.assertNotIn("burned_trees", got, text)

    def test_words_of_many_shapes_lay_a_tree_down(self):
        for text in ("Blackened trunks lie strewn across the valley.",
                     "Fallen trunks and gnarled roots form natural bridges across these gaps.",
                     "A burnt stump stands on a mound, next to which lies a massive oak tree.",
                     "Some blackened tree trunks and bushes strewn about the area.",
                     "Many of the trees seem to have been felled for no reason, since they have been left here to decay.",
                     "A fallen tree lies on the ground, rotten. Its stump has begun to decay."):
            got = self.accents("kept", text, ["burned"])
            self.assertIn("fallen_trees", got, text)
            self.assertNotIn("burned_trees", got, text)

    def test_stumps_of_trees_lying_are_no_fallen_tree(self):
        text = "Many charred stumps of once mighty trees lie on the ground among rocks. Fallen boughs of beech trees lie rotting."
        self.assertNotIn("fallen_trees", self.accents("kept", text, ["burned"], "FOREST"))

    def test_the_rooms_name_is_a_sentence_of_its_own(self):
        mm = mini_map("FIELD", "Grass stretches to a forest miles to the southeast. The earth is charred.")
        mm[1]["name"] = "Fallen Tree upon a Field"
        records, _census = d.run(mm, {1: "k"}, {}, {})
        self.assertIn("fallen_trees", [a for a, _s in records["1"]["pieces"]])

    def test_standing_and_fallen_trunks_in_one_room_are_both_drawn(self):
        got = self.accents("kept", "What were once trees are now blackened husks. A few are still standing, but most are fallen logs.", ["burned"])
        self.assertIn("burned_trees", got)
        self.assertIn("fallen_trees", got)

    def test_standing_trunks_stay_where_some_words_leave_them_standing(self):
        for text in ("Burnt trees surround you.", "Many burnt trees stand or lie here.",
                     "A fallen tree rots here. Black oaks still stand around it.", "Beyond the burnt trees lies the road."):
            self.assertIn("burned_trees", self.accents("kept", text, ["burned"]), text)

    def test_a_tree_fallen_elsewhere_lays_none_here(self):
        self.assertNotIn("fallen_trees", self.accents("kept", "To the north a fallen tree blocks the way.", ["burned"]))

    def test_a_tree_the_words_lay_down_lies_in_a_room_that_never_burned(self):
        for state in ("kept", "overgrown"):
            got = self.accents(state, "Fallen trees restrict movement on all sides.", terrain="FOREST")
            self.assertIn("fallen_trees", got, state)

    def test_words_that_lay_no_tree_on_this_ground_lay_none(self):
        for text in ("Although there are no fallen trees, the ground is rough.", "Here no fallen trees can be seen.",
                     "Judging by the path, the fallen trunks have been removed.", "The opposite shore is covered with fallen trees.",
                     "Fallen trunks seem to dominate the parts deeper in the forest.",
                     "The vines are so thick that even some trees have fallen victim to them.",
                     "The tree has fallen and only a gigantic stump remains.",
                     "Whether it was a trunk of a long-fallen tree it is now impossible to tell.",
                     "Husks of uprooted trees lie on the bottom of the river.",
                     "The remains of tree stumps, which lie amid the grass, mark the clearing.",
                     "You remember the fallen trees of your home.", "A carved log lies here.",
                     "Fallen logs have been cut up for firewood.", "Only a short way into the forest an old tree has fallen."):
            for marks in ((), ("burned",)):
                self.assertNotIn("fallen_trees", self.accents("overgrown", text, marks, "FOREST"), text)

    def test_a_tree_that_is_a_built_way_or_a_hollow_gives_no_second_one(self):
        for text in ("Formed by a mossy fallen tree, this pier extends into the river.",
                     "A Fallen Tree Bridges the River.\nThe fallen tree has lain here for long.",
                     "Inside the dark, fallen trunk the air is moist.",
                     "A small hole appears to be the exit from a massive fallen tree."):
            self.assertNotIn("fallen_trees", self.accents("overgrown", text, terrain="FOREST"), text)

    def test_a_kept_room_lays_no_other_piece(self):
        got = self.accents("kept", "A barn and a farmhouse stand by a fallen tree.")
        self.assertEqual(got, ["fallen_trees"])

    def test_burned_forest_keeps_no_standing_trunk_where_the_words_only_lay_trees_down(self):
        got = self.accents("kept", "Blackened trunks lie strewn here. Ash covers the ground.", ["burned"], "FOREST")
        self.assertNotIn("burned_trees", got)
        self.assertIn("fallen_trees", got)
        for text in ("Burnt trunks stand here among fallen logs.", "Ash covers the ground."):
            self.assertIn("burned_trees", self.accents("kept", text, ["burned"], "FOREST"), text)

    def test_at_most_pieces_most(self):
        self.assertLessEqual(len(self.accents("ruined", "A ruined farmhouse and barn, boards and trees.", ["burned"], "FOREST")), d.PIECES_MOST)


class Vocab(unittest.TestCase):
    def test_closed_vocabulary_without_room_ids(self):
        with open(d.WORDS, encoding="utf-8") as handle:
            table = json.load(handle)
        for k in table["materials"].values():
            self.assertIn(k, d.STATES)
        for k in table["lc3"].values():
            self.assertIn(k, d.MARKS)
        self.assertEqual({k for k, _p in table["state"]} - set(d.STATES), set())
        self.assertEqual({k for k, _p in table["marks"]} - set(d.MARKS), set())
        self.assertNotRegex(json.dumps(table["state"] + table["marks"] + table["ignore"]), r"\b\d{4,6}\b")


class OneRecord(unittest.TestCase):
    def test_a_room_off_the_land_has_its_record_too(self):
        mm = mini_map("FIELD", "The farmhouse lies in ruins.")
        mm[2] = {"terrain": "INDOORS", "name": "A hall", "desc": "The hall lies in ruins.", "exs": {}}
        records, _census = d.run(mm, {1: "k"}, {}, {})
        self.assertEqual(sorted(records), ["1"])

    def test_every_reader_gets_the_same_states(self):
        records, _census = d.run(mini_map("FIELD", "Charred ruins of a farm."), {1: "k"}, {}, {})
        states = d.states(records)
        self.assertEqual(states["1"], (records["1"]["state"], tuple(records["1"]["marks"])))

    def test_no_bake_code_reads_the_record_of_another_bake(self):
        root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
        old = ("desolation.load_states", "desolation.records_of", "desolation-of", "desolation_of=", "call_cache.record_file")
        found = []
        for folder in ("bake", "tools"):
            for base, _dirs, files in os.walk(os.path.join(root, folder)):
                for name in files:
                    if not name.endswith((".py", ".sh", ".gd")):
                        continue
                    path = os.path.join(base, name)
                    with open(path, encoding="utf-8", errors="replace") as handle:
                        text = handle.read()
                    found += ["%s: %s" % (os.path.relpath(path, root), word) for word in old if word in text]
        self.assertEqual(found, [])


class ReadBack(unittest.TestCase):
    """record() is a function of the map, the readings, the materials and the words: another process asking with every one of them and the code
    the same reads it back and runs nothing; a changed room of the map, or changed readings, makes it again."""

    FIXTURE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "fixtures", "parity", "map_seed")

    def setUp(self):
        self.tmp = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, self.tmp, True)
        os.environ["MUME_CACHE"] = os.path.join(self.tmp, "cache")
        self.addCleanup(os.environ.pop, "MUME_CACHE", None)
        self.map = os.path.join(self.tmp, "map")
        shutil.copytree(self.FIXTURE, self.map)
        self.addCleanup(code_ran.clear_memos)
        run = code_ran.step("desolation read-back")
        run.__enter__()
        self.addCleanup(run.__exit__, None, None, None)

    def another_process(self):
        code_ran.clear_memos()
        with mock.patch.object(d, "run", wraps=d.run) as ran:
            records, census = d.record(self.map)
        return records, census, ran.call_count

    def test_the_same_inputs_read_back_and_run_nothing(self):
        first, census, ran = self.another_process()
        self.assertEqual(ran, 1)
        again, census_again, ran = self.another_process()
        self.assertEqual(ran, 0)
        self.assertEqual((again, census_again), (first, census))

    def test_a_changed_room_of_the_map_runs_again(self):
        self.another_process()
        rooms = os.path.join(self.map, "rooms")
        name = sorted(os.listdir(rooms))[0]
        with open(os.path.join(rooms, name), encoding="utf-8") as handle:
            text = handle.read()
        with open(os.path.join(rooms, name), "w", encoding="utf-8") as handle:
            handle.write(text.replace("\nname ", "\nname Ruined ", 1))
        _records, _census, ran = self.another_process()
        self.assertEqual(ran, 1)

    def test_changed_readings_run_again(self):
        readings = os.path.join(self.tmp, "readings_land.json.gz")
        with gzip.open(cs.READINGS, "rt", encoding="utf-8") as handle:
            text = handle.read()
        with gzip.open(readings, "wt", encoding="utf-8") as handle:
            handle.write(text)
        with mock.patch.object(cs, "READINGS", readings):
            _records, _census, ran = self.another_process()
            self.assertEqual(ran, 1)
            with gzip.open(readings, "wt", encoding="utf-8") as handle:
                handle.write(text + "\n")
            _records, _census, ran = self.another_process()
        self.assertEqual(ran, 1)


if __name__ == "__main__":
    unittest.main()
