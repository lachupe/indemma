"""One folder a release step (bake/step_folders.py): every step declares what it reads and writes, its command names only its own folder,
the runner fails a step that writes or reads outside it, a done step is not run again, and a moved work folder still resolves."""
import ast
import contextlib
import fcntl
import io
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

from bake import bake_inputs, place, recipe, step_folders  # noqa: E402
from bake.shared import manifest, pool_size  # noqa: E402
from bake.shared import paths as store_paths
from bake.shared import store as piece_store
from bake.tools import step_contract  # noqa: E402
from tests import python_test_timeout  # noqa: E402

UNCHECKED = ("1", "1s", "12")
GODOT_EMPTIES_ITS_LAND = ("4",)
WORK = "/nowhere/work"
DRY_COMMANDS = None


def setUpModule():
    global DRY_COMMANDS
    DRY_COMMANDS = dry_run()


def dry_run():
    """{tag: [argv, ...]} of `release.sh --dry-run --work=WORK`."""
    done = subprocess.run(["bash", os.path.join(ROOT, "bake/release.sh"), "--dry-run", "--no-push", "--work=" + WORK, "--map=/nowhere/map"],
                          cwd=ROOT, capture_output=True, text=True, check=True)
    out, tag = {}, None
    for line in done.stdout.splitlines():
        if line.startswith("["):
            tag = line[1:line.index("]")]
        elif line.startswith("    nice -n") and tag is not None:
            out.setdefault(tag, []).append(shlex.split(line)[3:])
    return out


class StoppedChild(unittest.TestCase):
    def test_reaped_group_does_not_replace_the_original_stop(self):
        for second in (False, True):
            child = mock.Mock(pid=123)
            stop = KeyboardInterrupt("first")
            child.wait.side_effect = [stop, KeyboardInterrupt(), 0] if second else [stop, 0]
            with mock.patch("bake.shared.dirty.stop_on"), mock.patch.object(os, "killpg", side_effect=ProcessLookupError), self.assertRaises(KeyboardInterrupt) as caught:
                step_folders.wait_stopping(child)
            self.assertIs(caught.exception, stop)
            self.assertEqual(child.wait.call_count, 3 if second else 2)


class Declared(unittest.TestCase):
    """Static: the recipe's reads and writes, and the commands release.sh prints."""

    @classmethod
    def setUpClass(cls):
        cls.commands = DRY_COMMANDS if DRY_COMMANDS is not None else dry_run()

    def test_every_checked_step_declares_its_reads_and_writes(self):
        bare = [tag for tag, code in recipe.RELEASE_STEPS.items() if tag not in UNCHECKED and not (code.reads or code.writes)]
        self.assertEqual(bare, [], "these steps declare no reads and no writes (bake/recipe.py Code.reads, Code.writes)")

    def test_reads_name_earlier_steps_and_their_declared_outputs(self):
        problems = []
        for tag in recipe.RELEASE_STEPS:
            try:
                step_folders.links(tag)
            except step_folders.Broke as error:
                problems.append(str(error))
        self.assertEqual(problems, [])

    def test_every_transformer_step_declares_the_kinds_its_module_reads(self):
        import importlib
        for tag in step_folders.order():
            entry = recipe.RELEASE_STEPS[tag].entry
            if not entry or not entry.startswith("bake."):
                continue
            inputs = getattr(importlib.import_module(entry), "INPUTS", None)
            if isinstance(inputs, tuple):
                self.assertEqual(sorted(set(inputs) - set(step_folders.kind_reads(tag))), [], tag)

    def test_every_store_kind_has_one_writing_step(self):
        writers = {}
        for tag in step_folders.order():
            for kind in step_folders.kind_writes(tag):
                writers.setdefault(kind, []).append(tag)
        shared = {kind: tags for kind, tags in writers.items() if len(tags) > 1}
        self.assertEqual(shared, {}, "a later step writes a kind an earlier step owns: its readers run again whenever it runs")

    def test_every_file_has_one_writing_step(self):
        writers = {}
        for tag in step_folders.order():
            for name in step_folders.file_writes(tag):
                writers.setdefault(name, []).append(tag)
        shared = {name: tags for name, tags in writers.items() if len(tags) > 1}
        self.assertEqual(shared, {}, "rule 1.3: the step that decides a file writes it, no later step writes it again")

    def test_every_kind_and_file_a_step_reads_from_a_step_is_written_by_an_earlier_one(self):
        steps = step_folders.order()
        first_writer = {}
        for tag in steps:
            for kind in step_folders.kind_writes(tag):
                first_writer.setdefault(kind, tag)
        for tag in steps:
            for kind in step_folders.kind_reads(tag):
                if kind in first_writer:
                    self.assertLessEqual(steps.index(first_writer[kind]), steps.index(tag),
                                         "step %s reads the kind %s before step %s writes it" % (tag, kind, first_writer[kind]))
            for name, producer in step_folders.links(tag).items():
                if producer != step_folders.DATA:
                    self.assertLess(steps.index(producer), steps.index(tag), "step %s reads %s before step %s writes it" % (tag, name, producer))

    def test_the_manifest_step_links_the_done_record_of_every_earlier_step_but_the_verifies(self):
        """`release.sh --no-verify` leaves the verifies out: step 9 must not wait for their records."""
        steps = step_folders.order()
        linked = {producer for name, producer in step_folders.links("9").items() if name.startswith(step_folders.DONE_LINKS + "/")}
        verifies = {tag for tag in steps if recipe.RELEASE_STEPS[tag].entry == "bake.tools.verify"}
        self.assertLessEqual({"7y", "10"}, verifies)
        self.assertEqual(linked, {tag for tag in steps[:steps.index("9")] if tag not in step_folders.OUTSIDE} - verifies)
        self.assertEqual(sorted(step_folders.recorded_steps()), sorted(linked))

    def test_every_release_output_has_one_last_writer_and_the_place_step_links_it(self):
        steps = [tag for tag in recipe.RELEASE_STEPS if tag != "11"]
        last = {}
        for tag in steps:
            for name in step_folders.file_writes(tag):
                last[name] = tag
        missing = sorted(name for name in manifest.OUTPUTS if name not in last)
        self.assertEqual(missing, [], "release outputs no step writes")
        placed = step_folders.links("11")
        wrong = sorted("%s from %s, its last writer is %s" % (name, placed.get(name), last[name]) for name in manifest.OUTPUTS
                       if placed.get(name) != last[name])
        self.assertEqual(wrong, [])

    def test_the_place_step_copies_every_file_it_links(self):
        self.assertEqual(sorted(set(step_folders.links("11")) - set(manifest.OUTPUTS) - {place.STAMP}), [], "linked, but place.py leaves it out")

    def test_every_path_under_the_work_folder_is_the_steps_own(self):
        problems = []
        for tag, commands in self.commands.items():
            for words in commands:
                for word in words:
                    for value in (word, word.partition("=")[2]):
                        if value.startswith(WORK + "/") and not value.startswith("%s/%s/" % (WORK, tag)) and value != "%s/%s" % (WORK, tag):
                            problems.append("%s: %s" % (tag, word))
        self.assertEqual(sorted(set(problems)), [])

    def test_every_godot_run_reads_the_land_from_its_own_in(self):
        problems = []
        for tag, commands in self.commands.items():
            for words in commands:
                if not any(word.endswith("run.sh") for word in words) or tag in GODOT_EMPTIES_ITS_LAND:
                    continue
                fine = [word for word in words if word.startswith("MUME_WORLD_FINE=")]
                if not fine or not fine[0].partition("=")[2].startswith("%s/%s/in" % (WORK, tag)):
                    problems.append(tag)
        self.assertEqual(problems, [])

    def test_static_data_hashes_row_data_files_for_ways_and_shell_members(self):
        self.assertIn("data/cave_shell_waves.json", step_folders.static_data("6c"))
        self.assertIn("data/cave_shell_pilot.json", step_folders.static_data("6c"))
        for tag in ("6w", "8s"):
            sums = step_folders.static_data(tag)
            self.assertIn("data/props/ways.json", sums, tag)
            self.assertIn("tests/way_plate_ratchet.json", sums, tag)
        with tempfile.TemporaryDirectory() as tmp:
            for rel in ("data/cave_shell_waves.json", "data/cave_shell_pilot.json"):
                full = os.path.join(tmp, rel)
                os.makedirs(os.path.dirname(full), exist_ok=True)
                with open(full, "w") as handle:
                    handle.write("v1\n")
            with mock.patch.object(manifest, "PROJECT", tmp):
                first = step_folders.static_data("6c")
                with open(os.path.join(tmp, "data/cave_shell_waves.json"), "w") as handle:
                    handle.write("v2\n")
                second = step_folders.static_data("6c")
            self.assertNotEqual(first["data/cave_shell_waves.json"], second["data/cave_shell_waves.json"])

    def test_ways_steps_run_check_and_forget_against_real_recipe_declarations(self):
        from bake.shared import store as piece_store
        with tempfile.TemporaryDirectory() as tmp:
            work = os.path.join(tmp, "work")
            store_file = os.path.join(tmp, "store", "pieces.sqlite")
            os.makedirs(work)
            def seed(tag, seq):
                out = os.path.join(work, tag, "out")
                os.makedirs(out)
                for name in step_folders.file_writes(tag):
                    path = os.path.join(out, name)
                    if name == "runs":
                        os.makedirs(path)
                    else:
                        with open(path, "w") as handle:
                            handle.write(name + "\n")
                with open(os.path.join(work, tag, step_folders.DONE), "w") as handle:
                    json.dump({"out": step_folders._tree_sums(out), "seq": seq, "transformers": []}, handle)

            for tag in ("2p", "3l", "3r", "5", "6e"):
                seed(tag, 0)
            writer = os.path.join(tmp, "stub_put.py")
            with open(writer, "w") as handle:
                handle.write(
                    "import os, sys\n"
                    "from bake.shared import paths, store\n"
                    "held = store.Store(paths.bake_store())\n"
                    "try:\n"
                    "    with held.tx() as tx:\n"
                    "        for kind in sys.argv[2].split(','):\n"
                    "            if kind:\n"
                    "                tx.put(kind, 'k', 1, sys.argv[1])\n"
                    "        tx.set_step('t-' + sys.argv[1], 'code')\n"
                    "finally:\n"
                    "    held.close()\n"
                    "for name in sys.argv[3].split(','):\n"
                    "    if name:\n"
                    "        with open(os.path.join(sys.argv[4], name), 'w') as out:\n"
                    "            out.write('ok')\n"
                )
            env = {k: v for k, v in os.environ.items() if k != "BAKE_LOCK_HELD"}
            env["MUME_BAKE_STORE"] = store_file
            env["MUME_CACHE"] = os.path.join(tmp, "cache")
            env["PYTHONPATH"] = os.path.abspath(ROOT)
            project = os.path.join(tmp, "project")
            os.makedirs(os.path.join(project, "data"))
            with mock.patch.dict(os.environ, env, clear=True), \
                    mock.patch.object(manifest, "PROJECT", project), \
                    mock.patch.object(step_folders, "WORLD", os.path.join(tmp, "world")), \
                    mock.patch.object(step_folders, "ASSETS", os.path.join(tmp, "assets")), \
                    mock.patch.object(step_folders, "static_sums", return_value={"stub": "1"}), \
                    mock.patch.object(step_folders, "_sources", return_value="src-1"), \
                    mock.patch.object(step_folders, "uses_godot", return_value=False):
                for tag in ("6c", "6w", "8s", "8w"):
                    if tag == "8s":
                        held = piece_store.Store(store_file, create=False)
                        try:
                            steps = step_folders.order()
                            for stage_two in steps[steps.index("7"):steps.index("8s")]:
                                seed(stage_two, held.reader().seq_now())
                        finally:
                            held.close()
                    code_obj = recipe.RELEASE_STEPS[tag]
                    kinds = ",".join(step_folders.kind_writes(tag))
                    files = ",".join(step_folders.file_writes(tag))
                    out_dir = os.path.join(work, tag, "out")
                    with mock.patch.object(recipe, "RELEASE_STEPS", dict(recipe.RELEASE_STEPS, **{tag: code_obj._replace(entry="")})):
                        rc = step_folders.run(tag, work, [sys.executable, writer, tag, kinds, files, out_dir])
                    with open(os.path.join(work, tag, step_folders.LOG)) as log_handle:
                        self.assertEqual(rc, 0, log_handle.read())
                    self.assertTrue(os.path.isfile(os.path.join(work, tag, step_folders.DONE)), tag)
                self.assertEqual(os.listdir(os.path.join(work, "6w", "in")), [])
                self.assertNotIn("cave_shell.bin", os.listdir(os.path.join(work, "8s", "in")))
                self.assertNotIn("front_stairs.var", os.listdir(os.path.join(work, "8s", "in")))
                self.assertEqual(os.listdir(os.path.join(work, "8w", "in")), [])
                removed = step_folders.forget(work, "6w")
                self.assertEqual(removed, ["6w"] + steps[steps.index("7"):steps.index("8s")] + ["8s", "8w"])
                self.assertTrue(os.path.isfile(os.path.join(work, "6c", step_folders.DONE)))
                held = piece_store.Store(store_file, create=False)
                self.addCleanup(held.close)
                self.assertEqual(held.reader().keys("shell_room"), ["k"])
                self.assertEqual(held.reader().step("t-6c")["code"], "code")
            step_folders._writable(tmp)


class MapStamps(unittest.TestCase):
    """The area masks (step 1m, pieces made on MMapper's graph) and the knowledge layer's map-bound files (the terrain facts, the relief
    reading's stamp) are steps of the bake made from this commit's sources; the steps that read the files take them from their in/, the
    masks from the store, and none is committed or read from data/world. No step reads the Pandora map (FEAT.607)."""

    @classmethod
    def setUpClass(cls):
        cls.commands = DRY_COMMANDS if DRY_COMMANDS is not None else dry_run()

    def test_the_area_masks_are_pieces_of_step_1m_read_by_1t_1r_and_5h(self):
        steps = step_folders.order()
        self.assertEqual(recipe.RELEASE_STEPS["1m"].writes, (("store", "area_mask"),))
        for reader in ("1t", "1r", "5h"):
            self.assertIn(("store", "area_mask"), recipe.RELEASE_STEPS[reader].reads, reader)
            self.assertLess(steps.index("1m"), steps.index(reader))

    def test_the_world_bake_and_the_later_stamps_read_them_from_their_own_in(self):
        self.assertNotIn("--facts", self.commands["5"][0])
        for kind in ("fact", "layout_room", "layout_storey", "layout_land", "room_fact"):
            for reader in ("5h", "5"):
                self.assertIn(("store", kind), recipe.RELEASE_STEPS[reader].reads, (reader, kind))
        for kind in ("area_mask", "terrain_fact", "terrain_fact_area", "relief"):
            self.assertIn(("store", kind), recipe.RELEASE_STEPS["5h"].reads, kind)
            self.assertNotIn(("store", kind), recipe.RELEASE_STEPS["5"].reads, kind)
        for reader in ("1m", "1t", "1r", "5h", "5"):
            self.assertFalse([word for word in self.commands[reader][0] if "pandora_match" in word or word.startswith("--match")], reader)

    def test_a_change_of_their_code_is_a_bake_change_and_the_pandora_map_is_none(self):
        from bake import bake_inputs, needs
        from bake.shared import manifest
        rows = [name for tag in ("1m", "1r", "1t") for name in recipe.RELEASE_STEPS[tag].rows]
        entries = [entry for name in rows for entry in manifest.CODE[name]]
        triggers = set(bake_inputs.INPUTS) | manifest.module_trigger_paths(*entries) | bake_inputs.row_tables()
        godot = [path for name in rows for path in manifest.step_row(name).godot]
        reach = set(manifest.gd_files(*godot)) if godot else set()
        for tag in ("1m", "1r", "1t"):
            code = recipe.RELEASE_STEPS[tag]
            python = [code.entry] + [entry for name in code.rows for entry in manifest.step_row(name).python]
            files = list(code.godot) + [os.path.join("tools", module + ".py") if "." not in module else module.replace(".", "/") + ".py"
                                        for module in python]
            self.assertTrue(files, tag)
            for rel in files:
                self.assertNotEqual(bake_inputs.kind_of_path(rel, triggers, reach), "not", (tag, rel))
        with tempfile.TemporaryDirectory() as tmp, \
                mock.patch.object(store_paths, "arda", return_value=os.path.join(tmp, "no-arda")):
            self.assertNotIn("arg:pandora", needs.now("/nowhere/map.xml", project=tmp)["inputs"])
        self.assertNotIn("pandora", needs.HELD_ARGUMENTS)

    def test_no_release_output_is_committed(self):
        tracked = set(subprocess.run(["git", "ls-files", "data/world"], cwd=ROOT, capture_output=True, text=True, check=True).stdout.split())
        committed = sorted(name for name, (kept, _runtime) in manifest.OUTPUTS.items() if kept != "git" and "data/world/" + name in tracked)
        self.assertEqual(committed, [], "a release output kept in the store's pack or the bake's folder is in git")


