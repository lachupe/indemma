"""Checks tools/place_readings_apply.py (archive: tasks/place-readings/APPLY-2026-10-08.md (git tag docs-archive-2026-10-21)): the rules of evidence that
decide whether a line of a place reading is taken, and the committed table against them.

    python3 -m unittest tests/test_place_readings_apply.py
"""
# reads: world
import csv
import os
import sys
import unittest

ROOT = os.path.join(os.path.dirname(__file__), "..")
sys.path.insert(0, os.path.join(ROOT, "tools"))
sys.path.insert(0, ROOT)  # the project, for the package bake
import place_readings_apply as pa  # noqa: E402
from bake.shared import paths as store_paths  # noqa: E402

OUT = os.path.join(ROOT, "data", "world", "readings", "place-apply", "APPLY-2026-10-08")


def rows(path):
    with open(path, encoding="utf-8", newline="") as handle:
        return list(csv.DictReader(handle, delimiter="\t"))


class Evidence(unittest.TestCase):
    def test_stated_is_taken_and_context_never(self):
        self.assertEqual(pa.taken("stated", "anything at all", pa.LEVEL_WORDS), "")
        self.assertEqual(pa.taken("context", "flag:NO_SUNDEATH", pa.LEVEL_WORDS), "context")
        self.assertEqual(pa.taken("guess", "", pa.LEVEL_WORDS), "guess")

    def test_implied_wants_a_quote_that_names_it(self):
        self.assertEqual(pa.taken("implied", "A hatch with a ladder leads to the house", pa.LEVEL_WORDS), "")
        self.assertNotEqual(pa.taken("implied", "darkness fills the place", pa.LEVEL_WORDS), "")
        self.assertEqual(pa.taken("implied", "dug out in the rocky ground", pa.SKY_WORDS["underground"]), "")
        self.assertNotEqual(pa.taken("implied", "dug out in the rocky ground", pa.SKY_WORDS["roofed"]), "")

    def test_a_doubt_blocks_until_a_reader_clears_it(self):
        doubts = ["The stair may run along a wall."]
        self.assertEqual(pa.doubt_verdict({}, "p|way|k|up", []), "")
        self.assertEqual(pa.doubt_verdict({}, "p|way|k|up", doubts), "doubts not looked at")
        self.assertEqual(pa.doubt_verdict({"p|way|k|up": ("clear", "", "")}, "p|way|k|up", doubts), "")
        self.assertTrue(pa.doubt_verdict({"p|way|k|up": ("blocks", "1", "may run beside")}, "p|way|k|up", doubts).startswith("doubt: may run beside"))


class Table(unittest.TestCase):
    def test_the_committed_table_holds_its_own_rules(self):
        places = {r["place"]: r for r in rows(OUT + ".tsv")}
        lines = rows(OUT + "-lines.tsv")
        self.assertEqual(len({l["id"] for l in lines}), len(lines))
        answers = pa.doubts_read()
        for line in lines:
            self.assertIn(line["place"], places)
            if line["verdict"] == "take":
                self.assertEqual(line["evidence"], "yes", line["id"])
                self.assertIn(line["basis"], ("stated", "implied"), line["id"])
                self.assertNotEqual(answers.get(line["id"], ("clear",))[0], "blocks", line["id"])
        for place in places.values():
            if place["risk"] and not place["risk"].startswith(("maze", "split place")):
                self.assertIn(place["batch"], ("D", "-"), place["place"])


class DrawnAs(unittest.TestCase):
    """How the game draws a way up or down between two rooms of one space, from two rows of the dump."""

    def room(self, east, north, storey=0, elevation=0.0):
        return {"at": [east, north], "storey": storey, "elevation": elevation}

    def test_a_miniatures_loft_raised_on_its_rooms_spot_is_over_it(self):
        # Front Hall's loft (house:mume:10610642): the bedroom's spot, the bedroom's storey, raised 1.01 at scale 0.22.
        self.assertEqual(pa.drawn_as(self.room(320.89, -238.61), self.room(320.89, -238.61, 0, 1.01), 1), "over")
        self.assertEqual(pa.drawn_as(self.room(498, -89), self.room(498, -89, 0, -4.6), -1), "over")
        self.assertEqual(pa.drawn_as(self.room(498, -89, 0, -4.6), self.room(498, -89), 1), "over")

    def test_a_storey_of_the_frame_on_one_spot_is_over_and_off_it_a_storey_apart(self):
        self.assertEqual(pa.drawn_as(self.room(312, -214), self.room(312, -214, 1), 1), "over")
        self.assertEqual(pa.drawn_as(self.room(504, -88, -1), self.room(505, -87, 0), 1), "a storey apart, not over")

    def test_a_flet_raised_beside_its_tree_is_beside(self):
        self.assertEqual(pa.drawn_as(self.room(424.25, -158), self.room(423.75, -158, 0, 2.3), 1), "beside")
        self.assertEqual(pa.drawn_as(self.room(1, 1), self.room(2, 1), 1), "beside")

    def test_one_spot_unraised_and_a_way_up_that_goes_down(self):
        self.assertEqual(pa.drawn_as(self.room(1, 1), self.room(1, 1), 1), "on one spot, not raised")
        self.assertEqual(pa.drawn_as(self.room(1, 1), self.room(1, 1, -1), 1), "against the exit")
        self.assertEqual(pa.drawn_as(self.room(1, 1), self.room(1, 1, 0, -2.3), 1), "against the exit")

    def test_the_committed_table_calls_no_stacked_way_beside(self):
        """Batches B1 and B2 hold only ways the game does not draw over each other (APPLY-PLAN.md: 4 and 17 places)."""
        places = {r["place"]: r["batch"] for r in rows(OUT + ".tsv")}
        count = {"B1": set(), "B2": set()}
        for line in rows(OUT + "-lines.tsv"):
            if line["line"] == "stack" and line["verdict"] == "take" and places[line["place"]] in count:
                self.assertIn(line["today"], ("beside", "a storey apart, not over"), line["id"])
                count[places[line["place"]]].add(line["place"])
        self.assertEqual((len(count["B1"]), len(count["B2"])), (4, 17))


