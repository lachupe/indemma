from __future__ import annotations

import json
import os
import shutil
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT]
from bake.layout_py import map_catalogue  # noqa: E402
from bake.rooms import map_table  # noqa: E402
from bake.shared import exit_rule, game_file, godot_bytes, manifest  # noqa: E402

FIXTURES = [os.path.join(ROOT, "tests", "fixtures", "parity", name) for name in ("map_seed", "exit_rule", "shared_cell")]
REFUSED = os.path.join(ROOT, "tests", "fixtures", "parity", "map_table_refused")


def text(table, number):
    return bytes(table["text_bytes"][table["text_starts"][number]:table["text_starts"][number + 1]]).decode("utf-8")


def room_of(table, number):
    fields = {key: list(held) for key, held in table["records"][table["record_of"][number]].items()}
    texts = table["text_of"][number * 4:number * 4 + 4]
    for key, at in zip(map_table.LONG_KEYS, texts[:len(map_table.LONG_KEYS)], strict=True):
        if at >= 0:
            fields[key] = [text(table, at)]
    exits, slot, held = {}, table["first_target"][number], table["set_of"][number]
    for way, shape, count in zip(table["set_ways"][held], table["set_shapes"][held], table["set_counts"][held], strict=True):
        to = table["targets"][slot:slot + count]
        slot += count
        exits[way] = dict(table["shapes"][shape], outgoing=[table["ids"][t] if t >= 0 else table["absent"][-t - 1] for t in to])
    return {"room_id": table["ids"][number], "server_id": table["servers"][number], "name": table["names"][table["name_of"][number]],
            "map_position_enu": [int(axis) for axis in table["places"][number * 3:number * 3 + 3]], "fields": fields, "exits": exits,
            "fingerprint": text(table, texts[3]) if texts[3] >= 0 else ""}


def plain(room):
    return {"room_id": room["room_id"], "server_id": room["server_id"], "name": room["name"], "map_position_enu": room["map_position_enu"],
            "fields": room["fields"], "fingerprint": room["attributes"].get("fingerprint", ""),
            "exits": {way: {key: entry[key] for key in ("door_name", "flags", "door_flags", "fields", "outgoing", exit_rule.MAP_DOOR)
                            if key in entry} for way, entry in room["exits"].items()}}


def refused_files():
    head, table = map_table.table_of(FIXTURES[0], ROOT)
    bare = {key: head[key] for key in ("format", "version")}
    return {"version": map_table.bytes_of([dict(head, version=map_table.VERSION + 1), table]),
            "no_table": map_table.bytes_of([head]),
            "no_markers": map_table.bytes_of([dict(bare, map_version=""), table]),
            "wrong_kind": map_table.bytes_of([head, dict(table, targets="no numbers")])}


def manifest_of(folder):
    record = {"code": {}, "inputs": {"arg:map": manifest.key(manifest.tree_sums(folder))},
              "outputs": {map_table.OUT: {"bytes": os.path.getsize(folder + ".var"), "sha256": manifest.file_sha(folder + ".var")}}}
    return json.dumps(record, indent=1, sort_keys=True)


def write_fixtures():
    for folder in FIXTURES:
        godot_bytes.write_file(folder + ".var", map_table.file_of(folder, ROOT))
        with open(folder + ".manifest.json", "w", encoding="utf-8") as handle:
            handle.write(manifest_of(folder))
    os.makedirs(REFUSED, exist_ok=True)
    for name, data in refused_files().items():
        godot_bytes.write_file(os.path.join(REFUSED, name + ".var"), data)


class MapTable(unittest.TestCase):
    def setUp(self):
        self.out = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, self.out)

    def test_every_room_of_a_seed_reads_back(self):
        for folder in FIXTURES:
            catalogue = map_catalogue.Catalogue(ROOT)
            catalogue.load_map(folder)
            map_table.export(folder, self.out, ROOT, say=lambda _line: None)
            held, table = game_file.read_file(os.path.join(self.out, map_table.OUT))
            self.assertEqual(list(table["ids"]), list(catalogue.rooms))
            for number, room in enumerate(catalogue.rooms.values()):
                self.assertEqual(room_of(table, number), plain(room))
            self.assertEqual(len(held["markers"]), len(catalogue.markers))
            self.assertEqual(game_file.read_file(folder + ".var"), [held, table],
                             "tests/room_table_parts_smoke.gd reads this file: python3 tests/test_map_table.py --write")
            with open(folder + ".manifest.json", encoding="utf-8") as handle:
                self.assertEqual(handle.read(), manifest_of(folder),
                                 "tests/room_table_parts_smoke.gd reads this file: python3 tests/test_map_table.py --write")

    def test_the_files_the_game_must_refuse_are_the_packers(self):
        for name, data in refused_files().items():
            kept, made = os.path.join(REFUSED, name + ".var"), os.path.join(self.out, name + ".var")
            godot_bytes.write_file(made, data)
            self.assertEqual(game_file.read_file(kept), game_file.read_file(made),
                             "tests/room_table_parts_smoke.gd reads %s: python3 tests/test_map_table.py --write" % kept)

    def test_the_head_holds_no_sum_of_the_seed_and_an_unchanged_seed_writes_nothing(self):
        self.assertTrue(map_table.export(FIXTURES[0], self.out, ROOT, say=lambda _line: None))
        self.assertFalse(map_table.export(FIXTURES[0], self.out, ROOT, say=lambda _line: None))
        head = game_file.read_file(os.path.join(self.out, map_table.OUT))[0]
        self.assertEqual(sorted(head), ["format", "map_version", "markers", "version"])


if __name__ == "__main__":
    if sys.argv[1:] == ["--write"]:
        write_fixtures()
    else:
        unittest.main()
