# preflight: change-only
"""found.json reaches the bake only through its data (the user, 2026-12-14): bake/shared/found_layer.py is the one accessor of the found
layer and its sum_of() the one sum every freshness path keys it by (the step keys of bake/shared/manifest.py and bake/step_folders.py,
the bake's input sums of bake/bake_inputs.py, a recorded read's digest in bake/shared/reads.py). A rewrite of the file that changes no
part the bake reads (its layout, key order, a whole number written as 1.0, the header's time, tool or census, the review state, the
facts no step reads) leaves every key as it was; a change of a part the bake reads changes it, and every reader sees exactly that view.
No bake code names the file but through the accessor."""
import ast
import copy
import json
import os
import shutil
import sys
import tempfile
import unittest
from unittest import mock

from bake import bake_inputs, step_folders
from bake.inputs import spaces
from bake.inputs import ingest
from bake.layout_py import found_fresh, found_tool, layout_found, layout_load, overlay_load, space_rules_load
from bake.shared import call_cache, code_ran, found_layer, manifest, reads

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import found_reads_support  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ACCESSOR = "bake/shared/found_layer.py"

FOUND = {
    "world": "mume",
    "schema": 4,
    "found": {"format": 1, "rules": "rules-1", "steps": ["moves"], "layers": {"layout_inputs": "abc", "rule_inputs": "def"},
              "made": "2026-12-01T10:00:00", "tool": "found 1", "census": {"spaces": 1}},
    "spaces": {"space:den": {"rooms": ["mume:1", "mume:2"], "origin": "rules", "size": 2}},
    "rooms": {"mm:7": {"found": {"banks": [["mume:1", "mm:7", 0]]}}},
    "bake": {"layers": "abc", "map": "map", "held": 3, "rooms": 10, "spaces": {"space:den": {"rooms": ["mume:1"]}}, "aloft": ["mume:3"], "streets": {"mume:4": "cobbles"}},
    "facts": {"sky": {"mume:1": "cave"}, "masonry": {"mume:2": "dwarven"}, "chamber": {"mume:2": "hall"}, "maze": {"mume:5": True},
              "aloft": {"mume:6": True}},
    "held": {"space:old": {"why": "a hand holds it"}},
    "retired": ["space:gone"],
}

UNREAD = {
    "the header's time": lambda d: d["found"].__setitem__("made", "2026-12-14T09:30:00"),
    "the header's tool": lambda d: d["found"].__setitem__("tool", "found 2"),
    "the header's census": lambda d: d["found"].__setitem__("census", {"spaces": 9}),
    "the held spaces": lambda d: d["held"].__setitem__("space:new", {"why": "held"}),
    "the retired spaces": lambda d: d["retired"].append("space:older"),
    "the maze facts": lambda d: d["facts"]["maze"].__setitem__("mume:9", True),
    "the aloft facts": lambda d: d["facts"]["aloft"].__setitem__("mume:9", True),
    "the header's rules stamp": lambda d: d["found"].__setitem__("rules", "rules-2"),
    "the header's layer stamps": lambda d: d["found"]["layers"].__setitem__("rule_inputs", "xyz"),
    "the header's list of the layers its placements hash covered": lambda d: d["found"]["layers"].__setitem__("placement_layers", ["regions.json", "layout_hand.json"]),
    "the bake section's stamp": lambda d: d["bake"].__setitem__("layers", "xyz"),
    "the bake section's map name": lambda d: d["bake"].__setitem__("map", "other.xml"),
    "the bake section's counts": lambda d: d["bake"].update(held=4, rooms=11),
}

READ = {
    "the world": lambda d: d.__setitem__("world", "other"),
    "the schema": lambda d: d.__setitem__("schema", 3),
    "the header's format": lambda d: d["found"].__setitem__("format", 0),
    "the header's steps": lambda d: d["found"]["steps"].append("banks"),
    "a space": lambda d: d["spaces"]["space:den"]["rooms"].append("mume:8"),
    "a room's moves and banks": lambda d: d["rooms"]["mm:7"]["found"]["banks"].append(["mume:2", "mm:7", 1]),
    "the bake section": lambda d: d["bake"]["streets"].__setitem__("mume:5", "flags"),
    "the sky facts": lambda d: d["facts"]["sky"].__setitem__("mume:2", "open"),
    "the masonry facts": lambda d: d["facts"]["masonry"].__setitem__("mume:1", "rough"),
    "the chamber facts": lambda d: d["facts"]["chamber"].__setitem__("mume:1", "passage"),
}


