"""tools/map_rekey.py: the keys that change when a new export of the same map gives rooms server ids.

    python3 -m unittest tests.test_map_rekey
"""
# reads: world
from __future__ import annotations

import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
from unittest import mock

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "tools"))
sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))

import map_rekey  # noqa: E402
from bake.shared import keys, paths  # noqa: E402


def room(name, desc, server="", exits=None):
    exits = exits or {}
    return dict(name=name, desc=desc, terrain="FIELD", server=server,
                exs={d: [t] for d, t in exits.items()}, xf={d: set() for d in exits})


def old_map():
    return {1: room("Field", "Grass.", exits={"e": 3}), 2: room("Field", "Grass.", exits={"e": 3}),
            3: room("Crossing", "Ways.", "300", {"w": 1}), 4: room("Hill", "A hill.")}


class MapRekeyTest(unittest.TestCase):
    def test_rooms_gaining_server_ids_are_rekeyed(self):
        old = old_map()
        new = old_map()
        new[1]["server"], new[4]["server"] = "100", "400"
        table = map_rekey.key_changes(old, new)
        old_keys = keys.overlay_keys(old)
        self.assertEqual(table[old_keys[4]], "mume:400")
        self.assertEqual(table[old_keys[1]], "mume:100")
        self.assertEqual(old_keys[1], "mm:1")
        self.assertNotIn(old_keys[2], table)
        self.assertNotIn("mume:300", table)

    def test_edits_without_key_changes_require_no_rekey(self):
        edited = old_map()
        edited[1]["desc"] = "Long grass."
        table = map_rekey.key_changes(old_map(), edited)
        self.assertEqual(table, {})

    def test_rewrite_replaces_whole_keys_only(self):
        table = {"mm:4": "mume:7", "mm:1": "mume:9"}
        text = ('{"mm:4": 1, "house:mm:4": 2, "mm:45": 3, '
                '"mm:1": 4, "mm:12": 5, "special:mm:1": 6, "space_id:1": 7}')
        out, counts = map_rekey.rewrite_text(text, table)
        self.assertEqual(out, ('{"mume:7": 1, "house:mume:7": 2, "mm:45": 3, '
                               '"mume:9": 4, "mm:12": 5, "special:mume:9": 6, "space_id:1": 7}'))
        self.assertEqual(counts, {("mm", "mume"): 4})

    def test_a_moved_server_id_follows_its_room(self):
        old = old_map()
        old[4]["server"] = "400"
        old[5] = room("Dell", "A dell.", "500")
        new = old_map()
        new[4]["server"] = "500"
        new[5] = room("Dell", "A dell.", "400")
        table = map_rekey.key_changes(old, new)
        self.assertEqual((table["mume:400"], table["mume:500"]), ("mume:500", "mume:400"))
        out, counts = map_rekey.rewrite_text('{"mume:400": "hill", "mume:500": "dell", "mume:4000": 1}', table)
        self.assertEqual(out, '{"mume:500": "hill", "mume:400": "dell", "mume:4000": 1}')
        self.assertEqual(counts, {("mume", "mume"): 2})

    def test_other_rooms_refuse(self):
        new = old_map()
        new[4]["desc"] = "A steep hill."
        del new[2]
        self.assertEqual(map_rekey.same_rooms(old_map(), new), [2, 4])

    def test_a_grown_map_is_the_same_map(self):
        old = old_map()
        old[5] = room("", "")
        new = old_map()
        new[5] = room("Pit", "A fiery pit.")
        new[6] = room("Cellar", "A cellar.", "600")
        self.assertEqual(map_rekey.same_rooms(old, new), [])

    def test_gzipped_stores_are_read_and_written(self):
        with tempfile.TemporaryDirectory() as folder:
            path = os.path.join(folder, "area.jsonl.gz")
            map_rekey.write_text(path, '{"key": "mm:4"}\n')
            out, counts = map_rekey.rewrite_text(map_rekey.read_text(path), {"mm:4": "mume:7"})
            map_rekey.write_text(path, out)
            self.assertEqual(map_rekey.read_text(path), '{"key": "mume:7"}\n')
            first = Path(path).read_bytes()
            map_rekey.write_text(path, out)
            self.assertEqual(Path(path).read_bytes(), first)
        self.assertTrue("data/world/readings/shire.jsonl.gz".endswith(map_rekey.GZ_SUFFIXES))


