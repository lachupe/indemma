"""The package preflight's rules (FEAT.357, tools/preflight.py, tools/preflight.sh): its tier reads no baked file, is chosen by rule, keeps
the modules that check map-bound files; the map-bound check names a file made from another map.

    python3 -m unittest tests.test_preflight
"""
# preflight: change-only
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT, os.path.join(ROOT, "tools")]

import preflight  # noqa: E402
from bake.shared import keys, map_seed, paths  # noqa: E402

MAP = paths.map_path()


def write_lineage_fixture(root, foreign=True):
    root = Path(root)
    record = root / keys.LINEAGE_PATH
    record.parent.mkdir(parents=True, exist_ok=True)
    anchors = {str(room_id): str(100 + room_id) for room_id in range(10)}
    paths.write_json(str(record), {"lineage": "fixture", "anchors": anchors})
    rooms = [map_seed.Room(map_seed.room_key(room_id, str((200 if foreign else 100) + room_id)),
                           [("id", str(room_id)), ("name", f"Room {room_id}"), ("coord", f"{room_id} 0 0")])
             for room_id in range(10)]
    folder = root / "fixture-map"
    map_seed.write(folder, map_seed.Seed([], rooms, []))
    return folder


def copy_lineage_checker(root):
    for name in ("bake/__init__.py", "bake/shared/__init__.py", "bake/shared/code_ran.py", "bake/shared/data_sums.py", "bake/shared/found_layer.py", "bake/shared/found_facts.json", "bake/shared/step_rows.py", "bake/folders.json", "bake/shared/exit_rule.py", "bake/shared/keys.py",
                 "bake/shared/map_seed.py", "bake/shared/paths.py", "bake/shared/vocab.py", "tools/preflight.py"):
        dest = Path(root, name)
        dest.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy(Path(ROOT, name), dest)
    shutil.copytree(Path(ROOT, "data", "vocab"), Path(root, "data", "vocab"), dirs_exist_ok=True)


class BakeLineage(unittest.TestCase):
    def setUp(self):
        scratch = tempfile.TemporaryDirectory()
        self.addCleanup(scratch.cleanup)
        self.root = Path(scratch.name)
        self.map = write_lineage_fixture(self.root)

    def test_map_bound_refuses_another_lineage_before_checking_layers(self):
        copy_lineage_checker(self.root)
        done = subprocess.run([sys.executable, "tools/preflight.py", "map-bound", f"--map={self.map}"],
                              cwd=self.root, capture_output=True, text=True, timeout=15)
        self.assertEqual(done.returncode, 1, done.stderr)
        self.assertIn(f"{keys.LINEAGE_PATH}: the map is of another lineage", done.stdout)

    def test_release_uses_the_selected_map_and_refuses_before_starting(self):
        copy_lineage_checker(self.root)
        shutil.copy(Path(ROOT, "bake", "release.sh"), self.root / "bake")
        (self.root / "map.conf").write_text("MUME_MAP=unused-map\n")
        (self.root / "tools" / "machine.sh").write_text("SCRATCH=.\n")
        package_status = self.root / "tools" / "godot_slot.sh"
        package_status.write_text("echo 'stub package prevents bake'\n")
        package_status.chmod(0o755)
        (self.root / "bake" / "far").mkdir()
        (self.root / "bake" / "far" / "__init__.py").write_text("")
        (self.root / "bake" / "far" / "far_levels.py").write_text("")
        env = {key: value for key, value in os.environ.items()
               if not key.startswith("PF_") and key != "LANDING_QUEUE_HELD"}
        command = ["bash", "bake/release.sh", "--run", f"--map={self.map}"]
        done = subprocess.run(command, cwd=self.root, env=env, capture_output=True, text=True, timeout=15)
        self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
        self.assertIn("the map is of another lineage", done.stderr)
        self.assertNotIn("stub package prevents bake", done.stderr)
        write_lineage_fixture(self.root, foreign=False)
        done = subprocess.run(command, cwd=self.root, env=env, capture_output=True, text=True, timeout=15)
        self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
        self.assertNotIn("the map is of another lineage", done.stderr)
        self.assertIn("refused before step 1: a map-bound file is not made from this map", done.stderr)
        self.assertNotIn("stub package prevents bake", done.stderr)

    def test_the_lands_two_programs_refuse_before_compiling_land_or_writing_the_manifest(self):
        from bake import world_bake
        from bake.land import heights_step

        with mock.patch.object(keys, "LINEAGE_FILE", self.root / keys.LINEAGE_PATH), \
                mock.patch.object(heights_step.land_compile, "compile_into", side_effect=AssertionError("started the bake")), \
                mock.patch.object(world_bake, "write_twins", side_effect=AssertionError("wrote bake outputs")):
            for mode in ([], ["--from-stage=planes"]):
                with self.subTest(mode=mode), self.assertRaisesRegex(SystemExit, "the map is of another lineage"):
                    world_bake.main([f"--map={self.map}", f"--out={self.root / 'out'}", *mode])
            with self.assertRaisesRegex(SystemExit, "the map is of another lineage"):
                heights_step.main([f"--map={self.map}", f"--out={self.root / 'out'}"])