def floats(value):
    if isinstance(value, bool):
        return value
    if isinstance(value, int):
        return float(value)
    if isinstance(value, dict):
        return {k: floats(v) for k, v in value.items()}
    if isinstance(value, list):
        return [floats(v) for v in value]
    return value


def reversed_keys(value):
    if isinstance(value, dict):
        return {k: reversed_keys(value[k]) for k in reversed(list(value))}
    if isinstance(value, list):
        return [reversed_keys(v) for v in value]
    return value


class Folder(unittest.TestCase):
    def setUp(self):
        self.project = tempfile.mkdtemp(prefix="found-layer-")
        self.addCleanup(shutil.rmtree, self.project, True)
        self.path = os.path.join(self.project, found_layer.REL)
        os.makedirs(os.path.dirname(self.path))

    def write(self, doc, **dump):
        with open(self.path, "w", encoding="utf-8") as handle:
            handle.write(json.dumps(doc, **dump))

    def sums(self):
        """The found layer's sum on every freshness path."""
        return {"sum_of": found_layer.sum_of(self.path), "manifest": manifest.code_sha(self.path),
                "step_folders": step_folders.file_sha(self.path), "reads": reads.digest("v", self.path),
                "bake_inputs": bake_inputs.input_sums(None, self.project)[found_layer.REL]}


