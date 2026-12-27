"""The layout step's pieces (bake/layout_rooms/transform_layout_rooms.py) on a made-up layout: a room's facts are its own piece, a frame's space
record is its own piece, and what holds for the whole map is the one `meta` piece, so a change of one frame moves one piece. A room's
front stair (fact way.front_stair) is its own piece too, and the step's export is front_stairs.json with its binary twin.

    python3 -m unittest tests.test_layout_pieces
"""
import copy
import json
import os
import shutil
import sys
import tempfile
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT, os.path.join(ROOT, "tools")]
from bake.layout_rooms import solve, transform_layout_rooms as T
from bake.inputs import transform
from bake.shared import godot_variant  # noqa: E402
from bake.shared.store import Store  # noqa: E402
from tests import step_codes  # noqa: E402
from tests.test_room_facts import BASE, QUIET, write_map, write_project  # noqa: E402


def stair(at, name, far):
    return {"at": at, "facing": 0.0, "size": [4.3, 6.0], "way": "stairs", "placed_by": "default", "room_name": name, "far": far,
            "keep_spot": True, "place": {"at": at, "facing": 0.0}}


def made_for(catalogue_ids, stairs=None):
    return {"schema": T.SCHEMA, "paths_drawn": True, "has_elevation": False, "front_stairs": {"schema": T.STAIRS_SCHEMA, "rooms": stairs or {}},
            "rooms": {str(i): {"frame": "space:inn" if i == 9 else "", "floor": 0.0} for i in catalogue_ids},
            "spaces": {"space:inn": {"display": "miniature", "members": ["9"]}, "space:mine": {"display": "portal", "members": []}},
            "settle": {
                "storeys": {"storeys": {}, "dropped": {}, "squeezed": [], "occupied": []},
                "land": {"bridges": [], "decks": {}, "under": [], "afloat": [], "over_by_hand": [],
                         "frames": {}, "spaces": {}, "house_floors": [], "built_floors": [], "land": {},
                         "way_down_reach": 1.7, "way_hole_margin": 0.5},
            },
            "elevation": [{"lower": "1", "upper": "9", "group_kind": "terrain", "word": "cliff", "step": 3.0,
                           "found": "cliff", "where": "the names", "sentence": "", "step_by": ""}]}


class Pieces(unittest.TestCase):
    def test_a_space_is_its_own_piece_and_the_meta_piece_holds_none(self):
        made = made_for([1, 9])
        out = T.pieces(made, {"1": "k1", "9": "k9"})
        self.assertEqual(out[(T.SPACE, "space:inn")], made["spaces"]["space:inn"])
        self.assertEqual(out[(T.SPACE, "space:mine")], made["spaces"]["space:mine"])
        self.assertEqual(set(out[(T.OUTPUT, T.META)]), {"schema", "paths_drawn", "has_elevation"})
        self.assertEqual(sorted(k for k in out if k[0] == T.OUTPUT), [(T.OUTPUT, "k1"), (T.OUTPUT, "k9"), (T.OUTPUT, T.META)])

    def test_a_rooms_front_stair_is_its_own_piece_under_the_rooms_key(self):
        ends = {"up": stair([5.6, 4.5], "Room 9", "1")}
        out = T.pieces(made_for([1, 9], {"9": ends}), {"1": "k1", "9": "k9"})
        self.assertEqual({k: v for k, v in out.items() if k[0] == T.STAIR}, {(T.STAIR, "k9"): ends})

    def test_a_front_stair_of_a_room_with_no_key_stops_the_step(self):
        with self.assertRaises(KeyError):
            T.pieces(made_for([1], {"7": {"up": stair([0.0, 0.0], "Room 7", "1")}}), {"1": "k1"})

    def test_every_piece_has_a_call_that_makes_it(self):
        out = T.pieces(made_for([1, 9], {"9": {"up": stair([5.6, 4.5], "Room 9", "1")}}), {"1": "k1", "9": "k9"})
        for (kind, key), value in out.items():
            calls = T.makers(kind, key, value)
            self.assertEqual(len(calls), 1)
            self.assertIn(calls[0], {"k1", "k9", T.META})

    def test_a_room_key_spelled_as_a_space_is_no_call_of_that_space(self):
        made = made_for([1])
        made["spaces"] = {"k1": {"display": "portal"}}
        with mock.patch.object(T, "produce", return_value=made):
            T.RUN.update(map="unused")
            got = mock.Mock(keys={1: "k1"}, notes={})
            self.assertEqual(set(T.compute({"k1"}, None, got)), {(T.OUTPUT, "k1")})
            meta_pieces = set(T.compute({T.META}, None, got))
            self.assertTrue({(T.OUTPUT, T.META), (T.SPACE, "k1")}.issubset(meta_pieces))
            self.assertIn((T.STOREY, "storeys"), meta_pieces)
            self.assertIn((T.LAND, "bridges"), meta_pieces)
            self.assertIn((T.ELEVATION, "1|9"), meta_pieces)