class StepProject:
    """A made-up recipe of three steps with shell commands, in a work folder, a piece store, a cache and a checkout of its own: what the runner
    watches outside a step's folder is the test's alone, never a .godot or a cache another run writes meanwhile."""

    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.tmp = tmp.name
        self.work = os.path.join(self.tmp, "run", "work")
        self.project = os.path.join(self.tmp, "checkout")
        os.makedirs(self.work)
        os.makedirs(os.path.join(self.project, "data", "world"))
        self.counter = os.path.join(self.tmp, "counter")
        self.sums = {"a": {"a.sh": "1"}, "b": {"b.sh": "1"}, "c": {"c.sh": "1"}}
        self.steps = {
            "a": recipe.Code(writes=("one.txt",)),
            "b": recipe.Code(reads=(("a", "one.txt"),), writes=("two.txt",)),
            "c": recipe.Code(reads=(("a", "*.txt"), ("b", "two.txt")), writes=("three.txt",)),
        }
        env = {k: v for k, v in os.environ.items() if k != "BAKE_LOCK_HELD"}
        env.update({"MUME_BAKE_STORE": os.path.join(self.tmp, "store", "pieces.sqlite"), "BAKE_LOCK": os.path.join(self.tmp, "bake.lock"),
                    "MUME_CACHE": os.path.join(self.tmp, "cache")})
        whole_input_sums = bake_inputs.input_sums
        patches = [mock.patch.dict(os.environ, env, clear=True),
                   mock.patch.object(recipe, "RELEASE_STEPS", self.steps),
                   mock.patch.object(manifest, "PROJECT", self.project),
                   mock.patch.object(bake_inputs, "input_sums",
                                     lambda arguments=None, project=None, *, names=None: whole_input_sums(arguments, self.project if project is None else project, names=names)),
                   mock.patch.object(store_paths, "arda", return_value=os.path.join(self.tmp, "no-arda")),
                   mock.patch.object(step_folders, "WORLD", os.path.join(self.project, "data", "world")),
                   mock.patch.object(step_folders, "ASSETS", os.path.join(self.project, "assets")),
                   mock.patch.object(step_folders, "static_sums", side_effect=lambda tag: dict(self.sums[tag]))]
        for patch in patches:
            patch.start()
            self.addCleanup(patch.stop)
        self.addCleanup(self.writable)

    def writable(self):
        if os.path.isdir(self.tmp):
            step_folders._writable(self.tmp)

    def command(self, tag, script=None):
        own = os.path.join(self.work, tag)
        standard = {
            "a": "echo a >> %s; echo one > %s/out/one.txt" % (self.counter, own),
            "b": "echo b >> %s; cat %s/in/one.txt > %s/out/two.txt" % (self.counter, own, own),
            "c": "echo c >> %s; cat %s/in/one.txt %s/in/two.txt > %s/out/three.txt" % (self.counter, own, own, own),
        }
        return ["bash", "-c", script if script is not None else standard[tag]]

    def seed_done(self):
        outputs = {"a": ("one.txt", "one\n"), "b": ("two.txt", "one\n"), "c": ("three.txt", "one\none\n")}
        for tag, (name, text) in outputs.items():
            step_folders.prepare(self.work, tag, self.command(tag))
            with open(os.path.join(self.work, tag, "out", name), "w") as handle:
                handle.write(text)
            step_folders.check(self.work, tag)

    def run_all(self, **scripts):
        codes = {}
        for tag in self.steps:
            codes[tag] = step_folders.run(tag, self.work, self.command(tag, scripts.get(tag)))
            if codes[tag]:
                break
        return codes

    def ran(self):
        if not os.path.exists(self.counter):
            return []
        with open(self.counter) as handle:
            ran = handle.read().split()
        os.remove(self.counter)
        return ran

    def log(self, tag):
        with open(os.path.join(self.work, tag, step_folders.LOG)) as handle:
            return handle.read()