class Tier(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.names = preflight.baked_names()
        cls.tier = preflight.modules(names=cls.names)

    def test_no_module_of_the_tier_reads_a_baked_file(self):
        spelled = re.compile(r"""data/world/([\w.\-]+)|["']data["'],\s*["']world["'],\s*["']([\w.\-]+)["']""")
        for module in self.tier:
            with open(os.path.join(ROOT, "tests", module), encoding="utf-8") as handle:
                source = handle.read()
            named = {a or b for a, b in spelled.findall(source)}
            self.assertEqual(sorted(named & set(self.names)), [], "%s is in the preflight tier but reads a baked file" % module)
            self.assertNotIn("props.json.gz", source, module)

    def test_the_tier_is_chosen_by_rule(self):
        names = ["edges.json.gz", "water.json", "props.json.gz"]
        for header in ("# reads: world", "# preflight: change-only"):
            self.assertNotEqual(preflight.classify(header + '\nopen("data/x.json")', names), "preflight")
        self.assertEqual(preflight.classify('p = os.path.join(ROOT, "data", "overlays", "found.json")', names), "preflight")
        self.assertEqual(preflight.classify('HAND = os.path.join(ROOT, "tools", "place_by_hand")', names), "preflight")
        self.assertEqual(preflight.classify('W = os.path.join(ROOT, "data", "world")\nopen(os.path.join(W, "edges.json.gz"))', names),
                         "baked: edges.json.gz")
        self.assertEqual(preflight.classify('open("data/overlays/readings_water.json")', names), "preflight",
                         "a committed layer whose name ends like a baked file's is not that file")
        self.assertEqual(preflight.classify('subprocess.run(["tools/quick_gate.sh"]); open("data/x.json")', names),
                         "machinery: quick_gate.sh")
        self.assertEqual(preflight.classify("def test_sum(self): self.assertEqual(1 + 1, 2)", names), "no data")

    def test_before_a_bake_every_module_without_a_baked_world_runs(self):
        wide = set(preflight.modules(names=self.names, bake=True))
        self.assertLessEqual(set(self.tier), wide)
        for module, why in preflight.classes(names=self.names).items():
            with open(os.path.join(ROOT, "tests", module), encoding="utf-8") as handle:
                world = "# reads: world" in handle.read().splitlines()
            self.assertFalse(world and module in wide, module)
            if why == "no data" or (why.startswith("baked: ") and not world):
                self.assertIn(module, wide)

    def test_no_module_waits_for_a_baked_world_it_never_names(self):
        self.assertEqual(preflight.declared_in_vain(names=self.names), [], "take `# reads: world` out: the module then runs before the bake")
        with tempfile.TemporaryDirectory() as folder:
            for name, body in (("test_reads.py", "PATH = 'data/world/ways.json.gz'\n"), ("test_vain.py", "TOTAL = 2\n")):
                with open(os.path.join(folder, name), "w", encoding="utf-8") as handle:
                    handle.write("# reads: world\n" + body)
            self.assertEqual(preflight.declared_in_vain(folder, self.names), ["test_vain.py"])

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
        for rel in [preflight.RELIEF, preflight.AREAS, "data/world/bake.json"] + [rel for rel, _ in preflight.KEYED]:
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

    def test_a_relief_reading_of_a_room_this_map_stands_elsewhere_is_named(self):
        def move(data):
            room = data["rooms"][sorted(data["rooms"])[0]]
            room["at"] = [room["at"][0] + 1, room["at"][1]]
        self.edit(preflight.RELIEF, move)
        self.assertIn("where this map has them not", self.problems().get(preflight.RELIEF, ""))

    def test_a_relief_reading_read_where_the_client_stands_a_room_is_checked_on_mmappers_cell(self):
        first = {}

        def client(shift):
            def edit(data):
                room = data["rooms"][sorted(data["rooms"])[0]]
                first.setdefault("at", list(room["at"]))
                room["mmapper"] = [first["at"][0] + shift, first["at"][1]]
                room["at"] = [first["at"][0] + 1, first["at"][1] - 2]
            return edit
        self.edit(preflight.RELIEF, client(0))
        self.assertNotIn(preflight.RELIEF, self.problems())
        self.edit(preflight.RELIEF, client(1))
        self.assertIn("where this map has them not", self.problems().get(preflight.RELIEF, ""))

    def test_a_room_key_of_no_room_is_named(self):
        self.edit("data/door_reads.json", lambda d: d["rooms"].update({"fp:000000000000": {"east": ["door", "", ""]}}))
        self.assertIn("fp:000000000000", self.problems().get("data/door_reads.json", ""))

    def test_a_relief_reading_read_with_other_areas_is_refused_as_the_bake_would(self):
        self.edit(preflight.RELIEF, lambda d: d.update({"with": sorted(d.get("with") or []) + ["no-such-area"]}))
        self.assertIn(preflight.RELIEF, self.problems())

    def test_a_relief_reading_of_no_known_area_or_of_none_is_named(self):
        for area in ("no-such-area", None):
            self.edit(preflight.RELIEF, lambda d: d.update({"area": area}))
            self.assertIn("no area of %s" % preflight.AREAS, self.problems().get(preflight.RELIEF, ""), area)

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


class SpecReports(unittest.TestCase):
    CLOSING = "stale, lost and clashing lines, exits that do not meet and unbound hand spaces: 0"

    def preflight(self, reports):
        """(exit code, output) of preflight.sh in a tree of its own where every other part passes and the spec check leaves `reports` {spec: lines}."""
        root = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, root)
        files = {"tools/machine.sh": "NICE=0\nPYTHON_JOBS=1\nexport TMPDIR=%s\n" % root,
                 "tools/py_tests.sh": "#!/bin/sh\necho 'py_tests.sh: 1 modules, 0 failed'\n",
                 "tools/preflight.py": "import sys\nprint('test_one.py' if sys.argv[1] == 'modules' else 'map-bound: held')\n",
                 "tools/input_guards.py": "print('input guards: held')\n",
                 "tools/place_by_hand.py": "import json, sys\nout = sys.argv[-1][len('--logs='):]\nfor name, lines in json.load(open('reports.json')).items():\n"
                                           "    open('%s/check-%s.log' % (out, name), 'w').write('\\n'.join(lines) + '\\n')\n",
                 "bake/needs.py": "", "bake/__init__.py": "", "reports.json": json.dumps(reports)}
        files.update({"%s.json" % name: "{}" for name in reports})
        for name, text in files.items():
            path = os.path.join(root, name)
            os.makedirs(os.path.dirname(path), exist_ok=True)
            with open(path, "w", encoding="utf-8") as handle:
                handle.write(text)
        os.chmod(os.path.join(root, "tools", "py_tests.sh"), 0o755)
        for name in ("preflight.sh", "part_cache.py", "test_cache.py"):
            shutil.copy(os.path.join(ROOT, "tools", name), os.path.join(root, "tools", name))
        done = subprocess.run([os.path.join(root, "tools", "preflight.sh"), "--out=" + os.path.join(root, "out"), *("%s.json" % name for name in reports)],
                              cwd=root, capture_output=True, text=True, timeout=60)
        return done.returncode, done.stdout + done.stderr

    def test_a_hand_space_that_binds_no_room_fails_and_is_said_once(self):
        code, said = self.preflight({"one": [self.CLOSING], "two": [self.CLOSING]})
        self.assertEqual(code, 0, said)
        gone = "UNBOUND hand space space:gone"
        code, said = self.preflight({"one": [gone, self.CLOSING], "two": [gone, self.CLOSING]})
        self.assertEqual(code, 1, said)
        self.assertEqual(said.count(gone), 1, said)

    def test_a_stale_line_or_a_report_without_its_closing_line_fails(self):
        for lines in (["        STALE its frame is gone", self.CLOSING], ["        LOST OR CLASH 1 and 9", self.CLOSING], ["1 A Room"]):
            code, said = self.preflight({"one": [self.CLOSING], "two": lines})
            self.assertEqual(code, 1, said)
            self.assertIn("two.json", said)


if __name__ == "__main__":
    unittest.main()
