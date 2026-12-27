import array
import json
import os
import re
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT, os.path.join(ROOT, "tools")]
from bake.layout import baked_layout, layout_rows, room_rows, transform_layout as T
from bake.shared import game_file, godot_variant, manifest  # noqa: E402
from bake.shared.store import Store  # noqa: E402

FORBIDDEN = re.compile(r"(?<![\w.-])layout\.json")
SEARCHED = ("bake", "tools", "src")
TEXT = (".py", ".gd", ".sh", ".json", ".cfg", ".gdshader", ".tscn", ".tres", ".txt", ".toml")


def tagged(kind, value):
    return {"#": kind, "v": value}


OBJECT_IDS = {"LayoutFrames": 0, "SpaceClaims": 1, "RoomPlaces": 2, "SpaceDoors": 3}


def obj(name, fields):
    return {"#": "o", "c": name, "id": OBJECT_IDS[name], "v": fields}


def state(rooms=("1", "2", "9"), moved=None):
    cells = {room: tagged("v3i", [int(room), 0, 0]) for room in rooms}
    cells.update(moved or {})
    return {
        "rooms": len(rooms), "room_ids": list(rooms),
        "catalogue": {"open_skies": {"9": True}, "house_floors": {}, "rock_floors": {}},
        "meta": {"water_pace": {"2": 0.5}},
        "room_rows": {"rank_count": tagged("i", len(rooms)), "paths_drawn": True,
                      "rooms": {room: {"k": tagged("i", at), "tt": tagged("c", [0.5, 0.5, 0.5, 1.0])} for at, room in enumerate(rooms)},
                      "feet": {"space:inn": {"cells": [tagged("v3i", [9, 0, 0])], "blend": False}},
                      "paths": {"000000": {"from": "1", "to": "2", "roads": tagged("pc", [0.0, 1.0, 0.0, 0.0])}}},
        "layout": {
            "neighbours": {room: [[], [], [], []] for room in rooms},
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
    from bake.shared.store import canon, load
    return {key: load(canon(value)) for key, value in pieces.items()}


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
        return T.run_step(self.store, "no map", os.path.join(self.tmp.name, "in"), self.world, say=self.said.append, state=made)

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

    def test_a_field_the_layout_no_longer_has_leaves_the_store_at_the_first_run(self):
        older = state()
        older["layout"]["a_field_of_before"] = {"space:inn": {"by": "fit"}}
        field = "layout/a_field_of_before"
        for stage in (baked_layout.WORLD, baked_layout.SEAT):
            with self.subTest(stage=stage):
                T.put(self.store, older, stage)
                with self.store.tx() as tx:
                    self.assertIn(field, baked_layout.Staged(tx, stage).keys(baked_layout.FIELD))
                counts = T.put(self.store, state(), stage)
                self.assertEqual((counts["changed"], counts["removed"]), (0, 1))
                with self.store.tx() as tx:
                    held = baked_layout.Staged(tx, stage)
                    self.assertNotIn(field, held.keys(baked_layout.FIELD))
                    self.assertEqual(baked_layout.read(held), state())
                self.assertEqual(T.put(self.store, state(), stage)["removed"], 0)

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

    def test_the_final_layout_takes_the_seated_neighbours_not_the_dry_ones(self):
        from types import SimpleNamespace

        from bake.layout_py import layout_facts, map_layout
        from bake.layout_py.godot_values import GodotObject, Vector3i
        from bake.layout_rooms import layout_emit

        rooms = {"a": {"map_position_enu": [0, 0, 0]}, "b": {"map_position_enu": [1, 0, 0]}}
        cells = {Vector3i(0, 0, 0): ["a"], Vector3i(1, 0, 0): ["b"]}
        catalogue = GodotObject("MapCatalogue", {"rooms": rooms, "cells": cells, "server_ids": {}})
        layout = map_layout.new(catalogue)
        catalogue.props["layout"] = layout
        world = SimpleNamespace(layout=layout_emit.LiveLayout(layout_emit.Emit(catalogue, None, None)))
        facts = layout_facts.Facts(None, world, catalogue, None, layout)
        self.assertEqual(layout_facts.neighbours(facts)["a"][2], ["b"])
        layout.places.local["b"] = Vector3i(1, 0, 0)
        layout.lifted.lifts["b"] = 10.0
        layout.props["version"] += 1
        self.assertEqual(layout_facts.neighbours(facts)["a"][2], [])

    def test_neighbours_follow_final_rank_and_side_order_after_an_edit(self):
        made = state()
        self.step(made)
        made["layout"]["neighbours"]["1"] = [[], ["9", "2"], [], ["9"]]
        self.assertEqual(self.step(made)["changed"], 1)
        rooms = made["room_rows"]["rooms"]
        rooms["1"]["k"], rooms["9"]["k"] = rooms["9"]["k"], rooms["1"]["k"]
        self.step(made)
        out = T.export(self.store, self.world, say=self.said.append)
        with open(out, "rb") as handle:
            self.assertEqual(handle.read(), layout_rows.file_of(baked_layout.join(stored(baked_layout.split(made)))))
        doc = game_file.read_file(out)
        self.assertNotIn("layout/neighbours", doc["tables"]["fields"]["index"])
        self.assertEqual(doc["head"]["room_ids"], game_file.Strings(["9", "2", "1"]))
        self.assertEqual(doc["head"]["neighbour_starts"], array.array("i", [0] * 10 + [2, 2, 3]))
        self.assertEqual(doc["head"]["neighbours"], array.array("i", [0, 1, 0]))

    def test_missing_or_unaddressable_neighbours_stop_export(self):
        made = state()
        made["layout"].pop("neighbours")
        with self.assertRaises(layout_rows.NotNative):
            layout_rows.file_of(made)
        for bad in ([[], [], []], [[], [], [], "2"], [[], ["gone"], [], []]):
            with self.subTest(lists=bad), self.assertRaises(layout_rows.NotNative):
                made = state()
                made["layout"]["neighbours"]["2"] = bad
                layout_rows.file_of(made)
        for rank in (0, -1, 3, None):
            with self.subTest(rank=rank), self.assertRaises(layout_rows.NotNative):
                made = state()
                made["room_rows"]["rooms"]["2"]["k"] = rank
                layout_rows.file_of(made)

    def test_the_room_rows_read_from_the_pieces_are_the_exported_file(self):
        self.step(state())
        T.export(self.store, self.world, say=self.said.append)
        with self.store.tx() as tx:
            read = room_rows.file_of(room_rows.read(tx))
        with open(os.path.join(self.world, room_rows.OUT), "rb") as handle:
            self.assertEqual(read, handle.read())

    def test_the_export_is_the_games_binaries_of_the_pieces_and_nothing_beside_them(self):
        self.step(state())
        out = T.export(self.store, self.world, say=self.said.append)
        self.assertEqual(sorted(os.listdir(self.world)), sorted([T.OUT, room_rows.OUT]))
        with open(out, "rb") as handle:
            self.assertEqual(handle.read(), layout_rows.file_of(json.loads(json.dumps(state(), sort_keys=True))))
        doc = game_file.read_file(out)
        self.assertEqual((doc["format"], doc["version"], sorted(doc["tables"])), ("rows", 1, ["fields", "grounds", "objects"]))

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
        game_file.write_file(out, godot_variant.file_bytes(state()))
        with self.store.tx() as tx:
            self.assertFalse(T.exported(tx, self.world))

    def test_a_fixture_is_packed_through_the_pieces(self):
        emit = os.path.join(self.tmp.name, "layout.json")
        with open(emit, "w", encoding="utf-8") as handle:
            json.dump(state(), handle)
        out = T.pack(emit, os.path.join(self.tmp.name, "layout.var"))
        with open(out, "rb") as handle:
            self.assertEqual(handle.read(), layout_rows.file_of(json.loads(json.dumps(state(), sort_keys=True))))

    def test_the_room_rows_leave_the_pieces_as_their_own_row_file_beside_the_layout(self):
        emit = os.path.join(self.tmp.name, "layout.json")
        with open(emit, "w", encoding="utf-8") as handle:
            json.dump(state(), handle)
        T.pack(emit, os.path.join(self.tmp.name, "layout.var"))
        made = game_file.read_file(os.path.join(self.tmp.name, room_rows.OUT))
        tables = made["tables"]
        self.assertEqual(sorted(tables[room_rows.ROOMS]["index"]), sorted(state()["room_ids"]))
        self.assertEqual(sorted(tables[room_rows.FEET]["index"]), ["space:inn"])
        self.assertEqual(len(tables[room_rows.PATHS]["index"]), 1)
        self.assertEqual(made["head"]["rank_count"], len(state()["room_ids"]))
        with open(os.path.join(self.tmp.name, "layout.var"), "rb") as handle:
            self.assertNotIn(b"room_rows", handle.read())

    def test_the_room_rows_are_room_and_space_pieces(self):
        pieces = baked_layout.split(state())
        self.assertIn("room_rows/rooms", pieces[(baked_layout.ROOM, "1")])
        self.assertIn("room_rows/feet", pieces[(baked_layout.SPACE, "space:inn")])

    def test_the_export_command_writes_its_out_folder_alone(self):
        self.step(state())
        out = os.path.join(self.tmp.name, "out")
        self.store.close()
        T.main(["export", "--out=" + out, "--store=" + os.path.join(self.tmp.name, "p.sqlite")])
        self.assertEqual(sorted(os.listdir(out)), sorted([T.OUT, room_rows.OUT]))

    def test_the_step_needs_an_input_and_an_output_folder(self):
        with self.assertRaises(SystemExit):
            T.main(["step", "--in=somewhere"])


class Rows(unittest.TestCase):
    def laid(self):
        made = state()
        path = {"#": "o", "c": "PathRecord", "id": 5, "v": {"points": {"#": "pv3", "v": [0.0, 1.0, 2.0]}, "crossings": [
            {"#": "o", "c": "PathRecord.Crossing", "id": 6, "v": {"at": tagged("v3", [1.0, 2.0, 3.0])}}]}}
        made["layout"]["paths"] = {"1|north": path, "2|south": path}
        made["layout"]["doors"] = obj("SpaceDoors", {"side_doors": {"#": "d", "k": [tagged("i", 7)], "v": [True]}})
        made["layout"]["grounds"]["1"].update(ed={"#": "pf", "v": [0.5, 0.25]}, gc=tagged("c", [0.5, 0.5, 0.5, 1.0]), gt=tagged("i", 2),
                                             cr={"#": "ps", "v": ["", "2"]}, s=1.0)
        return made

    def opened(self):
        head, defaults, tables = layout_rows.document(self.laid())
        doc = game_file.decode(game_file.rows_payload(head, defaults, tables))

        def row(table, key):
            held = doc["tables"][table]
            at = held["index"][key]
            return game_file.decode(bytes(held["bytes"][held["starts"][at]:held["starts"][at + 1]]))
        return doc, row

    def test_values_are_native_and_none_is_tagged(self):
        doc, row = self.opened()
        ground = row("grounds", "1")
        self.assertEqual(ground["ed"], array.array("f", [0.5, 0.25]))
        self.assertEqual(type(ground["gc"]), game_file.Colour)
        self.assertIs(type(ground["gt"]), int)
        self.assertEqual(ground["cr"], game_file.Strings(["", "2"]))
        self.assertEqual(row("fields", "layout/places"), {"value": {"@": 2}})
        self.assertEqual(row("fields", "layout/version"), {"value": 7})

        def tags(node):
            if isinstance(node, dict):
                return ("#" in node) or any(tags(item) for item in node.values())
            return isinstance(node, list) and any(tags(item) for item in node)
        for table in ("fields", "grounds", "objects"):
            for key in doc["tables"][table]["index"]:
                self.assertFalse(tags(row(table, key)), (table, key))

    def test_a_ground_row_holds_what_the_producer_wrote_and_the_file_no_defaults(self):
        doc, row = self.opened()
        self.assertEqual(row("grounds", "1")["s"], 1.0)
        self.assertEqual(doc["defaults"], {})
        self.assertEqual(doc["tables"]["grounds"]["defaults"], "")
        self.assertEqual(sorted(row("grounds", "2")), ["f", "h"])

    def test_an_object_is_one_row_however_often_it_is_held(self):
        doc, row = self.opened()
        self.assertEqual(row("fields", "layout/paths"), {"value": {"1|north": {"@": 5}, "2|south": {"@": 5}}})
        self.assertEqual(row("objects", "5")["class"], "PathRecord")
        self.assertEqual(row("objects", "5")["crossings"], [{"@": 6}])
        self.assertEqual(row("objects", "6"), {"class": "PathRecord.Crossing", "at": game_file.Vec3(1.0, 2.0, 3.0)})
        self.assertEqual(row("objects", "5")["points"], game_file.Vec3s([0.0, 1.0, 2.0]))

    def test_the_worlds_cells_are_columns_of_the_head_and_small_tables_keep_their_keys(self):
        doc, row = self.opened()
        cells = doc["head"]["world_cells"]
        self.assertEqual((list(cells["cells"]), list(cells["starts"]), cells["rooms"]), ([1, 0, 0], [0, 1], game_file.Strings(["1"])))
        self.assertNotIn("layout/_world_cells", doc["tables"]["fields"]["index"])
        self.assertNotIn("layout/grounds", doc["tables"]["fields"]["index"])
        self.assertEqual(row("objects", "3"), {"class": "SpaceDoors", "side_doors": {7: True}})
        self.assertEqual(doc["head"]["room_ids"], game_file.Strings(["1", "2", "9"]))
        self.assertEqual(doc["head"]["rooms"], 3)

    def test_a_value_with_no_native_kind_stops_the_export(self):
        made = self.laid()
        made["layout"]["version"] = {"#": "zz", "v": 1}
        with self.assertRaises(layout_rows.NotNative):
            layout_rows.document(made)

    def test_a_layout_holding_the_story_stops_the_export(self):
        made = self.laid()
        made["layout"]["story"] = {"#": "o", "c": "HeightStory", "id": 9, "v": {"data": {"rooms": {}}}}
        with self.assertRaises(layout_rows.NotNative):
            layout_rows.document(made)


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


GROUNDS_READ = re.compile(r"\b(?:layout|map|laid)\.grounds\b")


def reading_grounds(root=ROOT):
    found = []
    for top in ("bake", "src", "tools"):
        for folder, dirs, files in os.walk(os.path.join(root, top)):
            dirs[:] = [name for name in dirs if not name.startswith(".")]
            for name in files:
                if not name.endswith(".gd"):
                    continue
                path = os.path.join(folder, name)
                with open(path, encoding="utf-8", errors="replace") as handle:
                    if GROUNDS_READ.search(handle.read()):
                        found.append(os.path.relpath(path, root).replace(os.sep, "/"))
    return sorted(found)


class GroundRecordsHaveOneReader(unittest.TestCase):
    def test_no_script_reads_the_layouts_ground_table_itself(self):
        self.assertEqual(reading_grounds(), [])

    def test_the_check_catches_a_direct_read_and_a_write_past_the_setter(self):
        with tempfile.TemporaryDirectory() as root:
            os.makedirs(os.path.join(root, "src"))
            os.makedirs(os.path.join(root, "bake"))
            with open(os.path.join(root, "src", "old.gd"), "w", encoding="utf-8") as handle:
                handle.write("var record: Variant = map.grounds.get(id)\n")
            with open(os.path.join(root, "bake", "producer.gd"), "w", encoding="utf-8") as handle:
                handle.write("layout.grounds = choice.records(overlay)\n")
            with open(os.path.join(root, "bake", "fine.gd"), "w", encoding="utf-8") as handle:
                handle.write("layout.take_grounds(choice.records(overlay))\n")
            self.assertEqual(reading_grounds(root), ["bake/producer.gd", "src/old.gd"])


class WriterRefusals(unittest.TestCase):
    def test_a_float_past_float32_stays_a_double(self):
        made = layout_rows.native({"#": "pf", "v": [1e300, 0.5]}, {}, single=True)
        self.assertEqual((made.typecode, list(made)), ("d", [1e300, 0.5]))

    def test_a_plain_dictionary_in_the_references_form_stops_the_export(self):
        with self.assertRaises(layout_rows.NotNative):
            layout_rows.native({"held": {"@": 3}}, {})


class ReadersLeaveTheStore(unittest.TestCase):
    def test_a_reader_makes_no_store_where_none_is(self):
        from bake.shared.store import NoStore
        with tempfile.TemporaryDirectory() as tmp:
            path = os.path.join(tmp, "none", "pieces.sqlite")
            with self.assertRaises(NoStore):
                Store(path, create=False)
            self.assertFalse(os.path.exists(os.path.dirname(path)))

    def test_reading_moves_no_seq(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = os.path.join(tmp, "p.sqlite")
            store = Store(path)
            T.run_step(store, "no map", tmp, tmp, say=lambda _line: None, state=state())
            store.close()
            reader = Store(path, create=False)
            try:
                before = reader.db.execute("SELECT value FROM meta WHERE name='seq'").fetchone()
                self.assertIn("places", baked_layout.read(reader.reader(), ("places",))["layout"])
                self.assertEqual(reader.db.execute("SELECT value FROM meta WHERE name='seq'").fetchone(), before)
            finally:
                reader.close()


if __name__ == "__main__":
    unittest.main()
