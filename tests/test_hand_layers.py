"""The hand's layers through one reader (BAKE.8, bake/inputs/hand_layers.py):
  - a hand layer that is not JSON stops the bake with the file and the error named (it baked as if the user had said nothing before);
  - an id twice in one file (across kinds: `at` and `above`), an entry without an id, a statement of no known kind or a key twice in
    one object stops it too; a missing file is quiet;
  - the readers of the statements read the file they are given (a trial's), never the shipped one beside it;
  - lint: no module of tools/ but hand_layers.py names a hand layer's file in code, and the old swallowing readers are gone;
  - the reading facts' one reader (bake.land.readings.read_reading_facts()): load_reading_facts() and room_planes.story_orders() both
    skip a fact naming a room not on the map (the file carries no map stamp), and a broken terrain_facts_hand.json stops them;
  - the shipped layers pass the reader;
  - a room's `hand` list replaces the one of an earlier layer, so a layer read after readings.json keeps every prop it states, with its evidence.

    python3 -m unittest tests.test_hand_layers
"""
import ast
import collections
import json
import os
import shutil
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TOOLS = os.path.join(ROOT, "tools")
sys.path.insert(0, TOOLS)
sys.path.insert(0, os.path.dirname(TOOLS))  # the project, for the package bake
from bake.side_plan import side_facts as sf  # noqa: E402
from bake.shared import paths as store_paths  # noqa: E402
from bake.land import story
from bake.land import hand
from bake.inputs import hand_readers
from bake.inputs import hand_layers  # noqa: E402
from bake.shared import hand_layer_files  # noqa: E402
from bake.shared import overlay_defaults  # noqa: E402
import hand_conflicts  # noqa: E402

PROVENANCE = {"reason": "the user asked", "author": "the user", "made": "2026-10-28"}
ABOVE = dict(PROVENANCE, id="HS.1", kind="above", rooms=["1", "2"])
AT = dict(PROVENANCE, id="HS.2", kind="at", rooms=["1"], height=12.0)
SET_IN = dict(PROVENANCE, id="HS.3", kind="set_in", rooms=["1"], sides=["north"], by_at_least=4.0)
ROOMS = {"1": {}, "2": {}}
# the files of the layers the lint holds to the one reader (layout_hand.json and readings.json have writers of their own)
GUARDED = [hand_layer_files.LAYERS[name][0] for name in ("heights", "land", "rivers", "sea_sides", "facts", "landmarks", "instances", "gems")]


class Layer(unittest.TestCase):
    def file(self, text, name="heights_hand.json"):
        folder = tempfile.mkdtemp(dir=store_paths.scratch())
        path = os.path.join(folder, name)
        with open(path, "w", encoding="utf-8") as handle:
            handle.write(text if isinstance(text, str) else json.dumps(text))
        self.addCleanup(lambda: (os.unlink(path), os.rmdir(folder)))
        return path

    def empty_seed(self):
        from bake.shared import map_seed
        folder = tempfile.mkdtemp(dir=store_paths.scratch())
        self.addCleanup(shutil.rmtree, folder)
        map_seed.write(folder, map_seed.Seed([("type", "mmapper2xml"), ("version", "1.0.0")], [], []))
        return folder

    def stops(self, path, *words):
        """Every reader of the statements stops on `path`, the message naming the file and each of `words`."""
        for reader in (lambda: story.story_hand(path, ROOMS), lambda: hand.read_at_statements(path, ROOMS),
                       lambda: sf.set_in_facts(path), lambda: sf.ledge_facts(path)):
            with self.assertRaises(SystemExit) as caught:
                reader()
            self.assertIn(path, str(caught.exception))
            for word in words:
                self.assertIn(word, str(caught.exception))


class BadFiles(Layer):
    def test_syntax_error_stops_with_file_and_line(self):
        path = self.file('{"statements": [%s,]}' % json.dumps(ABOVE))
        self.stops(path, "not JSON", "line 1")

    def test_not_an_object(self):
        self.stops(self.file([ABOVE]), "not a JSON object")

    def test_duplicate_id_across_at_and_above(self):
        self.stops(self.file({"statements": [ABOVE, dict(AT, id="HS.1")]}), "HS.1 twice")

    def test_entry_without_id(self):
        self.stops(self.file({"statements": [ABOVE, dict(SET_IN, id="")]}), "has no id")

    def test_unknown_kind(self):
        self.stops(self.file({"statements": [dict(ABOVE, kind="over")]}), "unknown kind 'over'")

    def test_key_twice(self):
        self.stops(self.file('{"statements": [], "statements": []}'), "'statements' twice")

    def test_land_and_rivers_ids(self):
        land = self.file({"summits": [dict(PROVENANCE, id="LH.1", at=[0, 0], height=9)], "lakes": [dict(PROVENANCE, id="LH.1")]},
                         "land_hand.json")
        for reader in (hand_readers.read_hand_summits, hand_readers.read_land_extras):
            with self.assertRaises(SystemExit) as caught:
                reader(land)
            self.assertIn("LH.1 twice", str(caught.exception))
        rivers = self.file("{", "rivers_hand.json")
        with self.assertRaises(SystemExit):
            hand_readers.read_hand_rivers(rivers)

    def test_missing_file_is_quiet(self):
        path = os.path.join(tempfile.gettempdir(), "no-such-folder-bake8", "heights_hand.json")
        self.assertEqual(story.story_hand(path, ROOMS), ([], []))
        self.assertEqual(hand.read_at_statements(path, ROOMS), ([], []))
        self.assertEqual(sf.set_in_facts(path), [])
        self.assertEqual(hand_readers.read_hand_summits(path), [])


