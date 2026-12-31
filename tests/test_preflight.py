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
import signal
import subprocess
import sys
import tempfile
import time
from typing import ClassVar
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


class ShippedChecks(unittest.TestCase):
    """preflight.py checks on a made-up world: made-up checks run as verify_fine() runs this tree's, one stage at a time."""

    def setUp(self):
        from bake.shared import manifest
        from bake.verification import checks
        self.root = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, self.root)
        self.world = os.path.join(self.root, "world")
        os.makedirs(self.world)
        self.input = os.path.join(self.root, "land_hand.json")
        self.put(self.input, "{}")
        self.heights = os.path.join(self.world, "heights.json")
        self.put(self.heights, json.dumps({"tallest": 5}))
        self.put(os.path.join(self.world, "world.json"), "{}")
        self.staged, self.renewed = {}, []
        self.outputs = {name: {"sha256": "x"} for name in manifest.OUTPUTS if name != "manifest.json" and name not in manifest.CHECK_ONLY}
        self.made_up = {}
        self.moved = {}
        self.absent = []
        for target, value in (("kept_world", self.kept), ("layout_changes", lambda *a: []), ("world_named", lambda *a: "the release K1"),
                              ("renew_kits", lambda copy: self.renewed.append(copy) or (0, 0))):
            patch = mock.patch.object(preflight, target, value)
            patch.start()
            self.addCleanup(patch.stop)
        from bake.verification import shipped_checks
        for owner, target, value in ((checks, "verify_fine", self.verify), (shipped_checks, "moved_inputs", lambda *a: self.moved)):
            patch = mock.patch.object(owner, target, value)
            patch.start()
            self.addCleanup(patch.stop)

    def put(self, path, text):
        with open(path, "w", encoding="utf-8") as handle:
            handle.write(text)

    def kept(self, world, out, store=None):
        shutil.copytree(world, out)
        return list(self.absent)

    def verify(self, folder, pieces=None):
        pieces.folder, records = folder, []
        made_up = {**(self.made_up if pieces.stage == "land" else {}), **self.staged.get(pieces.stage, {})}
        for name, check in made_up.items():
            pieces.run(name, lambda check=check: records.append(check(folder)), records)
        return records

    def under(self, limit, *also):
        def check(folder):
            for path in also:
                with open(path, encoding="utf-8") as handle:
                    handle.read()
            with open(os.path.join(folder, "heights.json"), encoding="utf-8") as handle:
                tallest = json.load(handle)["tallest"]
            return {"check": None, "ok": tallest <= limit, "count": None, "line": "tallest %d, at most %d" % (tallest, limit)}
        return check

    def probe(self):
        with mock.patch("builtins.print") as said:
            code = preflight.checks_probe("map", self.world, os.path.join(self.root, "scratch"))
        shutil.rmtree(os.path.join(self.root, "scratch", "world"), ignore_errors=True)
        return code, "\n".join(str(c.args[0]) for c in said.call_args_list)

    def test_a_tightened_check_the_shipped_world_breaks_fails_by_name(self):
        self.made_up = {"roofs": self.under(9), "towers": self.under(4)}
        code, said = self.probe()
        self.assertEqual(code, 1, said)
        self.assertIn("checks: FAILED: towers with this code on the release K1", said)
        self.assertIn("checks:   towers: tallest 5, at most 4", said)
        self.made_up = {"roofs": self.under(9)}
        code, said = self.probe()
        self.assertEqual(code, 0, said)
        self.assertIn("checks: 1 checks hold", said)

    def test_the_checks_never_use_the_checkouts_piece_store(self):
        from bake.shared import paths as store_paths
        seen = []
        self.made_up = {"store": lambda folder: seen.append(store_paths.bake_store()) or {"ok": True, "line": ""}}
        before = store_paths.bake_store()
        self.probe()
        self.assertEqual((seen, store_paths.bake_store()), ([os.path.join(self.root, "scratch", "store.sqlite")], before))

    def test_a_world_that_lacks_an_output_this_code_writes_is_a_layout_change_and_no_check_runs(self):
        from bake.shared import manifest
        new = next(n for n in sorted(manifest.OUTPUTS) if n != "manifest.json" and n not in manifest.CHECK_ONLY)
        self.made_up = {"towers": self.under(4)}
        with mock.patch.object(preflight, "layout_changes", return_value=["%s (this code's bake writes it)" % new]):
            code, said = self.probe()
        self.assertEqual(code, preflight.LAYOUT, said)
        self.assertIn("checks: LAYOUT CHANGED: the kept world predates %s" % new, said)
        self.assertNotIn("towers", said)

    def test_the_checks_of_every_stage_are_judged(self):
        from bake.verification import checks
        self.staged = {stage: {"of_" + stage: self.under(4)} for stage in checks.STAGES}
        code, said = self.probe()
        self.assertEqual(code, 1, said)
        for stage in checks.STAGES:
            self.assertIn("checks:   of_%s: tallest 5" % stage, said)

    def test_the_copy_wears_this_codes_kits_and_the_checks_read_the_map_asked_for(self):
        seen = []
        self.made_up = {"map": lambda folder: seen.append(os.environ["MUME_MAP"]) or {"ok": True, "line": ""}}
        self.probe()
        self.assertEqual((seen, self.renewed), (["map"], [os.path.join(self.root, "scratch", "world")]))

    def test_what_the_shipped_world_cannot_answer_is_left_out_by_name(self):
        self.absent = ["rock.bin"]
        self.moved = {self.input: "data/overlays/land_hand.json"}

        def rock(folder):
            with open(os.path.join(folder, "rock.bin"), "rb") as handle:
                return handle.read()

        self.made_up = {"rock": rock,
                        "statements": self.under(4, self.input), "roofs": self.under(9, self.input),
                        "far_levels": self.under(0)}
        code, said = self.probe()
        self.assertEqual(code, 0, said)
        self.assertIn("not judged: rock: the world lacks rock.bin", said)
        self.assertIn("checks: WARN: red but excused: statements: data/overlays/land_hand.json changed since the world's bake: tallest 5, at most 4", said)
        self.assertIn("not judged: far_levels: judged against the bake's piece store", said)
        self.assertIn("checks: 1 checks hold", said)
        self.assertIn("2 not judged, 1 red but excused", said)

    def test_an_input_held_in_memory_or_read_as_a_part_of_a_table_excuses_too(self):
        from bake.shared import code_ran, reads

        def held(folder):
            code_ran._handed({self.input: "a sum"})
            return self.under(4)(folder)

        def part(folder):
            reads.touch(self.input + "#pieces/a")
            return self.under(4)(folder)

        self.moved = {self.input: "data/props/imported_pieces.json"}
        self.made_up = {"held": held, "part": part, "other": self.under(9)}
        code, said = self.probe()
        self.assertEqual(code, 0, said)
        for name in ("held", "part"):
            self.assertIn("red but excused: %s: data/props/imported_pieces.json changed" % name, said)

    def test_what_every_check_holds_excuses_nothing(self):
        from bake.verification import checks
        vocabulary = os.path.join(ROOT, "data", "vocab", "terrain_kinds.json")
        recipe = self.input

        class World:
            def __init__(self, folder):
                pass

            def world(self):
                with open(recipe, encoding="utf-8") as handle:
                    handle.read()

        self.moved = {vocabulary: "data/vocab/terrain_kinds.json", recipe: "data/world/bake.json"}
        for path in (vocabulary, recipe):
            with self.subTest(path), mock.patch.object(checks, "_World", World):
                self.made_up = {"towers": self.under(4, path), "roofs": self.under(9)}
                code, said = self.probe()
                self.assertEqual(code, 1, said)
                self.assertIn("checks: FAILED: towers", said)
                self.assertNotIn("excused", said)

    def test_a_check_that_breaks_of_itself_is_red(self):
        def asks_a_new_field(folder):
            return {}["spires"]

        for check in (lambda folder: 1 / 0, asks_a_new_field):
            self.made_up = {"broken": check}
            code, said = self.probe()
            self.assertEqual(code, 1, said)
            self.assertIn("checks: FAILED: broken", said)

    def test_the_moved_inputs_are_the_trees_tables_too_but_never_the_checks_own_limits(self):
        from bake import bake_inputs, needs
        from bake.verification import shipped_checks
        mock.patch.stopall()
        table = bake_inputs.VIEWED[0]
        record = {"inputs": {"data/overlays/land_hand.json": "old", "data/count_bands.json": "old", "data/model_doors.json": "same", "arg:map": "old", table: "old"}}
        now = {"inputs": {"data/overlays/land_hand.json": "new", "data/count_bands.json": "new", "data/model_doors.json": "same", "arg:map": "new", table: "new"}}
        with mock.patch.object(needs, "now", return_value=now):
            moved = shipped_checks.moved_inputs(record, "/m/map", "/p")
        self.assertEqual(moved, {"/p/data/overlays/land_hand.json": "data/overlays/land_hand.json", "/p/" + table: table, "/m/map": "the map"})


