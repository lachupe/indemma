"""One recipe in code (BAKE.7): release.sh's dry run prints what bake/recipe.py returns, the baseline and the quick world
take their commands from it, and the Arda inputs have one resolver (store_paths.arda())."""
# reads: world
import json
import os
import re
import shlex
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
sys.path.insert(0, os.path.join(ROOT, "bake"))
import recipe  # noqa: E402
from bake.shared import paths as store_paths  # noqa: E402

MAP = "/nowhere/map.xml"


def dry_run():
    """{step number: argv} of `release.sh --dry-run --no-found` (the line after each step's title, words as bash quoted them; of a number
    with more than one command, the first), {step number: [argv, ...]} of every command, and the tags of the steps run, in order."""
    done = subprocess.run(["bash", os.path.join(ROOT, "bake/release.sh"), "--dry-run", "--no-found", "--no-push", "--map=" + MAP],
                          cwd=ROOT, capture_output=True, text=True, check=True)
    steps, every, tags, number, tag = {}, {}, [], None, None
    for line in done.stdout.splitlines():
        if line.startswith("["):
            tag = line[1:line.index("]")]
            number = int(re.match(r"\d+", tag).group(0))
        elif line.startswith("    nice -n"):
            steps.setdefault(number, shlex.split(line)[3:])
            every.setdefault(number, []).append(shlex.split(line)[3:])
            tags.append(tag)
    return steps, every, tags


def after(words, first):
    return words[words.index(first):]