class Landmarks(Layer):
    ENTRY = dict(PROVENANCE, id="LM.one", name="One", tier=1, kind="hill", status="draft", rooms=["1"],
                 facts=[{"kind": "label", "at": {"room": "1"}}])

    def refused(self, entry, *words, extra=()):
        path = self.file({"schema": 1, "landmarks": [entry, *extra]}, "landmarks_hand.json")
        with self.assertRaises(SystemExit) as caught:
            hand_layers.landmarks(path)
        self.assertIn(path, str(caught.exception))
        for word in words:
            self.assertIn(word, str(caught.exception))

    def test_good_entry_is_read(self):
        path = self.file({"schema": 1, "landmarks": [self.ENTRY]}, "landmarks_hand.json")
        self.assertEqual([e["id"] for e in hand_layers.landmarks(path)], ["LM.one"])

    def test_unknown_fact_kind(self):
        self.refused(dict(self.ENTRY, facts=[{"kind": "rift"}]), "LM.one", "rift")

    def test_unknown_status(self):
        self.refused(dict(self.ENTRY, status="done"), "LM.one", "done")

    def test_tier_and_facts_shape(self):
        self.refused(dict(self.ENTRY, tier=4), "LM.one")
        self.refused(dict(self.ENTRY, facts="label"), "LM.one")
        self.refused(dict(self.ENTRY, facts=["label"]), "LM.one")

    def test_duplicate_id(self):
        self.refused(self.ENTRY, "LM.one", extra=[dict(self.ENTRY)])

    def test_weak_fall(self):
        self.refused(dict(self.ENTRY, facts=[{"kind": "fall", "top": "1", "foot": "2", "drop": 0.5}]), "LM.one", "0.5")

    def test_missing_file_is_empty(self):
        self.assertEqual(hand_layers.landmarks(os.path.join(tempfile.gettempdir(), "no-such-folder-fe137", "landmarks_hand.json")), [])


class GoodFiles(Layer):
    def test_views_of_one_file(self):
        path = self.file({"statements": [ABOVE, AT, SET_IN]})
        valid, refused = story.story_hand(path, ROOMS)
        self.assertEqual(([v["id"] for v in valid], refused), (["HS.1"], []))
        at, refused = hand.read_at_statements(path, ROOMS)
        self.assertEqual(([v["id"] for v in at], refused), (["HS.2"], []))
        self.assertEqual([f["basis"] for _r, _l, f in sf.set_in_facts(path)], ["set_in HS.3"])

    def test_provenance(self):
        self.assertTrue(hand_layers.provenance_ok(PROVENANCE))
        for field in PROVENANCE:
            self.assertFalse(hand_layers.provenance_ok(dict(PROVENANCE, **{field: " "})))
        path = self.file({"statements": [dict(ABOVE, author="")]})
        self.assertEqual([r["why"] for r in story.story_hand(path, ROOMS)[1]], ["no reason"])

    def test_statements_read_from_the_path_given(self):
        # a trial given --statements OTHER: its floors, its set-in faces and its ledges come from OTHER, not the shipped file
        path = self.file({"statements": [dict(SET_IN, id="HS.900")]})
        self.assertEqual([f["basis"] for _r, _l, f in sf.set_in_facts(path)], ["set_in HS.900"])
        self.assertEqual(sf.ledge_facts(path), [])
        self.assertEqual(story.story_hand(path, ROOMS), ([], []))

    def test_shipped_layers_pass(self):
        for layer in hand_layer_files.LAYERS:
            self.assertIsInstance(hand_layers.read(layer), dict, layer)


