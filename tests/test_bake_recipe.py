"""One recipe in code (BAKE.7): release.sh's dry run prints what bake/recipe.py returns, the baseline
takes its command from it, and the Arda inputs have one resolver (store_paths.arda())."""
# reads: world
import json
import os
import re
import shlex
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake import recipe  # noqa: E402
from bake.shared import paths as store_paths  # noqa: E402

MAP = "/nowhere/map.xml"


WORK = "/nowhere/work"


def dry_run():
    """{step number: argv} of `release.sh --dry-run --work=WORK` (the line after each step's title, words as bash quoted them; of a
    number with more than one command, the first), {step number: [argv, ...]} of every command, and the tags of the steps run, in order."""
    done = subprocess.run(["bash", os.path.join(ROOT, "bake/release.sh"), "--dry-run", "--no-push", "--map=" + MAP, "--work=" + WORK],
                          cwd=ROOT, capture_output=True, text=True, check=True)
    steps, every, tags, number, tag = {}, {}, [], None, None
    for line in done.stdout.splitlines():
        if line.startswith("["):
            tag = line[1:line.index("]")]
            leading = re.match(r"\d+", tag)
            number = int(leading.group(0)) if leading else number
        elif line.startswith("    nice -n"):
            steps.setdefault(number, shlex.split(line)[3:])
            every.setdefault(number, []).append(shlex.split(line)[3:])
            tags.append(tag)
    return steps, every, tags


def after(words, first):
    return words[words.index(first):]


def into(tag, name=""):
    return "%s/%s/in%s" % (WORK, tag, "/" + name if name else "")


def out_of(tag, name=""):
    return "%s/%s/out%s" % (WORK, tag, "/" + name if name else "")


