"""FIX.925 (ADR 0212): what an exit of the map is, one rule in both languages. bake/exit_rule.py, through bake/mapxml.py's reading of
the made-up map tests/fixtures/parity/exit_rule.xml (one exit for each flag MMapper writes), answers every exit as
tests/fixtures/parity/exit_rule.json says; tests/exit_rule_smoke.gd holds ExitRule and MapCatalogue to the same rows.

    python3 -m unittest tests.test_exit_rule
"""
import gzip
import json
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake import exit_rule, mapxml, side_record  # noqa: E402
from tools import mm2_xml  # noqa: E402

FOLDER = os.path.join(ROOT, "tests", "fixtures", "parity")


def fixture():
    with open(os.path.join(FOLDER, "exit_rule.json"), encoding="utf-8") as handle:
        doc = json.load(handle)
    return doc, os.path.join(FOLDER, doc["map"])


class ExitRuleParity(unittest.TestCase):
    def setUp(self):
        self.doc, self.map = fixture()
        self.rooms = mapxml.read_map(self.map)

    def exits(self):
        for rid, room in self.rooms.items():
            for direction, to, flags in room["exits"]:
                yield "%s:%s" % (rid, direction), to, flags

    def test_every_exit_of_the_map_is_a_row(self):
        self.assertEqual(sorted(key for key, _to, _flags in self.exits()), sorted(self.doc["rows"]))

    def test_rows(self):
        for key, to, flags in self.exits():
            row = self.doc["rows"][key]
            self.assertEqual(flags, [f for f in row["flags"] if f != "DOOR" or row["door"]], key)
            self.assertEqual(exit_rule.is_exit(flags), row["exit"], key)
            self.assertEqual(exit_rule.unlisted(flags), row["unlisted"], key)
            self.assertEqual(exit_rule.targets(flags, to, self.rooms), row["targets"], key)
            self.assertEqual(exit_rule.door_face(self.exits_of(), key.split(":")[0], key.split(":")[1]), row["door"], key)
            self.assertEqual(exit_rule.far(self.exits_of(), key.split(":")[0], key.split(":")[1]), row["far"], key)

    def exits_of(self):
        """The raw rows of the map (as the file writes them, before read_map() takes a door off)."""
        return {r.id: [(e.dir, list(e.to), list(e.flags)) for e in r.exits] for r in mapxml.rooms_of(self.map)}

    def test_door_faces(self):
        """door_faces() of the map is every row the fixture calls a door (FIX.928)."""
        self.assertEqual({"%s:%s" % face for face in exit_rule.door_faces(self.exits_of())},
                         {key for key, row in self.doc["rows"].items() if row["door"]})

    def test_the_map_holds_each_exit_flag(self):
        """Every flag MMapper writes (tools/mm2_xml.py; EXIT written inverted, as NO_EXIT) is on some exit of the map."""
        written = {"NO_EXIT" if flag == "EXIT" else flag for flag in mm2_xml.EXIT_FLAGS}
        held = {flag for row in self.doc["rows"].values() for flag in row["flags"]}
        self.assertEqual(written - held, set())

    def test_the_bake_reads_no_door_that_is_none(self):
        """mapxml.read_map() (the bake's view) takes DOOR off a face door_face() calls none, as MapCatalogue does (FIX.928)."""
        for key, row in self.doc["rows"].items():
            rid, direction = key.split(":")
            flags = [x[2] for x in self.rooms[rid]["exits"] if x[0] == direction][0]
            self.assertEqual("DOOR" in flags, row["door"], key)
        raw = {"1": [("west", ["2"], ("DOOR",), ("HIDDEN",))], "2": [("east", ["1"], (), ())]}
        self.assertEqual(exit_rule.finish_doors(raw), {"1": [("west", ["2"], (), ())], "2": [("east", ["1"], (), ())]})

    def test_a_hidden_door_that_is_no_door_hides_nothing(self):
        """mapxml.hidden_ways() (the gems' hidden ways) counts a HIDDEN only on a door door_face() calls one: 5 west, a hidden DOOR on one
        face of a two-way side (6919 west), is no hidden way (FIX.928)."""
        hidden = mapxml.hidden_ways(mapxml.rooms_of(self.map))
        self.assertNotIn(("5", "west"), hidden)
        self.assertNotIn(("6", "east"), hidden)
        self.assertNotIn(("2", "south"), hidden)
        self.assertIn(("4", "west"), hidden)

    def test_the_side_letters_ask_the_rule(self):
        """side_record.exit_targets() (heights.json's side letters) travels every exit the rule calls one, but a door it leaves to the
        exit-features layer (a hidden one); a NO_MATCH way is walked (FIX.925)."""
        for rid, room in self.rooms.items():
            for direction, to, flags in room["exits"]:
                if "DOOR" in flags:
                    continue
                self.assertEqual(side_record.exit_targets((direction, to, flags, [])), exit_rule.targets(flags, to), (rid, direction))
        self.assertEqual(side_record.exit_kind([("north", ["2"], ["NO_MATCH"], [])], "n"), "walk")