class Runner(StepProject, unittest.TestCase):
    def test_filtered_entry_is_consumed_once_only_on_successful_run(self):
        from bake.people import transform_people
        self.steps["a"] = self.steps["a"]._replace(reads=(("store", "entry"),))
        store = piece_store.Store(store_paths.bake_store())
        self.addCleanup(store.close)
        command = self.command("a")
        with mock.patch.dict(recipe.TRANSFORMERS, {self.steps["a"].entry: transform_people.STEP}):
            self.assertEqual(step_folders.run("a", self.work, command), 0)
            with store.tx() as tx:
                tx.put("entry", "irrelevant#rooms#x", {}, "ingest")
            before = step_folders._done_record(self.work, "a")
            self.assertTrue(step_folders.done(self.work, "a"))
            self.assertEqual(step_folders._done_record(self.work, "a"), before)
            self.assertEqual(step_folders.run("a", self.work, command), 0)
            after = step_folders._done_record(self.work, "a")
            self.assertEqual(after["kinds"], store.reader().seqs(["entry"]))
            self.assertEqual(after["out"], before["out"])
            with mock.patch.object(piece_store.Tx, "moved", side_effect=AssertionError):
                self.assertTrue(step_folders.done(self.work, "a"))
            with store.tx() as tx:
                tx.put("entry", "data/overlays/layout_hand.json#rooms#x", {"culture": "elven"}, "ingest")
            self.assertIn("entry", step_folders.why_not(self.work, "a"))

    def test_one_declared_piece_ignores_siblings_but_tracks_removal_and_contract_changes(self):
        self.steps["a"] = self.steps["a"]._replace(reads=(("store", "layout_room"),), single_keys=(("layout_room", "meta"),))
        store = piece_store.Store(store_paths.bake_store())
        self.addCleanup(store.close)
        with store.tx() as tx:
            tx.put("layout_room", "meta", {"schema": 1}, "layout_rooms")
        self.assertEqual(step_folders.run("a", self.work, self.command("a")), 0)
        with store.tx() as tx:
            tx.put("layout_room", "other", {"position": 2}, "layout_rooms")
        self.assertTrue(step_folders.done(self.work, "a"))
        with store.tx() as tx:
            tx.remove("layout_room", "meta", "layout_rooms")
        self.assertIn("layout_room", step_folders.why_not(self.work, "a"))
        self.steps["a"] = self.steps["a"]._replace(single_keys=())
        self.assertIn("declared input keys", step_folders.why_not(self.work, "a"))

    def test_three_steps_run_and_each_reads_through_its_links(self):
        self.assertEqual(self.run_all(), {"a": 0, "b": 0, "c": 0})
        self.assertEqual(self.ran(), ["a", "b", "c"])
        link = os.path.join(self.work, "c", "in", "two.txt")
        self.assertTrue(os.path.islink(link))
        self.assertFalse(os.path.isabs(os.readlink(link)))
        self.assertFalse(os.path.exists(os.path.join(self.work, "c", "tmp")))
        with open(os.path.join(self.work, "c", "out", "three.txt")) as handle:
            self.assertEqual(handle.read(), "one\none\n")

    def test_a_step_that_writes_into_another_steps_folder_fails_naming_the_file(self):
        stray = os.path.join(self.work, "a", "stray.txt")
        codes = self.run_all(b="cat %s/b/in/one.txt > %s/b/out/two.txt; echo x > %s" % (self.work, self.work, stray))
        self.assertEqual(codes["b"], 1)
        self.assertIn(stray, self.log("b"))
        self.assertFalse(os.path.exists(os.path.join(self.work, "b", step_folders.DONE)))

    def test_a_step_that_leaves_an_undeclared_name_fails(self):
        codes = self.run_all(a="echo one > %s/a/out/one.txt; echo x > %s/a/out/extra.txt" % (self.work, self.work))
        self.assertEqual(codes["a"], 1)
        self.assertIn("extra.txt", self.log("a"))

    def test_a_step_that_misses_a_declared_output_fails(self):
        codes = self.run_all(a="true")
        self.assertEqual(codes["a"], 1)
        self.assertIn("one.txt", self.log("a"))

    @python_test_timeout.skip_without_sandbox(reason="running as root bypasses read-only mode bits" if os.geteuid() == 0 else "")
    def test_a_step_cannot_write_into_its_in(self):
        codes = self.run_all(b="echo x > %s/b/in/new.txt && cat %s/b/in/one.txt > %s/b/out/two.txt" % (self.work, self.work, self.work))
        self.assertNotEqual(codes["b"], 0)
        codes = self.run_all(b="echo x > %s/b/in/one.txt; cat %s/b/in/one.txt > %s/b/out/two.txt" % (self.work, self.work, self.work))
        with open(os.path.join(self.work, "a", "out", "one.txt")) as handle:
            self.assertEqual(handle.read(), "one\n")

    def test_a_step_that_writes_under_data_fails(self):
        target = os.path.join(manifest.PROJECT, "data", "step-folders-test-%d.txt" % os.getpid())
        self.addCleanup(lambda: os.path.exists(target) and os.remove(target))
        codes = self.run_all(a="echo one > %s/a/out/one.txt; echo x > %s" % (self.work, target))
        self.assertEqual(codes["a"], 1)
        self.assertIn(target, self.log("a"))

    def test_a_python_step_that_reads_another_steps_file_it_does_not_declare_fails(self):
        module = os.path.join(self.tmp, "code", "foldtest", "reader.py")
        os.makedirs(os.path.dirname(module))
        open(os.path.join(os.path.dirname(module), "__init__.py"), "w").close()
        with open(module, "w") as handle:
            handle.write("import sys\nopen(sys.argv[1]).read()\nopen(sys.argv[2], 'w').write('x')\n")
        self.run_all()
        self.steps["c"] = recipe.Code(reads=(("b", "two.txt"),), writes=("three.txt",), entry="foldtest.reader")
        with mock.patch.dict(os.environ, {"PYTHONPATH": os.path.dirname(os.path.dirname(module)) + os.pathsep + ROOT}):
            code = step_folders.run("c", self.work, [sys.executable, "-m", "foldtest.reader", os.path.join(self.work, "a", "out", "one.txt"),
                                                     os.path.join(self.work, "c", "out", "three.txt")])
        self.assertEqual(code, 1)
        self.assertIn("work/a/out/one.txt", self.log("c"))
        with mock.patch.dict(os.environ, {"PYTHONPATH": os.path.dirname(os.path.dirname(module)) + os.pathsep + ROOT}):
            code = step_folders.run("c", self.work, [sys.executable, "-m", "foldtest.reader", os.path.join(self.work, "c", "in", "two.txt"),
                                                     os.path.join(self.work, "c", "out", "three.txt")])
        self.assertEqual(code, 0, self.log("c"))

    def test_a_run_notes_what_of_its_row_it_used(self):
        code = os.path.join(self.tmp, "code")
        os.makedirs(os.path.join(code, "foldtest"))
        for name, text in (("__init__.py", ""), ("entry.py", "import os, sys\n"
                                                 "from bake.shared import paths, store\n"
                                                 "inside, out = sys.argv[1:]\n"
                                                 "text = open(os.path.join(inside, 'one.txt')).read() if os.path.exists(os.path.join(inside, 'two.txt')) else ''\n"
                                                 "held = store.Store(paths.bake_store())\n"
                                                 "held.reader().get('room', 'nowhere')\n"
                                                 "held.close()\n"
                                                 "open(out, 'w').write(text)\n")):
            with open(os.path.join(code, "foldtest", name), "w") as handle:
                handle.write(text)
        self.steps["a"] = recipe.Code(writes=("one.txt", "spare.txt"))
        self.steps["c"] = recipe.Code(reads=(("a", "*.txt"), ("b", "two.txt"), ("store", "room"), ("store", "exit")), writes=("three.txt",), entry="foldtest.entry")
        own = os.path.join(self.work, "a", "out")
        self.assertEqual(step_folders.run("a", self.work, self.command("a", "echo one > %s/one.txt; echo spare > %s/spare.txt" % (own, own))), 0, self.log("a"))
        self.assertEqual(step_folders.run("b", self.work, self.command("b")), 0, self.log("b"))
        with mock.patch.dict(os.environ, {"PYTHONPATH": code + os.pathsep + ROOT}):
            status = step_folders.run("c", self.work, [sys.executable, "-m", "foldtest.entry", os.path.join(self.work, "c", "in"),
                                                       os.path.join(self.work, "c", "out", "three.txt")])
        self.assertEqual(status, 0, self.log("c"))
        self.assertEqual(step_folders._done_record(self.work, "c")["touched"], {"opened": ["one.txt"], "asked": ["two.txt"], "kinds": ["room"]})
        self.assertNotIn("touched", step_folders._done_record(self.work, "b"))
        said = step_contract.held_against("c", self.work)
        for line in ("files it never opened: spare.txt", "files it only looked for: two.txt", "pieces it never read: exit",
                     "cut a row only by a run that worked everything out"):
            self.assertIn(line, said)
        self.assertIn("kept no list", step_contract.held_against("b", self.work))
        self.assertRegex(step_contract.use_overview(self.work), r"^c +Python +opened +1 of +3 files, read +1 of +2 kinds of pieces$")

    def run_module(self, source):
        code = os.path.join(self.tmp, "code")
        os.makedirs(os.path.join(code, "foldtest"))
        for name, text in (("__init__.py", ""), ("entry.py", source)):
            with open(os.path.join(code, "foldtest", name), "w") as handle:
                handle.write(text)
        self.steps["a"] = recipe.Code(writes=("one.txt",), entry="foldtest.entry")
        with mock.patch.dict(os.environ, {"PYTHONPATH": code + os.pathsep + ROOT}):
            status = step_folders.run("a", self.work, [sys.executable, "-m", "foldtest.entry", os.path.join(self.work, "a", "out", "one.txt")])
        self.assertEqual(status, 0, self.log("a"))

    def test_a_step_its_workers_and_its_children_run_with_numpys_wish_for_huge_pages_off(self):
        os.environ.pop("NUMPY_MADVISE_HUGEPAGE", None)
        self.run_module("import json, multiprocessing, subprocess, sys\n"
                        "import numpy\n"
                        "ask = numpy._core.multiarray._get_madvise_hugepage\n"
                        "def worker(_):\n    return ask()\n"
                        "with multiprocessing.get_context('fork').Pool(1) as pool:\n    said = [ask()] + pool.map(worker, [0])\n"
                        "child = 'import numpy; print(int(numpy._core.multiarray._get_madvise_hugepage()))'\n"
                        "said.append(bool(int(subprocess.run([sys.executable, '-c', child], capture_output=True, text=True, check=True).stdout)))\n"
                        "with open(sys.argv[1], 'w') as handle:\n    json.dump(said, handle)\n")
        with open(os.path.join(self.work, "a", "out", "one.txt")) as handle:
            self.assertEqual(json.load(handle), [False, False, False])

    def test_the_log_names_the_user_and_system_seconds_of_a_step_with_its_workers(self):
        self.run_module("import json, multiprocessing, os, sys, time\n"
                        "def worker(_):\n"
                        "    while time.process_time() < 0.6:\n        os.stat('/')\n"
                        "    used = os.times()\n    return used.user, used.system\n"
                        "with multiprocessing.get_context('fork').Pool(2) as pool:\n    used = pool.map(worker, range(2), chunksize=1)\n"
                        "    pool.close()\n    pool.join()\n"
                        "with open(sys.argv[1], 'w') as handle:\n    json.dump(used, handle)\n")
        found = re.findall(r"^step seconds, child processes included: user ([0-9.]+), system ([0-9.]+)$", self.log("a"), re.M)
        self.assertEqual(len(found), 1, self.log("a"))
        with open(os.path.join(self.work, "a", "out", "one.txt")) as handle:
            workers = json.load(handle)
        for said, spent in zip(found[0], zip(*workers, strict=True), strict=True):
            self.assertGreaterEqual(float(said) + 0.1, max(spent))
        self.assertGreaterEqual(sum(map(float, found[0])), 0.6)

    def test_a_done_step_is_not_run_again_and_a_removed_one_is(self):
        self.seed_done()
        self.assertEqual(self.run_all(), {"a": 0, "b": 0, "c": 0})
        self.assertEqual(self.ran(), [])
        self.assertEqual(step_folders.forget(self.work, "b"), ["b", "c"])
        self.run_all()
        self.assertEqual(self.ran(), ["b", "c"])

    def map_step(self, seed, form, sources=("map",)):
        self.steps["a"] = recipe.Code(writes=("one.txt",), sources=sources)
        standard = "echo a >> %s; echo one > %s/a/out/one.txt" % (self.counter, self.work)
        return {"a": ["bash", "-c", standard, "x"] + form(seed)}

    def check_map_change(self, seed, form, sources=("map",)):
        with open(os.path.join(seed, "map.txt"), "w") as handle:
            handle.write("room 1\n")
        first = self.map_step(seed, form, sources)
        for tag in self.steps:
            self.assertEqual(step_folders.run(tag, self.work, first.get(tag) or self.command(tag)), 0)
        self.ran()
        self.assertEqual(step_folders.why_not(self.work, "a", first["a"]), "")
        self.assertEqual(step_folders.why_not(self.work, "a"), "")
        with open(os.path.join(seed, "map.txt"), "a") as handle:
            handle.write("room 2\n")
        self.assertIn("its sources changed", step_folders.why_not(self.work, "a", first["a"]))
        self.assertIn("its sources changed", step_folders.why_not(self.work, "a"))
        for tag in self.steps:
            self.assertEqual(step_folders.run(tag, self.work, first.get(tag) or self.command(tag)), 0)
        self.assertEqual(self.ran(), ["a"])

    def test_a_changed_map_runs_the_step_and_the_same_output_leaves_the_later_steps_done(self):
        seed = os.path.join(self.tmp, "map")
        os.makedirs(seed)
        self.check_map_change(seed, lambda path: ["--map=" + path], sources=True)

    def test_a_map_given_as_two_words_counts(self):
        seed = os.path.join(self.tmp, "map")
        os.makedirs(seed)
        self.check_map_change(seed, lambda path: ["--map", path])

    def test_a_map_under_the_work_folder_counts_and_a_done_step_stays_done(self):
        seed = os.path.join(self.work, "seed-map")
        os.makedirs(seed)
        self.check_map_change(seed, lambda path: ["--map=" + path])

    def test_a_map_relative_to_the_project_counts(self):
        seed = tempfile.mkdtemp(dir=os.path.join(manifest.PROJECT, "data"), prefix="step-folders-map-")
        self.addCleanup(shutil.rmtree, seed, True)
        self.check_map_change(seed, lambda path: ["--map=" + os.path.relpath(path, manifest.PROJECT)])

    def test_a_changed_arda_folder_its_command_names_runs_the_step(self):
        arda = os.path.join(self.tmp, "arda")
        os.makedirs(arda)
        with open(os.path.join(arda, "dem.txt"), "w") as handle:
            handle.write("1\n")
        seed = os.path.join(self.tmp, "map")
        os.makedirs(seed)
        first = self.map_step(seed, lambda path: ["--map", path, "--arda", arda])
        for tag in self.steps:
            self.assertEqual(step_folders.run(tag, self.work, first.get(tag) or self.command(tag)), 0)
        self.assertEqual(step_folders.why_not(self.work, "a", first["a"]), "")
        with open(os.path.join(arda, "dem.txt"), "a") as handle:
            handle.write("2\n")
        self.assertIn("its sources changed", step_folders.why_not(self.work, "a", first["a"]))
        self.assertIn("its sources changed", step_folders.why_not(self.work, "a"))

    def test_the_pandora_map_is_no_source_of_any_step(self):
        pandora = os.path.join(self.tmp, "pandora.xml")
        with open(pandora, "w") as handle:
            handle.write("<map/>\n")
        seed = os.path.join(self.tmp, "map")
        os.makedirs(seed)
        first = self.map_step(seed, lambda path: ["--map=" + path])
        with mock.patch.dict(os.environ, {"PANDORA_MAP": pandora}):
            for tag in self.steps:
                self.assertEqual(step_folders.run(tag, self.work, first.get(tag) or self.command(tag)), 0)
            self.assertEqual(step_folders.why_not(self.work, "a", first["a"]), "")
            with open(pandora, "a") as handle:
                handle.write("<room/>\n")
            self.assertEqual(step_folders.why_not(self.work, "a", first["a"]), "")

    def test_a_changed_code_sum_runs_the_step_and_every_step_reading_what_changed(self):
        self.seed_done()
        self.sums["a"]["a.sh"] = "2"
        self.run_all(a="echo a >> %s; echo another > %s/a/out/one.txt" % (self.counter, self.work))
        self.assertEqual(self.ran(), ["a", "b", "c"])

    def test_a_step_that_makes_the_same_output_again_leaves_the_later_steps_done(self):
        self.seed_done()
        self.sums["a"]["a.sh"] = "2"
        self.run_all()
        self.assertEqual(self.ran(), ["a"])

    def test_manual_takes_the_steps_before_its_start_as_they_are(self):
        self.seed_done()
        self.sums["a"]["a.sh"] = "2"
        step_folders.forget(self.work, "c")
        for tag in self.steps:
            step_folders.run(tag, self.work, self.command(tag), manual_from="c")
        self.assertEqual(self.ran(), ["c"])

    def test_a_moved_work_folder_runs_nothing_and_every_link_resolves(self):
        self.seed_done()
        moved = os.path.join(self.tmp, "elsewhere", "work")
        os.makedirs(os.path.dirname(moved))
        shutil.move(self.work, moved)
        self.work = moved
        self.assertEqual(self.run_all(), {"a": 0, "b": 0, "c": 0})
        self.assertEqual(self.ran(), [])
        for tag in self.steps:
            for name in os.listdir(os.path.join(moved, tag, "in")):
                self.assertTrue(os.path.exists(os.path.join(moved, tag, "in", name)), (tag, name))

    def test_a_step_that_writes_an_undeclared_piece_kind_fails(self):
        writer = os.path.join(self.tmp, "writer.py")
        with open(writer, "w") as handle:
            handle.write("from bake.shared import paths, store\nheld = store.Store(paths.bake_store())\n"
                         "with held.tx() as tx:\n    tx.put('stray_kind', 'k', 1, 'stray')\n")
        codes = self.run_all(a="echo one > %s/a/out/one.txt; PYTHONPATH=%s %s %s" % (self.work, ROOT, sys.executable, writer))
        self.assertEqual(codes["a"], 1)
        self.assertIn("stray_kind", self.log("a"))

    def test_a_step_with_sources_runs_again_when_a_source_changed_and_not_otherwise(self):
        self.steps["a"] = recipe.Code(writes=("one.txt",), sources=True)
        sums = {"map": "1"}
        with mock.patch("bake.bake_inputs.input_sums", side_effect=lambda *args, **kwargs: dict(sums)):
            self.assertEqual(self.run_all(), {"a": 0, "b": 0, "c": 0})
            self.ran()
            self.run_all()
            self.assertEqual(self.ran(), [])
            sums["map"] = "2"
            self.run_all()
            self.assertEqual(self.ran(), ["a"])

    def test_a_failed_exit_still_reports_what_it_wrote_outside_its_folder(self):
        elsewhere = os.path.join(self.work, "c", "stray.txt")
        os.makedirs(os.path.dirname(elsewhere), exist_ok=True)
        code = step_folders.run("a", self.work, self.command("a", "echo x > %s; exit 3" % elsewhere))
        self.assertEqual(code, 3)
        self.assertIn("stray.txt", self.log("a"))
        self.assertIn("outside its folder", self.log("a"))

    def test_flat_cache_writes_keep_only_the_two_entry_formats(self):
        step_folders.prepare(self.work, "a", self.command("a"))
        with open(os.path.join(self.work, "a", "out", "one.txt"), "w") as handle:
            handle.write("one")
        bad = []
        for kind in ("bake-arda", "bake-story"):
            folder = store_paths.cache(kind)
            nested = os.path.join(folder, "nested")
            link = os.path.join(folder, "f" * 64 + ".pkl")
            os.mkdir(nested)
            os.symlink(self.project, link)
            bad.extend((nested, link))
            wrong = ".reads.json" if kind == "bake-arda" else ".code.json"
            for name in ("extra.pkl", "e" * 64 + ".pkl.9.part", "a" * 64 + wrong):
                path = os.path.join(folder, name)
                open(path, "wb").close()
                bad.append(path)
        with self.assertRaises(step_folders.Broke) as caught:
            step_folders.check(self.work, "a")
        for path in bad:
            self.assertIn(path, str(caught.exception))

    def test_flat_cache_entries_can_be_published_and_pruned(self):
        from bake.shared import surface_resume
        folder = store_paths.cache("bake-story")
        partial = os.path.join(folder, "d" * 64 + ".parts.json.123456.part")
        open(partial, "wb").close()
        step_folders.prepare(self.work, "a", self.command("a"))
        with open(os.path.join(self.work, "a", "out", "one.txt"), "w") as handle:
            handle.write("one")
        with mock.patch.object(surface_resume, "_alive", return_value=False):
            surface_resume.save(folder, "a" * 64, {"shifts": b"{}"}, {}, [])
        self.assertFalse(os.path.exists(partial))
        for prefix in ("", "pictures-"):
            for suffix in (".pkl", ".code.json"):
                open(os.path.join(store_paths.cache("bake-arda"), prefix + "b" * 64 + suffix), "wb").close()
        step_folders.check(self.work, "a")

    def test_a_kind_the_record_says_was_written_counts_though_the_journal_saw_no_change(self):
        step_folders.prepare(self.work, "a", self.command("a"))
        with open(os.path.join(self.work, "a", "out", "one.txt"), "w") as handle:
            handle.write("one\n")
        with self.assertRaises(step_folders.Broke) as caught:
            step_folders.check(self.work, "a", {"reads": [], "kinds": {}, "written": ["undeclared_same_value"]})
        self.assertIn("undeclared_same_value", str(caught.exception))

    def test_a_kind_the_record_says_was_read_and_the_step_does_not_declare_fails(self):
        step_folders.prepare(self.work, "a", self.command("a"))
        with open(os.path.join(self.work, "a", "out", "one.txt"), "w") as handle:
            handle.write("one\n")
        with self.assertRaises(step_folders.Broke) as caught:
            step_folders.check(self.work, "a", {"reads": [], "kinds": {"undeclared_read": 0}})
        self.assertIn("read piece kind undeclared_read, which it does not declare", str(caught.exception))

    def test_forget_removes_the_step_rows_of_the_transformers_the_steps_recorded(self):
        held = piece_store.Store(store_paths.bake_store())
        try:
            with held.tx() as tx:
                tx.db.execute("INSERT OR REPLACE INTO step VALUES ('keepme', 'c', 0)")
                seq = tx.seq
        finally:
            held.close()
        for tag, names in (("a", []), ("b", ["dirty_step"])):
            self.assertEqual(self.run_all().get(tag, 0), 0)
        with open(os.path.join(self.work, "b", step_folders.DONE)) as handle:
            record = json.load(handle)
        record["transformers"] = ["dirty_step"]
        record["seq"] = seq
        with open(os.path.join(self.work, "b", step_folders.DONE), "w") as handle:
            json.dump(record, handle)
        held = piece_store.Store(store_paths.bake_store())
        try:
            with held.tx() as tx:
                tx.db.execute("INSERT OR REPLACE INTO step VALUES ('dirty_step', 'c', ?)", (seq,))
        finally:
            held.close()
        step_folders.forget(self.work, "b", cold=True)
        held = piece_store.Store(store_paths.bake_store())
        try:
            names = [row[0] for row in held.db.execute("SELECT name FROM step ORDER BY name")]
        finally:
            held.close()
        self.assertNotIn("dirty_step", names)
        self.assertIn("keepme", names)

    def test_a_restart_keeps_the_reuse_records_and_a_cold_one_forgets_the_owners_of_the_kinds_the_steps_write(self):
        self.steps["b"] = recipe.Code(reads=(("a", "one.txt"),), writes=("two.txt", ("store", "b_kind")))
        held = piece_store.Store(store_paths.bake_store())
        try:
            with held.tx() as tx:
                tx.put("b_kind", "k", 1, "b_step")
                tx.db.execute("INSERT OR REPLACE INTO step VALUES ('b_step', 'c', 0)")
                tx.db.execute("INSERT OR REPLACE INTO step VALUES ('keepme', 'c', 0)")
        finally:
            held.close()

        def names():
            held = piece_store.Store(store_paths.bake_store())
            try:
                return [row[0] for row in held.db.execute("SELECT name FROM step ORDER BY name")]
            finally:
                held.close()

        step_folders.forget(self.work, "b")
        self.assertIn("b_step", names())
        step_folders.forget(self.work, "b", cold=True)
        self.assertNotIn("b_step", names())
        self.assertIn("keepme", names())

    def test_a_step_is_not_done_when_a_data_file_it_names_changed(self):
        held = os.path.join(self.tmp, "bands.json")
        with open(held, "w") as handle:
            handle.write("1")
        self.steps["a"] = recipe.Code(writes=("one.txt",), data=(held,))
        self.assertEqual(self.run_all(), {"a": 0, "b": 0, "c": 0})
        self.ran()
        self.run_all()
        self.assertEqual(self.ran(), [])
        with open(held, "w") as handle:
            handle.write("2")
        self.run_all()
        self.assertEqual(self.ran(), ["a"])

    def test_a_step_is_done_only_while_the_assets_it_read_are_unchanged(self):
        from bake.shared import reads

        model = os.path.join(self.tmp, "assets", "house.glb")
        os.makedirs(os.path.dirname(model))
        with mock.patch.object(step_folders, "ASSETS", os.path.dirname(model)):
            for content in (b"initial", b"resized"):
                step_folders.prepare(self.work, "a", self.command("a"))
                with open(os.path.join(self.work, "a", "out", "one.txt"), "w") as handle:
                    handle.write("one\n")
                record = reads.Recording()
                record.add("f", model)
                step_folders.check(self.work, "a", {"reads": record.fingerprint(step_folders.step_names(self.work))})
                self.assertTrue(step_folders.done(self.work, "a"))
                with open(model, "wb") as handle:
                    handle.write(content)
                self.assertIn("house.glb", step_folders.why_not(self.work, "a"))

    def test_a_step_is_not_done_when_a_kind_it_wrote_changed_in_the_store(self):
        writer = os.path.join(self.tmp, "writer.py")
        with open(writer, "w") as handle:
            handle.write("import sys\nfrom bake.shared import paths, store\nheld = store.Store(paths.bake_store())\n"
                         "with held.tx() as tx:\n    tx.put('made_kind', 'k', sys.argv[1], 'x')\n")
        self.steps["a"] = recipe.Code(writes=("one.txt", ("store", "made_kind")))
        command = ["bash", "-c", "echo one > %s/a/out/one.txt; PYTHONPATH=%s %s %s first" % (self.work, ROOT, sys.executable, writer)]
        self.assertEqual(step_folders.run("a", self.work, command), 0, self.log("a"))
        self.assertEqual(step_folders.why_not(self.work, "a", command), "")
        subprocess.run([sys.executable, writer, "second"], env=dict(os.environ, PYTHONPATH=ROOT), check=True)
        self.assertIn("wrote changed", step_folders.why_not(self.work, "a", command))

    def test_the_names_the_read_check_maps_cover_both_paths_of_a_symlinked_work_folder_and_of_data_world(self):
        link = os.path.join(self.tmp, "linked")
        os.symlink(self.work, link)
        names = step_folders.step_names(link)
        self.assertIn(os.path.realpath(self.work), names)
        self.assertIn(os.path.abspath(link), names)
        self.assertIn(os.path.realpath(step_folders.WORLD), names)
        self.assertIn(os.path.abspath(step_folders.WORLD), names)

    def test_a_kept_fingerprint_names_a_step_folder_by_both_its_paths(self):
        from bake.shared import reads
        folder = os.path.join(self.tmp, "real", "7")
        os.makedirs(os.path.join(folder, "tmp"))
        link = os.path.join(self.tmp, "alias")
        os.symlink(os.path.join(self.tmp, "real"), link)
        with mock.patch.dict(os.environ, {"BAKE_STEP_SCRATCH": os.path.join(link, "7", "tmp")}):
            names = reads.step_names()
        self.assertIn(os.path.join(self.tmp, "real", "7"), names)
        self.assertIn(os.path.join(link, "7"), names)

    def test_the_transformers_a_step_ran_come_from_its_record_and_not_from_the_step_table(self):
        step_folders.prepare(self.work, "a", self.command("a"))
        with open(os.path.join(self.work, "a", "out", "one.txt"), "w") as handle:
            handle.write("one\n")
        held = piece_store.Store(store_paths.bake_store())
        try:
            with held.tx() as tx:
                tx.set_step("previous_step", "c")
        finally:
            held.close()
        done = step_folders.check(self.work, "a", {"reads": [], "kinds": {}, "transformers": ["mine"]})
        self.assertEqual(done["transformers"], ["mine"])

    def test_a_recording_collects_the_steps_whose_rows_a_run_wrote(self):
        held = piece_store.Store(store_paths.bake_store())
        try:
            with piece_store.recording() as collector, held.tx() as tx:
                tx.set_step("one_step", "c")
        finally:
            held.close()
        self.assertEqual(sorted(collector.steps), ["one_step"])

    def test_forget_leaves_the_step_row_of_an_earlier_step_and_takes_a_warm_one_the_record_names(self):
        held = piece_store.Store(store_paths.bake_store())
        try:
            with held.tx() as tx:
                tx.set_step("earlier", "c")
                seq = tx.seq
                tx.db.execute("INSERT OR REPLACE INTO step VALUES ('warm', 'c', 0)")
        finally:
            held.close()
        self.assertEqual(self.run_all(), {"a": 0, "b": 0, "c": 0})
        with open(os.path.join(self.work, "b", step_folders.DONE)) as handle:
            record = json.load(handle)
        record["transformers"], record["seq"] = ["warm"], seq
        with open(os.path.join(self.work, "b", step_folders.DONE), "w") as handle:
            json.dump(record, handle)
        step_folders.forget(self.work, "b", cold=True)
        held = piece_store.Store(store_paths.bake_store())
        try:
            names = [row[0] for row in held.db.execute("SELECT name FROM step ORDER BY name")]
        finally:
            held.close()
        self.assertIn("earlier", names)
        self.assertNotIn("warm", names)

    def test_a_good_run_is_kept_and_a_moved_folder_restarts_from_any_step(self):
        self.seed_done()
        scratch = os.path.join(self.tmp, "scratch")
        with mock.patch.object(step_folders.paths, "scratch", return_value=scratch):
            kept = step_folders.keep_good(self.work, "label")
            self.assertTrue(os.path.isdir(kept))
            self.assertFalse(os.path.exists(self.work))
            self.assertTrue(kept.startswith(os.path.join(scratch, "bake-kept")))
        self.work = kept
        self.assertEqual(self.run_all(), {"a": 0, "b": 0, "c": 0})
        self.assertEqual(self.ran(), [])
        step_folders.forget(self.work, "b")
        self.run_all()
        self.assertEqual(self.ran(), ["b", "c"])

    def test_the_sweep_keeps_only_the_newest_good_run(self):
        scratch = os.path.join(self.tmp, "scratch")
        with mock.patch.object(step_folders.paths, "scratch", return_value=scratch):
            first = os.path.join(self.tmp, "w1")
            second = os.path.join(self.tmp, "w2")
            for work in (first, second):
                os.makedirs(os.path.join(work, "a"))
            one = step_folders.keep_good(first, "x")
            os.utime(one, (1, 1))
            two = step_folders.keep_good(second, "x")
            step_folders.sweep()
            self.assertFalse(os.path.exists(one))
            self.assertTrue(os.path.exists(two))

    def test_preview_work_folder_outside_repo_accepts_own_files_and_refuses_outside_writes(self):
        enclosing = os.path.join(self.tmp, "preview-enclosing")
        enclosing_work = os.path.join(enclosing, "steps")
        os.makedirs(enclosing_work)
        with mock.patch.dict(os.environ, {"MUME_BAKE_STORE": os.path.join(enclosing, "pieces.sqlite")}):
            self.work = enclosing_work
            own_a = os.path.join(self.work, "a")
            ok_cmd = self.command("a", "echo one > %s/out/one.txt; echo scratch > %s/tmp/note.txt" % (own_a, own_a))
            self.assertEqual(step_folders.run("a", self.work, ok_cmd), 0, self.log("a"))
            self.assertTrue(os.path.isfile(os.path.join(own_a, step_folders.DONE)))
            own_b = os.path.join(self.work, "b")
            escape = os.path.join(enclosing, "escape.txt")
            bad_cmd = self.command("b", "cat %s/in/one.txt > %s/out/two.txt; echo bad > %s" % (own_b, own_b, escape))
            self.assertEqual(step_folders.run("b", self.work, bad_cmd), 1)
            self.assertIn("broke its folder rule", self.log("b"))
            self.assertIn(escape, self.log("b"))

        preview = os.path.join(self.tmp, "preview-separate")
        preview_work = os.path.join(preview, "steps")
        store_dir = os.path.join(preview, "store")
        logs_dir = os.path.join(preview, "logs")
        for folder_path in (preview_work, store_dir, logs_dir):
            os.makedirs(folder_path)
        runner_log = os.path.join(logs_dir, "people.log")
        with open(runner_log, "w") as handle:
            handle.write("started\n")
        with mock.patch.dict(os.environ, {"MUME_BAKE_STORE": os.path.join(store_dir, "pieces.sqlite")}):
            self.work = preview_work
            own_a = os.path.join(self.work, "a")
            ok_cmd = self.command("a", "echo one > %s/out/one.txt; echo line >> %s" % (own_a, runner_log))
            self.assertEqual(step_folders.run("a", self.work, ok_cmd), 0, self.log("a"))
            self.assertTrue(os.path.isfile(os.path.join(own_a, step_folders.DONE)))
            own_b = os.path.join(self.work, "b")
            stray_store = os.path.join(store_dir, "stray.txt")
            bad_store_cmd = self.command("b", "cat %s/in/one.txt > %s/out/two.txt; echo bad > %s" % (own_b, own_b, stray_store))
            self.assertEqual(step_folders.run("b", self.work, bad_store_cmd), 1)
            self.assertIn("broke its folder rule", self.log("b"))
            self.assertIn(stray_store, self.log("b"))
            os.remove(stray_store)
            stray_work = os.path.join(preview_work, "stray-work.txt")
            bad_work_cmd = self.command("b", "cat %s/in/one.txt > %s/out/two.txt; echo bad > %s" % (own_b, own_b, stray_work))
            self.assertEqual(step_folders.run("b", self.work, bad_work_cmd), 1)
            self.assertIn("broke its folder rule", self.log("b"))
            self.assertIn(stray_work, self.log("b"))


