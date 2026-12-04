"""BAKE.17 / FEAT.163 step 2: bake/stale.py, the bake's one freshness answer. Made-up manifests say exactly which inputs,
code files and knobs changed and the earliest stage that must run again; a release's plan starts each stage there.

    python3 -m unittest tests.test_bake_stale        (or tests/run_all.sh python_unittests)
"""
# guards: bake/release.sh
import json
import os
import sys
import tempfile
import unittest

TESTS = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(TESTS)
sys.path.insert(0, ROOT)

from bake import manifest, stale  # noqa: E402


def write(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w") as handle:
        handle.write(text)


def write_run(path, stages=("read", "fit", "solve", "land", "fine_field", "write", "planes")):
    """A kept run as world_bake.py --snapshots leaves it: run.json naming each stage's folder, ctx.pkl in each but planes's."""
    import json
    entries = []
    for i, stage in enumerate(stages):
        folder = "%02d-%s" % (i, stage)
        os.makedirs(os.path.join(path, folder), exist_ok=True)
        if stage != "planes":
            write(os.path.join(path, folder, "ctx.pkl"), "c")
        entries.append({"name": stage, "folder": folder, "kind": "stage"})
    write(os.path.join(path, "run.json"), json.dumps({"schema": 1, "snapshots": entries}))


def record(inputs=None, code=None, files=None, knobs=None):
    """A made-up manifest record."""
    return {"inputs": dict(inputs or {}), "code": dict(code or {}), "code_files": json.loads(json.dumps(files or {})),
            "knobs": dict(knobs or {}), "key": "k"}


BASE = record(inputs={"data/overlays/regions.json": "a", "data/overlays/massifs.json": "b", "arg:settle": "s", "arg:ledges": "l"},
              code={"world": "w", "planes": "p"},
              files={"world": {"tools/world_bake.py": "1", "bake/fine.py": "2"}, "planes": {"tools/planes_faces_stage.py": "3"}},
              knobs={"PYTHONHASHSEED": "0"})


def changed(**parts):
    new = json.loads(json.dumps(BASE))
    for name, value in parts.get("inputs", {}).items():
        new["inputs"][name] = value
    for step, files in parts.get("files", {}).items():
        new["code"][step] = "changed"
        new["code_files"][step].update(files)
    new["knobs"].update(parts.get("knobs", {}))
    return new


class Diff(unittest.TestCase):
    def test_a_bake_against_itself_is_fresh(self):
        found = stale.diff(BASE, BASE)
        self.assertEqual(found["changed"], [])
        self.assertIsNone(stale.earliest(found["changed"]))

    def test_names_the_inputs_the_code_files_and_the_knobs(self):
        new = changed(inputs={"data/overlays/massifs.json": "B"}, files={"world": {"bake/fine.py": "22", "bake/new.py": "9"}},
                      knobs={"PF_STEPS": "off", "BAKE_WORKERS": "3"})
        found = stale.diff(BASE, new)
        self.assertEqual(found["inputs"], ["data/overlays/massifs.json"])
        self.assertEqual(found["code"], {"world": ["bake/fine.py", "bake/new.py"]})
        self.assertEqual(found["knobs"], ["PF_STEPS"])                  # the workers change how it runs, not what it makes
        self.assertEqual(found["changed"], ["data/overlays/massifs.json", "code:world", "knob:PF_STEPS"])

    def test_the_same_files_under_another_python_are_fresh(self):
        """2026-11-18: a checkout on another machine (another Python or numpy) had every code key differ with every file the same,
        and every landing there was refused as stale with no file named. Same files: fresh, the steps named in `versions`."""
        other = json.loads(json.dumps(BASE))
        other["code"] = {"world": "w-other-python", "planes": "p-other-python"}
        found = stale.diff(BASE, other)
        self.assertEqual(found["changed"], [])
        self.assertEqual(found["versions"], ["planes", "world"])
        self.assertIn("Python", stale.reason(found, None))
        # a file that differs still counts, whatever the versions
        other["code_files"]["world"]["bake/fine.py"] = "22"
        found = stale.diff(BASE, other)
        self.assertEqual(found["code"], {"world": ["bake/fine.py"]})
        self.assertEqual(found["versions"], ["planes"])

    def test_two_merged_changes_name_both_inputs(self):
        """Acceptance: merging two branches that each changed a bake input reports stale with both named."""
        one = changed(inputs={"data/overlays/massifs.json": "B"})
        both = changed(inputs={"data/overlays/massifs.json": "B", "data/overlays/regions.json": "A"})
        self.assertEqual(stale.diff(BASE, one)["changed"], ["data/overlays/massifs.json"])
        self.assertEqual(stale.diff(BASE, both)["changed"], ["data/overlays/massifs.json", "data/overlays/regions.json"])
        self.assertEqual(stale.earliest(stale.diff(BASE, both)["changed"]), "read")


class Earliest(unittest.TestCase):
    def test_each_name_counts_at_its_stage(self):
        self.assertEqual(stale.earliest(["data/overlays/massifs.json"]), "planes")
        self.assertEqual(stale.earliest(["data/overlays/massifs.json", "data/overlays/regions.json"]), "read")
        self.assertEqual(stale.earliest(["code:planes"]), "planes")
        self.assertEqual(stale.earliest(["code:world"]), "read")
        self.assertEqual(stale.earliest(["knob:PF_STEPS"]), "read")
        self.assertEqual(stale.earliest(["arg:ledges"]), "fine_field")
        self.assertEqual(stale.earliest(["code:ledges"]), "fine_field")       # the ledges feed stage 2's fine_field
        self.assertEqual(stale.earliest(["code:settle"]), "read")              # the settle input is read by `read`
        # read at the bake's start (bake/folk.py, a room's area's and region's people, O1): it counts from read
        self.assertEqual(manifest.INPUTS["data/overlays/regions.json"], "read")
        self.assertEqual(stale.earliest(["data/overlays/regions.json"]), "read")
        self.assertEqual(stale.earliest(["arg:census"]), "write")
        # read by land_compile at the bake's start (FEAT.226) as well as the planes stage: it counts from read
        self.assertEqual(stale.earliest(["data/overlays/readings_places.json"]), "read")

    def test_steps_run_again_count_by_their_outputs(self):
        """A release runs facts, godot and ledges again: their code and inputs count only through the files they make."""
        self.assertIsNone(stale.earliest(["code:settle", "code:facts", "data/world/terrain_facts_hand.json"][:2], regenerated=("facts", "godot")))
        # the readings feed the facts step and land_compile at the bake's start as well (FEAT.226)
        self.assertEqual(stale.earliest(["code:facts", "data/world/readings/"], regenerated=("facts", "godot")), "read")
        self.assertEqual(stale.earliest(["code:settle", "arg:settle"], regenerated=("godot",)), "read")

    def test_every_input_has_a_known_stage(self):
        for name, first in list(manifest.INPUTS.items()) + list(manifest.ARGUMENT_INPUTS.items()):
            self.assertIn(first, stale.ORDER + ("ledges",), name)
        for step in list(manifest.CODE) + list(manifest.GODOT_CODE):
            self.assertIn(step, stale.CODE_STAGE)

    def test_the_probe_holds_every_godot_steps_output(self):
        """FIX.428: a Godot step the probe leaves out lets a change of its code land with no bake (the edges, 2026-11-09)."""
        godot = {name for name, stage in stale.CODE_STAGE.items() if stage in ("godot", "ledges")}
        self.assertEqual({name for name, _file in stale.PROBED}, godot)

    def test_from_stage_holds_what_was_read_before_it(self):
        self.assertEqual(stale.moved_before("planes", {"data/overlays/massifs.json": "a"}, {"data/overlays/massifs.json": "b"}), [])
        self.assertEqual(stale.moved_before("planes", {"data/overlays/regions.json": "a"}, {"data/overlays/regions.json": "b"}),
                         ["data/overlays/regions.json"])


class Code(unittest.TestCase):
    def test_the_world_step_stops_at_the_planes_stage(self):
        """world_bake.py imports planes_faces_stage in planes_stage() only: its modules are the planes step's code."""
        world = set(manifest.code_files("world_bake", stop=manifest.CODE_STOP["world"]))
        planes = set(manifest.code_files("planes_faces_stage", stop=manifest.CODE_STOP["planes"]))
        self.assertNotIn(os.path.join(manifest.TOOLS, "planes_faces_stage.py"), world)
        self.assertTrue(planes - world, "some module only the planes stage runs")
        self.assertIn(os.path.join(manifest.TOOLS, "world_bake.py"), world)
        # every trigger is still one: the planes step's own graph holds what the world step no longer enters
        triggers = manifest.trigger_paths()
        for path in planes:
            self.assertIn(os.path.relpath(path, manifest.PROJECT).replace(os.sep, "/"), triggers)

    def test_the_code_sums_name_every_file_of_the_key(self):
        sums = manifest.code_file_sums()
        self.assertEqual(set(sums), set(manifest.CODE) | set(manifest.GODOT_CODE))
        self.assertIn("tools/world_bake.py", sums["world"])
        self.assertIn("tools/planes_faces_stage.py", sums["planes"])


class PlanFixture(unittest.TestCase):
    """A made-up project with a kept release (the fixture of Plan and KeptTrials)."""

    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.project = self.tmp.name
        for rel in manifest.INPUTS:
            path = os.path.join(self.project, rel)
            if "*" not in rel:
                write(os.path.join(path, "a.jsonl") if rel.endswith("/") else path, "{}\n")
        self.world = os.path.join(self.project, "trial")
        self.keep = os.path.join(self.project, "keep")
        self.settle = os.path.join(self.keep, "settle_input.json")
        self.ledges = os.path.join(self.keep, "ledges.json")
        write(self.settle, "s")
        write(self.ledges, "l")
        write(os.path.join(self.world, "height.bin"), "x")
        made = manifest.write(self.world, {"settle": self.settle, "ledges": self.ledges}, project=self.project)
        self.runs = {}
        for name in ("stage1", "stage2"):
            self.runs[name] = os.path.join(self.keep, "runs", name)
            write_run(self.runs[name])
        stale.save_state(self.keep, self.world, self.runs["stage1"], self.runs["stage2"])
        self.assertEqual(stale.keep_for(made["key"], os.path.dirname(self.keep)), self.keep)

    def tearDown(self):
        self.tmp.cleanup()

    def plan(self, stage, **arguments):
        named = {"settle": self.settle}
        if stage == 2:
            named["ledges"] = self.ledges
        named.update(arguments)
        return stale.plan(self.world, self.keep, named, stage, project=self.project)[:2]


class PrunedKeep(PlanFixture):
    """FIX.680: the kept runs as release.sh leaves them (a stage-one run from planes owns only planes and links through the run
    before it; stage two links stage one's land), with newer and older runs beside them: pruning keeps what the state names."""

    def make_run(self, name, own, parent=None, upto=None, when=0):
        from bake import snapshots
        path = os.path.join(self.keep, "runs", name)
        os.makedirs(path)
        entries = []
        for entry in (snapshots.Run.open(parent).record["snapshots"] if parent else []):
            os.symlink(os.path.join(parent, entry["folder"]), os.path.join(path, entry["folder"]))
            entries.append(dict(entry, linked=True))
            if entry["name"] == upto:
                break
        for stage in own:
            folder = "%02d-%s" % (len(entries), stage)
            os.makedirs(os.path.join(path, folder))
            if stage != "planes":
                write(os.path.join(path, folder, "ctx.pkl"), "c")
            entries.append({"name": stage, "folder": folder, "kind": "stage"})
        snapshots.Run(path, {"schema": 1, "snapshots": entries}).save()
        os.utime(os.path.join(path, "run.json"), (1000 + when, 1000 + when))
        return path

    def setUp(self):
        super().setUp()
        import shutil
        shutil.rmtree(os.path.join(self.keep, "runs"))
        stages = ["read", "fit", "solve", "land", "fine_field", "write", "planes"]
        self.unrelated = self.make_run("0-old-land", stages, when=0)
        full = self.make_run("1-land", stages, when=1)
        mid = self.make_run("2-land", ["planes"], full, "write", when=2)
        world = self.make_run("3-world", ["fine_field", "write", "planes"], mid, "land", when=3)
        land = self.make_run("4-land", ["planes"], mid, "write", when=4)
        world2 = self.make_run("5-world", ["planes"], world, "write", when=5)
        self.newer = [self.make_run("%d-preview" % (6 + i), ["read"], when=6 + i) for i in range(3)]
        self.runs = {"stage1": land, "stage2": world2}
        stale.save_state(self.keep, self.world, land, world2)
        write(os.path.join(self.project, "data", "overlays", "massifs.json"), '{"massifs": 1}\n')     # a change first read at planes

    def test_pruning_keeps_the_planes_restart(self):
        from bake import snapshots
        before = (self.plan(1), self.plan(2))
        self.assertEqual(before, (("planes", self.runs["stage1"]), ("planes", self.runs["stage2"])))
        os.replace(os.path.join(self.keep, "state.json"), os.path.join(self.keep, "state.json.running"))   # a release has started
        snapshots.prune(1, os.path.join(self.keep, "runs"), say=lambda _m: None)
        os.replace(os.path.join(self.keep, "state.json.running"), os.path.join(self.keep, "state.json"))
        snapshots.prune(1, os.path.join(self.keep, "runs"), say=lambda _m: None)
        self.assertEqual((self.plan(1), self.plan(2)), before)
        self.assertFalse(os.path.isdir(self.unrelated), "an unrelated old run is reclaimed")
        self.assertFalse(os.path.isdir(self.newer[0]))

    def test_a_snapshot_whose_context_is_gone_starts_earlier_or_full(self):
        """The Codex review (2026-11-28): the planner took a run whose write/ctx.pkl was gone, which snapshots.find() refuses."""
        from bake import snapshots
        ctx = os.path.join(snapshots.Run.open(self.runs["stage1"]).folder("write"), "ctx.pkl")   # linked through 2-land to 1-land
        os.remove(os.path.realpath(ctx))
        self.assertIsNone(snapshots.find("write", self.runs["stage1"]))
        start = self.plan(1)
        self.assertNotEqual(start, ("planes", self.runs["stage1"]))
        self.assertEqual(start, ("write", self.runs["stage1"]))              # one stage earlier, from fine_field's snapshot
        self.assertIsNotNone(snapshots.find("fine_field", self.runs["stage1"]))

    def test_a_broken_link_still_plans_from_the_start(self):
        import shutil
        shutil.rmtree(os.path.join(self.keep, "runs", "2-land"))         # what the old prune did: the run between went
        self.assertEqual(self.plan(1), ("full", None))
        self.assertEqual(self.plan(2), ("full", None))


class Plan(PlanFixture):
    """The release's start (FEAT.163 step 2) on a made-up project: a late input starts late, an early one at the start."""

    def test_nothing_changed_skips_both_stages(self):
        self.assertEqual(self.plan(1), ("skip", self.runs["stage1"]))
        self.assertEqual(self.plan(2), ("skip", self.runs["stage2"]))

    def test_a_missing_check_only_output_runs_stage_two_from_planes(self):
        """FIX.358: inputs unchanged, but an output the manifest records is not on disk: the stage is not fresh."""
        write(os.path.join(self.world, "rock.bin"), "x")
        manifest.write(self.world, {"settle": self.settle, "ledges": self.ledges}, project=self.project)
        self.assertEqual(self.plan(2), ("skip", self.runs["stage2"]))
        os.remove(os.path.join(self.world, "rock.bin"))
        self.assertEqual(self.plan(1), ("skip", self.runs["stage1"]))
        self.assertEqual(self.plan(2), ("planes", self.runs["stage2"]))

    def test_another_missing_output_runs_all_of_stage_two(self):
        os.remove(os.path.join(self.world, "height.bin"))
        self.assertEqual(self.plan(2), ("full", None))

    def test_a_planes_input_starts_both_stages_at_planes(self):
        write(os.path.join(self.project, "data", "overlays", "massifs.json"), '{"massifs": 1}\n')
        self.assertEqual(self.plan(1), ("planes", self.runs["stage1"]))
        self.assertEqual(self.plan(2), ("planes", self.runs["stage2"]))

    def test_new_ledges_start_stage_two_from_stage_one_land(self):
        write(self.ledges, "other courses")
        self.assertEqual(self.plan(1), ("skip", self.runs["stage1"]))
        self.assertEqual(self.plan(2), ("full", None))

    def test_an_early_input_or_settle_input_falls_back_to_the_start(self):
        write(os.path.join(self.project, "data", "overlays", "regions.json"), '{"regions": 1}\n')
        self.assertEqual(self.plan(1), ("full", None))
        self.assertEqual(self.plan(2), ("full", None))

    def test_a_settle_input_made_again_the_same_is_no_change(self):
        write(self.settle, "s")
        self.assertEqual(self.plan(1), ("skip", self.runs["stage1"]))
        write(self.settle, "another settle")
        self.assertEqual(self.plan(1), ("full", None))

    def test_another_bakes_grid_makes_the_world_stale(self):
        """FIX.671 (s1127b): a store pull put the older grid under this bake's world.json: not fresh, and stage 2 bakes whole. An
        edited output alone stays no change (test_bake_manifest)."""
        import hashlib
        write(os.path.join(self.world, "world.json"), json.dumps({"height_fine": {"sha256": hashlib.sha256(b"grid").hexdigest()}}))
        write(os.path.join(self.world, "height_fine.bin"), "grid")
        self.assertTrue(stale.status(self.world, project=self.project)["fresh"])
        write(os.path.join(self.world, "height_fine.bin"), "main's older grid")
        found = stale.status(self.world, project=self.project)
        self.assertFalse(found["fresh"])
        self.assertIn("height_fine.bin", found["reason"])
        self.assertEqual(self.plan(2), ("full", None))

    def test_without_the_kept_runs_or_state_it_starts_over(self):
        os.remove(os.path.join(self.runs["stage1"], "run.json"))
        self.assertEqual(self.plan(1), ("full", None))
        os.remove(os.path.join(self.keep, "state.json"))
        self.assertEqual(self.plan(2), ("full", None))


class FailedRelease(PlanFixture):
    """FIX.880 (bake1204, 2026-12-04): a release whose world bake failed its side rules (T3) in the planes stage, then a fix of one
    function of the side stage (side_pieces.verify()). The resume continues the failed attempt's keep at the side stage (planes), not
    a full bake from read in a new keep folder."""

    SIDE = "bake/side_pieces.py"

    def setUp(self):
        super().setUp()
        with open(os.path.join(ROOT, self.SIDE)) as handle:
            source = handle.read()
        marker = '    fails, warn = result["failures"], result.setdefault("warnings", Counter())\n'
        self.assertIn(marker, source, "verify() of the side stage as the test changes it")
        self.old_side = source.replace(marker, marker + "    _ = 0\n", 1)        # the failed attempt's verify(): one line more
        self.attempt = os.path.join(self.project, "attempt-keep")
        self.stage1 = os.path.join(self.attempt, "runs", "land")
        self.stage2 = os.path.join(self.attempt, "runs", "world")
        write_run(self.stage1)
        write_run(self.stage2, ("read", "fit", "solve", "land", "fine_field", "write"))      # stopped in planes
        self.real_old_source = stale._old_source
        stale._old_source = lambda commit, rel, project=None: self.old_side if commit == "attempt" and rel == self.SIDE else None
        self.fail_at(7)

    def tearDown(self):
        stale._old_source = self.real_old_source
        super().tearDown()

    def fail_at(self, step, stage2=True, commit="attempt"):
        import ast
        import hashlib
        made = stale.attempt_record({"settle": self.settle, "ledges": self.ledges}, project=self.project)
        made["commit"] = commit
        made["code"]["world"] = "the attempt's"
        made["code_files"]["world"][self.SIDE] = hashlib.sha256(manifest.normal_tree(ast.parse(self.old_side))).hexdigest()
        stale.save_attempt(self.attempt, self.world, step, self.stage1, self.stage2 if stage2 else None, made)
        os.utime(os.path.join(self.attempt, "state.json"), (2 ** 31, 2 ** 31))     # newer than the release kept before it

    def plan(self, stage, **arguments):
        named = {"settle": self.settle}
        if stage == 2:
            named["ledges"] = self.ledges
        named.update(arguments)
        return stale.plan(self.world, self.attempt, named, stage, project=self.project)[:2]

    def test_the_resume_continues_the_failed_attempt(self):
        self.assertEqual(stale.resume_keep(self.world, self.project), self.attempt)
        self.assertEqual(stale.resume_keep(os.path.join(self.project, "another"), self.project), None)

    def test_a_side_stage_fix_restarts_at_the_side_stage(self):
        self.assertEqual(self.plan(1), ("planes", self.stage1))
        self.assertEqual(self.plan(2), ("planes", self.stage2))

    def test_stage_two_restarts_no_later_than_where_it_stopped(self):
        write_run(self.stage2, ("read", "fit", "solve", "land", "fine_field"))
        import shutil
        shutil.rmtree(os.path.join(self.stage2, "05-write"))                              # stopped in write
        self.assertEqual(self.plan(2), ("write", self.stage2))

    def test_a_failure_before_stage_two_keeps_stage_one(self):
        self.fail_at(6, stage2=False)
        self.assertEqual(self.plan(1), ("planes", self.stage1))
        self.assertEqual(self.plan(2), ("full", None))

    def test_an_unknown_older_source_counts_the_whole_file(self):
        self.fail_at(7, commit="gone")
        self.assertEqual(self.plan(1), ("full", None))

    def test_a_constant_change_counts_the_whole_file(self):
        self.old_side = self.old_side.replace("PLAN_SHIFT = CELL / 2.0", "PLAN_SHIFT = CELL / 3.0", 1)
        self.assertIn("PLAN_SHIFT = CELL / 3.0", self.old_side)
        self.fail_at(7)
        self.assertEqual(self.plan(1), ("full", None))

    def test_only_a_resumed_attempt_stages_by_symbol(self):
        def refused(*_a, **_k):
            raise AssertionError("a plan that resumes no failed release stages code by file")
        real, stale.finer_stages = stale.finer_stages, refused
        try:
            stale.plan(self.world, self.keep, {"settle": self.settle}, 1, project=self.project)
            stale.plan(self.world, self.keep, {"settle": self.settle, "ledges": self.ledges}, 2, project=self.project)
        finally:
            stale.finer_stages = real

    def test_without_the_failed_state_it_starts_over(self):
        os.remove(os.path.join(self.attempt, "state.json"))
        self.assertEqual(stale.resume_keep(self.world, self.project), self.keep)
        self.assertEqual(self.plan(1), ("full", None))


class ChangedStage(unittest.TestCase):
    """FIX.880: code_stages.changed_stage(), the per-symbol stage of a module edit, on the bake's real modules and made-up older
    sources; finer_stages() keeps only write and planes (stale.FINER)."""

    @staticmethod
    def edited(path, name):
        """The source of `path` with one statement added at the head of function `name`'s body."""
        import ast
        with open(path) as handle:
            text = handle.read()
        node = next(n for n in ast.parse(text).body if isinstance(n, ast.FunctionDef) and n.name == name)
        lines = text.splitlines(True)
        at = node.body[0].lineno - 1
        return "".join(lines[:at] + [" " * node.body[0].col_offset + "_ = 0\n"] + lines[at:])

    def functions(self, wanted):
        """[(rel, name, stage)] of the bake's top-level functions whose first stage satisfies `wanted` (None: reached by none)."""
        import ast
        from bake import code_stages
        found = []
        for path, reached in sorted(code_stages._walked()[1].items()):
            if not path.endswith(".py") or not path.startswith(ROOT + os.sep):
                continue
            with open(path) as handle:
                names = [n.name for n in ast.parse(handle.read()).body if isinstance(n, ast.FunctionDef)]
            found += [(os.path.relpath(path, ROOT), n, reached.get(n)) for n in names if wanted(reached.get(n))]
        return found

    def test_a_function_first_run_in_planes_is_planes(self):
        from bake import code_stages
        rel, name, _stage = self.functions(lambda s: s == "planes")[0]
        self.assertEqual(code_stages.changed_stage(rel, self.edited(os.path.join(ROOT, rel), name)), "planes")

    def test_a_symbol_run_by_fine_field_or_earlier_counts_the_whole_file(self):
        from bake import code_stages
        early = stale.WORLD[:stale.WORLD.index("fine_field") + 1]
        rel, name, stage = self.functions(lambda s: s in early)[0]
        self.assertEqual(code_stages.changed_stage(rel, self.edited(os.path.join(ROOT, rel), name)), stage)
        self.assertNotIn(stage, stale.FINER)

    def test_a_constant_is_its_import_stage(self):
        from bake import code_stages
        with open(os.path.join(ROOT, "bake/side_pieces.py")) as handle:
            text = handle.read()
        self.assertEqual(code_stages.changed_stage("bake/side_pieces.py", text.replace("PLAN_SHIFT = CELL / 2.0", "PLAN_SHIFT = CELL / 3.0", 1)), "read")

    def test_a_top_level_change_or_a_removed_or_unreached_name_is_unknown(self):
        from bake import code_stages
        with open(os.path.join(ROOT, "bake/side_pieces.py")) as handle:
            text = handle.read()
        self.assertIsNone(code_stages.changed_stage("bake/side_pieces.py", "import os.path\n" + text))
        self.assertIsNone(code_stages.changed_stage("bake/side_pieces.py", text + "\n\ndef removed_since():\n    return 1\n"))
        rel, name, _stage = self.functions(lambda s: s is None)[0]
        self.assertIsNone(code_stages.changed_stage(rel, self.edited(os.path.join(ROOT, rel), name)))
        self.assertIsNone(code_stages.changed_stage("bake/side_pieces.py", text))       # nothing named changed


class Probe(PlanFixture):
    """BAKE.10 G2: the Godot outputs a probe makes, held by content against the bake's; a change of the Godot code alone is `probe first`."""

    def make(self, settle="s", census=None, ledges="l"):
        out = os.path.join(self.project, "probed")
        write(os.path.join(out, "settle_input.json"), settle)
        write(os.path.join(out, "ledges.json"), ledges)
        args = {"settle": os.path.join(out, "settle_input.json"), "ledges": os.path.join(out, "ledges.json")}
        return stale.probe(self.world, self.keep, args, project=self.project)

    def test_the_same_outputs_are_unchanged_whatever_the_code(self):
        found = self.make()
        self.assertEqual((found["changed"], found["probed"]), ([], ["settle", "ledges"]))
        self.assertEqual(found["stage1"][0], "skip")
        self.assertEqual(found["stage2"][0], "skip")

    def test_a_changed_output_is_named_and_planned(self):
        found = self.make(ledges="other courses")
        self.assertEqual(found["changed"], ["arg:ledges"])
        self.assertEqual((found["stage1"][0], found["stage2"][0]), ("skip", "full"))
        self.assertEqual(self.make(settle="another settle")["changed"], ["arg:settle"])

    def test_only_godot_code_changed_reads_probe_first(self):
        record = stale.load(self.world)
        now = stale.current({"settle": self.settle, "ledges": self.ledges}, self.project)
        for step in ("settle", "ledges"):
            record["code"][step] = "other"
            record["code_files"][step] = {"src/shared/map/map_layout.gd": "old"}
        import json
        write(os.path.join(self.world, "manifest.json"), json.dumps(record))
        result = stale.status(self.world, {"settle": self.settle, "ledges": self.ledges}, project=self.project)
        self.assertTrue(result["probe"])
        self.assertFalse(result["fresh"])
        self.assertIn("run bake/release.sh --probe", result["reason"])
        self.assertIn("unknown until probed", result["reason"])
        # a Python change with it is stale, no probe (a file of the step's changed: the key alone is the interpreter's)
        record["code"]["world"] = "other"
        record["code_files"]["world"] = dict(record["code_files"]["world"], **{next(iter(record["code_files"]["world"])): "old"})
        write(os.path.join(self.world, "manifest.json"), json.dumps(record))
        self.assertFalse(stale.status(self.world, {"settle": self.settle, "ledges": self.ledges}, project=self.project)["probe"])
        self.assertEqual(now["inputs"]["arg:settle"], stale.load(self.world)["inputs"]["arg:settle"])

    def test_a_passed_probe_is_remembered_for_the_same_bake_and_code_only(self):
        """FIX.574: once a probe found the bake unchanged under this Godot code, status() is fresh with no second probe; a new
        bake or any other Godot code asks the probe again."""
        import json
        args = {"settle": self.settle, "ledges": self.ledges}
        record = stale.load(self.world)
        for step in ("settle", "ledges"):
            record["code"][step] = "other"
            record["code_files"][step] = {"src/shared/map/map_layout.gd": "old"}
        write(os.path.join(self.world, "manifest.json"), json.dumps(record))
        memory = os.path.join(self.project, "keeps")
        real_root = stale.keep_root
        stale.keep_root = lambda: memory
        try:
            self.assertTrue(stale.status(self.world, args, project=self.project)["probe"])
            self.assertTrue(stale.remember_probe(self.world, project=self.project))
            result = stale.status(self.world, args, project=self.project)
            self.assertTrue(result["fresh"])
            self.assertFalse(result["probe"])
            self.assertIn("probed", result["reason"])
            # a new bake (another key): the memory does not hold it
            record["key"] = "another bake"
            write(os.path.join(self.world, "manifest.json"), json.dumps(record))
            self.assertTrue(stale.status(self.world, args, project=self.project)["probe"])
            # the same bake, other Godot code now: asks again
            record["key"] = stale.load(self.world)["key"]
            sig = stale.probe_signature(record, stale.current(None, self.project))
            self.assertIsNone(stale.probed_unchanged(sig.replace(sig.split(" ", 1)[1], "{}"), memory))
        finally:
            stale.keep_root = real_root

    def test_decide_lets_the_probe_answer_a_change_of_the_godot_code_alone(self):
        """stale.py --decide (2026-12-04: an edges script's change said 3, unknown, to quick_gate.sh, which then could not class the
        bake's reds): the probe runs only where only the Godot code changed and a release keep holds the bake (without one release.sh
        --probe bakes a whole trial, Fable's F1); unchanged is fresh and remembered, changed is stale, a package running is unknown (3),
        a probe that failed is the branch's red (4, Fable's F2)."""
        import json
        args = {"settle": self.settle, "ledges": self.ledges}
        calls = []

        def prober(code):
            return lambda: calls.append(code) or (code, "probe.log")
        memory = os.path.join(self.project, "keeps")
        real_root = stale.keep_root
        stale.keep_root = lambda: memory
        try:
            self.assertEqual(stale.decide(args, prober(0), self.world, self.project)[0], 0)
            self.assertEqual(calls, [], "a fresh bake asks no probe")
            record = stale.load(self.world)
            record["code"]["edges"] = "other"
            record["code_files"]["edges"] = {"src/shared/rooms/way_sides.gd": "old"}
            write(os.path.join(self.world, "manifest.json"), json.dumps(record))
            code, line = stale.decide(args, prober(0), self.world, self.project)
            self.assertEqual((code, calls), (3, []), "no release keep: unknown, and no probe (it would bake a trial)")
            self.assertIn("no kept release", line)
            write(os.path.join(memory, "20261204-000000.k", "state.json"), json.dumps({"key": record["key"]}))
            self.assertEqual(stale.decide(args, prober(3), self.world, self.project)[0], 1)
            code, line = stale.decide(args, prober(75), self.world, self.project)
            self.assertEqual(code, 3)
            self.assertIn("could not run", line)
            code, line = stale.decide(args, prober(1), self.world, self.project)
            self.assertEqual(code, 4, "a Godot step failed with this code: the branch's red")
            self.assertIn("probe.log", line)
            self.assertEqual(stale.decide(args, prober(0), self.world, self.project)[0], 0)
            self.assertEqual(calls, [3, 75, 1, 0])
            self.assertEqual(stale.decide(args, prober(3), self.world, self.project)[0], 0, "a passed probe is remembered")
            self.assertEqual(calls, [3, 75, 1, 0])
        finally:
            stale.keep_root = real_root

    def test_the_hand_heights_fast_path_ignores_the_godot_code(self):
        import json
        record = stale.load(self.world)
        record["code"]["settle"] = "other"
        write(os.path.join(self.world, "manifest.json"), json.dumps(record))
        write(os.path.join(self.project, stale._heights_statements()), '{"edit": 1}\n')
        self.assertTrue(stale.heights_only(self.world, self.keep, {"settle": self.settle, "ledges": self.ledges}, project=self.project))


class KeptTrials(PlanFixture):
    """C2 (bake speed): a trial keeps in its own folder under trials/, a first one is seeded from the release's keep (read only), and the
    plan then starts each stage where the change is; a trial never writes or prunes the release's keep."""

    def setUp(self):
        super().setUp()
        write(os.path.join(self.keep, "tiles", "basis.json"), "{}")
        write(os.path.join(self.keep, "surface", "k.pkl"), "surface")
        write(os.path.join(self.keep, "step5.log"), "log")
        write(os.path.join(self.runs["stage1"], "snap", "x"), "snapshot")
        self.trials = os.path.join(self.project, "trials")
        self.out = os.path.join(self.project, "out")
        self.tkeep = os.path.join(self.trials, "out")

    def seed(self):
        return stale.seed(self.tkeep, self.out, base=self.world, root=self.project, say=lambda _m: None)

    def release_files(self):
        return sorted(os.path.join(b, f) for b, _d, fs in os.walk(self.keep) for f in fs)

    def test_a_first_trial_is_seeded_and_plans_from_the_release_runs(self):
        before = self.release_files()
        self.assertTrue(self.seed())
        self.assertEqual(self.release_files(), before)                       # the release's keep is only read
        self.assertTrue(os.path.exists(os.path.join(self.tkeep, "surface", "k.pkl")))
        self.assertTrue(os.path.exists(os.path.join(self.tkeep, "settle_input.json")))
        self.assertFalse(os.path.exists(os.path.join(self.tkeep, "runs")))   # the snapshot runs stay where they are
        self.assertFalse(os.path.exists(os.path.join(self.tkeep, "step5.log")))
        self.assertTrue(os.path.exists(os.path.join(self.out, "height.bin")))
        self.assertTrue(stale.load(self.out)["key"] == stale.load(self.world)["key"])
        self.assertEqual(stale.keep_for(stale.load(self.out)["key"], self.trials), self.tkeep)
        self.assertEqual(stale.plan(self.out, self.tkeep, {"settle": os.path.join(self.tkeep, "settle_input.json")}, 1,
                                    project=self.project)[:2], ("skip", self.runs["stage1"]))
        write(os.path.join(self.project, "data", "overlays", "massifs.json"), '{"massifs": 1}\n')
        self.assertEqual(stale.plan(self.out, self.tkeep, {"settle": os.path.join(self.tkeep, "settle_input.json")}, 1,
                                    project=self.project)[:2], ("planes", self.runs["stage1"]))

    def test_no_release_keep_or_a_changed_output_seeds_nothing(self):
        write(os.path.join(self.world, "height.bin"), "changed")
        self.assertFalse(self.seed())
        self.assertFalse(os.path.exists(self.tkeep))
        write(os.path.join(self.world, "height.bin"), "x")
        os.remove(os.path.join(self.keep, "state.json"))
        self.assertFalse(self.seed())

    def test_a_run_whose_parent_snapshots_are_gone_is_no_kept_run(self):
        import json
        import shutil
        run = self.runs["stage1"]
        shutil.rmtree(os.path.join(run, "00-read"))
        os.symlink(os.path.join(self.project, "gone"), os.path.join(run, "00-read"))
        write(os.path.join(run, "run.json"), json.dumps({"snapshots": [{"folder": "00-read"}]}))
        self.assertEqual(self.plan(1), ("full", None))

    def test_trial_keeps_are_pruned_oldest_first_and_the_release_keeps_stay(self):
        import time
        for i, name in enumerate(("a", "b", "c")):
            write(os.path.join(self.trials, name, "state.json"), "{}")
            os.utime(os.path.join(self.trials, name, "state.json"), (1000 + i, 1000 + i))
        write(os.path.join(self.trials, "running", "step2.log"), "")           # no state.json: a run in progress, young
        write(os.path.join(self.trials, "stopped", "step2.log"), "")
        old = time.time() - 3 * 86400
        os.utime(os.path.join(self.trials, "stopped"), (old, old))
        stale.prune_trials(2, root=self.project, say=lambda _m: None)
        self.assertEqual(sorted(os.listdir(self.trials)), ["b", "c", "running"])
        self.assertTrue(os.path.exists(os.path.join(self.keep, "state.json")))
        stale.prune_keeps(1, root=self.project, say=lambda _m: None)           # the release's own prune leaves trials/ alone
        self.assertTrue(os.path.isdir(self.trials))


class Status(unittest.TestCase):
    def test_no_manifest_is_stale_from_the_start(self):
        with tempfile.TemporaryDirectory() as folder:
            result = stale.status(folder)
            self.assertFalse(result["fresh"])
            self.assertIsNone(result["key"])
            self.assertEqual(result["earliest"], "read")



PROJECT_BEFORE = """config_version=5

[application]

config/name="x"

[display]

window/size/viewport_width=1280
"""

PROJECT_WARNINGS = PROJECT_BEFORE.replace("[display]", """[debug]

gdscript/warnings/unsafe_cast=2
gdscript/warnings/directory_rules={
"res://bake": 0,
"res://tools": 0
}

[display]""")


class ProjectWarnings(unittest.TestCase):
    """FEAT.379: project.godot's GDScript warning settings are no bake input; every other setting is."""

    def sha(self, text):
        with tempfile.TemporaryDirectory() as folder:
            path = os.path.join(folder, manifest.GODOT_PROJECT)
            write(path, text)
            return manifest._code_sha(path)

    def test_a_file_without_warnings_sums_as_its_bytes(self):
        import hashlib
        self.assertEqual(self.sha(PROJECT_BEFORE), hashlib.sha256(PROJECT_BEFORE.encode()).hexdigest())

    def test_warning_settings_alone_leave_the_sum(self):
        self.assertEqual(self.sha(PROJECT_WARNINGS), self.sha(PROJECT_BEFORE))
        fewer = PROJECT_WARNINGS.replace('"res://bake": 0,\n', "")
        self.assertEqual(self.sha(fewer), self.sha(PROJECT_BEFORE))

    def test_another_setting_changes_the_sum(self):
        self.assertNotEqual(self.sha(PROJECT_WARNINGS.replace("1280", "1920")), self.sha(PROJECT_BEFORE))
        other_debug = PROJECT_WARNINGS.replace("gdscript/warnings/unsafe_cast=2", "gdscript/warnings/unsafe_cast=2\nsettings/fps/force_fps=30")
        self.assertNotEqual(self.sha(other_debug), self.sha(PROJECT_BEFORE))

if __name__ == "__main__":
    unittest.main()
