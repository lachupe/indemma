"""Checks tools/pandora_match.py on its made-up pair of maps: a split, a merge, a moved room, a sheet MMapper
draws elsewhere, an edited room, a river of twins, areas by traversal and by hand, a refused area, the keys.
Needs no map file; the real maps are checked by `tools/pandora_match.py --all --holdout`.

    python3 -m unittest discover -s tests -p 'test_*.py'
"""
import contextlib
import io
import json
import os
import sys
import tempfile
import unittest
from unittest import mock

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from bake.inputs import pandora_match  # noqa: E402


class PandoraMatch(unittest.TestCase):
    def test_selftest(self):
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            failures = pandora_match.selftest()
        self.assertEqual(failures, [], out.getvalue())
        self.assertIn("selftest: passed", out.getvalue())

    def test_same_maps_same_result(self):
        mm, pd, _ = pandora_match.synthetic()
        runs = [pandora_match.Matcher(pandora_match.Side(mm), pandora_match.Side(pd)).run() for _ in range(2)]
        self.assertEqual(runs[0].pd, runs[1].pd)
        self.assertEqual(runs[0].conf, runs[1].conf)

    def test_mask_follows_exits_past_area_labels_and_stops_at_anchor_source(self):
        rooms = {
            1: dict(name="Courtyard", desc="", area="Keep", terrain="CITY", exs={"e": [2]}),
            2: dict(name="Gatehouse", desc="", area="Keep", terrain="INDOORS", exs={"w": [1], "d": [3]}),
            3: dict(name="Cellar", desc="", area="Keep", terrain="INDOORS", exs={"u": [2], "e": [4]},
                    xf={"e": {"DOOR"}}),
            4: dict(name="Passage", desc="", area="Caves", terrain="CAVERN", exs={"w": [3], "u": [5]},
                    xf={"u": {"CLIMB"}}),
            5: dict(name="Gallery", desc="", area="", terrain="CAVERN", exs={"d": [4]}),
        }
        config = {"anchors": [{"from": 2, "exit": "d", "room": 3}]}
        areas = pandora_match.Areas(rooms, pandora_match.Side(rooms), {})

        mask, _ = areas.mask(config)

        self.assertEqual(set(mask), {3, 4, 5})

    def test_wilson(self):
        self.assertGreater(pandora_match.wilson(4000, 4000), 0.998)
        self.assertLess(pandora_match.wilson(99, 100), 0.99)
        self.assertEqual(pandora_match.wilson(0, 0), 0.0)

    def test_a_dry_run_of_one_area_writes_nothing_and_needs_no_out(self):
        mm, pd, config = pandora_match.synthetic()
        with tempfile.TemporaryDirectory() as tmp:
            files = {name: os.path.join(tmp, name) for name in ("map.xml", "pandora.xml", "areas.json")}
            for path in files.values():
                with open(path, "w") as handle:
                    handle.write("x")
            with open(files["areas.json"], "w") as handle:
                json.dump({"areas": config}, handle)
            with mock.patch.object(pandora_match, "load_mmapper", lambda path: mm), mock.patch.object(pandora_match, "load_pandora", lambda path: pd), \
                    contextlib.redirect_stdout(io.StringIO()), contextlib.redirect_stderr(io.StringIO()):
                pandora_match.main(["--area=east", "--dry", "--map=" + files["map.xml"], "--pandora=" + files["pandora.xml"], "--areas=" + files["areas.json"]])
            self.assertEqual(sorted(os.listdir(tmp)), ["areas.json", "map.xml", "pandora.xml"])

    def test_match_writes_map_name_without_hash(self):
        mm, pd, config = pandora_match.synthetic()
        with tempfile.TemporaryDirectory() as tmp:
            files = {name: os.path.join(tmp, name) for name in ("map.xml", "pandora.xml", "areas.json", "out.json")}
            for name in ("map.xml", "pandora.xml"):
                with open(files[name], "w", encoding="utf-8") as handle:
                    handle.write("x")
            with open(files["areas.json"], "w", encoding="utf-8") as handle:
                json.dump({"areas": config}, handle)
            with mock.patch.object(pandora_match, "load_mmapper", lambda path: mm), mock.patch.object(pandora_match, "load_pandora", lambda path: pd), \
                    contextlib.redirect_stdout(io.StringIO()), contextlib.redirect_stderr(io.StringIO()):
                pandora_match.main(["--area=east", "--map=" + files["map.xml"], "--pandora=" + files["pandora.xml"],
                                    "--areas=" + files["areas.json"], "--out=" + files["out.json"]])
            with open(files["out.json"], encoding="utf-8") as handle:
                written = json.load(handle)
            self.assertEqual(written["map"], {"file": "map.xml"})

    def test_place_load_uses_lineage_and_room_keys_not_map_hash(self):
        sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "tools"))
        import pandora_place
        from bake.shared import keys as room_keys
        mm, _, config = pandora_match.synthetic()
        with tempfile.TemporaryDirectory() as tmp:
            match_path = os.path.join(tmp, "match.json")
            areas_path = os.path.join(tmp, "areas.json")
            map_path = os.path.join(tmp, "map.xml")
            with open(map_path, "w", encoding="utf-8") as handle:
                handle.write("moved room map bytes")
            with open(match_path, "w", encoding="utf-8") as handle:
                json.dump({"map": {"file": "map.xml", "sha1": "0" * 40}, "areas": {}, "rooms": {}}, handle)
            with open(areas_path, "w", encoding="utf-8") as handle:
                json.dump({"areas": config}, handle)
            args = type("A", (), {"map": map_path, "match": match_path, "areas": areas_path})()
            with mock.patch.object(pandora_match, "load_mmapper", lambda path: mm), \
                    mock.patch.object(room_keys, "lineage", lambda rooms, record=None: ("same", "")):
                _, _, loaded_mm, loaded_keys = pandora_place.load(args)
            self.assertEqual(len(loaded_mm), len(mm))
            by_key = {k: i for i, k in loaded_keys.items()}
            self.assertIsNone(pandora_place.match_problem("east", {"mask": ["mume:1300"], "anchors": [], "checks": []}, by_key))
            problem = pandora_place.match_problem("east", {"mask": ["mume:999999999"], "anchors": [], "checks": []}, by_key)
            self.assertIn("mume:999999999", problem)
            with mock.patch.object(pandora_match, "load_mmapper", lambda path: mm), \
                    mock.patch.object(room_keys, "lineage", lambda rooms, record=None: ("other", "anchors shifted")):
                with self.assertRaises(SystemExit) as ctx:
                    pandora_place.load(args)
            self.assertIn("another lineage", str(ctx.exception))


if __name__ == "__main__":
    unittest.main()
