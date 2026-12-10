"""One recipe in code (BAKE.7): release.sh's dry run prints what bake/recipe.py returns, the baseline and the quick world
take their commands from it, and the Arda inputs have one resolver (store_paths.arda())."""
# reads: world
import os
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
    with more than one command, the first), and {step number: [argv, ...]} of every command."""
    done = subprocess.run(["bash", os.path.join(ROOT, "bake/release.sh"), "--dry-run", "--no-found", "--no-push", "--map=" + MAP],
                          cwd=ROOT, capture_output=True, text=True, check=True)
    steps, every, number = {}, {}, None
    for line in done.stdout.splitlines():
        if line.startswith("["):
            number = int(line[1:line.index("]")])
        elif line.startswith("    nice -n"):
            steps.setdefault(number, shlex.split(line)[3:])
            every.setdefault(number, []).append(shlex.split(line)[3:])
    return steps, every


def after(words, first):
    return words[words.index(first):]


class ReleaseDryRun(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.steps, cls.every = dry_run()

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
        for argv in [argv for _, argv in made]:
            self.assertTrue(any(argv in [[w for w in after(words, argv[0]) if w != "--no-ingest"] for words in commands if argv[0] in words] for commands in self.every.values()))
        by = {title.split(":")[0]: argv for title, argv in made}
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
        runs = [after(words, "env") for words in self.every[6] if "env" in words]
        self.assertEqual(runs, [recipe.ways(MAP, work + "/land", inputs + "/.ways.json.gz", inputs + "/shell_rooms.json", inputs + "/edges_land.json.gz",
                                            recipe.people_file(inputs), inputs + "/ledges.json")])


    def test_the_layout_runs_before_the_edges_and_the_edges_before_the_rooms(self):
        _, inputs = self.paths()
        order = [title.split(":")[0] for title, _ in recipe.inputs(MAP, inputs, inputs + "/reading_facts.json")]
        self.assertLess(order.index("people"), order.index("rooms layout"))
        self.assertLess(order.index("rooms layout"), order.index("edges"))
        self.assertLess(order.index("edges"), order.index("rooms"))
        self.assertLess(order.index("rooms"), order.index("bake facts"))


class ReleaseScratchAndLogs(unittest.TestCase):
    """release.sh --run in a stub project whose recipe has two input steps, the second failing: a dead run's scratch folder goes
    before the run starts, and every step's log is kept under <storage>/bake-logs by the run's stamp, the newest five folders."""

    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.tmp = tmp.name
        self.project = os.path.join(self.tmp, "project")
        self.scratch = os.path.join(self.tmp, "scratch")
        self.storage = os.path.join(self.tmp, "storage")
        files = {
            "bake/release.sh": Path(ROOT, "bake/release.sh").read_text(),
            "map.conf": "MUME_MAP=data/map\n",
            "data/map/map.txt": "",
            "tools/machine.sh": "NICE=0\n",
            "tools/godot_slot.sh": "#!/usr/bin/env bash\nexit 1\n",
            "tools/store_paths.py": "import sys\nprint(%r if sys.argv[1] == 'storage' else '/nowhere')\n" % self.storage,
            "bake/__init__.py": "",
            "bake/bake_store_driver.py": "",
            "bake/far/far_levels.py": "",
            "bake/recipe.py": "print('reading facts\\techo facts')\nprint('people\\techo people')\nprint('census\\tfalse')\n",
        }
        for name, text in files.items():
            path = os.path.join(self.project, name)
            os.makedirs(os.path.dirname(path), exist_ok=True)
            with open(path, "w") as handle:
                handle.write(text)
        os.chmod(os.path.join(self.project, "tools/godot_slot.sh"), 0o755)
        os.makedirs(self.scratch)

    def release(self):
        env = {**os.environ, "SCRATCH": self.scratch, "BAKE_LOCK": os.path.join(self.tmp, "bake.lock")}
        env.pop("BAKE_LOCK_HELD", None)
        env.pop("LANDING_QUEUE_HELD", None)
        return subprocess.run(["bash", os.path.join(self.project, "bake/release.sh"), "--run", "--no-found", "--no-push"],
                              capture_output=True, text=True, env=env, timeout=60)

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
        done = self.release()
        self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
        self.assertEqual([n for n in os.listdir(self.scratch) if n.startswith("release-bake.")], [])

    def test_every_steps_log_is_kept_after_a_failed_step(self):
        done = self.release()
        self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
        logs = os.path.join(self.storage, "bake-logs")
        kept = os.listdir(logs)
        self.assertEqual(len(kept), 1)
        self.assertTrue(kept[0].endswith("-world"), kept)
        self.assertEqual(sorted(os.listdir(os.path.join(logs, kept[0]))), ["step2.log", "step2p.log", "step3.log"])
        with open(os.path.join(logs, kept[0], "step2.log")) as handle:
            self.assertIn("facts", handle.read())
        self.assertIn(os.path.join(logs, kept[0]), done.stderr)

    def test_the_newest_five_log_folders_stay(self):
        logs = os.path.join(self.storage, "bake-logs")
        for day in range(1, 7):
            old = os.path.join(logs, "2026010%d-000000-world" % day)
            os.makedirs(old)
            os.utime(old, (day * 1000, day * 1000))
        self.release()
        kept = sorted(os.listdir(logs))
        self.assertEqual(len(kept), 5)
        self.assertNotIn("20260101-000000-world", kept)
        self.assertNotIn("20260102-000000-world", kept)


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