class Layer(Folder):
    def test_every_freshness_path_keys_it_by_the_one_sum(self):
        self.write(FOUND)
        sums = self.sums()
        self.assertTrue(sums["sum_of"].startswith("read:"))
        self.assertEqual(set(sums.values()), {sums["sum_of"]}, sums)

    def test_a_file_that_is_no_json_object_is_refused_not_summed(self):
        for text in ("{not json", "[1, 2]"):
            with self.subTest(text):
                with open(self.path, "w", encoding="utf-8") as handle:
                    handle.write(text)
                with self.assertRaises(ValueError):
                    found_layer.sum_of(self.path)

    def test_a_rewrite_of_its_text_is_no_change(self):
        self.write(FOUND)
        before = self.sums()
        for name, dump in (("indented", {"indent": "\t"}), ("sorted", {"sort_keys": True, "indent": 2}), ("compact", {"separators": (",", ":")})):
            with self.subTest(name):
                self.write(FOUND, **dump)
                self.assertEqual(self.sums(), before)
        with self.subTest("keys in another order"):
            self.write(reversed_keys(FOUND))
            self.assertEqual(self.sums(), before)
        with self.subTest("whole numbers written as 1.0"):
            self.write(floats(FOUND))
            self.assertEqual(self.sums(), before)
        with self.subTest("a whole number past a double's precision, written as a float"):
            with open(self.path, "w", encoding="utf-8") as handle:
                handle.write('{"world": "mume", "schema": 4, "bake": {"n": 9007199254740993}}')
            exact = found_layer.sum_of(self.path)
            with open(self.path, "w", encoding="utf-8") as handle:
                handle.write('{"world": "mume", "schema": 4, "bake": {"n": 9007199254740993.0}}')
            self.assertEqual(found_layer.sum_of(self.path), exact)
            with open(self.path, "w", encoding="utf-8") as handle:
                handle.write('{"world": "mume", "schema": 4, "bake": {"n": 9007199254740992}}')
            self.assertNotEqual(found_layer.sum_of(self.path), exact)
            self.write(FOUND)
        with self.subTest("a large whole number written as a float"):
            big = copy.deepcopy(FOUND)
            big["bake"]["streets"]["mume:7"] = 10 ** 17
            self.write(big)
            held = self.sums()
            self.write(floats(big))
            self.assertEqual(self.sums(), held)
        for name, (shape, optional, in_view) in found_layer.FACT_SPEC.items():
            empty = {} if shape == "keyed" else []
            with self.subTest("absence semantics of fact %s" % name):
                absent = copy.deepcopy(FOUND)
                absent["facts"].pop(name, None)
                self.write(absent)
                held = self.sums()
                with_empty = copy.deepcopy(absent)
                with_empty["facts"][name] = copy.deepcopy(empty)
                self.write(with_empty)
                if optional or not in_view:
                    self.assertEqual(self.sums(), held)
                    self.assertEqual(found_layer.view(absent), found_layer.view(with_empty))
                else:
                    self.assertNotEqual(self.sums()["sum_of"], held["sum_of"])
                    self.assertNotEqual(found_layer.view(absent), found_layer.view(with_empty))

    def test_a_part_no_step_reads_is_no_change(self):
        self.write(FOUND)
        before = self.sums()
        read_before = self.readers()
        for name, change in UNREAD.items():
            with self.subTest(name):
                doc = copy.deepcopy(FOUND)
                change(doc)
                self.write(doc)
                self.assertEqual(self.sums(), before)
                self.assertEqual(self.readers(), read_before)

    def test_a_part_a_step_reads_changes_the_sum(self):
        self.write(FOUND)
        before = self.sums()["sum_of"]
        for name, change in READ.items():
            with self.subTest(name):
                doc = copy.deepcopy(FOUND)
                change(doc)
                self.write(doc)
                self.assertNotEqual(self.sums()["sum_of"], before)
                self.assertEqual(set(self.sums().values()), {self.sums()["sum_of"]})

    def readers(self):
        """What the bake's readers see of the file: each is the accessor's view or a shape made of it alone."""
        return {"load": found_layer.load(self.path), "found_part": spaces.found_part(self.path),
                "layout": layout_found.read(self.path)}

    def test_the_readers_see_the_view(self):
        self.write(FOUND)
        view = found_layer.view(FOUND)
        self.assertEqual(found_layer.load(self.path), view)
        self.assertEqual(spaces.found_part(self.path), spaces.found_read(view))
        self.assertEqual(json.loads(json.dumps(layout_found.read(self.path))), json.loads(json.dumps(floats(view))))
        self.assertNotIn("held", view)
        self.assertNotIn("retired", view)
        self.assertNotIn("made", view["found"])
        self.assertNotIn("rules", view["found"])
        self.assertNotIn("layers", view["bake"])


