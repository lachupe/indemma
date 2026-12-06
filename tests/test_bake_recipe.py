"""One recipe in code (BAKE.7): release.sh's dry run prints what bake/recipe.py returns, the baseline and the quick world
take their commands from it, and the Arda inputs have one resolver (store_paths.arda())."""
import os
import shlex
import subprocess
import sys
import tempfile
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
sys.path.insert(0, os.path.join(ROOT, "bake"))
import recipe  # noqa: E402
from bake import paths as store_paths  # noqa: E402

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
                              edges=inputs + "/edges.json.gz", readings=inputs + "/reading_facts.json", resume=work + "/surface",
                              desolation=os.path.realpath(os.path.join(ROOT, "data", "world")), people=recipe.people_file(inputs),
                              front_stairs=recipe.front_stairs_file(inputs), **more)

    def test_stage_one_and_two_are_the_recipes(self):
        work, inputs = self.paths()
        self.assertEqual(after(self.steps[5], "python3"), self.recipe_of("release-land", work + "/land"))
        two = self.recipe_of("release-world", work + "/world", ledges=inputs + "/ledges.json", snapshot_run=work + "/runs/<stage 1's run>",
                             ways=inputs + "/ways.json.gz", edge_land=inputs + "/edges_land.json.gz")
        self.assertEqual(after(self.steps[7], "python3"), two)
        self.assertEqual(self.steps[7][:2], ["env", "MUME_BAKE_RUNS=" + work + "/runs"])

    def test_both_stages_plan_on_one_desolation_record(self):
        def named(words):
            return os.path.realpath(words[words.index("--desolation-of") + 1])
        self.assertEqual(named(self.steps[5]), named(self.steps[7]))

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
                    if at and words[at - 1] == "--desolation-of":
                        continue
                    path = os.path.realpath(os.path.join(ROOT, value)) if "/" in value else ""
                    self.assertFalse(path == world or path.startswith(world + os.sep), (number, words))
        writers = {"tools/world_bake.py": "--out", "tools/transform_facts.py": "--out=", "tools/found.gd": "MUME_WORLD_FINE="}
        for number, commands in self.every.items():
            for words in commands:
                for script, flag in writers.items():
                    if script not in words or "--verify" in words:
                        continue
                    named = [words[at + 1] for at, w in enumerate(words) if w == flag] if not flag.endswith("=") else \
                        [w.split("=", 1)[1] for w in words if w.startswith(flag)]
                    if script == "tools/found.gd" and "land" not in words:
                        continue
                    self.assertTrue(named and named[0].startswith(work + "/"), (number, words))

    def test_the_inputs_are_the_recipes(self):
        work, inputs = self.paths()
        made = recipe.inputs(MAP, inputs, inputs + "/reading_facts.json")
        self.assertEqual(len(made), 4)
        for number, (_, argv) in zip((2, 2, 3, 4), made):
            self.assertIn(argv, [[w for w in after(words, argv[0]) if w != "--no-ingest"] for words in self.every[number] if argv[0] in words])
        self.assertEqual(made[1][1][:3], ["python3", "-m", "bake.transform_people"])
        self.assertEqual(made[0][1][:2], ["python3", "tools/transform_facts.py"])
        self.assertIn("--out=%s" % recipe.people_file(inputs), made[1][1])
        self.assertIn("--people=%s" % recipe.people_file(inputs), made[2][1])
        self.assertIn("--people=%s" % recipe.people_file(inputs), made[3][1])
        godot = made[3][1]
        self.assertTrue(all(word in godot for word in ("tools/found.gd", "bake-input", "--facts=%s/settle_input.json" % inputs, "--census=%s/census_storyoff.json" % inputs)))
        self.assertEqual(self.steps[6], ["python3", "-m", "bake.transform_edge_land", "--map=" + MAP, "--land=" + work + "/land",
                                         "--out=" + inputs + "/edges_land.json.gz"])
        self.assertNotIn("env", godot)
        runs = [after(words, "env") for words in self.every[6] if "env" in words]
        self.assertEqual(runs, [recipe.ways(MAP, work + "/land", inputs + "/.ways.json.gz", inputs + "/shell_rooms.json", inputs + "/edges_land.json.gz",
                                            recipe.people_file(inputs), inputs + "/ledges.json")])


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
