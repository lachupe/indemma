"""tools/map_rekey.py: the keys that change when a new export of the same map gives rooms server ids.

    python3 -m unittest tests.test_map_rekey
"""
from __future__ import annotations

import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "tools"))
sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))

import map_rekey  # noqa: E402
from bake import keys  # noqa: E402

OLD_HASH, NEW_HASH = "a" * 64, "b" * 64


def room(name, desc, server="", exits=None):
    exits = exits or {}
    return dict(name=name, desc=desc, terrain="FIELD", server=server,
                exs={d: [t] for d, t in exits.items()}, xf={d: set() for d in exits})


def old_map():
    # 1 and 2 look alike even with their neighbours (two dead ends off 3), so they are `mm:`; 4 is `fp:`.
    return {1: room("Field", "Grass.", exits={"e": 3}), 2: room("Field", "Grass.", exits={"e": 3}),
            3: room("Crossing", "Ways.", "300", {"w": 1}), 4: room("Hill", "A hill.")}


class MapRekeyTest(unittest.TestCase):
    def test_rooms_gaining_server_ids_are_rekeyed(self):
        old = old_map()
        new = old_map()
        new[1]["server"], new[4]["server"] = "100", "400"
        table = map_rekey.key_changes(old, OLD_HASH, new, NEW_HASH)
        old_keys = keys.overlay_keys(old, OLD_HASH)
        self.assertEqual(table[old_keys[4]], "mume:400")
        self.assertEqual(table[old_keys[1]], "mume:100")
        self.assertEqual(old_keys[1], "mm:1")
        # 2 keeps its MMapper id: its look-alike gaining a server id is no change of its own (FIX.915: a key is no content).
        self.assertNotIn(old_keys[2], table)
        self.assertNotIn("mume:300", table)

    def test_id_keys_outlast_a_new_file(self):
        # FIX.915: a room alike to another is keyed by its map id, which a new export of the same map keeps: nothing to rekey.
        table = map_rekey.key_changes(old_map(), OLD_HASH, old_map(), NEW_HASH)
        self.assertEqual(table, {})

    def test_rewrite_replaces_whole_keys_only(self):
        table = {"fp:0123456789ab": "mume:7", "mm:1": "mume:9"}
        text = ('{"fp:0123456789ab": 1, "house:fp:0123456789ab": 2, "fp:0123456789abc": 3, '
                '"mm:1": 4, "mm:12": 5, "special:mm:1": 6, "space_id:1": 7}')
        out, counts = map_rekey.rewrite_text(text, table)
        self.assertEqual(out, ('{"mume:7": 1, "house:mume:7": 2, "fp:0123456789abc": 3, '
                               '"mume:9": 4, "mm:12": 5, "special:mume:9": 6, "space_id:1": 7}'))
        self.assertEqual(counts, {("fp", "mume"): 2, ("mm", "mume"): 2})

    def test_a_moved_server_id_follows_its_room(self):
        old = old_map()
        old[4]["server"] = "400"
        old[5] = room("Dell", "A dell.", "500")
        new = old_map()
        new[4]["server"] = "500"  # the ids were on each other's room
        new[5] = room("Dell", "A dell.", "400")
        table = map_rekey.key_changes(old, OLD_HASH, new, NEW_HASH)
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
        new[5] = room("Pit", "A fiery pit.")  # a blank room filled
        new[6] = room("Cellar", "A cellar.", "600")  # a room added
        self.assertEqual(map_rekey.same_rooms(old, new), [])

    def test_gzipped_stores_are_read_and_written(self):
        # The room readings and the land reading are .jsonl.gz / .json.gz; a rewrite that skipped them orphaned every
        # reading of a rekeyed room (2026-11-25: 1,739 rooms of the nazgum map).
        import tempfile
        with tempfile.TemporaryDirectory() as folder:
            path = os.path.join(folder, "area.jsonl.gz")
            map_rekey.write_text(path, '{"key": "fp:0123456789ab"}\n')
            out, counts = map_rekey.rewrite_text(map_rekey.read_text(path), {"fp:0123456789ab": "mume:7"})
            map_rekey.write_text(path, out)
            self.assertEqual(map_rekey.read_text(path), '{"key": "mume:7"}\n')
            first = open(path, "rb").read()
            map_rekey.write_text(path, out)
            self.assertEqual(open(path, "rb").read(), first)
        self.assertTrue("data/world/readings/shire.jsonl.gz".endswith(map_rekey.GZ_SUFFIXES))


class RekeyTwiceTest(unittest.TestCase):
    """A second run on files already rekeyed changes nothing (a swap in the table would swap them back otherwise)."""

    def test_second_run_writes_zero_files(self):
        import subprocess
        import tempfile
        table = {"mume:400": "mume:500", "mume:500": "mume:400", "fp:0123456789ab": "mume:7"}   # a swap and a gain
        with tempfile.TemporaryDirectory() as root:
            files = {"data/a.json": '{"mume:400": 1, "mume:500": 2}', "data/b.tsv": "fp:0123456789ab\tx\n"}
            for name, text in files.items():
                os.makedirs(os.path.dirname(os.path.join(root, name)), exist_ok=True)
                map_rekey.write_text(os.path.join(root, name), text)
            map_rekey.write_text(os.path.join(root, "data/c.jsonl.gz"), '{"k": "mume:400"}\n')
            subprocess.run(["git", "init", "-q"], cwd=root, check=True)
            subprocess.run(["git", "add", "-A"], cwd=root, check=True)
            first, written = map_rekey.rekey_tree(root, table, NEW_HASH, True)
            self.assertEqual(sorted(written), ["data/a.json", "data/b.tsv", "data/c.jsonl.gz"])
            self.assertEqual(map_rekey.read_text(os.path.join(root, "data/a.json")), '{"mume:500": 1, "mume:400": 2}')
            subprocess.run(["git", "add", "-A"], cwd=root, check=True)
            before = {n: open(os.path.join(root, n), "rb").read() for n in written + [map_rekey.STATE]}
            second, written2 = map_rekey.rekey_tree(root, table, NEW_HASH, True)
            self.assertIsNone(second)
            self.assertEqual(written2, [])
            self.assertEqual({n: open(os.path.join(root, n), "rb").read() for n in before}, before)
            # a merge that brought old-key lines in: --again rewrites them, once
            again, written3 = map_rekey.rekey_tree(root, table, NEW_HASH, True, again=True)
            self.assertTrue(again)
            self.assertEqual(sorted(written3), ["data/a.json", "data/c.jsonl.gz"])   # (b.tsv is on its new key: nothing to do)
            # another export is not "done"
            self.assertEqual(map_rekey.rekey_tree(root, {}, "c" * 64, True)[1], [])


class EveryKeyedFileTest(unittest.TestCase):
    """Every git-tracked data or code file of the folders the rekey walks that names a room by key is one it rewrites (the rekey of
    2026-11-25 left the place-apply tables (.tsv) and the cloud readings (.jsonl) on the old keys: their tests no longer met the accept
    list). Prose (.md) and shaders are not stores of keys."""

    PROSE = (".md", ".gdshader")

    def test_no_keyed_file_is_skipped(self):
        import re
        import subprocess
        root = map_rekey.ROOT
        names = subprocess.run(["git", "ls-files"], cwd=root, capture_output=True, text=True, check=True).stdout.split("\n")
        covered = set(map_rekey.tracked_files(root))
        skipped = []
        for name in names:
            if not name.startswith(map_rekey.FOLDERS) or name in covered or name.endswith(self.PROSE):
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