class Records(Folder):
    """A read the bake records or caches keys the found layer by its view, however the reader reached it: a recording (bake/shared/reads.py),
    the bytes and stat of the file included, whatever the file is called; the call cache and the task store (bake/shared/call_cache.py)."""

    def setUp(self):
        super().setUp()
        self.run = code_ran.step("found cache test")
        self.run.__enter__()
        self.addCleanup(self.run.__exit__, None, None, None)

    def recorded(self, path):
        rec = reads.start()
        try:
            found_layer.sum_of(path)
            found_layer.load(path)
        finally:
            reads.stop(rec)
        return rec.fingerprint()

    def assert_holds(self, path, rewrite, change):
        seen = self.recorded(path)
        self.assertIn("v", {kind for kind, _name, _sum in seen})
        self.assertFalse({kind for kind, _name, _sum in seen} & {"f", "s"}, seen)
        rewrite()
        self.assertTrue(reads.unchanged(seen, {os.path.abspath(path): path}), seen)
        self.assertEqual(self.recorded(path), seen)
        change()
        self.assertFalse(reads.unchanged(seen, {os.path.abspath(path): path}))

    def test_a_recording_keys_it_by_the_view_bytes_and_stat_included(self):
        self.write(FOUND)
        changed = copy.deepcopy(FOUND)
        changed["facts"]["sky"]["mume:2"] = "open"
        self.assert_holds(self.path, lambda: self.write(FOUND, indent="\t", sort_keys=True), lambda: self.write(changed))

    def test_a_copy_under_another_name_is_keyed_by_its_view(self):
        copy_path = os.path.join(self.project, "copy.json")

        def write(doc, **dump):
            with open(copy_path, "w", encoding="utf-8") as handle:
                handle.write(json.dumps(doc, **dump))
        write(FOUND)
        changed = copy.deepcopy(FOUND)
        changed["spaces"]["space:den"]["rooms"].append("mume:8")
        self.assert_holds(copy_path, lambda: write(floats(FOUND), indent=1), lambda: write(changed))

    def test_the_call_cache_keeps_a_call_across_a_rewrite(self):
        cache = tempfile.mkdtemp(prefix="found-cache-")
        self.addCleanup(shutil.rmtree, cache, True)
        copy_path = os.path.join(self.project, "step", "in", "found.json")
        os.makedirs(os.path.dirname(copy_path))
        calls = []

        def call():
            calls.append(1)
            return {"spaces": sorted(found_layer.load(self.path)["spaces"]), "copy": sorted(found_layer.load(copy_path)["spaces"])}

        def kept():
            return call_cache.kept("found-test", ["a"], [copy_path] + call_cache.files_under(os.path.dirname(self.path)), [], call,
                                   {"overlays": os.path.dirname(self.path), "in": os.path.dirname(copy_path)})
        self.write(FOUND)
        with open(copy_path, "w", encoding="utf-8") as handle:
            handle.write(json.dumps(FOUND))
        with mock.patch.dict(os.environ, {"MUME_CACHE": cache, "MUME_BAKE_CALL_CACHE": "on"}):
            kept()
            self.write(FOUND, indent="\t")
            with open(copy_path, "w", encoding="utf-8") as handle:
                handle.write(json.dumps(reversed_keys(FOUND), indent=2))
            found_layer.VIEWED.clear()
            kept()
            self.assertEqual(len(calls), 1)
            changed = copy.deepcopy(FOUND)
            changed["spaces"]["space:new"] = {"rooms": ["mume:3"]}
            self.write(changed)
            kept()
            self.assertEqual(len(calls), 2)

    def test_the_task_store_holds_a_task_across_a_rewrite(self):
        store = call_cache.TaskStore(tempfile.mkdtemp(prefix="found-tasks-"))
        self.addCleanup(shutil.rmtree, store.folder, True)
        self.write(FOUND)
        value, files, code = call_cache.recorded(lambda: found_layer.load(self.path)["world"])
        store.save("k", value, files, code)
        self.write(floats(FOUND), indent=3)
        with mock.patch.object(call_cache.code_ran, "hit", return_value=True):
            self.assertEqual(store.load("k"), "mume")
            self.write(dict(FOUND, world="other"))
            self.assertIs(store.load("k"), call_cache.MISS)


