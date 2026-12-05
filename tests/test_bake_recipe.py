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
        work = [word for word in self.steps[3] if word.startswith("--facts=")][0].split("=", 1)[1].rsplit("/", 1)[0]
        return work, os.path.join(work, "settle_input.json"), os.path.join(work, "census_storyoff.json")

    def test_stage_one_and_two_are_the_recipes(self):
        work, settle, census = self.paths()
        arda = store_paths.arda()
        one = recipe.command("release-land", MAP, work + "/land", arda=arda, settle=settle, census=census, edges=work + "/edges.json.gz", resume=work + "/surface",
                             world=os.path.realpath(os.path.join(ROOT, "data", "world")),
                             people=recipe.people_file(work), tile_pieces="land")
        self.assertEqual(after(self.steps[5], "python3"), one)
        # data/world keeps its release (FEAT.163): stage 2 keeps its snapshots too, both stages' runs in the keep folder
        two = recipe.command("release-world", MAP, "", arda=arda, settle=settle, census=census, edges=work + "/edges.json.gz", resume=work + "/surface",
                             ledges=work + "/ledges.json", snapshot_run=work + "/runs/<stage 1's run>", snapshots=True,
                             ways=work + "/ways.json.gz", people=recipe.people_file(work), tile_pieces="world")
        self.assertEqual(after(self.steps[7], "python3"), two)
        self.assertEqual(self.steps[7][:2], ["env", "MUME_BAKE_RUNS=" + work + "/runs"])

    def test_both_stages_plan_on_one_desolation_record(self):
        """Stage 2 reads stage 1's surface back (--surface-resume) only where both planned the same ridges, and the coarse bodies' ridges follow
        the desolation record of a folder: stage 1 names the folder stage 2 bakes into (the release's stage 2 solved the surface again, every time,
        while stage 1 read no record and stage 2 the release's)."""
        def named(words, flag, default):
            return os.path.realpath(words[words.index(flag) + 1]) if flag in words else default
        world = os.path.realpath(os.path.join(ROOT, "data", "world"))
        two_out = named(self.steps[7], "--out", world)                 # world_bake.py's default --out is data/world
        self.assertEqual(named(self.steps[5], "--desolation-of", named(self.steps[5], "--out", world)), named(self.steps[7], "--desolation-of", two_out))

    def test_the_inputs_are_the_recipes(self):
        work, _, _ = self.paths()
        made = recipe.inputs(MAP, work)
        self.assertEqual(len(made), 4)
        for number, (_, argv) in zip((2, 2, 3, 4), made):
            # (under the store, on by default, release.sh adds --no-ingest: the driver's `begin` ingested the inputs once)
            self.assertIn(argv, [[w for w in after(words, argv[0]) if w != "--no-ingest"] for words in self.every[number] if argv[0] in words])
        # O1 (Fable's order): the people of every room are written before any Godot step, into the scratch folder the bake reads them from
        self.assertEqual(made[1][1][:3], ["python3", "-m", "bake.transform_people"])
        self.assertEqual(made[0][1][:2], ["python3", "tools/transform_facts.py"], "the reading facts on the piece store (ADR 0256)")
        self.assertIn("--out=%s" % recipe.people_file(work), made[1][1])
        # O1 slice 2: the Godot step reads that record (PlacePeople's --people), never the committed copy or a culture of their own
        self.assertIn("--people=%s" % recipe.people_file(work), made[2][1])
        # one Godot run per layout (bake reshaping round 2 D): the edge step's run writes the settle input and the census of its layout (the
        # story off, no land: transform_edges.producer()), staged; step 4 puts them in place, where the bake reads them
        edges = made[2][1]
        self.assertEqual(edges[0], "tools/edges_bake.sh")
        for flag, name in (("facts", "settle_input.json"), ("census", "census_storyoff.json"), ("bake-input", "bake_input.json")):
            self.assertIn("--%s=%s" % (flag, recipe.staged(work, name)), edges)
        self.assertEqual(made[3][1], ["python3", "bake/recipe.py", "place", "--work=%s" % work])
        # FIX.795: the way records on the same land, the cave shell's rooms named from this bake's edge table; FIX.794: its sides from that
        # table; the ledges planned in the same run (bake_ways.gd --ledges)
        runs = [after(words, "env") for words in self.every[6] if "env" in words]
        self.assertEqual(len(runs), 1, "one Godot run on stage 1's land for the ledges and the ways")
        self.assertIn("--ledges=%s" % (work + "/ledges.json"), runs[0])
        self.assertIn("bake/steps/bake_ways.gd", runs[0])

    def test_place_puts_the_staged_facts(self):
        with tempfile.TemporaryDirectory() as work:
            for name in recipe.FACT_FILES.values():
                with open(recipe.staged(work, name), "w") as handle:
                    handle.write(name)
            recipe.place(work, recipe.FACT_FILES.values())
            self.assertEqual(sorted(os.listdir(work)), sorted(recipe.FACT_FILES.values()))
            with self.assertRaises(FileNotFoundError):
                recipe.place(work, ["settle_input.json"])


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
