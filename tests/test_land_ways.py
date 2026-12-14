"""The ways step on stage 1's land (release step 6w, bake/ways/land_ways.py): the way ends decided in Python on the land's layout are put
as pieces (way_end per room, way_side per edge key), every later reader takes them from the store, and no records file passes between
steps.

    python3 -m unittest tests.test_land_ways
"""
import gzip
import json
import os
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.shared.store import Store  # noqa: E402
from bake.ways import land_ways, way_pieces, way_records  # noqa: E402


class Catalogue:
    def __init__(self, exits):
        self.rooms = {rid: {} for rid in exits}
        self._exits = exits

    def exits_of(self, rid):
        return self._exits[rid]


class World:
    def __init__(self, exits):
        self.catalogue = Catalogue(exits)


class Ways:
    def __init__(self, exits):
        self.w = World(exits)


def end(**fields):
    return dict({"at": [0.0, 0.0], "way": "ladder", "far": "2", "placed_by": "default"}, **fields)


def store_of(test):
    folder = tempfile.TemporaryDirectory()
    test.addCleanup(folder.cleanup)
    store = Store(os.path.join(folder.name, "pieces.sqlite"))
    test.addCleanup(store.close)
    return store, folder.name


def put(store, ends, sides):
    with store.tx() as tx:
        way_pieces.put(tx, json.loads(json.dumps(ends)), sides, {})
        tx.set_step(way_pieces.BY, "ran")
    return [(kind, key) for kind, key in store.db.execute("SELECT kind, key FROM journal ORDER BY seq, kind, key")]