class Stamps(Folder):
    """The stamps say whether the data is still valid: read apart from the view (found_layer.stamps()), keyed nowhere, and a stamp that
    differs from today's refuses the release (the preflight) or the bake section (found_bake()), never rebakes."""

    def test_a_generated_fixture_carries_its_own_rule_stamps(self):
        self.path = os.path.join(self.project, "fixture-found-99.json")
        self.write(dict(FOUND, rooms={}, spaces={}, facts={}))
        with open(os.path.join(self.project, overlay_load.SPACE_IDS), "w") as handle:
            json.dump({"ids": {}}, handle)
        overlay = overlay_load.load_files(None, self.project, layers=[self.path])
        self.assertEqual(overlay.props["_found_stamps"], found_layer.stamps(FOUND))

    def test_the_stamps_are_read_apart(self):
        self.write(FOUND)
        self.assertEqual(found_layer.load(self.path, part=found_layer.stamps),
                         {"rules": "rules-1", "layers": {"layout_inputs": "abc", "rule_inputs": "def"}, "bake": "abc"})

    def test_the_preflight_refuses_stamps_other_than_todays(self):
        self.write(FOUND)
        today = {"rules": "rules-1", "rule_inputs": "def", "layout_inputs": "abc"}
        found_fresh.check_found(self.path, today)
        for name in today:
            with self.subTest(name):
                with self.assertRaises(found_fresh.StaleAuthoring):
                    found_fresh.check_found(self.path, dict(today, **{name: "other"}))

    def test_step_8s_found_path_carries_the_stamps_to_the_space_rules(self):
        """found_tool.land() (step 8's found path) lays the file's view with its stamps, so space_rules_load.for_load() reads the
        rules and the layers the file was made with, never an empty stamp."""
        self.write(FOUND)
        laid = []

        class Stop(Exception):
            pass

        def load(*_args, found=None, found_stamps=None, **_kwargs):
            overlay = overlay_load.make_overlay({})
            with mock.patch.object(overlay_load, "bind_found"):
                overlay_load.lay_found(overlay, found, found_stamps, None)
            laid.append(overlay)
            raise Stop()
        with mock.patch.object(layout_load, "load", side_effect=load), self.assertRaises(Stop):
            found_tool.land("map.xml", self.project, {}, self.path, "", "", None, None)
        props = laid[0].props
        self.assertEqual(props["_found_stamps"], found_layer.stamps(FOUND))
        self.assertEqual(space_rules_load.check(props["found"], props["_found_stamps"], "rules-1")["state"], "fresh")
        self.assertEqual(space_rules_load.check(props["found"], props["_found_stamps"], "rules-2")["state"], "rules changed")

    def test_a_found_layer_is_never_laid_without_its_stamps(self):
        with self.assertRaises(TypeError):
            overlay_load.lay_found(overlay_load.make_overlay({}), found_layer.view(FOUND), None, None)

    def test_every_reader_refuses_a_missing_found_layer(self):
        """Each bake reader of the found layer, handed a path where there is none, refuses: none reads it as empty."""
        from bake.cave_shell import masonry
        from bake.planes import entrance_fronts
        from bake.room_rules import aloft_tree
        from bake.side_pieces import side_bodies, side_miniature
        from bake.surface import road_surfaces
        hand = os.path.join(self.project, "no-hand.json")
        readers = {
            "found_layer.load": lambda: found_layer.load(self.path),
            "spaces.found_part": lambda: spaces.found_part(self.path),
            "spaces.bake_paths": lambda: spaces.bake_paths(None, self.path),
            "layout_found.read": lambda: layout_found.read(self.path),
            "ingest._read": lambda: ingest._read(found_layer.REL, self.project),
            "side_miniature.read_found": lambda: side_miniature.read_found(os.path.dirname(self.path)),
            "aloft_tree._found_at": lambda: aloft_tree._found_at(self.path),
            "side_bodies._model_sides_at": lambda: side_bodies._model_sides_at(self.path),
            "road_surfaces.recorded_streets": lambda: road_surfaces.recorded_streets(self.path),
            "entrance_fronts.outside_none": lambda: entrance_fronts.outside_none(self.path, hand),
            "masonry.recorded": lambda: masonry.recorded(self.path),
            "readings_sides.hand_sides": lambda: __import__("bake.inputs.readings_sides", fromlist=["x"]).hand_sides([self.path]),
            "found_fresh.check_found": lambda: found_fresh.check_found(self.path, {}),
        }
        for name, read in readers.items():
            with self.subTest(name), self.assertRaises((OSError, SystemExit, layout_found.NotAFoundLayer, found_fresh.StaleAuthoring)):
                read()

    def test_the_store_holds_one_value_however_a_number_is_written(self):
        self.write(FOUND)
        held = ingest._read(found_layer.REL, self.project)
        self.write(floats(FOUND))
        self.assertEqual(json.dumps(ingest._read(found_layer.REL, self.project), sort_keys=True), json.dumps(held, sort_keys=True))

    def test_a_bake_section_stamped_for_other_layers_is_refused(self):
        doc = copy.deepcopy(FOUND)
        doc["bake"]["layers"] = "old"
        self.write(doc)
        with self.assertRaises(SystemExit):
            spaces.found_bake("map.xml", self.path)
        self.write(FOUND)
        self.assertEqual(spaces.found_bake("map.xml", self.path)[1], {"data": found_layer.sum_of(self.path)})


