import json
import os
import re
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT, os.path.join(ROOT, "tools")]
from bake import baked_layout, godot_variant, manifest, transform_layout as T  # noqa: E402
from bake.store import Store  # noqa: E402

FORBIDDEN = re.compile(r"(?<![\w.-])layout\.json")
SEARCHED = ("bake", "tools", "src")
TEXT = (".py", ".gd", ".sh", ".json", ".cfg", ".gdshader", ".tscn", ".tres", ".txt", ".toml")


def tagged(kind, value):
    return {"#": kind, "v": value}


def obj(name, fields):
    return {"#": "o", "c": name, "id": 0, "v": fields}


def state(rooms=("1", "2", "9"), moved=None):
    cells = {room: tagged("v3i", [int(room), 0, 0]) for room in rooms}
    cells.update(moved or {})
    return {
        "rooms": len(rooms), "room_ids": list(rooms),
        "catalogue": {"open_skies": {"9": True}, "house_floors": {}, "rock_floors": {}},
        "meta": {"water_pace": {"2": 0.5}},
        "layout": {
            "_world_cells": {"#": "d", "k": [tagged("v3i", [1, 0, 0])], "v": [["1"]]},
            "frames": obj("LayoutFrames", {"frame_of": {"9": "space:inn"}, "spaces": {"space:inn": {"members": ["9"]}}, "order": ["space:inn"]}),
            "claimed": obj("SpaceClaims", {"cells": {"": {"#": "d", "k": [], "v": []}, "space:inn": {"#": "d", "k": [], "v": []}}}),
            "places": obj("RoomPlaces", {"local": cells, "version": tagged("i", 3)}),
            "grounds": {room: {"f": 1.5, "h": room == "1"} for room in rooms},
            "space_grounds": {"space:inn": {"level": 2.0}},
            "sea_levels": {"space:inn": {"1": -9.0}},
            "version": tagged("i", 7),
            "paths_drawn": True,
        },
    }


def stored(pieces):
    from bake.store import canon, load
    return {key: load(canon(value)) for key, value in pieces.items()}


class Variant(unittest.TestCase):
    def test_decode_reads_what_encode_writes(self):
        value = {"b": [1.0, 2.5, None, True, "é", 0.1, float(2 ** 40 + 1)], "a": {"x": "abc", "": []}}
        self.assertEqual(godot_variant.decode(godot_variant.encode(value)), value)

    def test_decode_reads_godots_own_bytes(self):
        folder = os.path.join(ROOT, "tests", "fixtures", "world_pack")
        with open(os.path.join(folder, "variant_fixture.bin"), "rb") as handle:
            made = godot_variant.decode(handle.read())
        with open(os.path.join(folder, "variant_fixture.json"), encoding="utf-8") as handle:
            self.assertEqual(made, json.load(handle, parse_int=float))

    def test_a_file_written_is_the_file_read(self):
        value = {"k": ["x" * (godot_variant.BLOCK + 9), 3.0]}
        with tempfile.TemporaryDirectory() as tmp:
            path = godot_variant.write_file(os.path.join(tmp, "a.var"), value)
            self.assertEqual(godot_variant.read_file(path), value)

    def test_a_kind_the_hand_over_never_holds_stops_the_read(self):
        import struct
        with self.assertRaises(godot_variant.NotDecoded):
            godot_variant.decode(struct.pack("<Iff", 5, 1.0, 2.0))
        with self.assertRaises(godot_variant.NotDecoded):
            godot_variant.decode(struct.pack("<II", godot_variant.ARRAY | 1 << 16, 0))


class Pieces(unittest.TestCase):
    def test_the_pieces_put_together_are_the_state(self):
        made = state()
        self.assertEqual(baked_layout.join(stored(baked_layout.split(made))), made)
        self.assertEqual(json.dumps(baked_layout.join(stored(baked_layout.split(made)))), json.dumps(json.loads(json.dumps(made, sort_keys=True))))

    def test_a_room_a_space_and_a_ground_are_their_own_pieces(self):
        pieces = baked_layout.split(state())
        self.assertEqual(pieces[(baked_layout.GROUND, "1")], {"f": 1.5, "h": True})
        self.assertEqual(pieces[(baked_layout.ROOM, "9")]["layout/frames/frame_of"], "space:inn")
        self.assertEqual(pieces[(baked_layout.ROOM, "9")]["catalogue/open_skies"], True)
        self.assertEqual(pieces[(baked_layout.SPACE, "space:inn")]["layout/frames/spaces"], {"members": ["9"]})
        self.assertIn((baked_layout.SPACE, ""), pieces)
        self.assertEqual(pieces[(baked_layout.FIELD, "layout/frames")]["v"]["order"], ["space:inn"])
        self.assertNotIn("9", json.dumps(pieces[(baked_layout.FIELD, "layout/places")]))

    def test_a_table_no_path_names_stays_whole_in_its_field(self):
        made = state()
        made["layout"]["new_table"] = {"1": 4.0}
        pieces = baked_layout.split(made)
        self.assertEqual(pieces[(baked_layout.FIELD, "layout/new_table")], {"1": 4.0})
        self.assertEqual(baked_layout.join(stored(pieces)), made)

    def test_a_moved_room_changes_its_own_piece_alone(self):
        before = baked_layout.split(state())
        after = baked_layout.split(state(moved={"2": tagged("v3i", [5, 5, 1])}))
        self.assertEqual(sorted(key for key in after if before.get(key) != after[key]), [(baked_layout.ROOM, "2")])

    def test_a_state_without_a_section_is_no_layout(self):
        with self.assertRaises(baked_layout.NotALayout):
            baked_layout.split({"rooms": 0})