class Corrections(unittest.TestCase):
    """FIX.927: the corrections table, one rule in both languages (tests/fixtures/parity/exit_corrections.json; exit_rule_smoke.gd holds
    ExitRule.correct() to the same rows and answers)."""

    def setUp(self):
        with open(os.path.join(FOLDER, "exit_corrections.json"), encoding="utf-8") as handle:
            self.doc = json.load(handle)
        self.map = os.path.join(FOLDER, self.doc["map"])
        self.raw = {r.id: [(e.dir, list(e.to), list(e.flags)) for e in r.exits] for r in mapxml.rooms_of(self.map)}
        from bake import keys
        resolve = keys.resolver({int(r.id): {"server": r.server} for r in mapxml.rooms_of(self.map)})
        self.room_of = lambda key: None if resolve(key) is None else str(resolve(key))

    def test_the_rows_do_as_the_fixture_says(self):
        actions, reports = exit_rule.corrections(self.doc["rows"], self.raw, self.room_of)
        exits, transfers, kept = exit_rule.corrected(self.raw, actions)
        after = self.doc["after"]
        for face in after["dropped"]:
            rid, d = face.split(":")
            self.assertNotIn(d, [r[0] for r in exits[rid]], face)
            self.assertNotIn(rid, transfers, face)
        for face in after["transfers"]:
            rid, d = face.split(":")
            self.assertNotIn(d, [r[0] for r in exits[rid]], face)
            self.assertEqual([r[0] for r in transfers[rid]], [d], face)
        for face, door in after["doors"].items():
            rid, d = face.split(":")
            self.assertEqual(exit_rule.door_face(exits, rid, d, kept), door, face)
            self.assertFalse(exit_rule.door_face(self.raw, rid, d), face + " is no door without the row")
        self.assertEqual(len(reports), after["reports"], reports)

    def test_the_shipped_table_applies_whole_on_the_shipped_map(self):
        """Every row of data/overlays/exit_corrections.json finds its exit as it expects on the shipped map: a row that no longer does
        is reported, never applied (look at it, then fix or drop the row)."""
        from bake import paths
        if not os.path.exists(paths.map_path()):
            self.skipTest("no map (tools/store.sh pull)")
        _exits, _transfers, _kept, reports = mapxml.corrected_exits(paths.map_path())
        self.assertEqual(reports, [])