class LandWays(unittest.TestCase):
    def test_the_side_rows_lose_their_prose(self):
        table = {"sides": {"schema": 1, "rows": {"1:up|2:down": {"kind": "open", "by": "why", "disagree": ["x"], "faces": {}}}}}
        self.assertEqual(land_ways.sides_of(table), {"1:up|2:down": {"kind": "open", "faces": {}}})

    def test_an_end_where_the_room_has_no_exit_refuses_the_step(self):
        ways = Ways({"1": {"up": "2"}})
        with self.assertRaises(land_ways.Refused):
            land_ways.checked(ways, {"1": {"down": end()}}, say=lambda _m: None)

    def test_an_end_with_no_spot_refuses_the_step(self):
        ways = Ways({"1": {"up": "2"}})
        with self.assertRaises(land_ways.Refused):
            land_ways.checked(ways, {"1": {"up": end(at=[0.0])}}, say=lambda _m: None)

    def test_ways_down_on_no_plate_refuse_only_past_the_ratchet(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        os.makedirs(os.path.join(folder.name, "tests"))
        with open(os.path.join(folder.name, "tests", "way_plate_ratchet.json"), "w", encoding="utf-8") as handle:
            json.dump({"most": {"plate_nowhere": 1}}, handle)
        ways = Ways({"1": {"down": "2"}, "3": {"down": "4"}})
        one = {"1": {"down": end(plate_fit="nowhere")}}
        said = []
        self.assertEqual(land_ways.checked(ways, one, said.append, folder.name), one)
        self.assertEqual(len(said), 1)
        with self.assertRaises(land_ways.Refused):
            land_ways.checked(ways, dict(one, **{"3": {"down": end(plate_fit="nowhere", far="4")}}), lambda _m: None, folder.name)

    def test_the_readers_take_the_ends_from_the_pieces(self):
        store, _folder = store_of(self)
        ends = {"1": {"up": end()}, "2": {"down": end(far="1", way="hole")}}
        put(store, ends, {"1:up|2:down": {"kind": "open"}})
        doc = way_records.taken(store)
        self.assertEqual(doc["ends"], ends)
        self.assertEqual(way_records.sides(doc), {"1:up|2:down": {"kind": "open"}})

    def test_an_unchanged_room_writes_no_piece_and_a_gone_room_takes_its_own(self):
        store, _folder = store_of(self)
        ends = {"1": {"up": end()}, "2": {"down": end(far="1", way="hole")}}
        first = put(store, ends, {"1:up|2:down": {"kind": "open"}})
        self.assertEqual(put(store, ends, {"1:up|2:down": {"kind": "open"}}), first)
        again = put(store, {"1": {"up": end(at=[0.5, 0.0])}}, {"1:up|2:down": {"kind": "open"}})
        self.assertEqual(sorted(again[len(first):]), [(way_pieces.END, "1"), (way_pieces.END, "2")])
        self.assertEqual(store.reader().keys(way_pieces.END), ["1"])

    def test_the_base_layer_is_the_pieces(self):
        store, _folder = store_of(self)
        put(store, {"1": {"up": end()}}, {})
        self.assertEqual(sorted(way_records.base(store.reader())["ends"]), ["1"])

    def test_step_with_nothing_changed_skips_laid_out_and_equals_cold_run(self):
        from unittest import mock
        from bake.layout import baked_layout, land_layout
        from bake.tools import room_facts_fixture
        from tests.test_way_trace import ingest, made_up, pieces, stage_of
        store, folder = store_of(self)
        given = made_up()
        ingest(store, given)
        land_dir = os.path.join(folder, "land")
        os.makedirs(land_dir)
        with open(os.path.join(land_dir, "world.json"), "w", encoding="utf-8") as handle:
            json.dump({"box": {}}, handle)
        laid_calls = []
        def fake_laid_out(st, map_folder, land, edges=None, say=print, stage=baked_layout.LAND, mode=land_ways.STEP):
            laid_calls.append(land)
            land_ways.put(st, stage_of(given), stage)
            return "made"
        def fake_ways_of(tx, made, stage=baked_layout.LAND):
            return land_ways.ways_on(tx, room_facts_fixture.world_of(given), land_layout.SampledLand(folder, given["land"]), {}, stage)
        with mock.patch.object(land_ways, "answered_table", return_value={"sides": {"rows": {}}}), \
                mock.patch.object(land_ways, "laid_out", side_effect=fake_laid_out), \
                mock.patch.object(land_ways, "ways_of", side_effect=fake_ways_of):
            first = land_ways.step(store, folder, land_dir, say=lambda _m: None)
            self.assertEqual(first.woken, set(given["rooms"]))
            self.assertEqual(len(laid_calls), 1)
            with store.tx() as tx:
                tx.put("entry", "data/overlays/found.json#facts#masonry#1", {"drawer": "shell"}, "inputs")
            second = land_ways.step(store, folder, land_dir, say=lambda _m: None)
            self.assertEqual(second.woken, set())
            self.assertEqual(len(laid_calls), 1)
        cold, cold_folder = store_of(self)
        ingest(cold, given)
        with mock.patch.object(land_ways, "answered_table", return_value={"sides": {"rows": {}}}), \
                mock.patch.object(land_ways, "laid_out", side_effect=fake_laid_out), \
                mock.patch.object(land_ways, "ways_of", side_effect=fake_ways_of):
            land_ways.step(cold, cold_folder, land_dir, say=lambda _m: None)
        self.assertEqual(pieces(store), pieces(cold))

    def test_step_reruns_after_decided_failure_and_equals_cold_run(self):
        import copy
        from unittest import mock
        from bake.layout import baked_layout, land_layout
        from bake.tools import room_facts_fixture
        from tests.test_way_trace import ingest, made_up, pieces, stage_of
        store, folder = store_of(self)
        given = made_up()
        current = [copy.deepcopy(given)]
        ingest(store, current[0])
        land_dir = os.path.join(folder, "land")
        os.makedirs(land_dir)
        with open(os.path.join(land_dir, "world.json"), "w", encoding="utf-8") as handle:
            json.dump({"box": {}}, handle)
        def fake_laid_out(st, map_folder, land, edges=None, say=print, stage=baked_layout.LAND, mode=land_ways.STEP):
            land_ways.put(st, stage_of(current[0]), stage)
            return "made"
        def fake_ways_of(tx, made, stage=baked_layout.LAND):
            return land_ways.ways_on(tx, room_facts_fixture.world_of(current[0]), land_layout.SampledLand(folder, current[0]["land"]), {}, stage)
        with mock.patch.object(land_ways, "answered_table", return_value={"sides": {"rows": {}}}), \
                mock.patch.object(land_ways, "laid_out", side_effect=fake_laid_out), \
                mock.patch.object(land_ways, "ways_of", side_effect=fake_ways_of):
            land_ways.step(store, folder, land_dir, say=lambda _m: None)
            after = copy.deepcopy(given)
            after["centres"]["4"] = [6.3, 0.2]
            current[0] = after
            with open(os.path.join(land_dir, "world.json"), "w", encoding="utf-8") as handle:
                json.dump({"box": {"x": 1}}, handle)
            real_decided = land_ways.decided
            with mock.patch.object(land_ways, "decided", side_effect=land_ways.Refused("boom")):
                with self.assertRaises(land_ways.Refused):
                    land_ways.step(store, folder, land_dir, say=lambda _m: None)
            with mock.patch.object(land_ways, "decided", side_effect=real_decided):
                recovered = land_ways.step(store, folder, land_dir, say=lambda _m: None)
            self.assertEqual(recovered.woken, {"3", "4"})
        cold, cold_folder = store_of(self)
        ingest(cold, current[0])
        with mock.patch.object(land_ways, "answered_table", return_value={"sides": {"rows": {}}}), \
                mock.patch.object(land_ways, "laid_out", side_effect=fake_laid_out), \
                mock.patch.object(land_ways, "ways_of", side_effect=fake_ways_of):
            land_ways.step(cold, cold_folder, land_dir, say=lambda _m: None)
        self.assertEqual(pieces(store), pieces(cold))

    def test_side_row_change_updates_way_side_without_waking_rooms(self):
        from bake.layout import land_layout
        from bake.tools import room_facts_fixture
        from tests.test_way_trace import ingest, made_up, stage_of
        store, folder = store_of(self)
        given = made_up()
        ingest(store, given)
        land_ways.put(store, stage_of(given))
        with store.tx() as tx:
            ways = land_ways.ways_on(tx, room_facts_fixture.world_of(given), land_layout.SampledLand(folder, given["land"]), {})
            land_ways.decided(tx, ways, {"1:up|2:down": {"kind": "open"}}, say=lambda _m: None)
        with store.tx() as tx:
            tx.put("side_row", "1:up|2:down", {"kind": "door"}, "edges")
        with store.tx() as tx:
            ways = land_ways.ways_on(tx, room_facts_fixture.world_of(given), land_layout.SampledLand(folder, given["land"]), {})
            made = land_ways.decided(tx, ways, {"1:up|2:down": {"kind": "door"}}, say=lambda _m: None)
        self.assertEqual(made.woken, set())
        self.assertEqual(store.reader().all(way_pieces.SIDE), {"1:up|2:down": {"kind": "door"}})

    def test_recipe_reads_and_land_layout_field_contracts(self):
        import ast
        from bake import recipe
        from bake.layout import baked_layout
        from bake.layout_py import godot_values as gv, ground_records
        from bake.ways import seat_pieces
        reads_6w = {kind for src, kind in recipe.RELEASE_STEPS["6w"].reads if src == "store"}
        self.assertEqual(reads_6w, set(land_ways.BASE_INPUTS) | {"land_surface.land"})
        reads_8s = {kind for src, kind in recipe.RELEASE_STEPS["8s"].reads if src == "store"}
        self.assertEqual(reads_8s, set(seat_pieces.SEAT_INPUTS))
        with open(os.path.join(ROOT, "bake", "layout", "land_layout.py"), encoding="utf-8") as handle:
            tree = ast.parse(handle.read())
        record_keys, room_fields = set(), set()
        for node in ast.walk(tree):
            if isinstance(node, ast.Call) and isinstance(node.func, ast.Attribute) and node.func.attr == "get":
                if isinstance(node.func.value, ast.Call) and isinstance(node.func.value.func, ast.Attribute) and node.func.value.func.attr == "record":
                    if node.args and isinstance(node.args[0], ast.Constant) and isinstance(node.args[0].value, str):
                        record_keys.add(node.args[0].value)
            if isinstance(node, ast.Call) and isinstance(node.func, ast.Attribute) and node.func.attr == "_room":
                if len(node.args) >= 2 and isinstance(node.args[1], ast.Constant) and isinstance(node.args[1].value, str):
                    room_fields.add(node.args[1].value.split("/", 1)[0])
        self.assertTrue(record_keys.issubset(set(ground_records.WAY_KEYS)), sorted(record_keys - set(ground_records.WAY_KEYS)))
        self.assertTrue(room_fields.issubset(set(baked_layout.WAY_LAYOUT_FIELDS)), sorted(room_fields - set(baked_layout.WAY_LAYOUT_FIELDS)))
        layout = gv.GodotObject("MapLayout", {name: {} for name in baked_layout.LAYOUT_FIELDS})
        layout.props["paths_drawn"] = False
        layout.props["grounds"] = {"1": {"f": 1.5, "h": True}}
        layout.props["room_rows"] = gv.GodotObject("RoomRows", {"rank_count": 0, "paths_drawn": False, "rooms": {}, "feet": {}, "paths": []})
        catalogue = gv.GodotObject("MapCatalogue", {"rooms": {"1": {}}, "open_skies": {}, "house_floors": {}, "rock_floors": {}, "laid_floors": {}})
        way_state = baked_layout.way_state_of(catalogue, layout)
        full_state = baked_layout.state_of(catalogue, layout)
        self.assertEqual(way_state["layout"]["grounds"], full_state["layout"]["grounds"])
        self.assertEqual(set(way_state["layout"]), set(baked_layout.WAY_LAYOUT_FIELDS))

    def test_one_room_edit_puts_only_woken_rooms_and_equals_cold_run(self):
        import copy
        from bake.layout import land_layout
        from bake.tools import room_facts_fixture
        from tests.test_way_trace import ingest, made_up, pieces, stage_of
        store, folder = store_of(self)
        given = made_up()
        ingest(store, given)
        land_ways.put(store, stage_of(given))
        with store.tx() as tx:
            ways = land_ways.ways_on(tx, room_facts_fixture.world_of(given), land_layout.SampledLand(folder, given["land"]), {})
            land_ways.decided(tx, ways, {}, say=lambda _m: None)
        after = copy.deepcopy(given)
        after["overlay"] = {"rooms": {"1": {"place": {"exit:up": {"at": [3.0, -2.0]}}}}}
        ingest(store, after)
        land_ways.put(store, stage_of(after))
        with store.tx() as tx:
            ways = land_ways.ways_on(tx, room_facts_fixture.world_of(after), land_layout.SampledLand(folder, after["land"]), {})
            before = dict(tx.puts)
            made = land_ways.decided(tx, ways, {}, say=lambda _m: None)
            touched = sum(tx.puts[k] - before[k] for k in ("changed", "same", "removed"))
        self.assertEqual(made.woken, {"1", "2"})
        self.assertLessEqual(touched, 6)
        cold, cold_folder = store_of(self)
        ingest(cold, after)
        land_ways.put(cold, stage_of(after))
        with cold.tx() as tx:
            ways = land_ways.ways_on(tx, room_facts_fixture.world_of(after), land_layout.SampledLand(cold_folder, after["land"]), {})
            land_ways.decided(tx, ways, {}, say=lambda _m: None)
        self.assertEqual(pieces(store), pieces(cold))


if __name__ == "__main__":
    unittest.main()