class ReadingFacts(Layer):
    def readers(self, map_path, reading, hand_path):
        from bake.planes import room_planes
        from bake.land import readings
        yield lambda: readings.load_reading_facts({}, map_path, reading, hand_path, {})
        yield lambda: readings.exit_orders(map_path, reading, hand_path)
        if hand_path is None:
            yield lambda: room_planes.story_orders(map_path, reading)

    def test_a_fact_off_the_map_is_skipped_not_a_stamp_checked(self):
        from bake.land import readings
        map_path = self.empty_seed()
        fact = {"id": "ro:mume:1>mume:2", "kind": "order", "a": "mume:1", "b": "mume:2", "value": 0.5, "tier": "exit"}
        self.assertEqual(readings.exit_orders(map_path, [fact]), [])
        got = readings.load_reading_facts({}, map_path, [fact], None, {})
        self.assertEqual(got["facts"], [])
        self.assertEqual(got["report"]["skipped"], {"a room that is not in the map": 1})

    def test_broken_hand_facts_stop_both(self):
        map_path = self.empty_seed()
        hand_path = self.file('{"veto": [}', "terrain_facts_hand.json")
        for reader in self.readers(map_path, [], hand_path):
            with self.assertRaises(SystemExit) as caught:
                reader()
            self.assertIn("terrain_facts_hand.json: not JSON", str(caught.exception))


def code_strings(tree):
    """The string constants of a module that are not docstrings."""
    docs = set()
    for node in ast.walk(tree):
        if isinstance(node, (ast.Module, ast.FunctionDef, ast.AsyncFunctionDef, ast.ClassDef)) and node.body:
            first = node.body[0]
            if isinstance(first, ast.Expr) and isinstance(first.value, ast.Constant) and isinstance(first.value.value, str):
                docs.add(id(first.value))
    for node in ast.walk(tree):
        if isinstance(node, ast.Constant) and isinstance(node.value, str) and id(node) not in docs:
            yield node


class OneReader(unittest.TestCase):
    def test_no_second_reader(self):
        # a path to a hand layer's file (a string ending in its name, no spaces: not a log line) only in bake/shared/hand_layer_files.py
        found = []
        for folder, _dirs, files in (w for top in (TOOLS, os.path.join(ROOT, "bake")) for w in os.walk(top)):
            for name in files:
                path = os.path.join(folder, name)
                if not name.endswith(".py") or path == hand_layer_files.__file__:
                    continue
                with open(path, encoding="utf-8") as handle:
                    tree = ast.parse(handle.read(), path)
                for node in code_strings(tree):
                    text = node.value.strip()
                    if not any(c.isspace() for c in text) and any(text.endswith(layer) for layer in GUARDED):
                        found.append("%s:%d %r" % (os.path.relpath(path, ROOT), node.lineno, text))
        self.assertEqual(found, [], "read the hand layers through bake/inputs/hand_layers.py (BAKE.8); their names stand only in bake/shared/hand_layer_files.py")

    def test_no_swallowed_errors(self):
        for module in ("hand.py", "story.py"):
            with open(os.path.join(ROOT, "bake", "land", module), encoding="utf-8") as handle:
                self.assertNotIn("except (OSError, ValueError)", handle.read(), module)


class HandLists(unittest.TestCase):
    READINGS = "data/overlays/readings.json"

    @staticmethod
    def dropped(earlier, later):
        lost = {}
        for key, row in later.items():
            if "hand" not in row or "hand" not in earlier.get(key, {}):
                continue
            missing = (collections.Counter((item["prop"], item.get("evidence", "")) for item in earlier[key]["hand"])
                       - collections.Counter((item["prop"], item.get("evidence", "")) for item in row["hand"]))
            if missing:
                lost[key] = sorted({prop for prop, _ in missing})
        return lost

    def rooms(self, rel):
        with open(os.path.join(ROOT, rel), encoding="utf-8") as handle:
            return json.load(handle).get("rooms", {})

    def test_a_list_that_replaces_another_is_seen_to_drop_it(self):
        earlier = {"1": {"hand": [{"prop": "corpse"}, {"prop": "campfire"}]}, "2": {"hand": [{"prop": "roots"}]}}
        later = {"1": {"hand": [{"prop": "campfire"}, {"prop": "bones"}]}, "2": {"gloom": 0.3}}
        self.assertEqual({"1": ["corpse"]}, self.dropped(earlier, later))

    def test_no_later_layer_drops_what_readings_states(self):
        readings = self.rooms(self.READINGS)
        later = overlay_defaults.DEFAULTS[overlay_defaults.DEFAULTS.index(self.READINGS) + 1:]
        self.assertIn(overlay_defaults.HAND, later)
        for rel in later:
            with self.subTest(layer=rel):
                self.assertEqual({}, self.dropped(readings, self.rooms(rel)))


class PlacesHold(unittest.TestCase):
    def test_no_room_of_the_shipped_layers_stands_on_another_or_lost_its_hand_place(self):
        try:
            found = hand_conflicts.ask()
        except hand_conflicts.NotAnswered as why:
            self.skipTest("found.json is older than the layers, tests/hand_edits_hold_smoke.gd asks: %s" % why)
        if found:
            self.fail("%s\n%s" % (hand_conflicts.late("tests/test_hand_layers.py", found), hand_conflicts.ADVICE))


if __name__ == "__main__":
    unittest.main()