class Steps(unittest.TestCase):
    def test_a_step_that_keys_the_found_layer_keys_it_by_the_one_sum(self):
        """Every step key that holds the found layer holds its sum_of(): a change of a part the bake reads changes the key of exactly
        the steps that read the file, and nothing else does."""
        held = found_layer.sum_of()
        for tag in sorted(step_folders.order()):
            sums = step_folders.static_sums(tag)
            if found_layer.REL in sums:
                with self.subTest(tag):
                    self.assertEqual(sums[found_layer.REL], held)
        self.assertEqual(bake_inputs.input_sums()[found_layer.REL], held)


NAMED_APART = {"bake/layout_py/found_review.py": "the review verb authors found.json and its run's next file (ADR 0354)",
               "bake/layout_py/found_fresh.py:status": "the status verb reports a missing file as exit 1",
               "bake/tools/band_dry_run.py:world_counts": "an advisory dry run before a package's bake: an unreadable world is a warn line "
                                                          "the coordinator reads, and the package's preflight refuses a found.json that does not read"}


class NoFallback(unittest.TestCase):
    def test_no_reader_turns_a_missing_found_layer_into_empty(self):
        """A ratchet at 0 (tests/found_reads_support.py fallbacks()): no bake function that reads the found layer, at any depth and under
        any import name, catches a missing or unreadable file into a value or asks whether it is there but to refuse. NAMED_APART
        report on the file, they do not feed the bake."""
        modules = found_reads_support.load_modules(ROOT, extra=["bake/world_bake.py"])
        self.assertEqual(found_reads_support.fallbacks(modules, NAMED_APART), [])


class OneAccessor(unittest.TestCase):
    def test_no_bake_code_names_the_found_layer_but_the_accessor(self):
        """A ratchet at 0: no string in bake/ or tools/world_bake.py names found.json as a path (a word in a message or a docstring may
        speak of it) but in the accessor; every other reader takes found_layer.PATH, REL or load()."""
        files = [os.path.join(base, name) for base, _dirs, names in os.walk(os.path.join(ROOT, "bake")) for name in names if name.endswith(".py")]
        files.append(os.path.join(ROOT, "bake/world_bake.py"))
        offenders = []
        for path in sorted(files):
            rel = os.path.relpath(path, ROOT).replace(os.sep, "/")
            if rel == ACCESSOR:
                continue
            with open(path, encoding="utf-8") as handle:
                tree = ast.parse(handle.read(), path)
            docstrings = {id(node.body[0].value) for node in ast.walk(tree)
                          if isinstance(node, (ast.Module, ast.FunctionDef, ast.AsyncFunctionDef, ast.ClassDef)) and node.body
                          and isinstance(node.body[0], ast.Expr) and isinstance(node.body[0].value, ast.Constant)}
            for node in ast.walk(tree):
                if isinstance(node, ast.Constant) and isinstance(node.value, str) and id(node) not in docstrings \
                        and "found.json" in node.value and not any(c.isspace() for c in node.value):
                    offenders.append("%s:%d %r" % (rel, node.lineno, node.value[:60]))
        self.assertEqual(offenders, [])

    def test_no_code_opens_the_found_layer_but_the_accessor(self):
        """A ratchet at 0 (tests/found_reads_support.py opens()): no open() in bake/ or tools/ is handed the found layer's path, by name or
        through a name bound to it, but in the accessor: every reader goes through load()."""
        modules = found_reads_support.load_modules(ROOT, folders=("bake", "tools"))
        self.assertEqual(found_reads_support.opens(modules, {"bake/layout_py/found_review.py"}), [])

    def test_no_tool_names_the_found_layer_by_its_path(self):
        """A ratchet at 0 (tests/found_reads_support.py spelled()): no source in bake/ or tools/ but the accessor spells found.json's path,
        however it is built (a literal, constants added, an f-string, a join or a Path `/`); each takes found_layer.PATH or REL and reads
        through found_layer.load() (its view, or document() for an authoring tool)."""
        modules = found_reads_support.load_modules(ROOT, folders=("bake", "tools"))
        self.assertEqual(found_reads_support.spelled(modules), [])

if __name__ == "__main__":
    unittest.main()