class PortalEdit(unittest.TestCase):
    def setUp(self):
        self.entry = ("entry", T.input_view.LAYOUT_ROOM + "k1")
        self.before = {"frame": "court", "realised": False, "parents": [""]}
        self.space = {"display": "portal", "front_way": {"dir": "east"}, "footprints": [], "front": "2", "members": ["1"]}
        self.data = {(T.OUTPUT, "k1"): self.before, (T.SPACE, "court"): self.space, self.entry: {"local": {"space": "court"}}}
        self.tx = mock.Mock()
        self.tx.step.return_value = {"seen": 1}
        self.tx.changed_fields.return_value = {"local"}
        self.tx.get.side_effect = lambda kind, key: self.data.get((kind, key))

    def test_move_and_removal_revisit_the_previous_frame(self):
        self.assertEqual(T.moved_frames([self.entry], self.tx), {"court": self.space})
        del self.data[self.entry]
        self.assertEqual(T.moved_frames([self.entry], self.tx), {"court": self.space})

    def test_missing_history_mixed_changes_and_new_frame_need_whole_layout(self):
        for fields in (None, {"local", "place"}, {"size"}):
            self.tx.changed_fields.return_value = fields
            self.assertIsNone(T.moved_frames([self.entry], self.tx))
        self.tx.changed_fields.return_value = {"local"}
        self.assertIsNone(T.moved_frames([self.entry, ("exit", "k1")], self.tx))
        self.data[self.entry]["local"]["space"] = "elsewhere"
        self.assertIsNone(T.moved_frames([self.entry], self.tx))

    def test_front_incoming_outgoing_and_stair_fallback(self):
        from bake.layout_py import map_layout as ml
        from bake.layout_rooms import layout_emit
        made = mock.Mock()
        made.rooms.keys = {str(i): "k%d" % i for i in range(1, 5)}
        layout = made.state.layout
        layout.frames.spaces = {"court": self.space}
        layout.frames.children = {}
        layout.frames.incoming = {"1": ["3"]}
        layout.rooms = {rid: {"exits": {"west": {"outgoing": ["4"]}}} for rid in made.rooms.keys}
        self.data.update({(T.OUTPUT, key): self.before for key in made.rooms.keys.values()})
        got = mock.Mock(notes={})
        with mock.patch.object(T, "prepared", return_value=made), mock.patch.object(ml, "build_incoming"), \
                mock.patch.object(ml, "frame_of", return_value="court"), mock.patch.object(ml, "realised", return_value=False), \
                mock.patch.object(layout_emit, "frame_space", return_value=self.space):
            self.assertEqual(T.wakes([self.entry], self.tx, got), {"k1", "k2", "k3", "k4"})
            self.data[T.STAIR, "k3"] = {"up": {}}
            self.assertIsNone(T.wakes([self.entry], self.tx, mock.Mock(notes={})))
            layout.frames.children["court"] = ["nest"]
            self.assertIsNone(T.connected(made, {"court": self.space}))

    def test_entered_space_emits_shell_placement_fields(self):
        from bake.layout_py import map_layout as ml
        from bake.layout_rooms import layout_emit
        record = {"display": "miniature", "model": "res://tower.glb",
                  "front_fit": {"at": (10.5, -4.5), "size": (2.0, 2.0), "facing": 180.0},
                  "model_height": 24.0, "model_scale": 1.5, "model_shift": (4.0, -2.0)}
        layout = mock.Mock()
        with mock.patch.object(ml, "space", return_value=record), \
                mock.patch.object(ml, "front_way", return_value={"room": "1", "to": "2", "dir": "north"}), \
                mock.patch.object(layout_emit.space_schema, "number_of", return_value=7):
            got = layout_emit.entered_space(layout, "space:tower")
        self.assertEqual(got["fit"], [32.0, 32.0])
        self.assertEqual(got["at"], [10.5, -4.5])
        self.assertEqual(got["facing"], 180.0)
        self.assertEqual(got["model_height"], 24.0)
        self.assertEqual(got["model_scale"], 1.5)
        self.assertEqual(got["model_shift"], [4.0, -2.0])


