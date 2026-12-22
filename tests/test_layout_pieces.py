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

    def test_an_outside_river_can_supply_a_ground_neighbour_on_the_same_storey(self):
        from bake.layout_rooms import portal_move
        rivers = {(1, 3, 0)}
        self.assertTrue(portal_move.river_near(rivers, [2, 2, 0]))
        self.assertFalse(portal_move.river_near(rivers, [2, 2, 1]))
        self.assertFalse(portal_move.river_near(rivers, [3, 2, 0]))

    def test_separating_an_upper_floor_replaces_the_house_on_both_floors(self):
        from bake.layout_rooms import portal_move
        before = {rid: dict(cell=[1, 1, i], centre=[1, 1], steps={}, house=["1", "2"], house_key="1",
                            house_front={"room": "1"}) for i, rid in enumerate(("1", "2"))}
        after = {rid: dict(view, house=[rid], house_key=rid) for rid, view in before.items()}
        after["2"].update(cell=[2, 1, 1], centre=[2, 1], house_front={})
        self.assertEqual(portal_move.updated(before, after, "2"), after)

    def test_isolated_storey_uses_saved_boundary_without_world_preparation(self):
        from bake.layout_rooms import portal_move
        got = mock.Mock(notes={})
        changes = {(T.OUTPUT, "k1"): {"world": [1, 2]}}
        with mock.patch.object(portal_move, "move", return_value=changes), mock.patch.object(T, "prepared", side_effect=AssertionError):
            calls = T.wakes([self.entry], self.tx, got)
            self.assertEqual(calls, {"k1"})
            self.assertEqual(T.compute(calls, self.tx, got), changes)

    def test_storey_with_another_room_or_external_way_is_not_isolated(self):
        from bake.layout_rooms import portal_move
        upper = dict(size=[1, 1], cell=[2, 0, 1], centre=[2, 0], portals=[], has_side_doors=False, fronts_from=False,
                     paths=[], fall_cell=False, is_deck=False, steps={"down": {"2": {}}}, incoming=["2"])
        views = {"1": upper, "2": {"cell": [2, 0, 0]}}
        space = {"front_to": "2"}
        self.assertTrue(portal_move.isolated("1", views, space))
        for changed in ({"steps": {"up": {"3": {}}}}, {"incoming": ["3"]}, {"fronts_from": True}, {"portals": ["arch"]}):
            self.assertFalse(portal_move.isolated("1", dict(views, **{"1": {**upper, **changed}}), space))
        views["2"]["cell"][2] = 1
        self.assertFalse(portal_move.isolated("1", views, space))

    def test_geometry_preserves_entering_doors_and_rejects_rise_and_floor_changes(self):
        from bake.layout_rooms import portal_move
        lower = {"cell": [1, 1, 0], "centre": [1, 1], "steps": {"up": {"1": {"rise": 2, "adjacent": True}}}}
        upper = {"cell": [1, 1, 1], "centre": [1, 1], "steps": {}}
        before = {"1": upper, "2": dict(lower, portals=["outside"], side_models=[2], has_side_doors=True)}
        after = {"1": dict(upper, cell=[2, 1, 1], centre=[2, 1]), "2": copy.deepcopy(lower)}
        after["2"]["steps"]["up"]["1"]["adjacent"] = False
        made = portal_move.updated(before, after, "1")
        self.assertEqual(made["2"]["portals"], ["outside"])
        self.assertEqual(made["2"]["side_models"], [2])
        self.assertTrue(made["2"]["has_side_doors"])
        self.assertEqual(made["1"]["cell"], [2, 1, 1])
        after["1"]["cell"][2] = 2
        self.assertIsNone(portal_move.updated(before, after, "1"))
        after["1"]["cell"][2] = 1
        after["2"]["steps"]["up"]["1"]["rise"] = 3
        self.assertIsNone(portal_move.updated(before, after, "1"))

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
        self.code = step_codes.codes({T.NAME: "code"})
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