class FailureReport(StepProject, unittest.TestCase):
    def failed_log(self, script):
        self.assertNotEqual(step_folders.run("a", self.work, self.command("a", script)), 0)
        return os.path.join(self.work, "a", step_folders.LOG)

    def write_log(self, text):
        path = os.path.join(self.tmp, "step.log")
        with open(path, "w") as handle:
            handle.write(text)
        return path

    def test_every_fail_line_and_their_number_show_when_more_lines_follow_than_the_tail_holds(self):
        lines = ["FAIL: first check"] + ["filler %d" % i for i in range(1, 61)] + ["FAIL: second check"] + ["more %d" % i for i in range(1, 41)]
        shown = step_folders.failure_report(self.write_log("\n".join(lines) + "\n"))
        self.assertIn("2 checks failed", shown[0])
        self.assertEqual(shown[1:], ["FAIL: first check", "FAIL: second check"])

    def test_one_failed_check_is_counted_in_the_singular(self):
        shown = step_folders.failure_report(self.write_log("FAIL: only\n"))
        self.assertIn("1 check failed", shown[0])

    def test_a_step_that_dies_without_a_fail_line_shows_the_end_of_its_log(self):
        shown = step_folders.failure_report(self.write_log("\n".join("line %d" % i for i in range(1, 61)) + "\n"))
        self.assertIn("the end of its log", shown[0])
        self.assertEqual(len(shown) - 1, step_folders.LOG_TAIL)
        self.assertEqual(shown[-1], "line 60")

    def test_fail_lines_and_then_a_crash_show_the_fail_lines_and_the_traceback(self):
        lines = ["FAIL: bad check"] + ["filler %d" % i for i in range(1, 41)] + [
            "Traceback (most recent call last):",
            '  File "<string>", line 1, in <module>',
            "ValueError: boom",
        ]
        shown = step_folders.failure_report(self.write_log("\n".join(lines) + "\n"))
        self.assertIn("1 check failed", shown[0])
        self.assertEqual(shown[1], "FAIL: bad check")
        self.assertIn("also crashed", shown[2])
        self.assertTrue(any(line.startswith("Traceback") for line in shown))
        self.assertEqual(shown[-1], "ValueError: boom")

    def test_fail_lines_without_a_crash_do_not_add_the_end_of_the_log(self):
        lines = ["FAIL: x"] + ["filler %d" % i for i in range(1, 41)]
        shown = step_folders.failure_report(self.write_log("\n".join(lines) + "\n"))
        self.assertEqual(len(shown), 2)

    def test_a_missing_log_is_said_not_raised(self):
        self.assertIn("no log", step_folders.failure_report(os.path.join(self.tmp, "none.log"))[0])


class TryAll(StepProject, unittest.TestCase):
    def setUp(self):
        super().setUp()
        self.enterContext(mock.patch.object(step_folders, "_preflight", return_value=0))

    def run_try_all(self, start=None, stop=None, scripts=None):
        said = io.StringIO()
        with contextlib.redirect_stdout(said):
            code = step_folders.try_all(self.work, lambda tag: self.command(tag, (scripts or {}).get(tag)), start, stop)
        return code, said.getvalue()

    def test_release_processes_share_syntax_sums_across_steps_and_inherited_runs(self):
        from bake.shared import code_ran
        path = os.path.join(self.project, "calculation.py")
        with open(path, "w") as handle:
            handle.write("def solve(): return 42\n")

        def check(*args):
            return code_ran.sums([path], self.project)

        def release(tag):
            with mock.patch.object(step_folders, "run", side_effect=check), mock.patch.dict(code_ran._FILE_SUMS, {}, clear=True):
                return step_folders.main(["run", tag, "--work", self.work, "--", "python3", path])

        first = release("a")
        with mock.patch.object(manifest, "source_bytes", side_effect=AssertionError):
            self.assertEqual(release("b"), first)
            previous, self.work = self.work, os.path.join(self.tmp, "next")
            os.makedirs(self.work)
            with mock.patch.object(step_folders, "_store_id", return_value="same"):
                step_folders.inherit(self.work, previous, "same")
            self.assertEqual(release("c"), first)
        with open(path, "w") as handle:
            handle.write("def solve(): return 43\n")
        self.assertNotEqual(release("a"), first)

    def test_fresh_run_inherits_completed_outputs_only_from_its_own_store(self):
        from bake import bake_store_driver
        with mock.patch("bake.inputs.ingest.ingest"), mock.patch.object(store_paths, "scratch", return_value=self.tmp):
            def begin():
                bake_store_driver.begin("map", self.work, self.work)
            begin()
            self.run_try_all()
            self.ran()
            kept = step_folders.keep_good(self.work, "trial")
            os.makedirs(self.work)
            begin()
            self.assertEqual(self.run_try_all()[0], 0)
            self.assertEqual(self.ran(), [])
            self.assertFalse(os.path.samefile(os.path.join(kept, "a/out/one.txt"), os.path.join(self.work, "a/out/one.txt")))
            step_folders.remove(self.work, "b")
            begin()
            self.assertEqual(self.run_try_all()[0], 0)
            self.assertEqual(self.ran(), ["b"])
            with mock.patch.dict(os.environ, {"MUME_BAKE_STORE": os.path.join(self.tmp, "other", "pieces.sqlite")}):
                begin()
                self.assertEqual(self.run_try_all()[0], 0)
                self.assertEqual(self.ran(), ["a", "b", "c"])

    def test_a_run_that_never_began_inherits_on_its_resume_and_one_that_began_does_not(self):
        from bake import bake_store_driver
        with mock.patch("bake.inputs.ingest.ingest"), mock.patch.object(store_paths, "scratch", return_value=self.tmp):
            bake_store_driver.begin("map", self.work, self.work)
            self.run_try_all()
            self.ran()
            step_folders.keep_good(self.work, "trial")
            os.makedirs(self.work)
            with open(os.path.join(self.work, step_folders.FAILED), "w") as handle:
                handle.write('{"tag": ""}')
            bake_store_driver.begin("map", self.work, self.work)
            self.assertEqual((self.run_try_all()[0], self.ran()), (0, []))
            for tag in ("a", "b", "c"):
                step_folders.remove(self.work, tag)
            bake_store_driver.begin("map", self.work, self.work)
            self.assertEqual((self.run_try_all()[0], self.ran()), (0, ["a", "b", "c"]), "a restart from the first step was asked for by name")

    def test_a_run_stopped_while_it_takes_over_the_good_one_is_not_kept(self):
        from bake import bake_store_driver
        with mock.patch("bake.inputs.ingest.ingest"), mock.patch.object(store_paths, "scratch", return_value=self.tmp):
            bake_store_driver.begin("map", self.work, self.work)
            self.run_try_all()
            good = step_folders.keep_good(self.work, "trial")
            record = Path(self.tmp, "record")
            record.write_text(good + "\n")
            work = os.path.join(self.tmp, step_folders.RUN_FOLDER + "x")
            real, copied = shutil.copytree, []

            def full_disk(source, target, **more):
                if copied:
                    raise OSError(28, "No space left on device")
                copied.append(target)
                return real(source, target, **more)
            os.makedirs(work)
            with mock.patch.object(step_folders.shutil, "copytree", side_effect=full_disk), self.assertRaises(OSError):
                bake_store_driver.begin("map", work, work)
            self.assertTrue(os.path.isdir(copied[0]))
            self.assertIsNone(step_folders.keep(work, "", "", "world", [], str(record)))
            self.assertEqual((os.path.exists(work), record.read_text(), os.path.isdir(good)), (False, good + "\n", True))
            copied.clear()
            kept = os.path.join(self.tmp, "kept-earlier")
            os.makedirs(kept)
            with mock.patch.object(step_folders.shutil, "copytree", side_effect=full_disk), self.assertRaises(OSError):
                bake_store_driver.begin("map", kept, kept)
            self.ran()
            self.work = kept
            bake_store_driver.begin("map", kept, kept)
            self.assertEqual((self.run_try_all()[0], self.ran()), (0, []), "the next resume takes over what the interrupted one did not")

    def test_keep_removes_no_folder_but_a_new_run_of_the_release(self):
        with mock.patch.object(step_folders.paths, "scratch", return_value=os.path.join(self.tmp, "scratch")):
            held = Path(self.tmp, "another")
            held.mkdir()
            self.assertEqual(step_folders.keep(str(held), "", "", "world", []), os.path.realpath(held))
            self.assertTrue(held.is_dir())
            here = os.getcwd()
            os.chdir(held)
            try:
                with self.assertRaises(step_folders.Broke):
                    step_folders.keep("", "", "", "world", [])
            finally:
                os.chdir(here)
            self.assertTrue(held.is_dir())

    def test_a_change_in_the_declared_store_inputs_or_outputs_invalidates_the_step(self):
        self.seed_done()
        self.steps["a"] = recipe.Code(reads=(("store", "room"),), writes=("one.txt",))
        self.run_try_all()
        self.assertEqual(self.ran(), ["a"])
        self.steps["a"] = self.steps["a"]._replace(writes=("one.txt", ("store", "other")))
        self.run_try_all()
        self.assertEqual(self.ran(), ["a"])

    def test_single_restart_uses_only_its_transitive_inputs_and_bypasses_the_call_cache(self):
        self.steps["b"] = recipe.Code(writes=("two.txt",))
        self.steps["c"] = recipe.Code(reads=(("store", "from-a"),), writes=("three.txt",))
        self.steps["a"] = recipe.Code(writes=("one.txt", ("store", "from-a")))
        self.assertEqual(step_folders.prerequisites(["c"]), ["a"])
        self.assertEqual(step_folders.prerequisites(["b"]), [])
        self.run_try_all()
        self.ran()
        self.sums["a"]["a.sh"] = "changed"
        command = self.command("b", 'test "$MUME_BAKE_CALL_CACHE" = off || exit 1; echo b >> %s; echo two > %s/b/out/two.txt' % (self.counter, self.work))
        self.assertEqual(step_folders.try_all(self.work, lambda tag: command, "b", "b", cold=True, recalculate=True), 0)
        self.assertEqual(self.ran(), ["b"])

    def test_step_receives_the_digests_of_its_exact_links_including_committed_data(self):
        from bake.shared import step_record
        self.steps["b"] = self.steps["b"]._replace(reads=(("a", "one.txt"), ("data", "data/world/features.json.gz")))
        data = os.path.join(self.project, "data/world/features.json.gz")
        with open(data, "wb") as handle:
            handle.write(b"features")
        self.run_try_all()
        sums = step_folders.linked_sums(self.work, "b")
        self.assertEqual(sums, {"one.txt": step_folders.file_sha(os.path.join(self.work, "a/out/one.txt")),
                                "features.json.gz": step_folders.file_sha(data)})
        with mock.patch.dict(os.environ, {step_record.INPUT_SUMS: json.dumps(sums)}):
            self.assertEqual(step_record.input_sums(), sums)
            del os.environ[step_record.INPUT_SUMS]
            self.assertIsNone(step_record.input_sums())

    def test_explicit_recalculation_is_one_step_or_the_suffix_and_never_publishes(self):
        self.seed_done()
        with mock.patch.object(step_folders, "_begin"), mock.patch.object(step_folders, "release_commands",
                                                                          return_value={t: self.command(t) for t in self.steps}):
            for flag, tags in (("--step", ["b"]), ("--from", ["b", "c"])):
                self.assertEqual(step_folders.main(["recalculate", "--work", self.work, flag, "b"]), 0)
                self.assertEqual(self.ran(), tags)
                self.assertEqual(self.run_try_all()[0], 0)
                self.assertEqual(self.ran(), [])

    def test_a_restart_refuses_a_stale_predecessor_before_removing_anything(self):
        self.seed_done()
        self.sums["a"]["a.sh"] = "2"
        with mock.patch.object(step_folders, "_begin"), mock.patch.object(step_folders, "release_commands",
                                                                          return_value={t: self.command(t) for t in self.steps}):
            self.assertNotEqual(step_folders.main(["recalculate", "--step=b", "--work", self.work]), 0)
        self.assertEqual(self.ran(), [])
        self.assertTrue(os.path.isfile(os.path.join(self.work, "b", "done.json")))

    def test_changed_artifact_is_repaired_before_the_reader_can_reuse_it(self):
        self.seed_done()
        file = os.path.join(self.work, "a", "out", "one.txt")
        os.chmod(file, 0o644)
        with open(file, "w") as handle:
            handle.write("damage")
        self.assertIn("one.txt", step_folders.why_not(self.work, "a"))
        self.assertEqual(self.run_try_all()[0], 0)
        self.assertEqual(self.ran(), ["a"])

    def test_a_file_reader_does_not_run_for_an_unrelated_sibling_output(self):
        self.steps["a"] = recipe.Code(writes=("one.txt", "extra.bin"))
        a = self.command("a")[2] + "; echo %s > " + self.work + "/a/out/extra.bin"
        self.run_all(a=a % "first")
        self.assertEqual(self.ran(), ["a", "b", "c"])
        self.run_all(a=a % "second")
        self.assertEqual(self.ran(), ["a"])

    def test_the_steps_run_in_recipe_order_and_a_second_pass_keeps_them(self):
        code, said = self.run_try_all()
        self.assertEqual((code, self.ran()), (0, ["a", "b", "c"]))
        self.assertEqual([line.split(",")[0] for line in said.splitlines() if line.startswith("step ")],
                         ["step a: passed", "step b: passed", "step c: passed"])
        self.assertIn("1 files", said)
        code, said = self.run_try_all()
        self.assertEqual((code, self.ran()), (0, []))
        self.assertEqual(said.count("done, kept"), 3)

    def test_a_deleted_step_runs_again_and_the_steps_around_it_stay_kept_when_it_makes_the_same_bytes(self):
        self.seed_done()
        step_folders.remove(self.work, "b")
        code, said = self.run_try_all()
        self.assertEqual((code, self.ran()), (0, ["b"]))
        self.assertIn("step a: done, kept", said)
        self.assertIn("step c: done, kept", said)

    def test_it_stops_at_the_first_failure_and_prints_the_checks_message(self):
        code, said = self.run_try_all(scripts={"b": "echo b >> %s; echo x > %s/out/stray.txt" % (self.counter, os.path.join(self.work, "b"))})
        self.assertEqual(code, 1)
        self.assertEqual(self.ran(), ["a", "b"])
        self.assertIn("step b: failed", said)
        self.assertIn("stray.txt", said)
        self.assertNotIn("step c", said)

    def test_from_and_to_bound_the_steps(self):
        self.run_try_all(stop="b")
        self.assertEqual(self.ran(), ["a", "b"])
        code, said = self.run_try_all(start="b")
        self.assertEqual((code, self.ran()), (0, ["b", "c"]))
        self.assertNotIn("step a", said)

    def test_from_forgets_that_step_and_the_later_ones_so_they_run_again(self):
        self.seed_done()
        code, said = self.run_try_all(start="b")
        self.assertEqual((code, self.ran()), (0, ["b", "c"]))
        self.assertIn("step a", self.run_try_all()[1])

    def test_a_step_without_reads_and_writes_stops_it(self):
        self.steps["b"] = recipe.Code()
        code, said = self.run_try_all()
        self.assertEqual(code, 1)
        self.assertIn("not converted: b", said)
        self.assertEqual(self.ran(), ["a"])