class ReleaseDryRun(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.steps, cls.every, cls.tags = dry_run()

    def recipe_of(self, tag, tier, out, **more):
        return recipe.command(tier, MAP, out, arda=store_paths.arda(), **more)

    def test_the_land_step_is_the_recipes_and_no_other_step_runs_the_land_bake(self):
        land = self.recipe_of("5", "release-land", out_of("5"))
        self.assertEqual(self.every[5], [recipe.heights_command(MAP, out_of("5h"), store_paths.arda()), land])
        self.assertEqual(self.steps[7], ["python3", "-m", "bake.edge_land.answered_sides", "--map=" + MAP, "--out=" + out_of("7")])
        self.assertEqual([words for commands in self.every.values() for words in commands if recipe.WORLD_BAKE in words], [land])
        self.assertEqual([words for commands in self.every.values() for words in commands if recipe.HEIGHTS_BAKE in words], self.every[5][:1])

    def test_the_manifest_the_verify_and_the_place_read_their_in(self):
        self.assertEqual(self.steps[9], ["python3", "-m", "bake.bake_inputs", "release", into("9"), "--out=" + out_of("9")])
        self.assertEqual(self.steps[10], ["python3", "-m", "bake.tools.verify", into("10"), "--stage=release", "--layout-exported", "--out=" + out_of("10")])
        self.assertEqual(self.steps[11][:4], ["python3", "-m", "bake.place", into("11")])

    def test_no_step_before_the_place_names_data_world(self):
        world = os.path.realpath(os.path.join(ROOT, "data", "world"))
        place = max(self.every)
        for number, commands in self.every.items():
            for words in commands:
                if words[:3] == ["python3", "-m", "bake.place"]:
                    place = number
                    self.assertEqual(words[3], into("11"))
                    self.assertEqual(os.path.realpath(os.path.join(ROOT, words[4])), world)
        for number, commands in self.every.items():
            if number >= place:
                continue
            for words in commands:
                for word in words:
                    value = word.split("=", 1)[1] if "=" in word else word
                    path = os.path.realpath(os.path.join(ROOT, value)) if "/" in value else ""
                    self.assertFalse(path == world or path.startswith(world + os.sep), (number, words))

    def test_the_inputs_are_the_recipes(self):
        made = recipe.inputs(MAP, WORK)
        self.assertEqual(len(made), 7)
        for argv in [argv for _, _, argv in made]:
            self.assertTrue(any(argv in [[w for w in after(words, argv[0]) if w != "--no-ingest"] for words in commands if argv[0] in words] for commands in self.every.values()))
        by = {title.split(":")[0]: argv for _, title, argv in made}
        self.assertEqual(by["people"][:3], ["python3", "-m", "bake.people.transform_people"])
        self.assertEqual(by["props"][:3], ["python3", "-m", "bake.props.transform_props"])
        self.assertEqual(by["reading facts"][:3], ["python3", "-m", "bake.facts.transform_facts"])
        self.assertEqual(by["rooms layout"][:3], ["python3", "-m", "bake.layout_rooms.transform_layout_rooms"])
        self.assertEqual(by["terrain facts"][:3], ["python3", "-m", "bake.facts.terrain_facts"])
        self.assertEqual(by["rooms"][:3], ["python3", "-m", "bake.rooms.transform_rooms"])
        self.assertNotIn("bake facts", by)
        self.assertFalse(any(word.startswith("--people") for word in by["rooms layout"]), by["rooms layout"])
        self.assertIn("--front-stairs=%s" % out_of("3l", "front_stairs.json"), by["rooms layout"])
        self.assertIn("--out=%s" % out_of("3r", "rooms.json.gz"), by["rooms"])
        ways = [words for words in self.every[6] if "bake.ways.land_ways" in words]
        self.assertEqual(ways, [["python3", "-m", "bake.ways.land_ways", "--map=" + MAP]])
        self.assertEqual(self.every[8][0], ["python3", "-m", "bake.ways.seat_pieces", "--map=" + MAP, "--world=" + into("8s")])
        self.assertEqual(self.every[8][1], ["python3", "-m", "bake.ways.way_export", "export", "--out=" + out_of("8w")])

    def test_the_layout_runs_before_the_edges_and_the_edges_before_the_rooms(self):
        order = [title.split(":")[0] for _, title, _ in recipe.inputs(MAP, WORK)]
        self.assertLess(order.index("people"), order.index("rooms layout"))
        self.assertLess(order.index("rooms layout"), order.index("terrain facts"))
        self.assertLess(order.index("rooms layout"), order.index("edges"))
        self.assertLess(order.index("edges"), order.index("rooms"))

    def test_every_step_runs_under_its_tag_in_the_tables_order(self):
        self.assertEqual(self.tags, [tag for tag in recipe.RELEASE_STEPS if tag not in ("1", "1s", "12")])
        made = [tag for tag, _, _ in recipe.stamps(MAP, WORK) + recipe.inputs(MAP, WORK)]
        self.assertEqual(made, [tag for tag in recipe.RELEASE_STEPS if tag in self.tags[:len(made)]])

    def test_every_world_file_is_read_from_the_one_step_that_holds_its_final_version(self):
        from bake import recipe as held, step_folders
        steps = step_folders.order()
        tail = steps[steps.index("7"):steps.index("8s")]
        self.assertLessEqual(set(held.TAIL_FILES), set(tail))
        for tag in tail:
            if step_folders.file_writes(tag):
                self.assertLessEqual({source for source, _name in held.RELEASE_STEPS[tag].reads} - {"store"}, {held.LAND_STEP, "7"}, tag)
        for tag in steps[steps.index("8s"):]:
            for name, source in step_folders.links(tag).items():
                if name in held.WORLD_FILES and source in [held.LAND_STEP] + tail:
                    self.assertEqual((source, name), held.world_file(name), tag)

    def test_each_verify_stands_right_behind_the_last_writer_of_what_it_reads(self):
        from bake import step_folders
        steps = step_folders.order()
        for tag, before in (("3y", "3r"), ("7y", "7c"), ("7sy", "7s"), ("7ky", "7k"), ("8y", "8x")):
            self.assertEqual(steps[steps.index(tag) - 1], before, tag)
            self.assertEqual(step_folders.file_writes(tag), [], tag)
        self.assertLess(steps.index("8y"), min(steps.index(tag) for tag, code in recipe.RELEASE_STEPS.items() if recipe.GODOT_RUN in code.files))

    def test_each_stage_of_the_verify_is_run_by_its_step(self):
        from bake.verification import checks
        self.assertEqual(JUDGES, {row.tag: stage for stage, row in checks.STAGES.items()})
        found = {}
        for words in [words for commands in self.every.values() for words in commands if "bake.tools.verify" in words]:
            stage = next(word for word in words if word.startswith("--stage="))[len("--stage="):]
            found[stage] = words
            self.assertIn(into(checks.STAGES[stage].tag), words)
        self.assertEqual(set(found), set(checks.STAGES))
        for stage in (checks.stage_of("layout_pieces"), checks.RELEASE):
            self.assertIn("--layout-exported", found[stage], "the verdict of layout_pieces is kept under the flag")

    def test_each_verify_declares_what_its_checks_read_and_the_kinds_it_writes(self):
        from bake import step_folders
        from bake.verification import checks
        needs = {name: files for name, files, _check in checks.SHIPPED}
        needs.update(manifest=("manifest.json",), support=("side_pieces.bin",),
                     ground_ways=("layout.var", recipe.WAYS_RECORDS, "height_fine.bin", "cuts.bin", "world.json"))
        judged = set()
        for stage, row in checks.STAGES.items():
            code, linked = recipe.RELEASE_STEPS[row.tag], set(step_folders.links(row.tag))
            for name in row.checks:
                self.assertLessEqual(set(needs.get(name, ())), linked, (row.tag, name))
            self.assertLessEqual({("store", row.kind), ("store", row.step + ".code")}, set(code.writes), row.tag)
            if stage != checks.RELEASE:
                judged |= {("store", row.kind), ("store", row.step + ".code")}
        self.assertLessEqual(judged, set(recipe.RELEASE_STEPS["10"].reads))
        self.assertLessEqual({("store", kind) for kind in checks.DOOR_KINDS}, set(recipe.RELEASE_STEPS["10"].reads))

    def test_the_hand_receipts_are_written_and_placed_from_8w_alone_and_the_layout_does_not_read_them(self):
        from bake import recipe as held
        from bake import step_folders
        from bake.inputs import hand_receipts
        name = hand_receipts.FILE
        self.assertEqual([row for row in held.RELEASE_FILES if row[1] == name], [("8w", name)])
        self.assertEqual([tag for tag in step_folders.order() if name in step_folders.file_writes(tag)], ["8w"])
        self.assertNotIn(name, step_folders.links("8"))
        self.assertLessEqual(set(held.ROOM_HAND), set(held.RELEASE_STEPS["8w"].data))

    def test_every_steps_code_is_there(self):
        from bake.shared import manifest
        for tag, code in recipe.RELEASE_STEPS.items():
            if code.entry:
                self.assertIsNotNone(manifest.module_file(code.entry), (tag, code.entry))
            for rel in code.godot + code.files:
                self.assertTrue(os.path.isfile(os.path.join(ROOT, rel)), (tag, rel))
            for row in code.rows:
                self.assertIn(row, manifest.STEP_CODE, (tag, row))


STUB_TAGS = tuple(recipe.RELEASE_STEPS)
JUDGES = {"3y": "rooms", "7y": "land", "7sy": "sides", "7ky": "caves", "8y": "pieces", "10": "release"}
STUB_MODULES = {**dict.fromkeys(JUDGES, "bake.tools.verify"), "7": "bake.edge_land.answered_sides", "6e": "bake.edge_land.transform_edge_land", "6w": "bake.ways.land_ways", "6c": "bake.cave_shell.shell_members", "7p": "bake.paint.paint_stage",
                "7v": "bake.ways.gate_pieces", "7c": "bake.surface.cover_stage", "7s": "bake.side_pieces.side_pieces", "7k": "bake.cave_shell.step", "8s": "bake.ways.seat_pieces", "8w": "bake.ways.way_export", "8": "bake.layout.transform_layout", "8p": "bake.people_floor",
                "8x": "bake.layout.transform_layout", "8o": "bake.ground_owners.ground_owners", "8i": "bake.land_inputs.land_inputs", "8g": "bake.far.far_rasters", "8f": "bake.far.far_levels", "8n": "bake.far.land_place", "8t": "bake.room_tiles.produce", "8tp": "bake.room_tiles.packed", "8te": "bake.room_tiles.export", "8r": "bake.wall_facts.produce", "8u": "bake.floor_pictures.produce", "8ue": "bake.floor_pictures.export", "8c": "bake.side_chunks.produce", "8ce": "bake.side_chunks.export", "8m": "bake.rooms.map_table", "9": "bake.bake_inputs", "11": "bake.place"}
STUB = """import os, sys
def step(name):
    if "--machine" in sys.argv or "commits" in sys.argv:
        sys.exit(0)
    with open(os.environ["STUB_TRACE"], "a") as handle:
        handle.write(name + "\\n")
    sys.exit(1 if name == os.environ.get("STUB_FAIL") else 0)
"""
STUB_RECIPE = """import sys
from collections import namedtuple
Code = namedtuple("Code", %r, defaults=%r)
MODULES = %r
TRANSFORMERS = {}
OUTSIDE = ("11", "12")
RELEASE_STEPS = {tag: Code(entry="" if tag in OUTSIDE else MODULES.get(tag, "bake.s_" + tag), always="a stub" if tag in OUTSIDE else "") for tag in %r if tag != "12"}
RELEASE_STEPS = {tag: RELEASE_STEPS.get(tag, Code(files=("tools/store.sh",), always="a stub")) for tag in %r}
def value(name):
    return [w.split("=", 1)[1] for w in sys.argv if w.startswith(name + "=")][0]
if __name__ == "__main__":
    what = sys.argv[1]
    if what == "inputs":
        for tag in ("2", "2p", "3l", "3", "3r"):
            print("%%s\\tinput %%s\\tpython3 -m bake.s_%%s" %% (tag, tag, tag))
    elif what == "heights":
        print("\\n".join(["python3", "-m", "bake.s_5h", "--out=" + value("--out")]))
    elif what == "command":
        print("\\n".join(["python3", "-m", "bake.s_5", "--out=" + value("--out")]))
""" % (recipe.Code._fields, tuple(recipe.Code()), STUB_MODULES, STUB_TAGS, STUB_TAGS)


class StubRelease(unittest.TestCase):
    """release.sh --run in a stub project: the real release.sh, step_folders.py, manifest.py and paths.py; every step a stub module that
    writes its tag to STUB_TRACE and fails when its tag is STUB_FAIL."""

    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.build(tmp.name)

    def at(self, tmp):
        self.tmp = tmp
        self.project = os.path.join(self.tmp, "project")
        self.scratch = os.path.join(self.tmp, "scratch")
        self.storage = os.path.join(self.tmp, "storage")
        self.trace = os.path.join(self.tmp, "trace.txt")

    def build(self, tmp):
        self.at(tmp)
        real = ("bake/release.sh", "bake/step_asks.py", "bake/step_folders.py", "bake/step_schedule.py", "bake/steps_beside.py", "bake/shared/write_claims.py", "bake/shared/__init__.py", "bake/shared/fault.py", "bake/shared/reads.py", "bake/shared/store.py", "bake/shared/step_record.py", "bake/shared/manifest.py", "bake/shared/paths.py", "bake/shared/common.py", "bake/shared/dirty.py",
                "bake/shared/vocab.py", "bake/shared/code_ran.py", "bake/shared/call_cache.py", "bake/shared/step_rows.py", "bake/shared/godot_bytes.py", "bake/shared/godot_variant.py", "bake/shared/found_layer.py", "bake/shared/data_sums.py", "bake/shared/keyed_table.py", "bake/shared/overlay_defaults.py", "bake/shared/pool_size.py", "bake/shared/found_facts.json", "bake/folders.json")
        files = {name: Path(ROOT, name).read_text() for name in real}
        files.update({"data/vocab/" + name: Path(ROOT, "data/vocab", name).read_text() for name in os.listdir(os.path.join(ROOT, "data/vocab"))})
        from bake.shared import manifest
        files.update({rel: Path(ROOT, rel).read_text() for row in manifest.STEP_CODE.values() for rel in row.godot if rel.endswith((".gdshader", ".gdshaderinc"))})
        files.update({
            "map.conf": "MUME_MAP=data/map\n",
            "data/map/map.txt": "",
            "tools/lib/machine.sh": Path(ROOT, "tools/lib/machine.sh").read_text(),
            "tools/machine.sh": "source tools/lib/machine.sh\nNICE=0\n[[ \"${1:-}\" != --export ]] || echo \"SCRATCH=$SCRATCH\"\n",
            "tools/godot_slot.sh": "#!/usr/bin/env bash\nexit 1\n",
            "tools/store.sh": "#!/usr/bin/env bash\necho 12 >> \"$STUB_TRACE\"\n",
            "tools/store_paths.py": "import sys\nprint(%r if sys.argv[1] == 'storage' else %r)\n" % (self.storage, os.path.join(self.tmp, "git")),
            "tools/store_check.py": "",
            "tools/preflight.py": "",
            "tools/entrance_report.py": "",
            "bake/__init__.py": "",
            "bake/tools/__init__.py": "",
            "bake/room_tiles/__init__.py": "",
            "bake/floor_pictures/__init__.py": "",
            "bake/bake_store_driver.py": "import os, sys\nwork = next((word[7:] for word in sys.argv if word.startswith('--work=')), '')\n"
                                         "if sys.argv[1] == 'begin':\n    os.makedirs(work + '/.store', exist_ok=True)\n"
                                         "    open(work + '/.store/begin.json', 'w').write('{}')\n",
            "bake/layout_py/found_fresh.py": "",
            "bake/stub.py": STUB,
            "bake/recipe.py": STUB_RECIPE,
            "bake/look_ahead.py": "import os, sys\nwith open(os.environ['STUB_TRACE'] + '.look', 'a') as handle:\n    handle.write(' '.join(sys.argv[1:]) + '\\n')\n",
        })
        for tag in STUB_TAGS:
            module = STUB_MODULES.get(tag, "bake.s_" + tag)
            if tag not in ("12", "1", "1s", "8x"):
                files[module.replace(".", "/") + ".py"] = "import sys\nfrom bake.stub import step\nstep(%r if len(sys.argv) < 2 or sys.argv[1] != 'export' else '8x')\n" % tag
        files["bake/ways/land_ways.py"] = "from bake.stub import step\nstep('6w')\n"
        files["bake/tools/verify.py"] = "import sys\nfrom bake.stub import step\nstages = %r\nstep([stages[word] for word in sys.argv if word in stages][0])\n" % {
            "--stage=" + stage: tag for tag, stage in JUDGES.items()}
        files["bake/ways/way_export.py"] = "import sys\nfrom bake.stub import step\nstep('8w')\n"
        for name, text in files.items():
            path = os.path.join(self.project, name)
            os.makedirs(os.path.dirname(path), exist_ok=True)
            with open(path, "w") as handle:
                handle.write(text)
        for name in ("bake/release.sh", "tools/godot_slot.sh", "tools/store.sh"):
            os.chmod(os.path.join(self.project, name), 0o755)
        os.makedirs(self.scratch)

    def release(self, *more, fail=None):
        env = {**os.environ, "SCRATCH": self.scratch, "BAKE_LOCK": os.path.join(self.tmp, "bake.lock"), "MUME_STORAGE": self.storage,
               "STUB_TRACE": self.trace}
        for name in ("BAKE_LOCK_HELD", "LANDING_QUEUE_HELD", "STUB_FAIL", "MUME_BAKE_STORE", "WORKTREE_READY_SKIP"):
            env.pop(name, None)
        if fail:
            env["STUB_FAIL"] = fail
        if os.path.exists(self.trace):
            os.remove(self.trace)
        return subprocess.run(["bash", os.path.join(self.project, "bake/release.sh"), "--run", *more],
                              capture_output=True, text=True, env=env, timeout=120)

    def looked(self):
        path = self.trace + ".look"
        return Path(path).read_text().splitlines() if os.path.exists(path) else []

    def traced(self):
        if not os.path.exists(self.trace):
            return []
        with open(self.trace) as handle:
            return handle.read().split()

    def kept(self):
        root = os.path.join(self.scratch, "bake-failed")
        return [os.path.join(root, name) for name in sorted(os.listdir(root))] if os.path.isdir(root) else []

    def failed(self, folder):
        with open(os.path.join(folder, "failed.json")) as handle:
            return json.load(handle)

    def scratch_left(self):
        return [n for n in os.listdir(self.scratch) if n.startswith("release-bake.")]


class ReleaseLookAhead(StubRelease):
    """BAKE.173: a red step ends the bake as ever; then, and only then, a look-ahead starts on the kept run, and the next bake stops it first."""

    def test_a_red_step_starts_one_and_every_bake_stops_the_last_first(self):
        done = self.release(fail="2")
        self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
        self.assertEqual(self.looked(), ["stop", "start --kept=%s --tag=2 --map=data/map" % self.kept()[0]])
        self.assertNotIn("2p", self.traced(), "the bake itself went on past the red step")

    def test_a_trial_starts_none(self):
        self.assertEqual(self.release("--out=" + os.path.join(self.tmp, "trial"), fail="2").returncode, 1)
        self.assertEqual(self.looked(), ["stop"])

    def test_the_look_aheads_own_switch_is_refused(self):
        with mock.patch.dict(os.environ, {"BAKE_LOOK_AHEAD": "/nowhere"}):
            done = self.release()
        self.assertEqual(done.returncode, 5, done.stdout + done.stderr)
        self.assertIn("BAKE_LOOK_AHEAD", done.stderr)
        self.assertEqual(self.looked(), [])


class ReleaseScratchAndLogs(StubRelease):
    """A dead run's scratch folder goes before the run starts, and every step's log is kept under <storage>/bake-logs by the run's
    stamp, the newest five folders."""

    @classmethod
    def setUpClass(cls):
        cls.shared_tmp = tempfile.mkdtemp()
        cls.addClassCleanup(shutil.rmtree, cls.shared_tmp, True)
        runner = cls("test_a_dead_runs_scratch_is_removed_and_none_is_left")
        runner.build(cls.shared_tmp)
        os.makedirs(os.path.join(runner.scratch, "release-bake.dead01", "runs"))
        logs = os.path.join(runner.storage, "bake-logs")
        for day in range(1, 7):
            old = os.path.join(logs, "2026010%d-000000-world" % day)
            os.makedirs(old)
            os.utime(old, (day * 1000, day * 1000))
        cls.shared_done = runner.release(fail="3")
        cls.shared_scratch = runner.scratch
        cls.shared_storage = runner.storage

    def test_unready_checkout_stops_before_steps_after_one_setup_and_recheck(self):
        setup = Path(self.project, "tools/worktree_setup.sh")
        setup.write_text('#!/usr/bin/env bash\necho "${1:-setup}" >> "$STUB_TRACE"\necho "missing models"\nexit 3\n')
        setup.chmod(0o755)
        done = self.release()
        self.assertEqual(done.returncode, 5, done.stdout + done.stderr)
        self.assertIn("missing models", done.stderr)
        self.assertEqual(self.traced(), ["--check", "setup", "--check"])

    def test_a_step_that_failed_after_its_job_got_no_slot_is_75_and_its_run_goes_on_with_a_resume(self):
        slot = Path(self.project, "tools/godot_slot.sh")
        slot.write_text('#!/usr/bin/env bash\n[[ "$1" == --refusal=* && -e "$0.refused" ]] || exit 1\n'
                        'printf "tests/x.gd\\tit needs 7.5 GB, 5.8 available\\n"\n')
        done = self.release(fail="2")
        self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
        self.assertNotIn("NO SLOT", done.stderr)
        Path(str(slot) + ".refused").touch()
        done = self.release(fail="2")
        self.assertEqual(done.returncode, 75, done.stdout + done.stderr)
        self.assertIn("NO SLOT for step 2: it needs 7.5 GB, 5.8 available", done.stderr)
        kept = next(folder for folder in self.kept() if f"--resume={folder}" in done.stderr)
        self.assertEqual(self.failed(kept)["tag"], "2")
        Path(str(slot) + ".refused").unlink()
        done = self.release(f"--resume={kept}", fail="2p")
        self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
        self.assertEqual(self.traced(), ["2", "2p"])

    def test_a_machine_that_draws_no_far_tiles_is_refused_before_any_step(self):
        with open(os.path.join(self.project, "bake/far/far_levels.py"), "w") as handle:
            handle.write("raise SystemExit('far levels: this machine draws no far tiles (machine.conf FAR_TILES=on)')\n")
        done = self.release()
        self.assertEqual(done.returncode, 5, done.stdout + done.stderr)
        self.assertEqual(len(done.stderr.strip().splitlines()), 1, done.stderr)
        self.assertIn("FAR_TILES", done.stderr)
        self.assertFalse(os.path.exists(os.path.join(self.storage, "bake-logs")))

    def test_a_dead_runs_scratch_is_removed_and_none_is_left(self):
        self.assertEqual(self.shared_done.returncode, 1, self.shared_done.stdout + self.shared_done.stderr)
        self.assertEqual([n for n in os.listdir(self.shared_scratch) if n.startswith("release-bake.")], [])

    def test_every_steps_log_is_kept_after_a_failed_step(self):
        self.assertEqual(self.shared_done.returncode, 1, self.shared_done.stdout + self.shared_done.stderr)
        logs = os.path.join(self.shared_storage, "bake-logs")
        newest = max(os.listdir(logs), key=lambda name: os.path.getmtime(os.path.join(logs, name)))
        self.assertTrue(newest.endswith("-world"), newest)
        self.assertEqual(sorted(os.listdir(os.path.join(logs, newest))), ["step2.log", "step2p.log", "step3.log", "step3l.log"])
        self.assertIn(os.path.join(logs, newest), self.shared_done.stderr)

    def test_the_newest_five_log_folders_stay(self):
        logs = os.path.join(self.shared_storage, "bake-logs")
        kept = sorted(os.listdir(logs))
        self.assertEqual(len(kept), 5)
        self.assertNotIn("20260101-000000-world", kept)
        self.assertNotIn("20260102-000000-world", kept)


class ReleaseResume(StubRelease):
    """A failed release keeps its folder with failed.json and never places or pushes; --resume runs again only the steps whose done.json does
    not hold (bake/step_folders.py); a run that ends well keeps its folder in bake-kept and names it in the kept record; --from=TAG
    removes that step's folder and every later one first; --manual takes the steps before TAG."""

    @classmethod
    def setUpClass(cls):
        cls.place = tempfile.mkdtemp()
        cls.template = tempfile.mkdtemp()
        cls.addClassCleanup(shutil.rmtree, cls.place, True)
        cls.addClassCleanup(shutil.rmtree, cls.template, True)
        first = cls("test_no_place_or_push_from_a_failed_run")
        first.build(cls.place)
        cls.first = first.release("--kept-record=" + os.path.join(cls.place, "bake-kept"), fail="3l")
        shutil.rmtree(cls.template)
        shutil.copytree(cls.place, cls.template, symlinks=True)

    def setUp(self):
        shutil.rmtree(self.place)
        shutil.copytree(self.template, self.place, symlinks=True)
        self.at(self.place)

    def fail_at_3l(self):
        record = os.path.join(self.tmp, "bake-kept")
        done = self.first
        self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
        kept = self.kept()
        self.assertEqual(len(kept), 1, done.stderr)
        with open(record) as handle:
            self.assertEqual(handle.read().strip(), kept[0])
        return kept[0], record

    def test_a_failing_step_keeps_its_folder_and_writes_failed_json(self):
        folder, _ = self.fail_at_3l()
        self.assertEqual(self.scratch_left(), [])
        failed = self.failed(folder)
        self.assertEqual(failed["tag"], "3l")
        self.assertEqual(failed["argv"], ["--run", "--kept-record=" + os.path.join(self.tmp, "bake-kept")])
        self.assertTrue(os.path.isfile(os.path.join(folder, "2p", "done.json")) and os.path.isfile(os.path.join(folder, "3l", "step.log")))
        self.assertFalse(os.path.exists(os.path.join(folder, "3l", "done.json")))

    def test_no_place_or_push_from_a_failed_run(self):
        self.fail_at_3l()
        self.assertNotIn("11", self.traced())
        self.assertNotIn("12", self.traced())

    def test_resume_runs_from_the_failed_step_and_success_keeps_the_folder_in_bake_kept(self):
        folder, record = self.fail_at_3l()
        if os.path.exists(self.trace + ".look"):
            os.remove(self.trace + ".look")
        done = self.release("--resume=" + folder, "--kept-record=" + record)
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        order = [tag for tag in recipe.RELEASE_STEPS if tag not in ("1", "1s", "1m", "1r", "1t", "props")]
        self.assertEqual(self.traced(), order[order.index("3l"):])
        self.assertEqual(self.looked(), ["stop"])
        self.assertFalse(os.path.exists(folder))
        self.assertEqual(self.scratch_left(), [])
        self.assertEqual(self.kept(), [])
        kept = os.listdir(os.path.join(self.scratch, "bake-kept"))
        self.assertEqual(len(kept), 1)
        with open(record) as handle:
            self.assertEqual(handle.read().strip(), os.path.join(self.scratch, "bake-kept", kept[0]))

    def test_resume_from_an_earlier_step(self):
        folder, _ = self.fail_at_3l()
        done = self.release("--resume=" + folder, "--from=2p", fail="3")
        self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
        self.assertEqual(self.traced(), ["2p", "3l", "3"])

    def test_a_red_verify_stops_the_bake_at_its_own_step(self):
        folder, _ = self.fail_at_3l()
        done = self.release("--resume=" + folder, fail="3y")
        self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
        self.assertEqual(self.failed(folder)["tag"], "3y")
        self.assertEqual(self.traced(), ["3l", "3", "3r", "3y"])

    def test_a_resume_that_fails_again_updates_failed_json_in_place(self):
        folder, _ = self.fail_at_3l()
        done = self.release("--resume=" + folder, fail="3")
        self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
        self.assertEqual(self.kept(), [folder])
        self.assertEqual(self.failed(folder)["tag"], "3")
        self.assertEqual(self.traced(), ["3l", "3"])

    def refuse_before_the_first_step(self):
        with open(os.path.join(self.project, "bake/layout_py/found_fresh.py"), "w") as handle:
            handle.write("raise SystemExit('found_fresh: made from other inputs')\n")

    def test_a_bake_refused_before_its_first_step_is_not_kept_and_the_record_still_names_the_run_before(self):
        folder, record = self.fail_at_3l()
        self.refuse_before_the_first_step()
        done = self.release("--kept-record=" + record)
        self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
        self.assertEqual(self.traced(), [])
        self.assertEqual((self.kept(), self.scratch_left()), ([folder], []), done.stderr)
        with open(record) as handle:
            self.assertEqual(handle.read().strip(), folder)
        self.assertIn("holds nothing and is not kept", done.stderr)

    def test_a_resume_refused_before_its_first_step_leaves_the_failed_run_as_it_was(self):
        folder, record = self.fail_at_3l()
        before = self.failed(folder)
        started = len(self.looked())
        self.refuse_before_the_first_step()
        done = self.release("--resume=" + folder, "--kept-record=" + record)
        self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
        self.assertEqual((self.kept(), self.failed(folder)), ([folder], before))
        self.assertEqual(self.looked()[started:], ["stop"], "a look-ahead has no failed step to start behind")
        self.assertIn("--resume=" + folder, done.stderr)
        self.assertNotIn("the failed run is kept in", done.stderr)

    def test_a_finished_run_whose_restart_is_refused_stays_the_kept_good_run(self):
        folder, record = self.fail_at_3l()
        self.assertEqual(self.release("--resume=" + folder, "--kept-record=" + record).returncode, 0)
        good = Path(record).read_text()
        self.refuse_before_the_first_step()
        done = self.release("--resume=" + good.strip(), "--from=8", "--kept-record=" + record)
        self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
        self.assertTrue(os.path.isdir(good.strip()), done.stderr)
        self.assertEqual((self.kept(), Path(record).read_text()), ([], good))
        self.assertNotIn("the failed run is kept in", done.stderr)

    def test_a_bake_that_cannot_make_its_work_folder_ends_there_and_removes_nothing(self):
        folder, record = self.fail_at_3l()
        self.refuse_before_the_first_step()
        stubs = os.path.join(self.tmp, "stubs")
        os.makedirs(stubs)
        with open(os.path.join(stubs, "mktemp"), "w") as handle:
            handle.write('#!/usr/bin/env bash\n[[ "$*" != *release-bake.* ]] || exit 1\nexec /usr/bin/mktemp "$@"\n')
        os.chmod(os.path.join(stubs, "mktemp"), 0o755)
        with mock.patch.dict(os.environ, {"PATH": stubs + os.pathsep + os.environ["PATH"]}):
            done = self.release("--kept-record=" + record)
        self.assertTrue(os.path.isfile(os.path.join(self.project, "bake/release.sh")), done.stderr)
        self.assertEqual((done.returncode, self.kept()), (5, [folder]), done.stdout + done.stderr)
        self.assertIn("cannot make a work folder", done.stderr)

    def test_a_changed_early_file_runs_that_step_again(self):
        folder, _ = self.fail_at_3l()
        with open(os.path.join(self.project, "bake/s_2.py"), "a") as handle:
            handle.write("changed = 1\n")
        done = self.release("--resume=" + folder, fail="3")
        self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
        self.assertEqual(self.traced(), ["2", "3l", "3"])

    def test_manual_takes_the_steps_before_its_start_as_the_folder_holds_them(self):
        folder, _ = self.fail_at_3l()
        with open(os.path.join(self.project, "bake/s_2.py"), "a") as handle:
            handle.write("changed = 1\n")
        done = self.release("--resume=" + folder, "--from=3l", "--manual", fail="3")
        self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
        self.assertEqual(self.traced(), ["3l", "3"])
        self.assertIn("--manual", done.stdout)

    def test_manual_goes_with_from(self):
        folder, _ = self.fail_at_3l()
        done = self.release("--resume=" + folder, "--manual")
        self.assertEqual(done.returncode, 5, done.stdout + done.stderr)



class Tiers(unittest.TestCase):
    steps = dict(arda="/a")
    paths = dict(steps, workers=8, dump="/d/inputs.pkl")

    def test_baseline_tiers_keep_their_flags(self):
        fast = recipe.command("baseline-fast", MAP, "/o", **self.paths)
        full = recipe.command("baseline-full", MAP, "/o", **self.paths)
        self.assertEqual(fast[fast.index("--surface") + 1], "quick")
        self.assertIn("--surface-dump", fast)
        self.assertEqual(full[full.index("--surface") + 1], "release")
        self.assertIn("--planes-faces=all", full)
        self.assertNotIn("--tile-pieces", full)

    def test_the_baseline_solves_the_heights_with_the_releases_own_command_first(self):
        with tempfile.TemporaryDirectory() as tmp:
            inputs, asked, stub, out = (os.path.join(tmp, name) for name in ("inputs-frozen", "asked.txt", "bin/python3", "out"))
            os.makedirs(inputs)
            os.makedirs(os.path.dirname(stub))
            for name, text in (("map.xml", ""), ("SHA256SUMS", ""), ("pieces.sqlite", ""), ("arda.path", "/a\n")):
                Path(inputs, name).write_text(text)
            Path(stub).write_text('#!/usr/bin/env bash\ncase "$*" in\n  "-m %s "*|"-m %s "*) echo "$*" >> "%s" ;;\n  *) exec "%s" "$@" ;;\nesac\n'
                                  % (recipe.HEIGHTS_BAKE, recipe.WORLD_BAKE, asked, sys.executable))
            os.chmod(stub, 0o755)
            for tier in ("fast", "full"):
                done = subprocess.run(["bash", os.path.join(ROOT, "bake/baseline.sh"), "run", tier, os.path.join(out, tier)], cwd=ROOT, capture_output=True, text=True,
                                      env={**os.environ, "PATH": os.path.dirname(stub) + os.pathsep + os.environ["PATH"], "MUME_BAKE_BASELINE": tmp,
                                           "MUME_BAKE_INPUTS": "frozen"})
                self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
                world, frozen = os.path.join(out, tier, "world"), os.path.join(inputs, "map.xml")
                heights, land = Path(asked).read_text().splitlines()[-2:]
                self.assertEqual(heights.split(), recipe.heights_command(frozen, world, "/a")[1:])
                self.assertEqual(land.split(), recipe.command("baseline-" + tier, frozen, world, arda="/a", workers=8, dump=os.path.join(out, tier, "inputs.pkl"))[1:])

    def test_no_tier_hands_the_bake_a_step_file_it_reads_from_the_store(self):
        for tier in recipe.TIERS:
            argv = recipe.command(tier, MAP, "/o", **self.paths)
            for flag in ("--people", "--front-stairs", "--edges"):
                self.assertNotIn(flag, argv, (tier, flag))
        for tag in ("5", "6e", "6w", "8s", "8"):
            reads = recipe.RELEASE_STEPS[tag].reads
            self.assertIn(("store", "people"), reads, tag)
            self.assertIn(("store", "layout_stair"), reads, tag)
            self.assertNotIn(("2p", "people.json"), reads, tag)
            self.assertNotIn(("3l", "front_stairs.json"), reads, tag)

    def test_an_unknown_tier_is_refused(self):
        with self.assertRaises(ValueError):
            recipe.command("nope", MAP, "/o")

    def test_step_8_and_6e_use_manifest_rows_and_overlay_sky_edit_moves_step_8_data_key(self):
        from bake import step_folders
        from bake.shared import manifest
        self.assertIn("layout", recipe.RELEASE_STEPS["8"].rows)
        self.assertIn("edge_land", recipe.RELEASE_STEPS["6e"].rows)
        overlay_rel = next(rel for rel in manifest.step_row("layout").data if rel.startswith("data/overlays/") and rel.endswith("_hand.json"))
        with tempfile.TemporaryDirectory() as tmp:
            full = Path(tmp, overlay_rel)
            full.parent.mkdir(parents=True, exist_ok=True)
            full.write_text('{"rooms": {"mume:1": {"sky": "open"}}}\n', encoding="utf-8")
            with mock.patch.object(manifest, "PROJECT", tmp):
                self.assertNotIn(overlay_rel, step_folders.static_sums("8"))
                before = step_folders.static_data("8")
                full.write_text('{"rooms": {"mume:1": {"sky": "indoor"}}}\n', encoding="utf-8")
                after = step_folders.static_data("8")
        self.assertNotEqual(before[overlay_rel], after[overlay_rel])


class OneResolver(unittest.TestCase):
    def test_arda_prefers_the_store_checkout(self):
        with tempfile.TemporaryDirectory() as tmp:
            store = os.path.join(tmp, "store")
            with mock.patch.object(store_paths, "store_repo", return_value=store), \
                    mock.patch.object(store_paths, "arda_pulled", return_value=os.path.join(tmp, "pulled")):
                self.assertEqual(store_paths.arda(), os.path.join(store, "arda"), "nothing there: the store's path")
                for folder in ("pulled", "store/arda"):
                    for sub in store_paths.ARDA_SUBFOLDERS:
                        os.makedirs(os.path.join(tmp, folder, sub))
                self.assertEqual(store_paths.arda(), os.path.join(store, "arda"))
                for sub in store_paths.ARDA_SUBFOLDERS:
                    os.rmdir(os.path.join(store, "arda", sub))
                self.assertEqual(store_paths.arda(), os.path.join(tmp, "pulled"), "the store holds none: where pull copies them")

    def test_the_scripts_do_not_find_the_arda_or_beside_themselves(self):
        for name in ("bake/release.sh", "bake/baseline.sh", "map.conf"):
            with open(os.path.join(ROOT, name), encoding="utf-8") as handle:
                text = handle.read()
            for needle in ("default_root", "git-common-dir"):
                self.assertNotIn(needle, text, "%s: %s belongs to store_paths.py" % (name, needle))

    def test_the_shell_asks_the_same_answers(self):
        for word, expected in (("arda", store_paths.arda()), ("beside", store_paths.beside_checkout()), ("map", store_paths.map_path())):
            got = subprocess.run([sys.executable, os.path.join(ROOT, "tools/store_paths.py"), word], capture_output=True, text=True, check=True)
            self.assertEqual(got.stdout.strip(), expected)


if __name__ == "__main__":
    unittest.main()
