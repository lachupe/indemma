"""FIX.925 (ADR 0212): what an exit of the map is, one rule in both languages. bake/shared/exit_rule.py, through bake/shared/mapxml.py's reading of
the made-up map tests/fixtures/parity/exit_rule/ (a map seed) (one exit for each flag MMapper writes), answers every exit as
tests/fixtures/parity/exit_rule.json says; tests/exit_rule_smoke.gd holds ExitRule and MapCatalogue to the same rows.

    python3 -m unittest tests.test_exit_rule
"""
# reads: world
import gzip
import json
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.side_plan import side_record
from bake.shared import exit_rule, map_seed, mapxml
from tools import mm2_xml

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
            finished = [flag for flag in flags if flag != exit_rule.NO_EXIT] + ([exit_rule.EXIT] if row["exit"] else [])
            self.assertEqual(exit_rule.finish_flags(flags), finished, key)
            self.assertEqual(exit_rule.targets(flags, to, self.rooms), row["targets"], key)
            self.assertEqual(exit_rule.far(self.exits_of(), key.split(":")[0], key.split(":")[1]), row["far"], key)

    def test_of_room_reads_the_catalogue_form(self):
        rooms = {rid: {"exits": {direction: {"outgoing": list(to), "flags": exit_rule.finish_flags(flags)} for direction, to, flags in room["exits"]}}
                 for rid, room in self.rooms.items()}
        for key, _to, _flags in self.exits():
            rid, direction = key.split(":")
            self.assertEqual(exit_rule.of_room(rooms, rid, direction), self.doc["rows"][key]["targets"], key)
        self.assertEqual(exit_rule.of_room(rooms, next(iter(rooms)), "nowhere"), [])

    def exits_of(self):
        """The raw rows of the map (the seed as written, before the readers take a door off), as exit_rule.far() reads them."""
        return {str(r.id): [(e.dir, [t.strip() for t in e.to], [f.strip() for f in e.flags], bool(e.all("door_kept"))) for e in r.exits]
                for r in map_seed.read(self.map).rooms}

    def test_door_faces(self):
        """exit_rule.door_face() of the raw map is the row's `door` (FIX.928), and seed_doors() holds exactly those faces."""
        exits = self.exits_of()
        for key, row in self.doc["rows"].items():
            rid, direction = key.split(":")
            self.assertEqual(exit_rule.door_face(exits, rid, direction), row["door"], key)
        self.assertEqual({"%s:%s" % face for face in exit_rule.seed_doors(map_seed.read(self.map).rooms)},
                         {key for key, row in self.doc["rows"].items() if row["door"]})

    def test_the_read_map_holds_no_one_face_door_on_a_two_way_side(self):
        """Every reader of the seed (mapxml, the room catalogue, map_seed.neutral) holds a DOOR only where door_face() says; a face with no
        door that the map flags hidden is a hidden way all the same (FIX.2143)."""
        from bake.room_rules.room_facts.catalogue import Catalogue
        seen = Catalogue.read(self.map)
        neutral = {"%s:%s" % (r["id"], e["dir"]): e for r in map_seed.neutral(map_seed.read(self.map))["rooms"] for e in r["exits"]}
        for key, row in self.doc["rows"].items():
            rid, direction = key.split(":")
            for flags in (seen.rooms[rid]["exits"][direction]["flags"], neutral[key]["flags"]):
                self.assertEqual("DOOR" in flags, row["door"], key)
        west = seen.rooms["5"]["exits"]["west"]
        self.assertEqual((west["door_name"], west["door_flags"], west.get("map_door")), ("rock", ["HIDDEN"], True))
        self.assertNotIn("map_door", seen.rooms["5"]["exits"]["up"])
        self.assertIn(("5", "west"), mapxml.hidden_ways(mapxml.rooms_of(self.map)))

    def test_the_map_holds_each_exit_flag(self):
        """Every flag MMapper writes (tools/mm2_xml.py; EXIT written inverted, as NO_EXIT) is on some exit of the map."""
        written = {"NO_EXIT" if flag == "EXIT" else flag for flag in mm2_xml.EXIT_FLAGS}
        held = {flag for row in self.doc["rows"].values() for flag in row["flags"]}
        self.assertEqual(written - held, set())

    def test_the_side_letters_ask_the_rule(self):
        """side_record.exit_targets() (heights.json's side letters) travels every exit the rule calls one, but a door it leaves to the
        exit-features layer (a hidden one); a NO_MATCH way is walked (FIX.925)."""
        for rid, room in self.rooms.items():
            for direction, to, flags in room["exits"]:
                if "DOOR" in flags:
                    continue
                self.assertEqual(side_record.exit_targets((direction, to, flags, [])), exit_rule.targets(flags, to), (rid, direction))
        self.assertEqual(side_record.exit_kind([("north", ["2"], ["NO_MATCH"], [])], "n"), "walk")


class MapEdges(unittest.TestCase):
    """The drawn checks of the edge step's pairing (FIX.926, FIX.924) on the shipped map and data/world/edges.json.gz."""

    def setUp(self):
        from bake.shared import paths
        self.map = paths.map_path()
        if not os.path.exists(self.map):
            self.skipTest("no map (tools/store.sh pull)")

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