class Ingest(unittest.TestCase):
    def test_every_store_transformer_step_leaves_the_ingest_to_the_run(self):
        commands = DRY_COMMANDS if DRY_COMMANDS is not None else dry_run()
        for tag in ("2", "2p", "3l", "3", "3r"):
            self.assertIn("--no-ingest", commands[tag][0], tag)

    def test_the_ingest_runs_at_every_start_of_a_try(self):
        with tempfile.TemporaryDirectory() as work:
            with mock.patch("bake.bake_store_driver.begin") as begin:
                step_folders._begin(work, "/nowhere/map")
                os.makedirs(os.path.join(work, ".store"), exist_ok=True)
                with open(os.path.join(work, ".store", "begin.json"), "w") as handle:
                    handle.write("{}")
                step_folders._begin(work, "/nowhere/map")
            self.assertEqual(begin.call_count, 2)


class BeginIsWrittenByRename(unittest.TestCase):
    def test_a_work_folder_linked_by_cp_al_keeps_its_own_begin(self):
        from bake import bake_store_driver
        from bake.shared.store import Store
        with tempfile.TemporaryDirectory() as tmp:
            first, copy = os.path.join(tmp, "first"), os.path.join(tmp, "copy")
            os.makedirs(os.path.join(first, ".store"))
            with open(os.path.join(first, ".store", "begin.json"), "w") as handle:
                json.dump({"seq": -1}, handle)
            subprocess.run(["cp", "-al", first, copy], check=True)
            with mock.patch.object(bake_store_driver, "_store", lambda: Store(os.path.join(tmp, "pieces.sqlite"))), \
                    mock.patch("bake.inputs.ingest.ingest"), mock.patch.object(bake_store_driver, "store_path", lambda: os.path.join(tmp, "pieces.sqlite")):
                bake_store_driver.begin("/nowhere/map", copy, "/nowhere/out")
            with open(os.path.join(first, ".store", "begin.json")) as handle:
                self.assertEqual(json.load(handle), {"seq": -1})
            with open(os.path.join(copy, ".store", "begin.json")) as handle:
                self.assertEqual(json.load(handle)["map"], "/nowhere/map")


class NineWritesTheManifestOnly(unittest.TestCase):
    def test_step_nine_declares_and_writes_manifest_json_alone(self):
        self.assertEqual(recipe.RELEASE_STEPS["9"].writes, ("manifest.json",))
        from bake import bake_inputs
        with tempfile.TemporaryDirectory() as tmp:
            release, out, project = (os.path.join(tmp, name) for name in ("release", "out", "project"))
            for folder in (release, out, project):
                os.makedirs(folder)
            with open(os.path.join(release, "people.json"), "w") as handle:
                json.dump({"people": {}}, handle)
            with mock.patch.object(step_folders, "recorded_steps", return_value=[recipe.LAND_STEP]):
                with self.assertRaises(step_folders.Broke):
                    bake_inputs.write_release(release, out, project=project)
                os.makedirs(os.path.join(release, step_folders.DONE_LINKS))
                with open(os.path.join(release, step_folders.DONE_LINKS, recipe.LAND_STEP + ".json"), "w") as handle:
                    json.dump({"format": step_folders.FORMAT, "code": {"x.py": "1"}, "static": {}, "data": {"data/t.json": "2"}, "reads": [],
                               "sources": {"data/s.json": "3"}}, handle)
                record = bake_inputs.write_release(release, out, project=project)
            self.assertEqual(os.listdir(out), ["manifest.json"])
            self.assertEqual(record["inputs"], {"data/s.json": "3"})
            self.assertEqual(record["code"], {recipe.LAND_STEP: {"code": {"x.py": "1"}, "static": {}, "data": {"data/t.json": "2"}, "reads": []}})

    def test_the_release_refuses_a_map_table_of_another_seed_than_the_lands(self):
        from bake import bake_inputs
        with tempfile.TemporaryDirectory() as tmp:
            release, out = os.path.join(tmp, "in"), os.path.join(tmp, "out")
            done = os.path.join(release, step_folders.DONE_LINKS)
            os.makedirs(done)
            os.makedirs(out)
            tags = [recipe.LAND_STEP, bake_inputs.MAP_TABLE_STEP]
            for tag, seed in zip(tags, ("seed of the land", "seed edited since"), strict=True):
                with open(os.path.join(done, tag + ".json"), "w") as handle:
                    json.dump({"format": step_folders.FORMAT, "code": {}, "static": {}, "data": {}, "reads": [],
                               "sources": {"arg:map": seed}}, handle)
            with mock.patch.object(step_folders, "recorded_steps", return_value=tags), self.assertRaisesRegex(step_folders.Broke, "another map seed"):
                bake_inputs.write_release(release, out, project=tmp)
            self.assertEqual(os.listdir(out), [])


class VerifyDataFiles(unittest.TestCase):
    def test_the_verify_steps_name_the_data_files_verify_reads(self):
        from bake.shared import count_bands
        from bake.verification import checks
        read = sorted([os.path.relpath(path, manifest.PROJECT) for path in (count_bands.TABLE, checks.OWN_BANDS)] + [checks.MOUTHS_HAND])
        for tag in [row.tag for row in checks.STAGES.values()]:
            plots = ["data/house_kit/land_plots.json"] if tag == "7y" else []    # the seat census: a house on its surveyed plot
            self.assertEqual(sorted(recipe.RELEASE_STEPS[tag].data), sorted(read + plots), tag)


class DataReads(unittest.TestCase):
    def test_8i_and_8x_name_the_data_files_their_code_reads(self):
        self.assertTrue(recipe.RELEASE_STEPS["8i"].sources)
        for tag in ("8i", "8x"):
            self.assertIn("data/world/map_lineage.json", recipe.RELEASE_STEPS[tag].data, tag)
            self.assertIn("data/vocab/", recipe.RELEASE_STEPS[tag].data, tag)
        self.assertIn("data/world/terrain_facts_hand.json", recipe.RELEASE_STEPS["8i"].data)

    def test_the_steps_that_read_the_bake_recipe_and_readings_hold_the_sources(self):
        for tag in ("2", "2p", "3l", "3", "3r"):
            self.assertTrue(recipe.RELEASE_STEPS[tag].sources, tag)


class HandLayers(StepProject, unittest.TestCase):
    """A step that opens the map or a hand layer declares it, or the step's check stops it with the file's name (FIX.1402)."""

    LAYER = "data/overlays/regions.json"

    def setUp(self):
        super().setUp()
        from bake import bake_inputs
        self.write({"regions": {"shire": {"land": {"hills": 1}, "note": "first"}}})
        whole = bake_inputs.input_sums
        patch = mock.patch.object(bake_inputs, "input_sums", lambda arguments=None, project=None, *, names=None: whole(None, self.project, names=names))
        patch.start()
        self.addCleanup(patch.stop)

    def write(self, doc):
        path = os.path.join(self.project, self.LAYER)
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, "w") as handle:
            json.dump(doc, handle)

    def checked(self, reads=(), layers=(), **declared):
        self.steps["a"] = recipe.Code(writes=("one.txt",), **declared)
        step_folders.prepare(self.work, "a", self.command("a"))
        with open(os.path.join(self.work, "a", "out", "one.txt"), "w") as handle:
            handle.write("one\n")
        step_folders.check(self.work, "a", {"reads": [["file", name, None] for name in reads], "layers": list(layers), "kinds": {}})
        return step_folders._done_record(self.work, "a")

    def refused(self, *args, **declared):
        with self.assertRaises(step_folders.Broke) as caught:
            self.checked(*args, **declared)
        return str(caught.exception)

    def test_an_undeclared_layer_stops_the_step_with_its_name(self):
        self.assertIn("opened " + self.LAYER, self.refused([self.LAYER]))
        self.assertIsNone(step_folders._done_record(self.work, "a"))

    def test_a_layer_that_came_with_a_kept_result_counts_as_opened(self):
        self.assertIn("opened " + self.LAYER, self.refused([], [self.LAYER]))

    def test_the_map_opened_undeclared_stops_the_step(self):
        self.assertIn("opened the map", self.refused(["data/map/rooms.json"]))
        self.assertIn("opened the map", self.refused(["data/map/rooms.json"], data=(self.LAYER,)))

    def test_another_source_does_not_cover_a_layer(self):
        self.assertIn(self.LAYER, self.refused([self.LAYER], sources=("map", "data/overlays/readings.json")))

    def test_the_sources_of_a_transformer_watch_nothing(self):
        with mock.patch.dict(recipe.TRANSFORMERS, {"made.up": None}):
            self.steps["a"] = recipe.Code(entry="made.up", sources=True)
            self.assertFalse(step_folders.watches("a", self.LAYER))
            self.assertFalse(step_folders.watches("a", "map"))

    def test_each_way_of_declaring_a_layer_is_taken(self):
        for declared in ({"sources": True}, {"sources": (self.LAYER,)}, {"data": (self.LAYER,)}, {"reads": (("store", "entry"),)},
                         {"reads": (("data", self.LAYER),)}):
            with self.subTest(declared):
                self.steps["a"] = recipe.Code(**declared)
                self.assertTrue(step_folders.watches("a", self.LAYER))

    def test_map_pieces_declare_the_map_and_no_layer(self):
        self.steps["a"] = recipe.Code(reads=(("store", "room"),))
        self.assertTrue(step_folders.watches("a", "map"))
        self.assertFalse(step_folders.watches("a", self.LAYER))
        self.steps["a"] = recipe.Code(reads=(("store", "entry"),))
        self.assertFalse(step_folders.watches("a", "map"))

    def test_a_part_read_through_the_table_adapter_is_the_record_s_and_needs_no_declaration(self):
        part = self.LAYER + "#regions/*.land"
        self.assertEqual(step_folders.opened_layers({"reads": [["v", part, None]], "layers": []}), [])
        self.assertEqual(self.checked([part])["layers"], [])
        self.assertIn("opened " + self.LAYER, self.refused([part, self.LAYER]))