class Masonry(unittest.TestCase):
    READING = {"space": "cave:1", "doubts": ["The Vault may be natural rock squared off by water, not built."], "rooms": [
        {"key": "k:lake", "name": "Lake", "setting": "under_rock", "made": "natural", "basis": "stated", "quote": "the domed cave"},
        {"key": "k:crypt", "name": "Crypt", "setting": "under_rock", "made": "built", "basis": "implied", "quote": "large flagstones"},
        {"key": "k:mine", "name": "Mine", "setting": "under_rock", "made": "hewn", "basis": "stated", "quote": "carved by miners"},
        {"key": "k:vault", "name": "Vault", "setting": "under_rock", "made": "built", "basis": "stated", "quote": "squared walls"},
        {"key": "k:den", "name": "Den", "setting": "under_rock", "made": "natural", "basis": "context", "quote": "near:Lake"},
        {"key": "k:hall", "name": "Hall", "setting": "under_rock", "made": "natural", "basis": "stated", "quote": "a wide cave"},
        {"key": "k:same", "name": "Same", "setting": "under_rock", "made": "natural", "basis": "stated", "quote": "a cave"},
        {"key": "k:roofed", "name": "Cellar", "setting": "under_rock", "made": "natural", "basis": "stated", "quote": "a cellar"},
        {"key": "k:hut", "name": "Hut", "setting": "indoors", "made": "built", "basis": "stated", "quote": "a roof"}]}
    TODAY = {"cave:1": {"rooms": {
        "k:lake": {"sky": "underground", "masonry": "worked", "terrain": "WATER"},
        "k:crypt": {"sky": "underground", "masonry": "natural", "terrain": "CAVERN"},
        "k:mine": {"sky": "underground", "masonry": "natural", "terrain": "TUNNEL"},
        "k:vault": {"sky": "underground", "masonry": "natural", "terrain": "CAVERN"},
        "k:den": {"sky": "underground", "masonry": "worked", "terrain": "INDOORS"},
        "k:hall": {"sky": "underground", "masonry": "worked", "terrain": "INDOORS"},
        "k:same": {"sky": "underground", "masonry": "natural", "terrain": "CAVERN"},
        "k:roofed": {"sky": "roofed", "masonry": "worked", "terrain": "INDOORS"},
        "k:hut": {"sky": "roofed", "masonry": "natural", "terrain": "INDOORS"}}}}

    def rows(self, stone=None, materials=None):
        return {r["key"]: r for r in pa.masonry_rows([("place", self.READING)], self.TODAY, stone or {}, materials or {})}

    def test_natural_and_built_are_taken_where_the_game_draws_the_other_stone(self):
        rows = self.rows()
        self.assertEqual((rows["k:lake"]["batch"], rows["k:lake"]["verdict"], rows["k:lake"]["reading"]), ("M1", "take", "natural"))
        self.assertEqual((rows["k:crypt"]["verdict"], rows["k:crypt"]["reading"]), ("take", "worked"))

    def test_only_rooms_under_rock_drawn_under_the_ground_in_another_stone_are_listed(self):
        self.assertEqual(set(self.rows()), {"k:lake", "k:crypt", "k:mine", "k:vault", "k:den", "k:hall"})

    def test_hewn_is_the_users_and_context_a_doubt_a_hand_and_the_materials_hold_a_line_back(self):
        rows = self.rows(stone={"k:lake": "pandora.json masonry worked"}, materials={"k:hall": {"materials": {"walls": "dressed_stone"}}})
        self.assertEqual((rows["k:mine"]["batch"], rows["k:mine"]["verdict"]), ("M2", "no"))
        self.assertEqual(rows["k:den"]["why_not"], "context")
        self.assertTrue(rows["k:vault"]["why_not"].startswith("doubt:"))
        self.assertTrue(rows["k:lake"]["why_not"].startswith("a hand states"))
        self.assertEqual(rows["k:hall"]["why_not"], "the materials layer makes it worked")

    def test_the_committed_table_is_the_accept_lists_batch(self):
        import readings_places
        taken = {(r["place"], r["key"]) for r in rows(os.path.join(ROOT, "data", "world", "readings", "place-apply", "APPLY-masonry.tsv"))
                 if r["batch"] == "M1" and r["verdict"] == "take"}
        accept = {(r["place"], r["key"]) for r in store_paths.read_json(readings_places.ACCEPT)["rooms"] if r.get("batch") == "M1"}
        self.assertEqual(taken, accept)