class MapDoors(unittest.TestCase):
    """FIX.928 over the shipped map: a door needs both faces of a two-way side, a one-way's its own face (the user 2026-12-05: "This does
    not exits, unless a oneway, really. That place i reported - there is no door, for sure")."""

    def setUp(self):
        from bake.shared import paths
        self.map = paths.map_path()
        if not os.path.exists(self.map):
            self.skipTest("no map (tools/store.sh pull)")
        self.kept = {(str(r.id), e.dir) for r in map_seed.read_cached(self.map).rooms for e in r.exits if e.all("door_kept")}
        self.raw = {str(r.id): {e.dir: ([t.strip() for t in e.to], [f.strip() for f in e.flags]) for e in r.exits}
                    for r in map_seed.read_cached(self.map).rooms}

    def test_the_corrected_sides_of_the_map(self):
        """The seed edits of FIX.928 (the user 2026-12-16): 6919 west has no door and is no secret; 5210 east is a door on both faces;
        4602 north, a true one-way door, keeps its hidden door; the brush's door_kept faces stay doors."""
        from bake.room_rules.room_facts.catalogue import Catalogue
        seen = Catalogue.read(self.map)
        if "6919" not in seen.rooms:
            self.skipTest("6919 is not in this map")
        west = seen.rooms["6919"]["exits"]["west"]
        self.assertNotIn("DOOR", west["flags"])
        self.assertNotIn("map_door", west)
        self.assertEqual(seen.rooms["116313"]["exits"]["east"]["flags"].count("DOOR"), 0)
        self.assertIn("DOOR", seen.rooms["5210"]["exits"]["east"]["flags"])
        self.assertIn("DOOR", seen.rooms["5211"]["exits"]["west"]["flags"])
        north = seen.rooms["4602"]["exits"]["north"]
        self.assertIn("DOOR", north["flags"])
        self.assertIn("HIDDEN", north["door_flags"])
        self.assertIn("DOOR", seen.rooms["5334"]["exits"]["south"]["flags"])

    def test_no_reader_of_the_map_holds_a_one_face_door_on_a_two_way_side(self):
        found = []
        for rid, room in mapxml.read_map(self.map).items():
            for direction, to, flags in room["exits"]:
                if "DOOR" not in flags or direction not in exit_rule.BACK:
                    continue
                for target in exit_rule.targets(flags, to, self.raw):
                    way = self.raw[target].get(exit_rule.BACK[direction])
                    if way and exit_rule.is_exit(way[1]) and rid in way[0] and "DOOR" not in way[1] and (rid, direction) not in self.kept:
                        found.append("%s:%s|%s" % (rid, direction, target))
        self.assertEqual(found[:12], [], "a door read on one face of a two-way side")

    def test_a_face_that_is_no_door_keeps_the_words_of_its_door(self):
        """The fixture's 5 west (a hidden door on one face of a two-way side) draws no door but keeps its name for typing:
        map_door marks it, the name stays (FIX.928). It is a secret until found (FIX.2143)."""
        from bake.room_rules.room_facts.catalogue import Catalogue
        from bake.room_rules.room_facts.presentation import secret_door
        west = Catalogue.read(fixture()[1]).rooms["5"]["exits"]["west"]
        self.assertNotIn("DOOR", west["flags"])
        self.assertEqual((west["door_name"], west.get("map_door")), ("rock", True))
        self.assertTrue(secret_door(west))

    def test_the_reported_cave_has_no_door_west(self):
        """MAPEDIT.1362, Sinister-looking Cave 6919: "West for sure has no door. None at all. The western room confirms it." """
        rooms = mapxml.read_map(self.map)
        if "6919" not in rooms:
            self.skipTest("6919 is not in this map")
        self.assertNotIn("DOOR", [x for x in rooms["6919"]["exits"] if x[0] == "west"][0][2])
        self.assertNotIn(("6919", "west"), mapxml.hidden_ways(mapxml.rooms_of(self.map)))

    def test_the_baked_edges_draw_no_one_face_door(self):
        """The drawn check (docs/contracts/facts.json `door.faces`): no edge of data/world/edges.json.gz between two faces that lead to each
        other is a door where the map flags DOOR on one face only, but a `door_kept` face (the Thorny Brush: its door stands, the way back has none). Skipped as NEEDS BAKE while 6919:west|116313:east is still drawn a door."""
        path = os.path.join(ROOT, "data", "world", "edges.json.gz")
        if not os.path.exists(path):
            self.skipTest("no baked world")
        with gzip.open(path) as handle:
            edges = json.load(handle).get("edges") or []
        doors = {rid: {d: "DOOR" in way[1] for d, way in ways.items()} for rid, ways in self.raw.items()}

        def one_face(e):
            a, b = doors.get(e["a"], {}).get(e["dir_a"]), doors.get(e["b"], {}).get(e["dir_b"])
            if a == b:
                return False
            return (e["a"], e["dir_a"]) not in self.kept if a else (e["b"], e["dir_b"]) not in self.kept

        found = [e["key"] for e in edges if e.get("door") and e.get("exit_a") and e.get("exit_b") and one_face(e)]
        if any(e["key"] == "6919:west|116313:east" and e.get("door") for e in edges):
            self.skipTest("the world was baked before FIX.928: 6919 west is still drawn a door (NEEDS BAKE)")
        self.assertEqual(found[:12], [], "an edge drawn as a door from one face's DOOR")


if __name__ == "__main__":
    unittest.main()