class FarTilesReach(unittest.TestCase):
    HARNESS = "bake/steps/far_tiles.gd"
    DRAW_A_TILE = frozenset({
        "bake/steps/bake_step.gd",
        "bake/steps/land_painter_bind.gd",
        HARNESS,
        "src/shared/core/compressed_file.gd",
        "src/shared/core/fan_out.gd",
        "src/shared/core/grid.gd",
        "src/shared/map/bake_folder.gd",
        "src/shared/map/baked_file.gd",
        "src/shared/map/cover_cells.gd",
        "src/shared/map/cover_codecs.gd",
        "src/shared/map/height/surface_rank.gd",
        "src/shared/map/land_bind.gd",
        "src/shared/map/land_cell_facts.gd",
        "src/shared/map/land_codecs.gd",
        "src/shared/map/land_inputs_file.gd",
        "src/shared/map/land_table.gd",
        "src/shared/map/water_sheet.gd",
        "src/shared/map/world_pack.gd",
        "src/shared/map/world_rows.gd",
        "src/shared/map/world_surface.gd",
    })

    def test_only_the_scripts_that_draw_a_far_tile_are_in_its_reach(self):
        reach = {path for path in manifest.gd_files(self.HARNESS) if not path.endswith(".gdextension")}
        self.assertEqual(sorted(reach - self.DRAW_A_TILE), [], "a change of one of these draws every far tile again, and none of them draws one")
        self.assertEqual(sorted(self.DRAW_A_TILE - reach), [], "the list names a script the drawing no longer reaches")

    def test_no_data_table_is_in_the_reach_of_the_far_tiles(self):
        self.assertEqual(manifest.gd_data(self.HARNESS), [], "a change of one of these tables draws every far tile again")


class RoomTilesSteps(unittest.TestCase):
    def test_8t_links_the_files_its_producer_reads_and_the_committed_features(self):
        linked = step_folders.links("8t")
        self.assertEqual(linked["features.json.gz"], step_folders.DATA)
        self.assertEqual((linked["layout.var"], linked["overlay.var"], linked["ways.var"], linked["rooms.var"]), ("8x", "8", "8w", "3r"))
        self.assertNotIn("room_tiles.bin", linked)
        self.assertEqual(step_folders.data_links("8t")["features.json.gz"],
                         os.path.join(manifest.PROJECT, "data", "world", "features.json.gz"))

    def test_the_tile_steps_hand_over_through_the_store_and_8te_writes_the_games_file(self):
        self.assertEqual(step_folders.file_writes("8t"), [])
        self.assertEqual(step_folders.file_writes("8tp"), [])
        self.assertEqual(step_folders.file_writes("8te"), ["room_tiles.bin"])
        self.assertIn(("8te", "room_tiles.bin"), recipe.RELEASE_FILES)

    def test_a_committed_file_is_linked_into_in_and_its_sum_is_in_the_done_key(self):
        with tempfile.TemporaryDirectory() as tmp:
            project = os.path.join(tmp, "project")
            os.makedirs(os.path.join(project, "data", "world"))
            committed = os.path.join(project, "data", "world", "f.json")
            with open(committed, "w") as handle:
                handle.write("one")
            steps = {"a": recipe.Code(reads=(("data", "data/world/f.json"),))}
            with mock.patch.object(recipe, "RELEASE_STEPS", steps), mock.patch.object(manifest, "PROJECT", project):
                first = step_folders._inputs(tmp, "a")
                with open(committed, "w") as handle:
                    handle.write("two")
                self.assertNotEqual(step_folders._inputs(tmp, "a"), first)
                self.assertEqual(step_folders.links("a"), {"f.json": step_folders.DATA})


class TheLandLayoutReadsTheFilesItNeeds(unittest.TestCase):
    TWINS = ("people.json", "front_stairs.json", "front_stairs.var", "edges_land.json.gz")

    def test_6e_6w_8s_and_8_read_people_and_front_stairs_from_the_store(self):
        for tag in ("6e", "6w", "8s", "8"):
            linked = step_folders.links(tag)
            for name in self.TWINS:
                self.assertNotIn(name, linked, "%s: %s" % (tag, name))
            self.assertIn(("store", "people"), recipe.RELEASE_STEPS[tag].reads, tag)
            self.assertIn(("store", "layout_stair"), recipe.RELEASE_STEPS[tag].reads, tag)

    def test_8_takes_its_ways_and_their_twin_from_8w_not_7(self):
        linked = step_folders.links("8")
        self.assertEqual((linked["ways.json.gz"], linked["ways.var"]), ("8w", "8w"))

    def test_6e_and_6w_read_stage_1_land_from_the_store_not_step_5_files(self):
        for tag in ("6e", "6w"):
            self.assertEqual(step_folders.links(tag), {}, tag)
            self.assertIn(("store", "land_surface.land"), recipe.RELEASE_STEPS[tag].reads, tag)

    def test_every_twinned_json_step_declares_its_var_twin_in_its_own_writes(self):
        from bake.shared import godot_variant
        missing = []
        for tag, code in recipe.RELEASE_STEPS.items():
            written = set(step_folders.file_writes(tag))
            for name in written:
                if name in godot_variant.TWINNED and godot_variant.twin_name(name) not in written:
                    missing.append((tag, name))
        self.assertEqual(missing, [])

    def test_ways_steps_declare_sources_and_external_data_files(self):
        for tag in ("6c", "6w", "8s"):
            self.assertTrue(recipe.RELEASE_STEPS[tag].sources, tag)
        self.assertIn("data/cave_shell_waves.json", step_folders.step_data("6c"))
        self.assertIn("data/cave_shell_pilot.json", step_folders.step_data("6c"))
        for tag in ("6w", "8s"):
            for rel in ("data/props/ways.json", "data/overlays/space_ids.json", "tests/way_plate_ratchet.json"):
                self.assertIn(rel, step_folders.step_data(tag), tag)

    def test_no_step_declares_a_data_file_its_code_rows_declare(self):
        for tag, code in recipe.RELEASE_STEPS.items():
            rows = {rel for name in code.rows for rel in manifest.step_row(name).data}
            self.assertEqual(sorted(rows & set(code.data)), [], tag)


class Glob(unittest.TestCase):
    def test_a_read_glob_matches_the_producers_declared_writes(self):
        steps = {"a": recipe.Code(writes=("x.bin", "y.bin", "z.json")), "b": recipe.Code(reads=(("a", "*.bin"), ("a", "z.json")))}
        with mock.patch.object(recipe, "RELEASE_STEPS", steps):
            self.assertEqual(step_folders.links("b"), {"x.bin": "a", "y.bin": "a", "z.json": "a"})


def release_output_paths(path):
    """[line, ...] where the module at `path` names a release output of data/world as a path: a whitespace-free literal ending 'data/world/<name>' or a join of
    'data/world' (or 'data', 'world') with <name>, <name> in manifest.OUTPUTS."""
    with open(path, encoding="utf-8") as handle:
        source = handle.read()
    if "world" not in source:
        return []
    tree = ast.parse(source)
    names = sorted(manifest.OUTPUTS, key=len, reverse=True)
    pattern = re.compile(r"\S*data/world/(%s)" % "|".join(re.escape(name) for name in names))
    hits = set()
    for node in ast.walk(tree):
        if isinstance(node, ast.Constant) and isinstance(node.value, str) and pattern.fullmatch(node.value):
            hits.add(node.lineno)
        if isinstance(node, ast.Call):
            parts = [a.value if isinstance(a, ast.Constant) and isinstance(a.value, str) else None for a in node.args]
            for at, part in enumerate(parts):
                if part is None:
                    continue
                after = None
                if part.rstrip("/").endswith("data/world") and at + 1 < len(parts):
                    after = parts[at + 1]
                elif part == "world" and at >= 1 and parts[at - 1] is not None and parts[at - 1].rstrip("/").endswith("data") and at + 1 < len(parts):
                    after = parts[at + 1]
                if after in manifest.OUTPUTS:
                    hits.add(node.lineno)
    return sorted(hits)


def python_modules():
    found = [os.path.join(ROOT, "bake/world_bake.py")]
    for folder, _dirs, files in os.walk(os.path.join(ROOT, "bake")):
        found += [os.path.join(folder, name) for name in files if name.endswith(".py")]
    return sorted(found)


ALLOWLIST = {}


class NoGuessedReleasePaths(unittest.TestCase):
    def test_no_module_names_a_release_output_of_data_world_as_a_path(self):
        hits = {}
        for path in python_modules():
            for line in release_output_paths(path):
                hits["%s:%d" % (os.path.relpath(path, ROOT), line)] = True
        fresh = sorted(set(hits) - set(ALLOWLIST))
        self.assertEqual(fresh, [], "a step can fall back to the last release instead of its in/: read the file from in/")
        stale = sorted(set(ALLOWLIST) - set(hits))
        self.assertEqual(stale, [], "allowlisted lines that no longer name a release output: delete them from ALLOWLIST")


class GodotDetection(unittest.TestCase):
    def test_detects_run_sh_commands_and_godot_file_declaration(self):
        self.assertTrue(step_folders.uses_godot(recipe.Code(), ["./run.sh", "--headless"]))
        self.assertTrue(step_folders.uses_godot(recipe.Code(), ["run.sh", "--headless"]))
        self.assertTrue(step_folders.uses_godot(recipe.Code(), ["env", "MUME_WORLD_FINE=x", "./run.sh", "--headless"]))
        self.assertTrue(step_folders.uses_godot(recipe.Code(), ["tools/godot_slot.sh", "./run.sh", "--headless"]))
        self.assertTrue(step_folders.uses_godot(recipe.Code(files=(recipe.GODOT_RUN,)), ["python3", "-m", "bake.far.far_levels"]))
        self.assertFalse(step_folders.uses_godot(recipe.Code(entry="bake.edges.transform_edges"), ["python3", "-m", "bake.edges.transform_edges"]))
        self.assertFalse(step_folders.uses_godot(recipe.Code(), ["bash", "-c", "echo ./run.sh"]))

    def test_missing_bwrap_fails_loudly(self):
        with tempfile.TemporaryDirectory() as tmp:
            project = os.path.join(tmp, "project")
            os.makedirs(project)
            work = os.path.join(tmp, "work")
            os.makedirs(work)
            cache = os.path.join(tmp, "cache")
            steps = {"a": recipe.Code(writes=("one.txt",), files=(recipe.GODOT_RUN,), entry="bake.demo")}
            with mock.patch.object(recipe, "RELEASE_STEPS", steps), \
                    mock.patch.object(manifest, "PROJECT", project), \
                    mock.patch.dict(os.environ, {"MUME_CACHE": cache}), \
                    mock.patch.object(step_folders, "static_sums", return_value={"a.sh": "1"}), \
                    mock.patch.object(shutil, "which", return_value=None):
                code = step_folders.run("a", work, ["./run.sh"])
            self.assertEqual(code, 1)
            with open(os.path.join(work, "a", step_folders.LOG)) as handle:
                self.assertIn("bwrap", handle.read())
            self.assertFalse(os.path.exists(os.path.join(work, "a", step_folders.DONE)))
            self.assertFalse(os.path.exists(os.path.join(project, ".godot")))
            self.assertFalse(os.path.exists(cache))

    @python_test_timeout.skip_without_sandbox()
    def test_isolated_binds_gpu_devices_and_slot_folder_when_present(self):
        with tempfile.TemporaryDirectory() as tmp:
            work = os.path.join(tmp, "work")
            slots = os.path.join(tmp, "slots")
            os.makedirs(slots)
            for sub in ("in", "out", "tmp"):
                os.makedirs(os.path.join(work, "a", sub))
            env = dict(os.environ, GODOT_SLOT_DIR=slots)
            wrapped = step_folders.isolated("a", work, ["./run.sh"], recipe.Code(files=(recipe.GODOT_RUN,)), env=env)
            pairs = list(zip(wrapped, wrapped[1:], wrapped[2:]))
            self.assertIn(("--bind", os.path.realpath(slots), os.path.realpath(slots)), pairs)
            if os.path.exists("/dev/dri"):
                self.assertIn(("--dev-bind", "/dev/dri", "/dev/dri"), pairs)

    @python_test_timeout.skip_without_sandbox()
    def test_isolated_does_not_create_missing_host_folders(self):
        with tempfile.TemporaryDirectory() as tmp:
            work = os.path.join(tmp, "work")
            for sub in ("in", "out", "tmp"):
                os.makedirs(os.path.join(work, "a", sub))
            missing = {
                "XDG_DATA_HOME": os.path.join(tmp, "no-data"),
                "XDG_CACHE_HOME": os.path.join(tmp, "no-cache"),
                "XDG_CONFIG_HOME": os.path.join(tmp, "no-config"),
                "INDEMMA_TOOL_LOGS": os.path.join(tmp, "no-logs"),
                "GODOT_SLOT_DIR": os.path.join(tmp, "no-slots"),
                "MUME_CACHE": os.path.join(tmp, "no-mume-cache"),
            }
            env = dict(os.environ, **missing)
            step_folders.isolated("a", work, ["./run.sh"], recipe.Code(files=(recipe.GODOT_RUN,), entry="bake.demo"), env=env)
            for path in missing.values():
                self.assertFalse(os.path.exists(path), path)