class Runs(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.mkdtemp(prefix="layout_pieces_")
        write_map(os.path.join(self.tmp, "map"), BASE)
        write_project(os.path.join(self.tmp, "project"))
        self.store = Store(os.path.join(self.tmp, "store.db"))
        T.RUN.update(map=os.path.join(self.tmp, "map"))
        self.code = step_codes.codes({T.NAME: "code", "people": "code", "props": "code"})
        self.code.start()

    def test_rule_catalogue_matches_seed_including_keys_cells_and_exits(self):
        from bake.layout_py import map_catalogue
        from bake.room_rules.room_facts.catalogue import Catalogue
        source = map_catalogue.Catalogue(os.path.join(self.tmp, "project"))
        source.load_map(T.RUN["map"])
        expected, actual = Catalogue.read(T.RUN["map"]), solve.rule_catalogue(source)
        self.assertEqual(list(expected.rooms.items()), list(actual.rooms.items()))
        self.assertEqual(expected.keys, actual.keys)
        self.assertEqual(expected.cells, actual.cells)

    def tearDown(self):
        self.code.stop()
        self.store.close()
        shutil.rmtree(self.tmp, ignore_errors=True)

    def run_with(self, made, out="", store=None, skippable=False):
        with mock.patch.dict(T.RUN, {"front_stairs": out}), \
                mock.patch.object(T, "produce", return_value=copy.deepcopy(made)) as produce, \
                mock.patch.object(T, "SKIPPABLE", skippable):
            counts = transform.run(T, store or self.store, T.RUN["map"], os.path.join(self.tmp, "project/data/world/readings"),
                                   os.path.join(self.tmp, "project"), say=QUIET)
        return dict(counts, produced=produce.call_count)

    def stairs_file(self, name):
        return os.path.join(self.tmp, name, "no_land", "front_stairs.json")

    def read(self, path):
        with open(path, "rb") as handle:
            return handle.read()

    def spaces(self):
        with self.store.tx() as tx:
            return T.spaces_of(tx)

    def test_the_pieces_read_back_are_the_spaces_the_producer_wrote(self):
        made = made_for(BASE)
        self.run_with(made)
        self.assertEqual(self.spaces(), made["spaces"])

    def test_one_frames_record_moving_changes_one_piece(self):
        made = made_for(BASE)
        self.run_with(made)
        made["spaces"]["space:inn"]["display"] = "legendhome"
        self.assertEqual(self.run_with(made)["changed"], 1)
        self.assertEqual(self.spaces()["space:inn"]["display"], "legendhome")

    def test_a_frame_that_is_gone_leaves_no_piece(self):
        made = made_for(BASE)
        self.run_with(made)
        del made["spaces"]["space:mine"]
        self.assertEqual(self.run_with(made)["changed"], 1)
        self.assertEqual(set(self.spaces()), {"space:inn"})

    def test_the_export_is_the_front_stairs_by_map_id_with_its_twin(self):
        first, second = sorted(BASE)[:2]
        stairs = {str(first): {"up": stair([5.6, 4.5], "A", str(second))}, str(second): {"down": stair([-5.6, 4.5], "B", str(first))}}
        out = self.stairs_file("a")
        self.run_with(made_for(BASE, stairs), out)
        self.assertEqual(json.loads(self.read(out)), {"schema": T.STAIRS_SCHEMA, "rooms": stairs})
        self.assertEqual(self.read(out), T.stairs_text({key: stairs[str(mm_id)] for mm_id, key in self.keys().items() if str(mm_id) in stairs}, self.keys()))
        self.assertTrue(godot_variant.twin_holds(out))

    def keys(self):
        from bake.inputs import room_reading
        from bake.shared import keys as keys_mod
        return keys_mod.overlay_keys(room_reading.load(T.RUN["map"]))

    def test_a_run_with_no_file_named_writes_none(self):
        first = sorted(BASE)[0]
        self.run_with(made_for(BASE, {str(first): {"up": stair([5.6, 4.5], "A", "2")}}))
        self.assertEqual([name for _, _, names in os.walk(self.tmp) for name in names if name.startswith("front_stairs")], [])

    def test_a_moved_stair_changes_its_piece_and_the_file_equals_a_cold_stores(self):
        first, second = sorted(BASE)[:2]
        stairs = {str(first): {"up": stair([5.6, 4.5], "A", str(second))}, str(second): {"down": stair([-5.6, 4.5], "B", str(first))}}
        self.run_with(made_for(BASE, stairs), self.stairs_file("a"))
        moved = {str(first): {"up": stair([1.0, 2.0], "A", str(second))}}
        counts = self.run_with(made_for(BASE, moved), self.stairs_file("b"))
        self.assertEqual(counts["changed"], 3)
        self.assertEqual(self.store.reader().get_bytes(T.STAIR_FILE, T.META), self.read(self.stairs_file("b")))
        cold = Store(os.path.join(self.tmp, "cold.db"))
        try:
            self.run_with(made_for(BASE, moved), self.stairs_file("c"), store=cold)
        finally:
            cold.close()
        self.assertEqual(self.read(self.stairs_file("b")), self.read(self.stairs_file("c")))
        self.assertEqual(json.loads(self.read(self.stairs_file("b")))["rooms"], moved)

    def test_a_skipped_run_exports_the_stairs_from_the_pieces(self):
        first = sorted(BASE)[0]
        stairs = {str(first): {"up": stair([5.6, 4.5], "A", "2")}}
        self.run_with(made_for(BASE, stairs), self.stairs_file("a"), skippable=True)
        again = self.run_with(made_for(BASE, {}), self.stairs_file("b"), skippable=True)
        self.assertEqual(again["produced"], 0)
        self.assertEqual(self.read(self.stairs_file("a")), self.read(self.stairs_file("b")))

    def test_one_and_four_workers_write_identical_bytes(self):
        from bake.people import transform_people
        from bake.props import transform_props
        from tests import test_layout_layers
        folder = os.path.join(self.tmp, "workers_world")
        small = test_layout_layers.Small(folder)
        many = test_layout_layers.rooms(True)
        for k in range(10):
            rid = 10 + k
            many[rid] = [str(100 + rid), "Meadow %d" % k, "Bree", "FIELD", (10 + k, 0, 0), {}, {}, "Open grass."]
        write_map(small.map, many)
        readings = os.path.join(self.tmp, "empty_readings")
        os.makedirs(readings, exist_ok=True)
        base_db = os.path.join(self.tmp, "workers_base.db")
        base_store = Store(base_db)
        try:
            with mock.patch.dict(transform_people.RUN, {"out": os.path.join(self.tmp, "people.json")}), \
                    mock.patch.dict(transform_props.RUN, {"map": small.map}):
                transform.run(transform_people, base_store, small.map, readings, small.project, say=QUIET)
                transform.run(transform_props, base_store, small.map, readings, small.project, say=QUIET, ingest=False)
        finally:
            base_store.close()
        stores = {}
        try:
            for workers in ("1", "4"):
                db = os.path.join(self.tmp, "workers_%s.db" % workers)
                shutil.copyfile(base_db, db)
                store = Store(db)
                stores[workers] = store
                out = self.stairs_file("w" + workers)
                with mock.patch.dict(os.environ, {"BAKE_PIECE_WORKERS": workers}), \
                        mock.patch.dict(T.RUN, {"map": small.map, "front_stairs": out}):
                    transform.run(T, store, small.map, readings, small.project, say=QUIET, ingest=False)
            r1, r4 = stores["1"].reader(), stores["4"].reader()
            self.assertEqual(r1.step(T.NAME), r4.step(T.NAME))
            for kind in (T.OUTPUT, T.SPACE, T.STAIR, T.STAIR_FILE, T.STOREY, T.LAND, T.ELEVATION):
                keys1, keys4 = r1.keys(kind), r4.keys(kind)
                self.assertEqual(keys1, keys4, kind)
                for key in keys1:
                    self.assertEqual(r1.get_bytes(kind, key), r4.get_bytes(kind, key), (kind, key))
            self.assertEqual(self.read(self.stairs_file("w1")), self.read(self.stairs_file("w4")))
            self.assertEqual(self.read(self.stairs_file("w1").replace(".json", ".var")),
                             self.read(self.stairs_file("w4").replace(".json", ".var")))
        finally:
            for store in stores.values():
                store.close()

    def test_partial_run_after_portal_move_equals_cold_run(self):
        from bake.people import transform_people
        from bake.props import transform_props
        from bake.shared import overlay_defaults
        from tests import test_layout_layers
        folder = os.path.join(self.tmp, "partial_world")
        small = test_layout_layers.Small(folder, stairs_down=False)
        many = {
            1: ["101", "A Street", "Bree", "CITY", (0, 0, 0), {"east": [2]}, {}, "A street."],
            2: ["102", "By the Door", "Bree", "CITY", (1, 0, 0), {"west": [1], "east": [4]}, {}, "A door east."],
            3: ["103", "Blocking Wall", "Bree", "CITY", (2, 0, 0), {}, {}, "A wall."],
            4: ["104", "Portal Entry", "Bree", "CAVERN", (20, 0, 0), {"west": [2], "east": [5]}, {}, "Inside the portal."],
            5: ["105", "Back Room", "Bree", "CAVERN", (21, 0, 0), {"west": [4]}, {}, "The back room."],
        }
        for k in range(8):
            rid = 10 + k
            many[rid] = [str(100 + rid), "Meadow %d" % k, "Bree", "FIELD", (0, 2 + k, 0), {}, {}, "Open grass."]
        write_map(small.map, many)
        portal = dict(test_layout_layers.FOUND_SPACE, front="mume:102 east", frame={"base": [20, 0, 0]})
        found_path = os.path.join(small.project, overlay_defaults.FOUND)
        with open(found_path, encoding="utf-8") as handle:
            found_doc = json.load(handle)
        found_doc["spaces"] = {test_layout_layers.CAVE: portal}
        small.write(overlay_defaults.FOUND, found_doc)
        small.write(overlay_defaults.HAND, {"schema": 4, "world": "mume"})
        readings = os.path.join(self.tmp, "partial_readings")
        os.makedirs(readings, exist_ok=True)
        warm = Store(os.path.join(self.tmp, "partial_warm.db"))
        cold = Store(os.path.join(self.tmp, "partial_cold.db"))
        try:
            with mock.patch.dict(transform_people.RUN, {"out": os.path.join(self.tmp, "p_people.json")}), \
                    mock.patch.dict(transform_props.RUN, {"map": small.map}), \
                    mock.patch.dict(T.RUN, {"map": small.map, "front_stairs": self.stairs_file("p_warm")}):
                transform.run(transform_people, warm, small.map, readings, small.project, say=QUIET)
                transform.run(transform_props, warm, small.map, readings, small.project, say=QUIET, ingest=False)
                transform.run(T, warm, small.map, readings, small.project, say=QUIET, ingest=False)
                small.write(overlay_defaults.HAND, {
                    "schema": 4, "world": "mume",
                    "rooms": {"mume:105": {"local": {"space": test_layout_layers.CAVE, "at": [2, 1, 0]}}},
                })
                partial = transform.run(T, warm, small.map, readings, small.project, say=QUIET)
            self.assertGreater(partial["woken"], 0)
            self.assertLess(partial["woken"], partial["rooms"])
            with mock.patch.dict(transform_people.RUN, {"out": os.path.join(self.tmp, "p_people_cold.json")}), \
                    mock.patch.dict(transform_props.RUN, {"map": small.map}), \
                    mock.patch.dict(T.RUN, {"map": small.map, "front_stairs": self.stairs_file("p_cold")}):
                transform.run(transform_people, cold, small.map, readings, small.project, say=QUIET)
                transform.run(transform_props, cold, small.map, readings, small.project, say=QUIET, ingest=False)
                transform.run(T, cold, small.map, readings, small.project, say=QUIET, ingest=False)
            rw, rc = warm.reader(), cold.reader()
            for kind in (T.OUTPUT, T.SPACE, T.STAIR, T.STAIR_FILE, T.STOREY, T.LAND, T.ELEVATION):
                kw, kc = rw.keys(kind), rc.keys(kind)
                self.assertEqual(kw, kc, kind)
                for key in kw:
                    self.assertEqual(rw.get_bytes(kind, key), rc.get_bytes(kind, key), (kind, key))
            self.assertEqual(self.read(self.stairs_file("p_warm")), self.read(self.stairs_file("p_cold")))
        finally:
            warm.close()
            cold.close()

    def test_one_way_exit_building_key_matches_across_order_and_workers(self):
        from bake.layout_py import map_buildings
        from bake.layout_rooms import solve
        from bake.people import transform_people
        from bake.props import transform_props
        from tests import test_layout_layers
        folder = os.path.join(self.tmp, "oneway_world")
        small = test_layout_layers.Small(folder)
        many = test_layout_layers.rooms(True)
        many[20] = ["200", "House Front", "Bree", "INDOORS", (20, 0, 0), {"east": [21]}, {}, "A wooden room."]
        many[21] = ["201", "House Back", "Bree", "INDOORS", (21, 0, 0), {}, {}, "A back room."]
        for k in range(10):
            rid = 30 + k
            many[rid] = [str(200 + rid), "Meadow %d" % k, "Bree", "FIELD", (30 + k, 0, 0), {}, {}, "Open grass."]
        write_map(small.map, many)
        made = solve.lay_out(small.map, {"rooms": {}}, {}, solve.PROPS_LAYER, small.project)
        b_fwd = map_buildings.MapBuildings(made.world, made.state.layout, frozenset())
        b_rev = map_buildings.MapBuildings(made.world, made.state.layout, frozenset())
        self.assertEqual(b_fwd.key_of("20"), "20")
        self.assertEqual(b_fwd.key_of("21"), "20")
        self.assertEqual(b_rev.key_of("21"), "20")
        self.assertEqual(b_rev.key_of("20"), "20")

        readings = os.path.join(self.tmp, "oneway_readings")
        os.makedirs(readings, exist_ok=True)
        base_db = os.path.join(self.tmp, "oneway_base.db")
        base_store = Store(base_db)
        try:
            with mock.patch.dict(transform_people.RUN, {"out": os.path.join(self.tmp, "ow_people.json")}), \
                    mock.patch.dict(transform_props.RUN, {"map": small.map}):
                transform.run(transform_people, base_store, small.map, readings, small.project, say=QUIET)
                transform.run(transform_props, base_store, small.map, readings, small.project, say=QUIET, ingest=False)
        finally:
            base_store.close()
        stores = {}
        try:
            for workers in ("1", "4"):
                db = os.path.join(self.tmp, "ow_%s.db" % workers)
                shutil.copyfile(base_db, db)
                store = Store(db)
                stores[workers] = store
                out = self.stairs_file("ow_" + workers)
                with mock.patch.dict(os.environ, {"BAKE_PIECE_WORKERS": workers}), \
                        mock.patch.dict(T.RUN, {"map": small.map, "front_stairs": out}):
                    transform.run(T, store, small.map, readings, small.project, say=QUIET, ingest=False)
            r1, r4 = stores["1"].reader(), stores["4"].reader()
            self.assertEqual(r1.step(T.NAME), r4.step(T.NAME))
            self.assertEqual(r1.get(T.OUTPUT, "mume:201")["house_key"], "20")
            self.assertEqual(r4.get(T.OUTPUT, "mume:201")["house_key"], "20")
            for kind in (T.OUTPUT, T.SPACE, T.STAIR, T.STAIR_FILE, T.STOREY, T.LAND, T.ELEVATION):
                self.assertEqual(r1.all(kind), r4.all(kind), kind)
        finally:
            for store in stores.values():
                store.close()

    def test_front_stairs_seat_vertical_and_overlay_clone(self):
        from bake.layout_rooms import front_stairs, seat_vertical
        from bake.room_rules.room_facts import overlay
        asked = {"10": [("up", "11")], "2": [("down", "3")], "30": [("up", "31")]}
        ways = mock.Mock(laid={})
        with mock.patch.object(front_stairs, "asked_of", return_value=asked), \
                mock.patch.object(front_stairs, "room_records", side_effect=lambda _w, _l, r, _f, _m: {"r": r}):
            built = front_stairs.made(ways, mock.Mock(), 0.2)
        self.assertEqual(list(built["rooms"].keys()), ["10", "2", "30"])
        self.assertEqual(built["rooms"]["30"], {"r": "30"})

        with mock.patch.object(seat_vertical, "vertical_ways", side_effect=lambda _w, sid: [sid]):
            resolved = seat_vertical.resolve_vertical(ways, ["10", "2", "30"])
        self.assertEqual(list(resolved.keys()), ["10", "2", "30"])

        orig = {"a": [1, [2]], "b": ([3],)}
        copied = overlay.clone(orig)
        copied["a"][1].append(9)
        copied["b"][0].append(8)
        self.assertEqual(orig, {"a": [1, [2]], "b": ([3],)})


class Freshness(unittest.TestCase):
    def test_every_house_model_a_layer_names_is_in_the_steps_key(self):
        from bake.shared.overlay_defaults import DEFAULTS
        from bake.room_rules.room_facts import overlay
        from bake.shared import manifest
        named = set()
        for rel in DEFAULTS:
            layer = overlay.read_layer(os.path.join(ROOT, rel))
            for entry in (layer.get("rooms") or {}).values():
                model = entry.get("house_model") if isinstance(entry, dict) else None
                if isinstance(model, str) and model.startswith("res://"):
                    named.add(model[len("res://"):])
        keyed = set(manifest.step_row(T.NAME).data)
        self.assertEqual(sorted(named - keyed), [], "a house model the layout checks for is not in its step's data, so a skipped run misses it")


if __name__ == "__main__":
    unittest.main()
