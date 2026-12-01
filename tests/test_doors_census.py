"""FIX.512: the doors and exits census (tools/doors_census.py). The rule on made-up faces (a door the words read as a gate, bars or a portcullis
shown as a hidden door's look is a defect, whatever HIDDEN says), and the shipped edge table (data/world/edges.json.gz) against
tests/doors_census_ratchet.json: each class only falls, by the user's word only up.

    python3 -m unittest tests.test_doors_census
"""
import json
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))

import doors_census as dc  # noqa: E402


def exit_(direction="west", door=True, hidden=False, to="2"):
    return {"dir": direction, "flags": {"DOOR"} if door else set(), "doorflags": {"HIDDEN"} if hidden else set(), "name": "", "to": [to]}


EDGE = {"a": "1", "b": "2", "kind": "opening"}


class Rule(unittest.TestCase):
    def test_a_door_read_as_seen_and_shown_hidden_is_a_defect(self):
        door = {"read": "portcullis", "leaf": "slab", "by": {"leaf": "in a kit wall, a door that is wall: no arch"}}
        self.assertEqual(dc.classify("1:west", exit_(hidden=True), EDGE, door)[0], "a_read_hidden")

    def test_a_found_secret_shows_its_found_leaf(self):
        door = {"read": "gate", "leaf": "timber_gate", "found_leaf": "stonedoor", "by": {"leaf": "x"}}
        self.assertEqual(dc.classify("1:west", exit_(hidden=True), EDGE, door)[0], "a_read_hidden")

    def test_a_seen_door_drawn_as_itself_is_right(self):
        for read, leaf in (("portcullis", "portcullis"), ("grate", "iron_gate"), ("gate", "timber_gate"), ("gate", "field_gate")):
            self.assertEqual(dc.classify("1:west", exit_(hidden=True), EDGE, {"read": read, "leaf": leaf, "by": {}})[0], "", (read, leaf))

    def test_a_town_draws_its_own_gate(self):
        door = {"read": "gate", "leaf": "none", "by": {"leaf": "a way into a town or village drawn as its model: the city draws its own gate"}}
        self.assertEqual(dc.classify("1:west", exit_(), EDGE, door)[0], "")

    def test_a_door_to_the_room_across_that_is_no_way(self):
        self.assertEqual(dc.classify("1:west", exit_(), dict(EDGE, kind="closed"), {"leaf": "kit"})[0], "a_not_a_way")
        self.assertEqual(dc.classify("1:west", exit_(to="9"), dict(EDGE, kind="closed"), {"leaf": "kit"})[0], "", "a far way is the arrows'")

    def test_a_door_on_a_wall_laid_whole(self):
        # FIX.512 (the user, 2026-11-14: "there is both wall and door"): over a kit wall laid whole only a piece of the wall may hang; over a land
        # course laid whole only the course's own stuff, never a built door.
        self.assertEqual(dc.hung_on_whole({"leaf": "kit"}, True), ["kit"])
        self.assertEqual(dc.hung_on_whole({"leaf": "boulder"}, True), ["boulder"])
        for leaf in ("slab", "furniture", "cloth", "inlay", "rockdoor", "none"):
            self.assertEqual(dc.hung_on_whole({"leaf": leaf}, True), [], leaf)
        self.assertEqual(dc.hung_on_whole({"leaf": "field_gate"}, False), ["field_gate"])
        self.assertEqual(dc.hung_on_whole({"leaf": "thicket"}, False), [])

    def test_the_census_and_the_bake_keep_one_list(self):
        sys.path.insert(0, ROOT)
        from bake import side_frame as fr
        self.assertEqual(dc.WALL_LEAVES, set(fr.WALL_LEAVES))
        self.assertEqual(dc.DOOR_LEAVES, set(fr.DOOR_LEAVES))
        for leaf in fr.WALL_LEAVES:
            self.assertFalse(fr.whole_of(False, {"leaf": leaf}), "no secret, no whole wall")
            self.assertTrue(fr.whole_of(True, {"leaf": leaf}), leaf)
        for leaf in fr.DOOR_LEAVES + ("boulder", "thicket", "none"):
            self.assertFalse(fr.whole_of(True, {"leaf": leaf}), "a secret's kit wall has its doorway under %s" % leaf)
        self.assertTrue(fr.whole_of(True, {"leaf": "thicket"}, kit=False))
        self.assertFalse(fr.whole_of(True, {"leaf": "field_gate"}, kit=False))

    def test_an_exit_across_a_closed_edge(self):
        self.assertEqual(dc.classify("1:west", exit_(door=False), dict(EDGE, kind="closed"), None)[0], "c_exit_closed")


class Ratchet(unittest.TestCase):
    def test_the_shipped_table_holds_the_ratchet(self):
        with open(os.path.join(ROOT, "tests", "doors_census_ratchet.json"), encoding="utf-8") as handle:
            held = json.load(handle)
        most, band = held["most"], held.get("band", {})
        path = dc.map_path()
        if not path or not os.path.exists(path):
            self.skipTest("no map (tools/store_paths.py map)")
        found = dc.census(path, dc.world_dir(""))["counts"]
        for cls, n in found.items():
            if n == "-":
                continue
            # Report only, never a gate (the user, 2026-11-15, after three packages failed on d_soft_closed 5484 > 5471: "Remove the
            # freaking limits like this"): the counts are printed for the look, the pictures decide.
            if cls in band:
                low, high = band[cls]
                self.assertTrue(low <= n <= high, "%s: %d faces outside the sanity band %d..%d: a side builder broke" % (cls, n, low, high))
            if cls in most and n > most[cls]:
                print("doors census: %s %d faces > %d (report only; tools/doors_census.py lists them)" % (cls, n, most[cls]), file=sys.stderr)


if __name__ == "__main__":
    unittest.main()
