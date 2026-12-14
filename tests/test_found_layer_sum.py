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
import tempfile
import unittest
from unittest import mock

from bake import bake_inputs, step_folders
from bake.inputs import spaces
from bake.inputs import ingest
from bake.layout_py import found_fresh, layout_found, overlay_load
from bake.shared import call_cache, found_layer, manifest, reads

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
        return {"sum_of": found_layer.sum_of(self.path), "manifest": manifest._code_sha(self.path),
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
        with self.subTest("a large whole number written as a float"):
            big = copy.deepcopy(FOUND)
            big["bake"]["streets"]["mume:7"] = 10 ** 17
            self.write(big)
            held = self.sums()
            self.write(floats(big))
            self.assertEqual(self.sums(), held)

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
        copy_path = os.path.join(self.project, "copy.json")
        calls = []

        def call():
            calls.append(1)
            return {"spaces": sorted(found_layer.load(self.path)["spaces"]), "copy": sorted(found_layer.load(copy_path)["spaces"])}

        def kept():
            return call_cache.kept("found-test", ["a"], call_cache.files_under(os.path.dirname(self.path)), [], call,
                                   {"overlays": os.path.dirname(self.path)})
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

    def test_the_found_tools_layer_carries_its_stamps(self):
        overlay = overlay_load.make_overlay({})
        with mock.patch.object(overlay_load, "bind_found"):
            overlay_load.lay_found(overlay, copy.deepcopy(FOUND), None)
        self.assertEqual(overlay.props["found"], found_layer.view(FOUND))
        self.assertEqual(overlay.props["_found_stamps"], found_layer.stamps(FOUND))

    def test_a_missing_found_layer_is_refused_not_read_as_empty(self):
        with self.assertRaises(SystemExit):
            ingest._read(found_layer.REL, self.project)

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
            sums = step_folders.step_sums(tag, python=False)
            if found_layer.REL in sums:
                with self.subTest(tag):
                    self.assertEqual(sums[found_layer.REL], held)
        self.assertEqual(bake_inputs.input_sums()[found_layer.REL], held)


class OneAccessor(unittest.TestCase):
    def test_no_bake_code_names_the_found_layer_but_the_accessor(self):
        """A ratchet at 0: no string in bake/ or tools/world_bake.py names found.json as a path (a word in a message or a docstring may
        speak of it) but in the accessor; every other reader takes found_layer.PATH, REL or load()."""
        files = [os.path.join(base, name) for base, _dirs, names in os.walk(os.path.join(ROOT, "bake")) for name in names if name.endswith(".py")]
        files.append(os.path.join(ROOT, "tools", "world_bake.py"))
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


if __name__ == "__main__":
    unittest.main()