class Push(unittest.TestCase):
    """The user, 2026-10-08: "push all the readings, push almost as they are! only in cases of uncertainty ask"."""
    READING = {"space": "house:1", "doubts": ["Whether the Pit is dug or natural is unclear.", "The Cellar is written under_rock: keep it under the house."], "rooms": [
        {"key": "k:cellar", "name": "Cellar", "setting": "under_rock", "made": "built", "basis": "implied", "quote": "damp"},
        {"key": "k:pit", "name": "Pit", "setting": "under_rock", "made": "hewn", "basis": "stated", "quote": "a pit"},
        {"key": "k:mine", "name": "Mine", "setting": "under_rock", "made": "hewn", "basis": "stated", "quote": "carved"},
        {"key": "k:yard", "name": "Yard", "setting": "outdoor_level", "made": "natural", "basis": "context", "quote": "near"},
        {"key": "k:roof", "name": "Roof", "setting": "outdoor_level", "made": "built", "basis": "stated", "quote": "open to the sky"},
        {"key": "k:loft", "name": "Loft", "setting": "indoors", "made": "built", "basis": "stated", "quote": "rafters"}]}
    TODAY = {"house:1": {"rooms": {
        "k:cellar": {"sky": "roofed", "masonry": "worked"}, "k:pit": {"sky": "underground", "masonry": "natural"},
        "k:mine": {"sky": "underground", "masonry": "natural"}, "k:yard": {"sky": "roofed", "masonry": "worked"},
        "k:roof": {"sky": "roofed", "masonry": "worked"}, "k:loft": {"sky": "open", "masonry": "worked"}}}}

    class Layers:
        stated = {}
        held = {}
        skies_layer = {"k:loft": {"sky": "open"}}

    def rows(self, hands_off=()):
        found = pa.push_rows([("farm", self.READING)], self.TODAY, self.Layers(), {}, {"k:roof": "NO_SUNDEATH"}, set(hands_off), {}, {})
        return {(r["key"], r["line"]): r for r in found}

    def test_a_stated_line_goes_in_and_an_implied_one_too(self):
        rows = self.rows()
        self.assertEqual((rows[("k:cellar", "sky")]["verdict"], rows[("k:cellar", "sky")]["with"]), ("take", "building"))
        self.assertEqual((rows[("k:mine", "masonry")]["verdict"], rows[("k:mine", "masonry")]["reading"]), ("take", "hewn"))
        self.assertEqual((rows[("k:loft", "sky")]["verdict"], rows[("k:loft", "sky")]["with"]), ("take", "over_skies"))

    def test_the_uncertain_are_grouped(self):
        rows = self.rows()
        self.assertEqual({key: (row["verdict"], row["group"]) for key, row in rows.items() if row["verdict"] != "take"}, {
            ("k:yard", "sky"): ("uncertain", "basis"), ("k:roof", "sky"): ("uncertain", "sun flag")})
        # A line a doubt leaves open goes in (the user, 2026-10-09: "Apply them"), with the doubt kept beside it.
        self.assertEqual(rows[("k:pit", "masonry")]["verdict"], "take")
        self.assertIn("applied over a doubt", rows[("k:pit", "masonry")]["why"])

    def test_a_doubt_that_explains_the_line_holds_nothing_back(self):
        self.assertEqual(self.rows()[("k:cellar", "sky")]["group"], "")

    def test_a_hand_place_waits_for_the_second_commit(self):
        self.assertEqual(self.rows(hands_off=["farm"])[("k:mine", "masonry")]["verdict"], "later")

    def test_the_committed_lists_are_the_accept_lists_batches(self):
        import readings_places
        accept = store_paths.read_json(readings_places.ACCEPT)["rooms"]
        for batch, path in (("P1", pa.PUSH_OUT), ("P2", pa.PUSH_OUT.replace("PUSH-", "PUSH2-"))):
            taken = {(r["key"], r["line"]) for r in rows(path) if r["verdict"] == "take"}
            self.assertEqual({(r["key"], r.get("line", "sky")) for r in accept if r.get("batch") == batch}, taken, batch)


if __name__ == "__main__":
    unittest.main()