class Concerned(unittest.TestCase):
    MODULES: ClassVar = {"test_imports.py": "from tools import census\n", "test_names.py": "RUN = 'tools/census.py'\n", "test_dotted.py": "RUN = ['-m', 'tools.census']\n",
               "test_data.py": "PATH = 'data/roofs.json'\n", "test_other.py": "import json\nCENSUSES = 'my_census.py'\n"}

    def concerned(self, *changed):
        with tempfile.TemporaryDirectory() as folder:
            for name, body in self.MODULES.items():
                with open(os.path.join(folder, name), "w", encoding="utf-8") as handle:
                    handle.write(body)
            return preflight.concerned(changed, sorted(self.MODULES), folder)

    def test_a_changed_file_concerns_the_modules_that_import_or_name_it(self):
        self.assertEqual(self.concerned("tools/census.py"), ["test_dotted.py", "test_imports.py", "test_names.py"])
        self.assertEqual(self.concerned("data/roofs.json"), ["test_data.py"])

    def test_a_changed_module_concerns_itself(self):
        self.assertEqual(self.concerned("tests/test_other.py"), ["test_other.py"])

    def test_no_change_concerns_no_module(self):
        self.assertEqual(self.concerned(), [])


def alive(pid):
    try:
        with open("/proc/%d/stat" % pid) as handle:
            return handle.read().rsplit(")", 1)[1].split()[0] != "Z"
    except OSError:
        return False