class RekeyTwiceTest(unittest.TestCase):
    """A second run on files already rekeyed changes nothing (a swap in the table would swap them back otherwise)."""

    def test_same_transition_writes_zero_files_after_reexport(self):
        old = old_map()
        old[4]["server"] = "400"
        new = old_map()
        new[3]["server"], new[4]["server"], new[1]["server"] = "400", "300", "100"
        table = map_rekey.key_changes(old, new)
        with tempfile.TemporaryDirectory() as root:
            files = {"data/a.json": '{"mume:400": 1, "mume:300": 2}', "data/b.tsv": "mm:1\tx\n"}
            for name, text in files.items():
                os.makedirs(os.path.dirname(os.path.join(root, name)), exist_ok=True)
                map_rekey.write_text(os.path.join(root, name), text)
            map_rekey.write_text(os.path.join(root, "data/c.jsonl.gz"), '{"k": "mume:400"}\n')
            tracked = sorted([*files, "data/c.jsonl.gz"])
            with mock.patch.object(map_rekey, "tracked_files", return_value=tracked):
                _, written = map_rekey.rekey_tree(root, table, True)
                self.assertEqual(sorted(written), ["data/a.json", "data/b.tsv", "data/c.jsonl.gz"])
                self.assertEqual(map_rekey.read_text(os.path.join(root, "data/a.json")), '{"mume:300": 1, "mume:400": 2}')
                state = Path(root, map_rekey.STATE)
                self.assertEqual(paths.read_json(state), {"changes": table})
                tracked.append(map_rekey.STATE)
                before = {n: Path(root, n).read_bytes() for n in written + [map_rekey.STATE]}
                new[5] = room("Dell", "A dell.")
                self.assertEqual(map_rekey.rekey_tree(root, {}, True)[1], [])
                second, written2 = map_rekey.rekey_tree(root, map_rekey.key_changes(old, new), True)
                self.assertIsNone(second)
                self.assertEqual(written2, [])
                self.assertEqual({n: Path(root, n).read_bytes() for n in before}, before)
                again, written3 = map_rekey.rekey_tree(root, table, True, again=True)
                self.assertTrue(again)
                self.assertEqual(sorted(written3), ["data/a.json", "data/c.jsonl.gz"])
                new_transition = {"mume:100": "mume:900"}
                self.assertEqual(map_rekey.rekey_tree(root, new_transition, True)[1], ["data/b.tsv"])
                self.assertEqual(paths.read_json(state), {"changes": new_transition})

    def test_unknown_state_requires_explicit_reapply(self):
        with tempfile.TemporaryDirectory() as root:
            state = Path(root, map_rekey.STATE)
            state.parent.mkdir(parents=True)
            paths.write_json(str(state), {"previous_format": "unrecognized"})
            with self.assertRaisesRegex(SystemExit, "does not record the last key changes"):
                map_rekey.rekey_tree(root, {"mume:400": "mume:500"}, True)
            self.assertEqual(paths.read_json(state), {"previous_format": "unrecognized"})


class EveryKeyedFileTest(unittest.TestCase):
    """Every git-tracked data or code file of the folders the rekey walks that names a room by key is one it rewrites (the rekey of
    2026-11-25 left the place-apply tables (.tsv) and the cloud readings (.jsonl) on the old keys: their tests no longer met the accept
    list). Prose (.md) and shaders are not stores of keys."""

    PROSE = (".md", ".gdshader", ".gdshaderinc")

    def test_no_keyed_file_is_skipped(self):
        root = map_rekey.ROOT
        covered = set(map_rekey.tracked_files(root))
        excludes = [f":(exclude)*{ext}" for ext in (*map_rekey.SUFFIXES, *map_rekey.GZ_SUFFIXES, *self.PROSE)]
        found = subprocess.run(
            ["git", "grep", "-I", "-l", "-E", r"mume:[0-9]+|mm:[0-9]+", "--", *map_rekey.FOLDERS, *excludes],
            cwd=root, capture_output=True, text=True, check=False,
        )
        if found.returncode not in (0, 1):
            raise AssertionError(found.stderr)
        skipped = []
        for name in found.stdout.splitlines():
            if not name or name in covered or name.endswith(self.PROSE):
                continue
            try:
                with open(os.path.join(root, name), encoding="utf-8") as handle:
                    text = handle.read()
            except (OSError, UnicodeDecodeError):
                continue
            if map_rekey.KEY.search(text):
                skipped.append(name)
        self.assertEqual(skipped, [], "files naming room keys that tools/map_rekey.py would not rewrite")


if __name__ == "__main__":
    unittest.main()
