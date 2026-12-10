"""The package preflight's rules (FEAT.357, tools/preflight.py, tools/preflight.sh): its tier reads no baked file, is chosen by rule, keeps
the modules that check map-bound files; the map-bound check names a file made from another map.

    python3 -m unittest tests.test_preflight
"""
# reads: world
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT, os.path.join(ROOT, "tools")]

import preflight  # noqa: E402
from bake.shared import paths  # noqa: E402

MAP = paths.map_path()


class Tier(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.names = preflight.baked_names()
        cls.tier = preflight.modules(names=cls.names)

    def test_no_module_of_the_tier_reads_a_baked_file(self):
        # read independently of the classifier: every data/world path a module of the tier spells out is no file the bake writes
        spelled = re.compile(r"""data/world/([\w.\-]+)|["']data["'],\s*["']world["'],\s*["']([\w.\-]+)["']""")
        for module in self.tier:
            with open(os.path.join(ROOT, "tests", module), encoding="utf-8") as handle:
                source = handle.read()
            named = {a or b for a, b in spelled.findall(source)}
            self.assertEqual(sorted(named & set(self.names)), [], "%s is in the preflight tier but reads a baked file" % module)
            self.assertNotIn("props.json.gz", source, module)

    def test_the_tier_is_chosen_by_rule(self):
        names = ["edges.json.gz", "water.json", "props.json.gz"]
        self.assertEqual(preflight.classify('p = os.path.join(ROOT, "data", "overlays", "found.json")', names), "preflight")
        self.assertEqual(preflight.classify('HAND = os.path.join(ROOT, "tools", "place_by_hand")', names), "preflight")
        self.assertEqual(preflight.classify('W = os.path.join(ROOT, "data", "world")\nopen(os.path.join(W, "edges.json.gz"))', names),
                         "baked: edges.json.gz")
        self.assertEqual(preflight.classify('open("data/overlays/readings_water.json")', names), "preflight",
                         "a committed layer whose name ends like a baked file's is not that file")
        self.assertEqual(preflight.classify('subprocess.run(["tools/quick_gate.sh"]); open("data/x.json")', names),
                         "machinery: quick_gate.sh")
        self.assertEqual(preflight.classify("def test_sum(self): self.assertEqual(1 + 1, 2)", names), "no data")

    def test_the_baked_names_come_from_the_bake_manifest(self):
        from bake.shared import manifest
        self.assertLessEqual(set(manifest.OUTPUTS), set(self.names))
        self.assertIn("readings_sides.json", self.names)
        self.assertNotIn("found.json", self.names, "the found layer is refreshed before the preflight: current, not baked")

    def test_the_modules_that_check_map_bound_files_stay_in_the_tier(self):
        for what, module in preflight.COVERED:
            self.assertTrue(os.path.exists(os.path.join(ROOT, "tests", module)), module)
            self.assertIn(module, self.tier, "%s (%s)" % (module, what))


@unittest.skipUnless(os.path.exists(MAP), "no map at %s" % MAP)
class MapBound(unittest.TestCase):
    def setUp(self):
        self.root = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, self.root)
        for rel in [rel for rel, _, _ in preflight.STAMPED] + [preflight.RELIEF, "data/world/bake.json"] + [rel for rel, _ in preflight.KEYED]:
            os.makedirs(os.path.dirname(os.path.join(self.root, rel)), exist_ok=True)
            shutil.copy(os.path.join(ROOT, rel), os.path.join(self.root, rel))
        self.tier = [module for _, module in preflight.COVERED]

    def edit(self, rel, change):
        path = os.path.join(self.root, rel)
        with open(path, encoding="utf-8") as handle:
            data = json.load(handle)
        change(data)
        with open(path, "w", encoding="utf-8") as handle:
            json.dump(data, handle)

    def problems(self):
        return {rel: text for rel, text in preflight.map_bound(MAP, self.root, self.tier)}

    def test_a_file_stamped_with_another_map_is_named(self):
        self.edit("data/world/pandora_match.json", lambda d: d["map"].update(sha1="0" * 40))
        self.assertIn("data/world/pandora_match.json", self.problems())

    def test_a_room_key_of_no_room_is_named(self):
        self.edit("data/door_reads.json", lambda d: d["rooms"].update({"fp:000000000000": {"east": ["door", "", ""]}}))
        self.assertIn("fp:000000000000", self.problems().get("data/door_reads.json", ""))

    def test_a_relief_reading_read_with_other_areas_is_refused_as_the_bake_would(self):
        self.edit(preflight.RELIEF, lambda d: d.update({"with": sorted(d.get("with") or []) + ["no-such-area"]}))
        self.assertIn(preflight.RELIEF, self.problems())

    def test_a_covering_module_out_of_the_tier_is_named(self):
        self.tier = self.tier[1:]
        self.assertIn(preflight.COVERED[0][1], {rel for rel, _ in preflight.map_bound(MAP, self.root, self.tier)})


class DryRun(unittest.TestCase):
    def test_the_dry_run_names_the_three_parts_and_runs_nothing(self):
        out = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, out)
        spec = os.path.join("tools", "place_by_hand", sorted(n for n in os.listdir(os.path.join(ROOT, "tools", "place_by_hand"))
                                                              if n.endswith(".json"))[0])
        done = subprocess.run([os.path.join(ROOT, "tools", "preflight.sh"), "--dry-run", "--out=" + out, spec], cwd=ROOT,
                              capture_output=True, text=True, timeout=120)
        self.assertEqual(done.returncode, 0, done.stderr)
        self.assertIn("Python modules of the preflight tier", done.stdout)
        self.assertIn("map-bound", done.stdout)
        self.assertIn("place_by_hand.py check " + spec, done.stdout)
        self.assertEqual(os.listdir(out), [], "a dry run writes nothing")


if __name__ == "__main__":
    unittest.main()