class Owed(unittest.TestCase):
    """preflight.sh --since and --owed in a made-up repository: every part writes its name in `calls`, and is red while its name is in `red`."""

    PART = "import sys\nopen('calls', 'a').write('%s\\n')\nsys.exit('%s' in open('red').read().split())\n"
    TIER = ("import sys\nif sys.argv[1] == 'modules': print('test_a.py\\ntest_b.py' if '--bake' in sys.argv else 'test_a.py')\n"
            "elif sys.argv[1] == 'concerned': print('\\n'.join(n for n in ('test_a.py', 'test_b.py') if 'tests/' + n in sys.argv))\n"
            "else:\n    open('calls', 'a').write(sys.argv[1] + '\\n')\n    red = open('red').read().split()\n"
            "    import os, time\n"
            "    if 'sleep' in red and sys.argv[1] in ('sides', 'checks'): open('pid-' + sys.argv[1], 'w').write(str(os.getpid())); time.sleep(60)\n"
            "    if sys.argv[1] == 'checks' and 'absent' in red: print('checks: NOT RUN: the world lacks x'); sys.exit(2)\n"
            "    if sys.argv[1] == 'checks' and 'excused' in red: print('checks: WARN: red but excused: pits: why: line\\nchecks: note: not judged: a\\nchecks: b\\nchecks: c\\nchecks: d')\n"
            "    if sys.argv[1] == 'checks' and 'layout' in red: print('checks: LAYOUT CHANGED: the kept world predates x'); sys.exit(3)\n"
            "    if sys.argv[1] in red: print('checks: FAILED: deck_ends with this code on the release K1')\n    sys.exit(sys.argv[1] in red)\n")
    RUNNER = ('#!/usr/bin/env bash\nout="$1"; shift; mkdir -p "$out"; code=0\n'
              'for m in "$@"; do echo "$m" >> calls; if grep -qx "$m" red; then echo "$m" >> "$out/failed.txt"; code=1; fi; done\n'
              'echo "py_tests.sh: $# modules"; exit "$code"\n')
    SPECS = ("import os, sys\nout = sys.argv[-1][len('--logs='):]\nfor s in sys.argv[2:-1]:\n    open('calls', 'a').write(s + '\\n')\n"
             "    text = '    STALE x\\n' if s in open('red').read().split() else ''\n"
             "    open('%s/check-%s.log' % (out, os.path.basename(s)[:-5]), 'w').write(text + 'stale, lost and clashing lines, exits that do not meet: 0\\n')\n")

    def setUp(self):
        self.root = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, self.root)
        for name, text in {"tools/machine.sh": "NICE=0\nPYTHON_JOBS=1\n", "tools/py_tests.sh": self.RUNNER, "tools/preflight.py": self.TIER,
                           "tools/input_guards.py": self.PART % (("guards",) * 2), "tools/place_by_hand.py": self.SPECS,
                           "tools/rehearsal.py": self.PART % (("rehearsal",) * 2), "bake/needs.py": "import os, sys\nsys.exit(os.path.exists('stale'))\n",
                           "bake/__init__.py": "", "one.json": "{}", "two.json": "{}", "tests/test_a.py": "", "tests/test_b.py": "",
                           ".gitignore": "calls\nred\nstale\nout/\nowed*\n__pycache__/\n"}.items():
            self.put(name, text)
        os.chmod(os.path.join(self.root, "tools/py_tests.sh"), 0o755)
        for name in ("preflight.sh", "part_cache.py", "test_cache.py"):
            shutil.copy(os.path.join(ROOT, "tools", name), os.path.join(self.root, "tools", name))
        self.git("init", "-q")
        self.since = self.commit()
        self.put("stale", "")

    def git(self, *args):
        return subprocess.run(["git", "-c", "user.name=t", "-c", "user.email=t@t", *args], cwd=self.root, check=True, capture_output=True, text=True).stdout.strip()

    def commit(self):
        self.git("add", "-A")
        self.git("commit", "-qm", "x")
        return self.git("rev-parse", "HEAD")

    def put(self, name, text):
        path = os.path.join(self.root, name)
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, "w", encoding="utf-8") as handle:
            handle.write(text)

    def run_it(self, *args, red=""):
        """(exit code, the parts that ran, the parts owed after it, output)."""
        self.put("calls", "")
        self.put("red", red.replace(" ", "\n") + "\n")
        done = subprocess.run([os.path.join(self.root, "tools/preflight.sh"), "--out=" + os.path.join(self.root, "out"), *args], cwd=self.root,
                              capture_output=True, text=True, timeout=60, env={**os.environ, "TMPDIR": self.root})
        with open(os.path.join(self.root, "calls"), encoding="utf-8") as handle:
            calls = sorted(handle.read().split())
        owed = os.path.join(self.root, "owed")
        left = None
        if os.path.exists(owed):
            with open(owed, encoding="utf-8") as handle:
                left = handle.read().splitlines()
        return done.returncode, calls, left, done.stdout + done.stderr

    ALL: ClassVar = ["checks", "map-bound", "python test_a.py", "python test_b.py", "rehearsal", "spec one.json", "spec two.json"]
    FIX = ("--owe=owed", "one.json", "two.json")

    def fix(self):
        self.put("tests/test_a.py", "x = 1\n")
        self.put("one.json", "[]")
        self.commit()

    def test_a_fix_asks_what_it_concerns_and_owes_every_part(self):
        self.fix()
        code, calls, owed, said = self.run_it("--since=" + self.since, *self.FIX)
        self.assertEqual((code, calls, owed), (0, ["guards", "map-bound", "one.json", "test_a.py"], self.ALL), said)

    def test_a_red_of_the_early_look_still_leaves_every_part_owed(self):
        self.fix()
        code, _, owed, said = self.run_it("--since=" + self.since, *self.FIX, red="test_a.py")
        self.assertEqual((code, owed), (1, self.ALL), said)

    def test_a_fix_that_concerns_no_module_runs_none_and_passes(self):
        self.put("notes.txt", "x")
        self.commit()
        code, calls, owed, said = self.run_it("--since=" + self.since, *self.FIX)
        self.assertEqual((code, calls, owed), (0, ["guards", "map-bound"], self.ALL), said)

    def test_an_unknown_commit_gets_the_whole_preflight(self):
        code, calls, _, said = self.run_it("--since=" + "0" * 40, *self.FIX)
        self.assertEqual(calls, ["checks", "guards", "map-bound", "one.json", "rehearsal", "sides", "test_a.py", "test_b.py", "two.json"], said)
        self.assertEqual(code, 0, said)

    def test_what_is_owed_runs_and_only_what_passed_is_taken_off(self):
        self.put("owed", "\n".join(self.ALL) + "\n")
        code, calls, owed, said = self.run_it("--owed=owed", red="test_b.py two.json rehearsal")
        self.assertEqual(code, 1, said)
        self.assertEqual(calls, ["checks", "map-bound", "one.json", "rehearsal", "test_a.py", "test_b.py", "two.json"], said)
        self.assertEqual(owed, ["python test_b.py", "rehearsal", "spec two.json"], said)
        code, calls, owed, said = self.run_it("--owed=owed")
        self.assertEqual((code, calls, owed), (0, ["rehearsal", "test_b.py", "two.json"], []), said)

    def test_the_bake_checks_run_only_when_a_bake_follows_and_their_red_fails_by_name(self):
        code, calls, _, said = self.run_it(red="checks")
        self.assertIn("checks", calls, said)
        self.assertEqual(code, 1, said)
        self.assertIn("preflight: FAILED: the bake checks", said)
        self.assertIn("checks: FAILED: deck_ends", said)
        os.remove(os.path.join(self.root, "stale"))
        code, calls, _, said = self.run_it(red="checks")
        self.assertEqual((code, "checks" in calls), (0, False), said)
        self.assertIn("checks: no bake needed", said)

    def test_the_coordinators_override_holds_a_red_of_the_checks_as_a_warning(self):
        code, _, _, said = self.run_it("--checks-probe=warn", red="checks")
        self.assertEqual(code, 0, said)
        self.assertIn("preflight: WARN: the bake checks are red", said)
        self.assertIn("checks: FAILED: deck_ends", said)
        self.put("owed", "checks\n")
        code, _, owed, said = self.run_it("--owed=owed", "--checks-probe=warn", red="checks")
        self.assertEqual((code, owed), (0, []), said)

    def test_a_kept_world_of_another_layout_passes_the_checks_and_says_so(self):
        code, _, _, said = self.run_it(red="layout")
        self.assertEqual(code, 0, said)
        self.assertIn("preflight: checks: LAYOUT CHANGED", said)
        self.assertIn("checks: layout changed: the bake checks run in the bake", said.splitlines()[-1])

    def test_every_line_of_the_checks_reaches_the_log_also_beside_a_red_and_a_held_red(self):
        lines = ["preflight: checks: WARN: red but excused: pits: why: line", "preflight: checks: note: not judged: a", "preflight: checks: d"]
        for args, red in (((), "excused"), ((), "excused checks"), (("--checks-probe=warn",), "excused checks")):
            said = self.run_it(*args, red=red)[3].splitlines()
            self.assertLess(set(lines), set(said), (args, red, said))

    def test_checks_that_could_not_run_are_said_in_the_last_line(self):
        code, _, _, said = self.run_it(red="absent")
        self.assertEqual(code, 0, said)
        self.assertIn("CHECKS PROBE NOT RUN (the world lacks x)", said.splitlines()[-1])

    def test_a_narrowed_run_runs_the_checks_itself_when_their_code_or_limits_changed(self):
        for changed in ("bake/verification/rules.py", "data/count_bands.json", "data/verify_bands.json"):
            with self.subTest(changed):
                since = self.git("rev-parse", "HEAD")
                self.put(changed, "x = 1\n")
                self.commit()
                self.put("owed", "checks\n")
                code, calls, owed, said = self.run_it("--since=" + since, *self.FIX)
                self.assertEqual((code, "checks" in calls, "checks" in owed), (0, True, False), said)

    def test_a_stopped_preflight_leaves_neither_probe_alive(self):
        self.put("calls", "")
        self.put("red", "sleep\n")
        running = subprocess.Popen([os.path.join(self.root, "tools/preflight.sh"), "--out=" + os.path.join(self.root, "out")], cwd=self.root,
                                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, env={**os.environ, "TMPDIR": self.root})
        self.addCleanup(running.wait)
        self.addCleanup(running.kill)
        files = [os.path.join(self.root, "pid-" + part) for part in ("sides", "checks")]
        deadline = time.monotonic() + 30
        while not all(os.path.exists(f) and os.path.getsize(f) for f in files):
            self.assertLess(time.monotonic(), deadline, "the probes never started")
            time.sleep(0.05)
        pids = [int(Path(f).read_text()) for f in files]
        pids += [int(Path("/proc/%d/stat" % pid).read_text().rsplit(")", 1)[1].split()[1]) for pid in pids]
        self.assertEqual(len(set(pids)), 4, "two probes and the runner of each")
        self.addCleanup(lambda: [os.kill(pid, signal.SIGKILL) for pid in pids if alive(pid)])
        running.terminate()
        running.wait(timeout=30)
        deadline = time.monotonic() + 5
        while any(alive(pid) for pid in pids) and time.monotonic() < deadline:
            time.sleep(0.05)
        self.assertEqual([pid for pid in pids if alive(pid)], [])

    def test_owed_checks_run_before_the_landing_and_a_red_one_stays_owed(self):
        self.put("owed", "checks\n")
        code, calls, owed, said = self.run_it("--owed=owed", red="checks")
        self.assertEqual((code, calls, owed), (1, ["checks"], ["checks"]), said)
        code, calls, owed, said = self.run_it("--owed=owed")
        self.assertEqual((code, calls, owed), (0, ["checks"], []), said)

    def test_a_map_bound_red_stays_owed(self):
        self.put("owed", "map-bound\n")
        code, _, owed, said = self.run_it("--owed=owed", red="map-bound")
        self.assertEqual((code, owed), (1, ["map-bound"]), said)

    def test_a_whole_pass_clears_what_was_owed_and_a_red_one_does_not(self):
        self.put("owed", "rehearsal\n")
        self.assertEqual(self.run_it(*self.FIX, red="test_b.py")[2], ["rehearsal"])
        code, _, owed, said = self.run_it(*self.FIX)
        self.assertEqual((code, owed), (0, None), said)

    def test_a_runner_killed_midway_leaves_every_module_owed(self):
        both = ["python test_a.py", "python test_b.py"]
        for stop in ("KILL", "TERM"):
            with self.subTest(stop):
                self.put("owed", "\n".join(both) + "\n")
                self.put("tools/py_tests.sh", '#!/usr/bin/env bash\nmkdir -p "$1"; echo "$2" > "$1/failed.txt"; kill -%s $$\n' % stop)
                code, _, owed, said = self.run_it("--owed=owed")
                self.assertEqual((code, owed), (1, both), said)
                self.put("tools/py_tests.sh", self.RUNNER)
                code, calls, owed, said = self.run_it("--owed=owed")
                self.assertEqual((code, calls, owed), (0, ["test_a.py", "test_b.py"], []), said)

    def test_a_fix_after_the_bake_owes_the_whole_tier_again(self):
        os.remove(os.path.join(self.root, "stale"))
        self.fix()
        for before in ("rehearsal\n", ""):
            for since, asked in ((["--since=" + self.since], ["one.json"]), ([], ["one.json", "two.json"])):
                with self.subTest(before=before, since=since):
                    self.put("owed", before)
                    code, calls, owed, said = self.run_it(*since, *self.FIX)
                    self.assertEqual((code, owed), (0, self.ALL), said)
                    self.assertEqual(calls, sorted(["guards", "map-bound", "test_a.py", *asked]), said)

    def test_a_fix_after_a_finished_bake_asks_what_it_concerns_and_owes_the_tier_without_a_bake(self):
        os.remove(os.path.join(self.root, "stale"))
        self.put("one.json", "[]")
        self.commit()
        code, calls, owed, said = self.run_it("--since=" + self.since, *self.FIX)
        self.assertEqual((code, calls), (0, ["guards", "map-bound", "one.json"]), said)
        self.assertEqual(owed, ["map-bound", "python test_a.py", "spec one.json", "spec two.json"], said)

    def test_a_package_that_never_owed_anything_owes_nothing_without_a_bake(self):
        os.remove(os.path.join(self.root, "stale"))
        code, _, owed, said = self.run_it(*self.FIX)
        self.assertEqual((code, owed), (0, None), said)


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