@python_test_timeout.skip_without_sandbox()
class GodotReads(unittest.TestCase):
    """A Godot step (a run.sh command or Code.files naming run.sh) runs under bwrap: its own in/ and declared sources stay reachable,
    sibling checkouts, another step's out/ and data/world release outputs fail loudly, /tmp writes stay off the host, and stray files beside
    the store fail check()."""

    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.tmp = tmp.name
        self.root = os.path.join(self.tmp, "root")
        self.project = os.path.join(self.root, "checkout")
        self.sibling = os.path.join(self.root, "sibling")
        self.work = os.path.join(self.root, "storage", "work")
        self.store_dir = os.path.join(self.root, "storage", "bake-store")
        self.cache_dir = os.path.join(self.root, "storage", "cache")
        self.map_dir = os.path.join(self.root, "maps")
        self.arda_dir = os.path.join(self.root, "arda")
        self.world = os.path.join(self.project, "data", "world")
        for folder in (self.project, self.sibling, self.work, self.store_dir, self.map_dir, self.arda_dir, self.world):
            os.makedirs(folder)
        with open(os.path.join(self.world, "people.json"), "w") as handle:
            handle.write('{"release": true}\n')
        with open(os.path.join(self.world, "bake.json"), "w") as handle:
            handle.write('{"input": true}\n')
        with open(os.path.join(self.sibling, "secret.json"), "w") as handle:
            handle.write('{"sibling": true}\n')
        with open(os.path.join(self.map_dir, "map.txt"), "w") as handle:
            handle.write("map-data\n")
        with open(os.path.join(self.arda_dir, "dem.txt"), "w") as handle:
            handle.write("arda-data\n")
        self.sums = {"a": {"a.sh": "1"}, "b": {"b.sh": "1"}}
        self.steps = {
            "a": recipe.Code(writes=("one.txt", "secret.txt")),
            "b": recipe.Code(reads=(("a", "one.txt"),), writes=("two.txt",)),
        }
        patches = [mock.patch.dict(os.environ, {"MUME_BAKE_STORE": os.path.join(self.store_dir, "pieces.sqlite"),
                                                "MUME_CACHE": self.cache_dir,
                                                "MUME_MAP": self.map_dir}),
                   mock.patch.object(recipe, "RELEASE_STEPS", self.steps),
                   mock.patch.object(manifest, "PROJECT", self.project),
                   mock.patch.object(step_folders, "WORLD", self.world),
                   mock.patch.object(step_folders.paths, "arda", return_value=self.arda_dir),
                   mock.patch.object(step_folders, "static_sums", side_effect=lambda tag: dict(self.sums[tag]))]
        for patch in patches:
            patch.start()
            self.addCleanup(patch.stop)
        self.addCleanup(self.writable)
        self.run_sh = os.path.join(self.project, "run.sh")
        with open(self.run_sh, "w") as handle:
            handle.write("#!/usr/bin/env bash\nset -e\nexec bash -c \"$1\"\n")
        os.chmod(self.run_sh, 0o755)
        step_folders.prepare(self.work, "a", ["bash", "-c", "true"])
        with open(os.path.join(self.work, "a", "out", "one.txt"), "w") as handle:
            handle.write("one\n")
        with open(os.path.join(self.work, "a", "out", "secret.txt"), "w") as handle:
            handle.write("secret\n")
        step_folders.check(self.work, "a")

    def writable(self):
        if os.path.isdir(self.tmp):
            step_folders._writable(self.tmp)

    def log(self, tag):
        with open(os.path.join(self.work, tag, step_folders.LOG)) as handle:
            return handle.read()

    def test_a_run_sh_script_reading_its_own_in_and_declared_sources_passes(self):
        script = "cat %s/b/in/one.txt %s/bake.json %s/map.txt %s/dem.txt > %s/b/out/two.txt" % (
            self.work, self.world, self.map_dir, self.arda_dir, self.work)
        code = step_folders.run("b", self.work, ["env", "MUME_WORLD_FINE=%s/b/in" % self.work, self.run_sh, script])
        self.assertEqual(code, 0, self.log("b"))
        self.assertTrue(os.path.isfile(os.path.join(self.work, "b", step_folders.DONE)))
        with open(os.path.join(self.work, "b", "out", "two.txt")) as handle:
            self.assertEqual(handle.read(), 'one\n{"input": true}\nmap-data\narda-data\n')

    def test_a_run_sh_script_reading_a_sibling_folder_of_the_checkout_fails_naming_the_file(self):
        sibling_file = os.path.join(self.sibling, "secret.json")
        code = step_folders.run("b", self.work, [self.run_sh, "cat %s > %s/b/out/two.txt" % (sibling_file, self.work)])
        self.assertNotEqual(code, 0)
        self.assertIn(sibling_file, self.log("b"))
        self.assertFalse(os.path.exists(os.path.join(self.work, "b", step_folders.DONE)))

    def test_a_run_sh_script_reading_another_steps_out_fails_naming_the_file(self):
        secret = os.path.join(self.work, "a", "out", "secret.txt")
        code = step_folders.run("b", self.work, [self.run_sh, "cat %s > %s/b/out/two.txt" % (secret, self.work)])
        self.assertNotEqual(code, 0)
        self.assertIn(secret, self.log("b"))
        self.assertFalse(os.path.exists(os.path.join(self.work, "b", step_folders.DONE)))

    def test_a_run_sh_script_reading_a_data_world_release_output_fails_naming_the_file(self):
        release_out = os.path.join(self.world, "people.json")
        code = step_folders.run("b", self.work, [self.run_sh, "cat %s > %s/b/out/two.txt" % (release_out, self.work)])
        self.assertNotEqual(code, 0)
        self.assertIn(release_out, self.log("b"))
        self.assertFalse(os.path.exists(os.path.join(self.work, "b", step_folders.DONE)))

    def test_a_write_to_system_temp_does_not_reach_the_host(self):
        marker = os.path.join(os.sep, "tmp", "step-folders-bwrap-%d.txt" % os.getpid())
        self.addCleanup(lambda: os.path.exists(marker) and os.remove(marker))
        script = "echo escape > %s && test -f %s && cat %s/b/in/one.txt > %s/b/out/two.txt" % (marker, marker, self.work, self.work)
        code = step_folders.run("b", self.work, [self.run_sh, script])
        self.assertEqual(code, 0, self.log("b"))
        self.assertFalse(os.path.exists(marker))

    def test_a_godot_steps_pool_keeps_its_measured_peak_in_the_named_record(self):
        common = os.path.join(self.root, "main", ".git")
        record = os.path.join(common, "bake-pools", "worker-peaks.json")
        os.makedirs(os.path.dirname(record))
        script = "PYTHONPATH=%s python3 -B -c 'from bake.shared import pool_size; pool_size.note_peak(\"far\", 700)' && cat %s/b/in/one.txt > %s/b/out/two.txt" % (
            ROOT, self.work, self.work)
        with mock.patch.dict(os.environ, {pool_size.RECORD_ENV: record}), mock.patch.object(step_folders.paths, "common_dir", return_value=common):
            code = step_folders.run("b", self.work, [self.run_sh, script])
            self.assertEqual(code, 0, self.log("b"))
            with open(record) as handle:
                self.assertEqual(json.load(handle), {"far": 700})
            code = step_folders.run("b", self.work, [self.run_sh, "echo x > %s" % os.path.join(common, "stray.txt")])
        self.assertNotEqual(code, 0)
        self.assertFalse(os.path.exists(os.path.join(common, "stray.txt")))

    def test_a_godot_step_cannot_write_into_its_in_or_another_steps_folder(self):
        code = step_folders.run("b", self.work, [self.run_sh, "echo x > %s/b/in/new.txt" % self.work])
        self.assertNotEqual(code, 0)
        self.assertFalse(os.path.exists(os.path.join(self.work, "b", step_folders.DONE)))
        stray = os.path.join(self.work, "a", "stray.txt")
        code = step_folders.run("b", self.work, [self.run_sh, "echo x > %s" % stray])
        self.assertNotEqual(code, 0)
        self.assertFalse(os.path.exists(stray))

    def test_a_python_step_declaring_godot_run_isolates_its_child_and_catches_stray_store_files(self):
        module = os.path.join(self.project, "code", "foldtest", "godot_caller.py")
        os.makedirs(os.path.dirname(module))
        open(os.path.join(os.path.dirname(module), "__init__.py"), "w").close()
        with open(module, "w") as handle:
            handle.write(
                "import os, subprocess, sys\n"
                "from bake.shared import paths, store\n"
                "if sys.argv[1] == '--blocked':\n"
                "    codes = [subprocess.run(['cat', p]).returncode for p in sys.argv[2:]]\n"
                "    sys.exit(1 if all(codes) else 0)\n"
                "subprocess.run(['cat', sys.argv[1]], check=True)\n"
                "with open(sys.argv[2], 'w') as out:\n"
                "    out.write(open(sys.argv[3]).read())\n"
                "held = store.Store(paths.bake_store())\n"
                "try:\n"
                "    with held.tx() as tx:\n"
                "        tx.put('demo', 'k', 1, 'demo')\n"
                "finally:\n"
                "    held.close()\n"
                "if len(sys.argv) > 4:\n"
                "    with open(sys.argv[4], 'w') as extra:\n"
                "        extra.write('stray')\n"
            )
        self.steps["b"] = recipe.Code(reads=(("a", "one.txt"),), writes=("two.txt", ("store", "demo")),
                                      files=(recipe.GODOT_RUN,), entry="foldtest.godot_caller")
        py_path = os.path.dirname(os.path.dirname(module)) + os.pathsep + ROOT
        own_in = os.path.join(self.work, "b", "in", "one.txt")
        own_out = os.path.join(self.work, "b", "out", "two.txt")
        secret = os.path.join(self.work, "a", "out", "secret.txt")
        release_out = os.path.join(self.world, "people.json")
        sibling_file = os.path.join(self.sibling, "secret.json")
        store_stray = os.path.join(self.store_dir, "stray.txt")
        with mock.patch.dict(os.environ, {"PYTHONPATH": py_path}):
            code = step_folders.run("b", self.work, [sys.executable, "-m", "foldtest.godot_caller", "--blocked", secret, release_out, sibling_file])
        self.assertNotEqual(code, 0)
        log = self.log("b")
        for blocked in (secret, release_out, sibling_file):
            self.assertIn(blocked, log)
        with mock.patch.dict(os.environ, {"PYTHONPATH": py_path}):
            code = step_folders.run("b", self.work, [sys.executable, "-m", "foldtest.godot_caller", own_in, own_out, own_in, store_stray])
        self.assertEqual(code, 1)
        self.assertIn(store_stray, self.log("b"))
        self.assertFalse(os.path.exists(os.path.join(self.work, "b", step_folders.DONE)))
        os.remove(store_stray)
        with mock.patch.dict(os.environ, {"PYTHONPATH": py_path}):
            code = step_folders.run("b", self.work, [sys.executable, "-m", "foldtest.godot_caller", own_in, own_out, own_in])
        self.assertEqual(code, 0, self.log("b"))
        self.assertTrue(os.path.isfile(os.path.join(self.work, "b", step_folders.DONE)))

    def test_cold_native_and_call_caches_work_under_bwrap_and_stray_files_fail_check(self):
        module = os.path.join(self.project, "code", "foldtest", "cold_cache.py")
        os.makedirs(os.path.dirname(module))
        open(os.path.join(os.path.dirname(module), "__init__.py"), "w").close()
        src = os.path.join(self.project, "code", "foldtest", "tiny.c")
        with open(src, "w") as handle:
            handle.write("int add_one(int x) { return x + 1; }\n")
        with open(module, "w") as handle:
            handle.write(
                "import ctypes, os, sys\n"
                "from bake.shared import call_cache, native_cache\n"
                "if len(sys.argv) > 5 and sys.argv[4] == 'file':\n"
                "    with open(sys.argv[2], 'w') as out:\n"
                "        out.write(open(sys.argv[3]).read())\n"
                "    os.makedirs(os.path.dirname(sys.argv[5]), exist_ok=True)\n"
                "    with open(sys.argv[5], 'w') as stray:\n"
                "        stray.write('nope')\n"
                "    sys.exit(0)\n"
                "so = native_cache.library('tiny_b6', [sys.argv[1]], kind='c')\n"
                "assert so and ctypes.CDLL(so).add_one(41) == 42, (so, native_cache.status('tiny_b6'))\n"
                "def compute():\n"
                "    with open(sys.argv[2], 'w') as out:\n"
                "        out.write(open(sys.argv[3]).read())\n"
                "    return 42\n"
                "assert call_cache.kept('b6_demo', ['k'], [sys.argv[2]], compute) == 42\n"
                "tasks = call_cache.TaskStore.open('b6_tasks', [sys.argv[3]])\n"
                "assert tasks is not None\n"
                "tasks.save(tasks.key('t', [b'a']), {'v': 1}, [])\n"
                "if len(sys.argv) > 5 and sys.argv[4] == 'prune':\n"
                "    assert tasks.prune() == 1\n"
            )
        self.steps["b"] = recipe.Code(reads=(("a", "one.txt"),), writes=("two.txt",),
                                      files=(recipe.GODOT_RUN,), entry="foldtest.cold_cache")
        py_path = os.path.dirname(os.path.dirname(module)) + os.pathsep + ROOT
        own_in = os.path.join(self.work, "b", "in", "one.txt")
        own_out = os.path.join(self.work, "b", "out", "two.txt")
        self.assertFalse(os.path.exists(self.cache_dir))
        with mock.patch.dict(os.environ, {"PYTHONPATH": py_path, "MUME_BAKE_CALL_CACHE": "on"}):
            code = step_folders.run("b", self.work, [sys.executable, "-m", "foldtest.cold_cache", src, own_out, own_in])
        self.assertEqual(code, 0, self.log("b"))
        self.assertTrue(any(name.endswith(".so") for name in os.listdir(os.path.join(self.cache_dir, "native"))))
        self.assertTrue(any(name.endswith(".pkl") for name in os.listdir(os.path.join(self.cache_dir, "bake-calls", "b6_demo"))))
        self.assertTrue(any(name.endswith(".pkl") for name in os.listdir(os.path.join(self.cache_dir, "bake-tasks", "b6_tasks"))))
        first_stray = os.path.join(self.cache_dir, "native", "stray.txt")
        step_folders.remove(self.work, "b")
        with mock.patch.dict(os.environ, {"PYTHONPATH": py_path, "MUME_BAKE_CALL_CACHE": "on"}):
            code = step_folders.run("b", self.work, [sys.executable, "-m", "foldtest.cold_cache", src, own_out, own_in, "file", first_stray])
        self.assertEqual(code, 1, ("file", first_stray))
        self.assertIn(first_stray, self.log("b"))
        os.remove(first_stray)
        cases = (
            ("dir", os.path.join(self.cache_dir, "native", "sub")),
            ("link", os.path.join(self.cache_dir, "native", "fake.so")),
            ("file", os.path.join(self.cache_dir, "bake-calls", "stray.json")),
            ("file", os.path.join(self.cache_dir, "bake-calls", "b6_demo", "people.json")),
            ("dir", os.path.join(self.cache_dir, "bake-calls", "b6_demo", "nested")),
            ("link", os.path.join(self.cache_dir, "bake-calls", "b6_demo", "fake.pkl")),
            ("file", os.path.join(self.cache_dir, "bake-tasks", "b6_tasks", "people.json")),
            ("dir", os.path.join(self.cache_dir, "bake-tasks", "b6_tasks", "nested")),
            ("link", os.path.join(self.cache_dir, "bake-tasks", "b6_tasks", "fake.pkl")),
            ("file", os.path.join(self.cache_dir, "bake-tasks", "b6_tasks", "half.pkl.%d.part" % (2 ** 22 + 7))),
        )
        for mode, target in cases:
            step_folders.prepare(self.work, "b", [sys.executable, "-m", "foldtest.cold_cache"])
            with open(own_out, "w") as out:
                out.write("one\n")
            if mode == "file":
                os.makedirs(os.path.dirname(target), exist_ok=True)
                with open(target, "w") as stray:
                    stray.write("nope")
            elif mode == "dir":
                os.makedirs(target, exist_ok=True)
            elif mode == "link":
                os.makedirs(os.path.dirname(target), exist_ok=True)
                os.symlink(own_in, target)
            with self.assertRaises(step_folders.Broke) as caught:
                step_folders.check(self.work, "b")
            self.assertIn(target, str(caught.exception), (mode, target))
            if os.path.islink(target) or os.path.isfile(target):
                os.remove(target)
            elif os.path.isdir(target):
                shutil.rmtree(target)
        leftover = os.path.join(self.cache_dir, "bake-tasks", "b6_tasks", "half.pkl.%d.part" % (2 ** 22 + 7))
        open(leftover, "w").close()
        step_folders.remove(self.work, "b")
        with mock.patch.dict(os.environ, {"PYTHONPATH": py_path, "MUME_BAKE_CALL_CACHE": "on"}):
            code = step_folders.run("b", self.work, [sys.executable, "-m", "foldtest.cold_cache", src, own_out, own_in, "prune", leftover])
        self.assertEqual(code, 0, self.log("b"))
        self.assertFalse(os.path.exists(leftover))

    def test_symlinked_cache_dir_under_parent_works_inside_bwrap(self):
        real_cache = os.path.join(self.tmp, "real-cache")
        os.makedirs(real_cache)
        linked_cache = os.path.join(self.root, "linked-cache")
        os.symlink(real_cache, linked_cache)
        module = os.path.join(self.project, "code", "foldtest", "link_cache.py")
        os.makedirs(os.path.dirname(module))
        open(os.path.join(os.path.dirname(module), "__init__.py"), "w").close()
        with open(module, "w") as handle:
            handle.write(
                "import sys\n"
                "from bake.shared import call_cache\n"
                "def compute():\n"
                "    with open(sys.argv[1], 'w') as out:\n"
                "        out.write(open(sys.argv[2]).read())\n"
                "    return 1\n"
                "assert call_cache.kept('sym_demo', ['k'], [sys.argv[1]], compute) == 1\n"
            )
        self.steps["b"] = recipe.Code(reads=(("a", "one.txt"),), writes=("two.txt",),
                                      files=(recipe.GODOT_RUN,), entry="foldtest.link_cache")
        py_path = os.path.dirname(os.path.dirname(module)) + os.pathsep + ROOT
        own_in = os.path.join(self.work, "b", "in", "one.txt")
        own_out = os.path.join(self.work, "b", "out", "two.txt")
        with mock.patch.dict(os.environ, {"PYTHONPATH": py_path, "MUME_CACHE": linked_cache, "MUME_BAKE_CALL_CACHE": "on"}):
            code = step_folders.run("b", self.work, [sys.executable, "-m", "foldtest.link_cache", own_out, own_in])
        self.assertEqual(code, 0, self.log("b"))
        self.assertTrue(any(name.endswith(".pkl") for name in os.listdir(os.path.join(real_cache, "bake-calls", "sym_demo"))))

    def test_cold_dot_godot_is_writable_and_stray_files_or_symlinks_fail_check(self):
        dot_godot = os.path.join(self.project, ".godot")
        self.assertFalse(os.path.exists(dot_godot))
        valid_imported = "hero.png-0123456789abcdef0123456789abcdef.ctex"
        script = (
            "touch %s/import.lock && echo ok > %s/global_script_class_cache.cfg && "
            "mkdir -p %s/imported %s/editor && echo x > %s/imported/%s && echo y > %s/editor/filesystem_cache10 && "
            "cat %s/b/in/one.txt > %s/b/out/two.txt"
        ) % (dot_godot, dot_godot, dot_godot, dot_godot, dot_godot, valid_imported, dot_godot, self.work, self.work)
        code = step_folders.run("b", self.work, [self.run_sh, script])
        self.assertEqual(code, 0, self.log("b"))
        self.assertTrue(os.path.isfile(os.path.join(dot_godot, "global_script_class_cache.cfg")))
        first_target = os.path.join(dot_godot, "people.json")
        step_folders.remove(self.work, "b")
        code = step_folders.run("b", self.work, [self.run_sh, "echo leak > %s && cat %s/b/in/one.txt > %s/b/out/two.txt" % (first_target, self.work, self.work)])
        self.assertEqual(code, 1, first_target)
        self.assertIn(first_target, self.log("b"))
        os.remove(first_target)
        own_out = os.path.join(self.work, "b", "out", "two.txt")
        for kind, target in (
            ("file", os.path.join(dot_godot, "imported", "people.json")),
            ("link", os.path.join(dot_godot, "editor", "link")),
            ("link", os.path.join(dot_godot, "imported", "a-0123456789abcdef0123456789abcdef.ctex")),
        ):
            step_folders.prepare(self.work, "b", [self.run_sh, "true"])
            with open(own_out, "w") as out:
                out.write("one\n")
            if kind == "file":
                with open(target, "w") as handle:
                    handle.write("leak\n")
            else:
                os.symlink(os.path.join(self.work, "b", "in", "one.txt"), target)
            with self.assertRaises(step_folders.Broke) as caught:
                step_folders.check(self.work, "b")
            self.assertIn(target, str(caught.exception), target)
            os.remove(target)

    def test_xdg_tmpdir_scratch_are_isolated_and_shared_slot_dir_is_created_and_bound(self):
        host_xdg = {
            "XDG_DATA_HOME": os.path.join(self.tmp, "host-data"),
            "XDG_CONFIG_HOME": os.path.join(self.tmp, "host-config"),
            "XDG_CACHE_HOME": os.path.join(self.tmp, "host-cache"),
            "INDEMMA_TOOL_LOGS": os.path.join(self.tmp, "host-logs"),
        }
        for path in host_xdg.values():
            os.makedirs(path)
        shared_slots = os.path.join(self.tmp, "shared-slots")
        self.assertFalse(os.path.exists(shared_slots))
        host_scratch = os.path.join(self.root, "host-scratch")
        os.makedirs(host_scratch)
        expected_tmp = os.path.join(self.work, "b", "tmp")
        script = (
            'test "$TMPDIR" = "%s" && test "$SCRATCH" = "%s" && '
            'test "$XDG_DATA_HOME" = "%s/xdg/data" && test "$XDG_CONFIG_HOME" = "%s/xdg/config" && '
            'test "$XDG_CACHE_HOME" = "%s/xdg/cache" && test "$INDEMMA_TOOL_LOGS" = "%s/xdg/logs" && '
            'test "$GODOT_SLOT_DIR" = "%s" && touch "$GODOT_SLOT_DIR/slot.0" && '
            'touch "$XDG_DATA_HOME/d" "$XDG_CONFIG_HOME/c" "$XDG_CACHE_HOME/k" "$INDEMMA_TOOL_LOGS/l" && '
            'source %s/tools/machine.sh && test "$TMPDIR" = "%s" && test "$SCRATCH" = "%s" && '
            'cat %s/b/in/one.txt > %s/b/out/two.txt'
        ) % (expected_tmp, expected_tmp, expected_tmp, expected_tmp, expected_tmp, expected_tmp,
             shared_slots, shlex.quote(ROOT), expected_tmp, expected_tmp, self.work, self.work)
        env = dict(host_xdg, GODOT_SLOT_DIR=shared_slots, SCRATCH=host_scratch, TMPDIR=host_scratch)
        with mock.patch.dict(os.environ, env):
            code = step_folders.run("b", self.work, [self.run_sh, script])
        self.assertEqual(code, 0, self.log("b"))
        self.assertTrue(os.path.isfile(os.path.join(shared_slots, "slot.0")))
        for path in host_xdg.values():
            self.assertEqual(os.listdir(path), [], path)

    def test_gpu_shader_caches_are_isolated_and_host_home_gpu_dirs_stay_readonly(self):
        fake_home = os.path.join(self.tmp, "fake-home")
        gpu_dirs = [os.path.join(fake_home, *rel) for rel in ((".cache", "nvidia"), (".cache", "mesa_shader_cache"), (".cache", "mesa_shader_cache_db"), (".nv",))]
        for path in gpu_dirs:
            os.makedirs(path)
        expected_tmp = os.path.join(self.work, "b", "tmp")
        checks = " && ".join('! touch %s/probe 2>/dev/null' % shlex.quote(path) for path in gpu_dirs)
        script = (
            'test "$MESA_SHADER_CACHE_DIR" = "%s/xdg/cache/mesa" && '
            'test "$__GL_SHADER_DISK_CACHE_PATH" = "%s/xdg/cache/nv" && '
            'touch "$MESA_SHADER_CACHE_DIR/m" "$__GL_SHADER_DISK_CACHE_PATH/n" && '
            '%s && cat %s/b/in/one.txt > %s/b/out/two.txt'
        ) % (expected_tmp, expected_tmp, checks, self.work, self.work)
        with mock.patch.dict(os.environ, {"HOME": fake_home}):
            code = step_folders.run("b", self.work, [self.run_sh, script])
        self.assertEqual(code, 0, self.log("b"))
        for path in gpu_dirs:
            self.assertEqual(os.listdir(path), [], path)

    def test_writable_binds_blocks_under_project_and_lexical_symlink_targets(self):
        outside = os.path.join(self.tmp, "outside-dir")
        os.makedirs(outside)
        src_dir = os.path.join(self.project, "src")
        os.makedirs(src_dir)
        project_link = os.path.join(self.project, "linked-slot")
        os.symlink(outside, project_link)
        dot_godot = os.path.join(self.project, ".godot")
        os.makedirs(dot_godot)
        common_git = os.path.join(self.project, ".git")
        common_slots = os.path.join(common_git, "godot-slots")
        os.makedirs(common_slots)
        with mock.patch.object(step_folders.paths, "common_dir", return_value=common_git):
            binds_src = step_folders._writable_binds(
                os.path.realpath(self.work), os.path.realpath(self.world),
                os.path.realpath(self.project), os.path.realpath(self.root),
                None, {"GODOT_SLOT_DIR": src_dir},
            )
            binds_link = step_folders._writable_binds(
                os.path.realpath(self.work), os.path.realpath(self.world),
                os.path.realpath(self.project), os.path.realpath(self.root),
                None, {"GODOT_SLOT_DIR": project_link},
            )
        dsts_src = {dst for _src, dst in binds_src}
        dsts_link = {dst for _src, dst in binds_link}
        self.assertIn(os.path.realpath(dot_godot), dsts_src)
        self.assertIn(os.path.realpath(common_slots), dsts_src)
        self.assertNotIn(os.path.realpath(src_dir), dsts_src)
        self.assertNotIn(os.path.abspath(project_link), dsts_link)

    def test_non_godot_step_cannot_change_dot_godot_or_create_file_or_symlink_at_missing_roots(self):
        dot_godot = os.path.join(self.project, ".godot")
        native_dir = os.path.join(self.cache_dir, "native")
        own_out = os.path.join(self.work, "b", "out", "two.txt")
        code = step_folders.run("b", self.work, ["bash", "-c", "echo x > %s; cat %s/b/in/one.txt > %s/b/out/two.txt" % (shlex.quote(dot_godot), self.work, self.work)])
        self.assertEqual(code, 1, ("file", dot_godot))
        self.assertIn(dot_godot, self.log("b"))
        os.remove(dot_godot)
        for kind, target in (("link", dot_godot), ("file", native_dir), ("link", native_dir)):
            if os.path.lexists(target):
                os.remove(target)
            os.makedirs(os.path.dirname(target), exist_ok=True)
            step_folders.prepare(self.work, "b", ["bash", "-c", "true"])
            with open(own_out, "w") as out:
                out.write("one\n")
            if kind == "file":
                with open(target, "w") as handle:
                    handle.write("x\n")
            else:
                os.symlink("/nonexistent", target)
            with self.assertRaises(step_folders.Broke) as caught:
                step_folders.check(self.work, "b")
            self.assertIn(target, str(caught.exception), (kind, target))
            os.remove(target)
        os.makedirs(os.path.join(dot_godot, "imported"))
        os.makedirs(os.path.join(dot_godot, "editor"))
        os.makedirs(native_dir)
        valid_imported = os.path.join(dot_godot, "imported", "hero.png-0123456789abcdef0123456789abcdef.ctex")
        for target, expect in (
            (os.path.join(dot_godot, "global_script_class_cache.cfg"), os.path.join(dot_godot, "global_script_class_cache.cfg")),
            (valid_imported, os.path.join(dot_godot, "imported")),
            (os.path.join(dot_godot, "editor", "filesystem_cache10"), os.path.join(dot_godot, "editor", "filesystem_cache10")),
            (os.path.join(native_dir, "stray.txt"), os.path.join(native_dir, "stray.txt")),
        ):
            step_folders.prepare(self.work, "b", ["bash", "-c", "true"])
            with open(own_out, "w") as out:
                out.write("one\n")
            with open(target, "w") as handle:
                handle.write("x\n")
            with self.assertRaises(step_folders.Broke) as caught:
                step_folders.check(self.work, "b")
            self.assertIn(expect, str(caught.exception), target)
            os.remove(target)