class Step(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.store = Store(os.path.join(self.tmp.name, "p.sqlite"))
        self.addCleanup(self.store.close)
        self.world = os.path.join(self.tmp.name, "world")
        self.said = []

    def step(self, made):
        return T.run_step(self.store, "no map", self.world, say=self.said.append, state=made)

    def test_the_step_has_a_code_row(self):
        self.assertIn(T.NAME, manifest.STEP_CODE)
        self.assertTrue(manifest.step_code(T.NAME))

    def test_a_second_run_of_the_same_layout_changes_nothing(self):
        first = self.step(state())
        self.assertEqual((first["changed"], first["same"]), (first["pieces"], 0))
        again = self.step(state())
        self.assertEqual((again["changed"], again["same"], again["removed"]), (0, again["pieces"], 0))

    def test_only_the_moved_room_changes_and_a_room_gone_is_removed(self):
        self.step(state())
        moved = self.step(state(moved={"2": tagged("v3i", [5, 5, 1])}))
        self.assertEqual((moved["changed"], moved["removed"]), (1, 0))
        fewer = self.step(state(rooms=("1", "9")))
        with self.store.tx() as tx:
            self.assertEqual(tx.keys(baked_layout.GROUND), ["1", "9"])
            self.assertNotIn("layout/places/local", tx.get(baked_layout.ROOM, "2"))
        self.assertEqual(fewer["removed"], 1)

    def test_the_readers_take_the_fields_they_name_from_the_store(self):
        self.step(state())
        with self.store.tx() as tx:
            got = baked_layout.read(tx, ("grounds", "frames"))
            self.assertEqual(sorted(got["layout"]), ["frames", "grounds"])
            self.assertEqual(got["layout"]["grounds"], state()["layout"]["grounds"])
            self.assertEqual(got["layout"]["frames"], state()["layout"]["frames"])
            self.assertEqual(baked_layout.read(tx), state())

    def test_an_empty_store_holds_no_layout(self):
        with self.store.tx() as tx:
            with self.assertRaises(baked_layout.NotALayout):
                baked_layout.read(tx)

    def test_the_export_is_the_games_binary_of_the_pieces_and_nothing_beside_it(self):
        self.step(state())
        out = T.export(self.store, self.world, say=self.said.append)
        self.assertEqual(os.listdir(self.world), [T.OUT])
        self.assertEqual(godot_variant.read_file(out), state())
        with open(out, "rb") as handle:
            self.assertEqual(handle.read(), godot_variant.file_bytes(json.loads(json.dumps(state(), sort_keys=True))))

    def test_a_folder_is_the_stores_export_until_either_moves(self):
        self.step(state())
        with self.store.tx() as tx:
            self.assertFalse(T.exported(tx, self.world))
        out = T.export(self.store, self.world, say=self.said.append)
        with self.store.tx() as tx:
            self.assertTrue(T.exported(tx, self.world))
        self.step(state(moved={"2": tagged("v3i", [5, 5, 1])}))
        with self.store.tx() as tx:
            self.assertFalse(T.exported(tx, self.world))
        T.export(self.store, self.world, say=self.said.append)
        godot_variant.write_file(out, state())
        with self.store.tx() as tx:
            self.assertFalse(T.exported(tx, self.world))

    def test_a_fixture_is_packed_through_the_pieces(self):
        emit = os.path.join(self.tmp.name, "layout.emit")
        godot_variant.write_file(emit, state())
        out = T.pack(emit, os.path.join(self.tmp.name, "layout.var"))
        self.assertEqual(godot_variant.read_file(out), state())

    def test_the_producer_is_handed_a_file_to_emit_and_the_folder_to_lay_out_on(self):
        words = T.producer("maps/m", self.world, "/scratch/1.emit", "land")
        self.assertIn("MUME_WORLD_FINE=%s" % os.path.abspath(self.world), words)
        self.assertEqual(words[-3:], ["--map=maps/m", "--emit=/scratch/1.emit", "land"])


def naming(root=ROOT):
    found = []
    for top in SEARCHED:
        for folder, dirs, files in os.walk(os.path.join(root, top)):
            dirs[:] = [name for name in dirs if name != "__pycache__" and not name.startswith(".")]
            for name in files:
                if not name.endswith(TEXT):
                    continue
                path = os.path.join(folder, name)
                with open(path, encoding="utf-8", errors="replace") as handle:
                    if FORBIDDEN.search(handle.read()):
                        found.append(os.path.relpath(path, root).replace(os.sep, "/"))
    return sorted(found)


class NoLayoutJson(unittest.TestCase):
    def test_nothing_in_the_bake_the_tools_or_the_game_names_it(self):
        self.assertEqual(naming(), [])

    def test_the_check_catches_the_old_way(self):
        with tempfile.TemporaryDirectory() as root:
            os.makedirs(os.path.join(root, "bake"))
            os.makedirs(os.path.join(root, "src"))
            with open(os.path.join(root, "bake", "old.py"), "w", encoding="utf-8") as handle:
                handle.write('open(os.path.join(world, "layout.json"))\n')
            with open(os.path.join(root, "src", "fine.gd"), "w", encoding="utf-8") as handle:
                handle.write('const A: String = "rooms_layout.json"\n')
            self.assertEqual(naming(root), ["bake/old.py"])

    def test_it_is_no_output_and_has_no_twin(self):
        self.assertFalse([name for name in manifest.OUTPUTS if FORBIDDEN.search(name)])
        self.assertFalse([name for name in godot_variant.TWINNED if FORBIDDEN.search(name)])
        self.assertEqual(manifest.OUTPUTS[T.OUT], ("world", True))


if __name__ == "__main__":
    unittest.main()