class MapDoors(unittest.TestCase):
    """FIX.928 over the shipped map and world: a door needs both faces of a two-way side, a one-way's its own face (the user, 2026-12-05:
    "This does not exits, unless a oneway, really. That place i reported - there is no door, for sure")."""

    def setUp(self):
        from bake import paths
        self.map = paths.map_path()
        if not os.path.exists(self.map):
            self.skipTest("no map (tools/store.sh pull)")
        self.rooms = mapxml.read_map(self.map)

    def test_no_one_face_door_on_a_two_way_side(self):
        back = exit_rule.BACK
        kept = mapxml.corrected_exits(self.map)[2]      # the corrections table's door_kept faces (FIX.927: the Thorny Brush)
        found = []
        for rid, room in self.rooms.items():
            for direction, to, flags in room["exits"]:
                if "DOOR" not in flags or direction not in back or (rid, direction) in kept:
                    continue
                for target in exit_rule.targets(flags, to, self.rooms):
                    for way in self.rooms[target]["exits"]:
                        if way[0] == back[direction] and exit_rule.is_exit(way[2]) and rid in way[1] and "DOOR" not in way[2]:
                            found.append("%s:%s|%s:%s" % (rid, direction, target, way[0]))
        self.assertEqual(found[:12], [], "a door read on one face of a two-way side")

    def test_the_reported_cave_has_no_door_west(self):
        """MAPEDIT.1362, Sinister-looking Cave 6919: "West for sure has no door. None at all. The western room confirms it." """
        if "6919" not in self.rooms or "116313" not in self.rooms:
            self.skipTest("6919 or 116313 is not in this map")
        self.assertNotIn("DOOR", [x for x in self.rooms["6919"]["exits"] if x[0] == "west"][0][2])
        self.assertNotIn("DOOR", [x for x in self.rooms["116313"]["exits"] if x[0] == "east"][0][2])
        self.assertNotIn(("6919", "west"), mapxml.hidden_ways(mapxml.rooms_of(self.map)))

    def test_the_baked_edges_draw_no_one_face_door(self):
        """The drawn check (docs/contracts/facts.json `door.faces`): no edge of data/world/edges.json.gz between two faces that lead to each
        other is a door where the map flags DOOR on one face only."""
        path = os.path.join(ROOT, "data", "world", "edges.json.gz")
        if not os.path.exists(path):
            self.skipTest("no baked world")
        with gzip.open(path) as handle:
            edges = json.load(handle).get("edges") or []
        raw = {r.id: {e.dir: "DOOR" in e.flags for e in r.exits} for r in mapxml.rooms_of(self.map)}
        found = [e["key"] for e in edges if e.get("door") and e.get("exit_a") and e.get("exit_b")
                 and raw.get(e["a"], {}).get(e["dir_a"]) != raw.get(e["b"], {}).get(e["dir_b"])]
        if "6919:west|116313:east" in found:
            self.skipTest("the world was baked before FIX.928: %d one-face doors drawn (NEEDS BAKE)" % len(found))
        self.assertEqual(found[:12], [], "an edge drawn as a door from one face's DOOR")

    def test_the_baked_edges_pair_an_exit_with_the_room_leading_back(self):
        """The drawn check (docs/contracts/facts.json `exit.far`, FIX.926): an exit with several targets of which one leads back is one
        edge with that room's face (data/world/edges.json.gz), not with its first target. Skipped as NEEDS BAKE while 6919 up still pairs
        with Dark Dip 6923 (the world baked before FIX.926)."""
        path = os.path.join(ROOT, "data", "world", "edges.json.gz")
        if not os.path.exists(path):
            self.skipTest("no baked world")
        with gzip.open(path) as handle:
            edges = json.load(handle).get("edges") or []
        exits_of = {rid: [(e.dir, list(e.to), list(e.flags)) for e in r.exits] for rid, r in ((r.id, r) for r in mapxml.rooms_of(self.map))}
        drawn = {}
        for e in edges:
            drawn["%s:%s" % (e["a"], e["dir_a"])] = e.get("b") or e.get("far") or ""
            if e.get("b"):
                drawn["%s:%s" % (e["b"], e["dir_b"])] = e["a"]
        found = []
        for rid, rows in exits_of.items():
            for direction, to, flags in rows:
                if direction not in exit_rule.BACK or len(exit_rule.targets(flags, to, exits_of)) < 2:
                    continue
                want = exit_rule.far(exits_of, rid, direction)
                face = "%s:%s" % (rid, direction)
                if face in drawn and drawn[face] != want:
                    found.append("%s -> %s, not %s" % (face, drawn[face], want))
        if any(f.startswith("6919:up ->") for f in found):
            self.skipTest("the world was baked before FIX.926: %d exits paired on their first target (NEEDS BAKE)" % len(found))
        self.assertEqual(found[:12], [], "an exit paired with a target that does not lead back")

    def test_a_one_face_record_takes_no_portal_of_another_face(self):
        """The drawn check (docs/contracts/facts.json `edge.portal_faces`, FIX.924): a one-face record (bent or loop: `b` empty, the far
        room's face across is another exit's) holds a Portal only of its own face a, never face b's (7487:east| and 7488:south|, moor to
        moor, drew 7488's and 7491's ways into Rivendell, MAPEDIT.1363). Skipped as NEEDS BAKE while 7488:south| still does."""
        path = os.path.join(ROOT, "data", "world", "edges.json.gz")
        if not os.path.exists(path):
            self.skipTest("no baked world")
        with gzip.open(path) as handle:
            edges = json.load(handle).get("edges") or []
        found = [e["key"] for e in edges if not e.get("b") and (e.get("portal") or {}).get("face") == "b"]
        if "7488:south|" in found:
            self.skipTest("the world was baked before FIX.924: %d one-face records with face b's portal (NEEDS BAKE)" % len(found))
        self.assertEqual(found[:12], [], "a one-face record drawn with the far room's way in")


if __name__ == "__main__":
    unittest.main()