class WorktreePreflight(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.work = "--work=" + tmp.name
        self.enterContext(mock.patch.dict(os.environ, {"BAKE_LOCK": os.path.join(tmp.name, "bake.lock")}))
        self.enterContext(mock.patch.object(recipe, "RELEASE_STEPS", {"a": recipe.Code(writes=("one",)), "b": recipe.Code(writes=("two",))}))
        self.begin = self.enterContext(mock.patch.object(step_folders, "_begin"))
        self.enterContext(mock.patch.object(step_folders, "release_command", return_value=["true"]))
        self.enterContext(mock.patch.object(step_folders, "release_commands", return_value={"a": ["true"], "b": ["true"]}))
        self.enterContext(mock.patch.object(step_folders, "done", return_value=False))
        self.run_step = self.enterContext(mock.patch.object(step_folders, "run", return_value=0))

    def test_not_ready_stops_both_commands_before_ingest_or_forget(self):
        for args in (["try", "a"], ["try-all", "--from=a"]):
            with self.subTest(args=args), mock.patch.object(subprocess, "run") as check, mock.patch.object(step_folders, "forget") as forget:
                check.return_value.returncode = 75
                self.assertEqual(step_folders.main(args + [self.work]), 75)
                check.assert_called_once()
                self.assertEqual(check.call_args.kwargs["cwd"], ROOT)
                self.begin.assert_not_called()
                forget.assert_not_called()
                self.run_step.assert_not_called()

    def test_setup_repairs_the_checkout_once_before_the_whole_run(self):
        project = self.enterContext(tempfile.TemporaryDirectory())
        os.makedirs(os.path.join(project, "tools/lib"))
        for name in ("tools/machine.sh", "tools/lib/machine.sh"):
            shutil.copyfile(os.path.join(ROOT, name), os.path.join(project, name))
        setup = os.path.join(project, "tools/worktree_setup.sh")
        with open(setup, "w") as handle:
            handle.write('#!/usr/bin/env bash\necho "${1:-setup}" >> calls\nif [[ "$1" == --check ]]; then test -f ready; else touch ready; fi\n')
        os.chmod(setup, 0o755)
        with mock.patch.object(manifest, "PROJECT", project), mock.patch.dict(os.environ, {"SCRATCH": project, "WORKTREE_READY_SKIP": ""}), \
                mock.patch.object(subprocess, "run", wraps=subprocess.run) as check:
            self.assertEqual(step_folders.main(["try-all", self.work]), 0)
            check.assert_called_once()
        with open(os.path.join(project, "calls")) as handle:
            self.assertEqual(handle.read().splitlines(), ["--check", "setup", "--check"])
        self.begin.assert_called_once()
        self.assertEqual(self.run_step.call_count, 2)


class BakeLock(unittest.TestCase):
    """try and try-all take the same bake lock release.sh takes (<storage>/bake.lock or BAKE_LOCK) and fail fast if held."""

    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.tmp = tmp.name
        self.work = os.path.join(self.tmp, "work")
        os.makedirs(self.work)
        self.lock = os.path.join(self.tmp, "bake.lock")
        self.enterContext(mock.patch.object(step_folders, "_preflight", return_value=0))
        self.steps = {"a": recipe.Code(writes=("one.txt",))}
        env = {k: v for k, v in os.environ.items() if k != "BAKE_LOCK_HELD"}
        env.update({"MUME_BAKE_STORE": os.path.join(self.tmp, "store", "pieces.sqlite"), "BAKE_LOCK": self.lock,
                    "MUME_CACHE": os.path.join(self.tmp, "cache")})
        project = os.path.join(self.tmp, "project")
        os.makedirs(os.path.join(project, "data"))
        patches = [mock.patch.dict(os.environ, env, clear=True),
                   mock.patch.object(recipe, "RELEASE_STEPS", self.steps),
                   mock.patch.object(manifest, "PROJECT", project),
                   mock.patch.object(step_folders, "WORLD", os.path.join(self.tmp, "world")),
                   mock.patch.object(step_folders, "ASSETS", os.path.join(self.tmp, "assets")),
                   mock.patch.object(step_folders, "static_sums", return_value={"a.sh": "1"})]
        for patch in patches:
            patch.start()
            self.addCleanup(patch.stop)
        self.addCleanup(self.writable)

    def writable(self):
        if os.path.isdir(self.tmp):
            step_folders._writable(self.tmp)

    def _is_locked(self):
        with open(self.lock, "a") as probe:
            try:
                fcntl.flock(probe.fileno(), fcntl.LOCK_EX | fcntl.LOCK_NB)
            except BlockingIOError:
                return True
            fcntl.flock(probe.fileno(), fcntl.LOCK_UN)
            return False

    def test_try_fails_fast_when_bake_lock_is_held(self):
        with open(self.lock, "a") as holder:
            fcntl.flock(holder.fileno(), fcntl.LOCK_EX | fcntl.LOCK_NB)
            said = io.StringIO()
            with mock.patch.object(step_folders, "_begin", side_effect=AssertionError("must not begin while locked")), \
                    contextlib.redirect_stdout(said):
                code = step_folders.try_step("a", self.work)
        self.assertNotEqual(code, 0)
        self.assertIn(self.lock, said.getvalue())

    def test_try_all_fails_fast_when_bake_lock_is_held(self):
        ran = []
        with open(self.lock, "a") as holder:
            fcntl.flock(holder.fileno(), fcntl.LOCK_EX | fcntl.LOCK_NB)
            said = io.StringIO()
            with contextlib.redirect_stdout(said):
                code = step_folders.try_all(self.work, lambda tag: ran.append(tag) or ["true"])
            self.assertNotEqual(code, 0)
            self.assertIn(self.lock, said.getvalue())
            self.assertEqual(ran, [])
            cli_said = io.StringIO()
            with mock.patch.object(step_folders, "_begin", side_effect=AssertionError("must not begin while locked")), \
                    contextlib.redirect_stdout(cli_said):
                cli_code = step_folders.main(["try-all", "--work=" + self.work])
            self.assertNotEqual(cli_code, 0)
            self.assertIn(self.lock, cli_said.getvalue())

    def test_try_and_try_all_hold_the_bake_lock_while_running_and_release_it(self):
        seen = []

        def cmd(tag):
            seen.append((tag, self._is_locked(), os.environ.get("BAKE_LOCK_HELD")))
            return ["bash", "-c", "echo one > %s/%s/out/one.txt" % (self.work, tag)]

        code = step_folders.try_all(self.work, cmd)
        self.assertEqual(code, 0)
        self.assertEqual(seen, [("a", True, "1")])
        self.assertFalse(self._is_locked())
        self.assertNotIn("BAKE_LOCK_HELD", os.environ)
        step_folders.remove(self.work, "a")
        seen.clear()
        with mock.patch.object(step_folders, "_begin"), \
                mock.patch.object(step_folders, "release_command", side_effect=lambda tag, w, m: cmd(tag)):
            code = step_folders.try_step("a", self.work)
        self.assertEqual(code, 0)
        self.assertEqual(seen, [("a", True, "1")])
        self.assertFalse(self._is_locked())
        self.assertNotIn("BAKE_LOCK_HELD", os.environ)

    def test_try_honours_bake_lock_held_from_outer_caller(self):
        with open(self.lock, "a") as holder:
            fcntl.flock(holder.fileno(), fcntl.LOCK_EX | fcntl.LOCK_NB)
            with mock.patch.dict(os.environ, {"BAKE_LOCK_HELD": "1"}):
                code = step_folders.try_all(self.work, lambda tag: ["bash", "-c", "echo one > %s/%s/out/one.txt" % (self.work, tag)])
        self.assertEqual(code, 0)


if __name__ == "__main__":
    unittest.main()