class ReleaseDryRun(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.steps, cls.every, cls.tags = dry_run()

    def paths(self):
        inputs = [word for word in self.steps[4] if word.startswith("--facts=")][0].split("=", 1)[1].rsplit("/", 1)[0]
        return os.path.dirname(inputs), inputs

    def recipe_of(self, tier, out, **more):
        work, inputs = self.paths()
        return recipe.command(tier, MAP, out, arda=store_paths.arda(), settle=inputs + "/settle_input.json", census=inputs + "/census_storyoff.json",
                              edges=inputs + "/edges.json.gz", readings=inputs + "/reading_facts.json",
                              people=recipe.people_file(inputs),
                              front_stairs=recipe.front_stairs_file(inputs), rooms=recipe.rooms_file(inputs), **more)

    def test_stage_one_and_two_are_the_recipes(self):
        work, inputs = self.paths()
        self.assertEqual(after(self.steps[5], "python3"), self.recipe_of("release-land", work + "/land"))
        two = self.recipe_of("release-world", work + "/world", ledges=inputs + "/ledges.json", snapshot_run=work + "/runs/<stage 1's run>",
                             ways=inputs + "/ways.json.gz", edge_land=inputs + "/edges_land.json.gz", shell_rooms=inputs + "/shell_rooms.json")
        self.assertEqual(after(self.steps[7], "python3"), two)
        self.assertEqual(self.steps[7][:2], ["env", "MUME_BAKE_RUNS=" + work + "/runs"])

    def test_release_writes_only_its_folder(self):
        work, _inputs = self.paths()
        world = os.path.realpath(os.path.join(ROOT, "data", "world"))
        place = max(self.every)
        for number, commands in self.every.items():
            for words in commands:
                if words[:3] == ["python3", "-m", "bake.place"]:
                    place = number
                    self.assertEqual(words[3], work + "/world")
                    self.assertEqual(os.path.realpath(os.path.join(ROOT, words[4])), world)
        for number, commands in self.every.items():
            if number >= place:
                continue
            for words in commands:
                for at, word in enumerate(words):
                    value = word.split("=", 1)[1] if "=" in word else word
                    path = os.path.realpath(os.path.join(ROOT, value)) if "/" in value else ""
                    self.assertFalse(path == world or path.startswith(world + os.sep), (number, words))
        writers = {"tools/world_bake.py": "--out", "bake.facts.transform_facts": "--out=", "bake.layout.transform_layout": "--world="}
        for number, commands in self.every.items():
            for words in commands:
                for script, flag in writers.items():
                    if script not in words:
                        continue
                    named = [words[at + 1] for at, w in enumerate(words) if w == flag] if not flag.endswith("=") else \
                        [w.split("=", 1)[1] for w in words if w.startswith(flag)]
                    self.assertTrue(named and named[0].startswith(work + "/"), (number, words))

    def test_the_inputs_are_the_recipes(self):
        work, inputs = self.paths()
        made = recipe.inputs(MAP, inputs, inputs + "/reading_facts.json")
        self.assertEqual(len(made), 6)
        for argv in [argv for _, _, argv in made]:
            self.assertTrue(any(argv in [[w for w in after(words, argv[0]) if w != "--no-ingest"] for words in commands if argv[0] in words] for commands in self.every.values()))
        by = {title.split(":")[0]: argv for _, title, argv in made}
        self.assertEqual(by["people"][:3], ["python3", "-m", "bake.people.transform_people"])
        self.assertEqual(by["reading facts"][:3], ["python3", "-m", "bake.facts.transform_facts"])
        self.assertIn("--out=%s" % recipe.people_file(inputs), by["people"])
        self.assertNotIn("--people=%s" % recipe.people_file(inputs), by["edges"])
        self.assertIn("--people=%s" % recipe.people_file(inputs), by["bake facts"])
        self.assertEqual(by["rooms layout"][:3], ["python3", "-m", "bake.layout_rooms.transform_layout_rooms"])
        self.assertEqual(by["rooms"][:3], ["python3", "-m", "bake.rooms.transform_rooms"])
        godot = by["bake facts"]
        self.assertTrue(all(word in godot for word in ("tools/found.gd", "bake-input", "--facts=%s/settle_input.json" % inputs, "--census=%s/census_storyoff.json" % inputs)))
        self.assertNotIn("bake.edge_land.side_banks", [w for words in self.every[6] for w in words])
        self.assertEqual(self.every[6][0], ["python3", "-m", "bake.edge_land.transform_edge_land", "--map=" + MAP, "--land=" + work + "/land",
                                            "--stage=land", "--out=" + inputs + "/edges_land.json.gz"])
        self.assertNotIn("env", godot)
        ways = [words for words in self.every[6] if "bake.ways.land_ways" in words]
        self.assertEqual(ways, [["python3", "-m", "bake.ways.land_ways", "--map=" + MAP, "--land=" + work + "/land", "--out=" + inputs + "/.ways.json.gz",
                                 "--shell=" + inputs + "/shell_rooms.json", "--edges=" + inputs + "/edges_land.json.gz",
                                 "--people=" + recipe.people_file(inputs), "--ledges=" + inputs + "/ledges.json"]])


    def test_the_layout_runs_before_the_edges_and_the_edges_before_the_rooms(self):
        _, inputs = self.paths()
        order = [title.split(":")[0] for _, title, _ in recipe.inputs(MAP, inputs, inputs + "/reading_facts.json")]
        self.assertLess(order.index("people"), order.index("rooms layout"))
        self.assertLess(order.index("rooms layout"), order.index("edges"))
        self.assertLess(order.index("edges"), order.index("rooms"))
        self.assertLess(order.index("rooms"), order.index("bake facts"))

    def test_every_step_runs_under_its_tag_in_the_tables_order(self):
        self.assertEqual(self.tags, [tag for tag in recipe.RELEASE_STEPS if tag not in ("1", "1s", "12")])
        self.assertEqual([tag for tag, _, _ in recipe.inputs(MAP, "/w")], [tag for tag in recipe.RELEASE_STEPS if tag in self.tags[:6]])

    def test_every_steps_code_is_there(self):
        from bake.shared import manifest
        for tag, code in recipe.RELEASE_STEPS.items():
            for entry in code.python:
                self.assertIsNotNone(manifest.module_file(entry), (tag, entry))
            for rel in code.godot + code.files:
                self.assertTrue(os.path.isfile(os.path.join(ROOT, rel)), (tag, rel))
            for row in code.rows:
                self.assertIn(row, manifest.STEP_CODE, (tag, row))


STUB_TAGS = ("1", "1s", "2", "2p", "3l", "3", "3r", "4", "5", "6e", "6c", "6w", "6m", "7", "8s", "8w", "8", "8o", "8i", "8x", "8f", "8t", "9", "10", "11", "12")
STUB_MODULES = {"6e": "bake.edge_land.transform_edge_land", "6w": "bake.ways.land_ways", "6c": "bake.cave_shell.shell_members", "8s": "bake.ways.seat_pieces", "8w": "bake.ways.way_export", "8": "bake.layout.transform_layout",
                "8x": "bake.layout.transform_layout", "8o": "bake.ground_owners.ground_owners", "8i": "bake.land_inputs.land_inputs", "8f": "bake.far.far_levels", "8t": "bake.room_tiles.step", "9": "bake.s_7", "10": "bake.tools.verify", "11": "bake.place"}
STUB = """import os, sys
def step(name):
    if "--machine" in sys.argv:
        sys.exit(0)
    if name == "7" and "--manifest-only" in sys.argv:
        name = "9"
    with open(os.environ["STUB_TRACE"], "a") as handle:
        handle.write(name + "\\n")
    for word in sys.argv[1:]:
        if word.startswith("--touch="):
            open(word.split("=", 1)[1], "w").close()
    if name == "5":
        out = [w.split("=", 1)[1] for w in sys.argv if w.startswith("--out=")][0]
        os.makedirs(out, exist_ok=True)
        for file in ("world.json", "heights.json", "height_fine.bin", "surface.json"):
            with open(os.path.join(out, file), "w") as handle:
                handle.write("x")
        run = os.path.join(os.environ["MUME_BAKE_RUNS"], "r1")
        os.makedirs(run, exist_ok=True)
        print("  snapshot run: %s" % run)
    sys.exit(1 if name == os.environ.get("STUB_FAIL") else 0)
"""
STUB_RECIPE = """import sys
from typing import NamedTuple
class Code(NamedTuple):
    python: tuple = ()
    godot: tuple = ()
    files: tuple = ()
    rows: tuple = ()
    entry: str = ""
    always: str = ""
MODULES = %r
RELEASE_STEPS = {tag: Code(python=(MODULES.get(tag, "bake.s_" + tag),), always="a stub") for tag in %r if tag not in ("6m", "12")}
RELEASE_STEPS = {tag: RELEASE_STEPS.get(tag, Code(files=("tools/store.sh",) if tag == "12" else (), always="a stub")) for tag in %r}
def value(name):
    return [w.split("=", 1)[1] for w in sys.argv if w.startswith(name + "=")][0]
if __name__ == "__main__":
    what = sys.argv[1]
    if what == "inputs":
        for tag in ("2", "2p", "3l", "3", "3r", "4"):
            print("%%s\\tinput %%s\\tpython3 -m bake.s_%%s" %% (tag, tag, tag))
    elif what == "command":
        print("\\n".join(["python3", "-m", "bake.s_5" if sys.argv[2] == "release-land" else "bake.s_7", "--out=" + value("--out")]))
    elif what == "seat":
        print("\\n".join(["python3", "-m", "bake.s_8s"]))
""" % (STUB_MODULES, STUB_TAGS, STUB_TAGS)


class StubRelease(unittest.TestCase):
    """release.sh --run in a stub project: the real release.sh, release_resume.py, manifest.py and paths.py; every step a stub module that
    writes its tag to STUB_TRACE and fails when its tag is STUB_FAIL."""

    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.tmp = tmp.name
        self.project = os.path.join(self.tmp, "project")
        self.scratch = os.path.join(self.tmp, "scratch")
        self.storage = os.path.join(self.tmp, "storage")
        self.trace = os.path.join(self.tmp, "trace.txt")
        real = ("bake/release.sh", "bake/release_resume.py", "bake/step_run.py", "bake/shared/__init__.py", "bake/shared/reads.py", "bake/shared/store.py", "bake/shared/step_keep.py", "bake/shared/step_record.py", "bake/shared/manifest.py", "bake/shared/paths.py", "bake/shared/common.py",
                "bake/shared/vocab.py", "bake/shared/code_ran.py", "bake/shared/step_rows.py", "bake/shared/godot_bytes.py", "bake/shared/godot_variant.py", "bake/folders.json")
        files = {name: Path(ROOT, name).read_text() for name in real}
        files.update({"data/vocab/" + name: Path(ROOT, "data/vocab", name).read_text() for name in os.listdir(os.path.join(ROOT, "data/vocab"))})
        from bake.shared import manifest
        files.update({rel: Path(ROOT, rel).read_text() for rel in manifest.shader_reach(manifest.FAR_PRODUCER)})
        files.update({
            "map.conf": "MUME_MAP=data/map\n",
            "data/map/map.txt": "",
            "tools/machine.sh": "NICE=0\n[[ \"${1:-}\" != --export ]] || echo \"SCRATCH=$SCRATCH\"\n",
            "tools/godot_slot.sh": "#!/usr/bin/env bash\nexit 1\n",
            "tools/store.sh": "#!/usr/bin/env bash\necho 12 >> \"$STUB_TRACE\"\n",
            "tools/store_paths.py": "import sys\nprint(%r if sys.argv[1] == 'storage' else '/nowhere')\n" % self.storage,
            "tools/store_check.py": "",
            "tools/preflight.py": "",
            "tools/entrance_report.py": "",
            "bake/__init__.py": "",
            "bake/tools/__init__.py": "",
            "bake/room_tiles/__init__.py": "",
            "bake/bake_store_driver.py": "",
            "bake/stub.py": STUB,
            "bake/recipe.py": STUB_RECIPE,
        })
        for tag in STUB_TAGS:
            module = STUB_MODULES.get(tag, "bake.s_" + tag)
            if tag not in ("9", "12", "6m", "1", "1s", "8x"):
                files[module.replace(".", "/") + ".py"] = "import sys\nfrom bake.stub import step\nstep(%r if len(sys.argv) < 2 or sys.argv[1] != 'export' else '8x')\n" % tag
        files["bake/ways/land_ways.py"] = "import sys\nsys.argv += ['--touch=' + w.split('=', 1)[1] for w in sys.argv if w.startswith('--out=')]\nfrom bake.stub import step\nstep('6w')\n"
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
        for name in ("BAKE_LOCK_HELD", "LANDING_QUEUE_HELD", "STUB_FAIL", "MUME_BAKE_STORE"):
            env.pop(name, None)
        if fail:
            env["STUB_FAIL"] = fail
        if os.path.exists(self.trace):
            os.remove(self.trace)
        return subprocess.run(["bash", os.path.join(self.project, "bake/release.sh"), "--run", "--no-found", *more],
                              capture_output=True, text=True, env=env, timeout=120)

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


class ReleaseScratchAndLogs(StubRelease):
    """A dead run's scratch folder goes before the run starts, and every step's log is kept under <storage>/bake-logs by the run's
    stamp, the newest five folders."""

    def test_a_machine_that_draws_no_far_tiles_is_refused_before_any_step(self):
        with open(os.path.join(self.project, "bake/far/far_levels.py"), "w") as handle:
            handle.write("raise SystemExit('far levels: this machine draws no far tiles (machine.conf FAR_TILES=on)')\n")
        done = self.release()
        self.assertEqual(done.returncode, 5, done.stdout + done.stderr)
        self.assertEqual(len(done.stderr.strip().splitlines()), 1, done.stderr)
        self.assertIn("FAR_TILES", done.stderr)
        self.assertFalse(os.path.exists(os.path.join(self.storage, "bake-logs")))

    def test_a_dead_runs_scratch_is_removed_and_none_is_left(self):
        dead = os.path.join(self.scratch, "release-bake.dead01")
        os.makedirs(os.path.join(dead, "runs"))
        done = self.release(fail="3")
        self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
        self.assertEqual(self.scratch_left(), [])

    def test_every_steps_log_is_kept_after_a_failed_step(self):
        done = self.release(fail="3")
        self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
        logs = os.path.join(self.storage, "bake-logs")
        kept = os.listdir(logs)
        self.assertEqual(len(kept), 1)
        self.assertTrue(kept[0].endswith("-world"), kept)
        self.assertEqual(sorted(os.listdir(os.path.join(logs, kept[0]))), ["step2.log", "step2p.log", "step3.log", "step3l.log"])
        self.assertIn(os.path.join(logs, kept[0]), done.stderr)

    def test_the_newest_five_log_folders_stay(self):
        logs = os.path.join(self.storage, "bake-logs")
        for day in range(1, 7):
            old = os.path.join(logs, "2026010%d-000000-world" % day)
            os.makedirs(old)
            os.utime(old, (day * 1000, day * 1000))
        self.release(fail="3")
        kept = sorted(os.listdir(logs))
        self.assertEqual(len(kept), 5)
        self.assertNotIn("20260101-000000-world", kept)
        self.assertNotIn("20260102-000000-world", kept)


class ReleaseResume(StubRelease):
    """A failed release keeps its folder with failed.json and never places or pushes; --resume runs only the steps from the failed one,
    and refuses when a step before its start ran other code or inputs than today's."""

    def fail_at_8o(self):
        record = os.path.join(self.tmp, "bake-kept")
        done = self.release("--kept-record=" + record, fail="8o")
        self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
        kept = self.kept()
        self.assertEqual(len(kept), 1, done.stderr)
        with open(record) as handle:
            self.assertEqual(handle.read().strip(), kept[0])
        return kept[0], record

    def test_a_failing_step_keeps_its_folder_and_writes_failed_json(self):
        folder, _ = self.fail_at_8o()
        self.assertEqual(self.scratch_left(), [])
        failed = self.failed(folder)
        self.assertEqual(failed["tag"], "8o")
        self.assertEqual(failed["done"], ["2", "2p", "3l", "3", "3r", "4", "5", "6e", "6c", "6w", "6m", "7", "8s", "8w", "8"])
        self.assertEqual(failed["argv"], ["--run", "--no-found", "--kept-record=" + os.path.join(self.tmp, "bake-kept")])
        self.assertEqual(set(failed["code"]), set(STUB_TAGS))
        self.assertIn("bake/ground_owners/ground_owners.py", failed["code"]["8o"])
        self.assertTrue(os.path.isdir(os.path.join(folder, "inputs")) and os.path.isfile(os.path.join(folder, "step8o.log")))

    def test_no_place_or_push_from_a_failed_run(self):
        self.fail_at_8o()
        self.assertNotIn("11", self.traced())
        self.assertNotIn("12", self.traced())

    def test_resume_runs_from_the_failed_step_and_success_removes_the_folder(self):
        folder, record = self.fail_at_8o()
        done = self.release("--resume=" + folder)
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertEqual(self.traced(), ["8o", "8i", "8x", "8f", "8t", "9", "10", "11", "12"])
        self.assertFalse(os.path.exists(folder))

    def test_resume_from_an_earlier_step(self):
        folder, _ = self.fail_at_8o()
        done = self.release("--resume=" + folder, "--from=6e")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertEqual(self.traced()[0], "6e")
        self.assertNotIn("5", self.traced())

    def test_a_resume_from_after_the_failed_step_is_refused(self):
        folder, _ = self.fail_at_8o()
        done = self.release("--resume=" + folder, "--from=10")
        self.assertEqual(done.returncode, 4, done.stdout + done.stderr)
        self.assertEqual(self.traced(), [])

    def test_a_resume_that_fails_again_updates_failed_json_in_place(self):
        folder, _ = self.fail_at_8o()
        done = self.release("--resume=" + folder, fail="10")
        self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
        self.assertEqual(self.kept(), [folder])
        failed = self.failed(folder)
        self.assertEqual(failed["tag"], "10")
        self.assertEqual(failed["done"][-3:], ["8f", "8t", "9"])
        self.assertNotIn("11", self.traced())

    def test_a_changed_early_file_refuses_naming_its_step(self):
        folder, _ = self.fail_at_8o()
        before = self.failed(folder)
        with open(os.path.join(self.project, "bake/s_3.py"), "a") as handle:
            handle.write("changed = 1\n")
        done = self.release("--resume=" + folder)
        self.assertEqual(done.returncode, 4, done.stdout + done.stderr)
        self.assertIn("start from 3: bake/s_3.py changed", done.stderr)
        self.assertEqual(self.traced(), [])
        self.assertEqual(self.failed(folder), before)

    def test_a_changed_input_refuses_naming_the_first_step(self):
        folder, _ = self.fail_at_8o()
        with open(os.path.join(self.project, "data/map/map.txt"), "a") as handle:
            handle.write("a room\n")
        done = self.release("--resume=" + folder)
        self.assertEqual(done.returncode, 4, done.stdout + done.stderr)
        self.assertIn("start from 2: an input changed: data/map/map.txt", done.stderr)

    def test_a_changed_later_file_is_allowed(self):
        folder, _ = self.fail_at_8o()
        with open(os.path.join(self.project, "bake/place.py"), "a") as handle:
            handle.write("changed = 1\n")
        done = self.release("--resume=" + folder)
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertIn("11", self.traced())

    def test_success_removes_the_folder(self):
        record = os.path.join(self.tmp, "bake-kept")
        with open(record, "w") as handle:
            handle.write("an old run\n")
        done = self.release("--kept-record=" + record)
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertEqual(self.traced()[-2:], ["11", "12"])
        self.assertEqual(self.scratch_left(), [])
        self.assertEqual(self.kept(), [])
        self.assertFalse(os.path.exists(record))


class OneCleanupPath(unittest.TestCase):
    def test_release_sh_cleans_up_in_one_place(self):
        text = Path(ROOT, "bake/release.sh").read_text()
        self.assertEqual(re.findall(r"\btrap\b.*", text), ["trap finish EXIT"])
        self.assertEqual(len(re.findall(r'rm -rf -- "\$work"', text)), 1)


class Tiers(unittest.TestCase):
    paths = dict(arda="/a", settle="/s", census="/c", readings="/r", workers=8, dump="/d/inputs.pkl")

    def test_release_stage_two_ships_the_ledges_from_the_notch(self):
        two = recipe.command("release-world", MAP, "/o", arda="/a", settle="/s", census="/c", ledges="/l", snapshot_run="/run")
        self.assertIn("--ledges", two)
        self.assertEqual(two[two.index("--from-stage") + 1], "fine_field")
        one = recipe.command("release-land", MAP, "/o", arda="/a", settle="/s", census="/c")
        self.assertNotIn("--ledges", one)

    def test_baseline_tiers_keep_their_flags(self):
        fast = recipe.command("baseline-fast", MAP, "/o", **self.paths)
        full = recipe.command("baseline-full", MAP, "/o", **self.paths)
        self.assertEqual(fast[fast.index("--surface") + 1], "quick")
        self.assertIn("--surface-dump", fast)
        self.assertEqual(full[full.index("--surface") + 1], "release")
        self.assertIn("--planes-faces=all", full)
        self.assertNotIn("--ledges", full)   # written down: the baseline's reference is one stage (docs/current/bake-pipeline.md)

    def test_quick_reads_the_readings_it_is_given(self):
        quick = recipe.command("quick", MAP, "/o", arda="/a", settle="/s", census="/c", readings="/r")
        self.assertEqual(quick[quick.index("--readings") + 1], "/r")
        self.assertEqual(quick[quick.index("--surface") + 1], "quick")

    def test_an_unknown_tier_is_refused(self):
        with self.assertRaises(ValueError):
            recipe.command("nope", MAP, "/o")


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
        for name in ("bake/release.sh", "bake/baseline.sh", "tools/height_quick_world.sh", "map.conf"):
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
