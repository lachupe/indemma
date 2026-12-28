"""The ways step on the land (release step 6w, bake/ways/land_ways.py): the way ends decided in Python on the land's layout are put
as pieces (way_end per room), every later reader takes them and step 6e's side rows from the store, and no records file passes between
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
from bake.edge_land import side_way_pieces  # noqa: E402
from bake.shared import exit_rule  # noqa: E402
from bake.shared.store import Store  # noqa: E402
from bake.ways import land_ways, way_pieces, way_records  # noqa: E402


class Catalogue:
    """The map catalogue's exits as it holds them: {direction: {"flags": finished flags, "outgoing": [room]}} of {direction: room}."""
    def __init__(self, exits):
        self.rooms = {rid: {} for rid in exits}
        self._exits = {rid: {direction: {"flags": exit_rule.finish_flags([]), "outgoing": [far]} for direction, far in own.items()}
                       for rid, own in exits.items()}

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
        way_pieces.put(tx, json.loads(json.dumps(ends)))
        side_way_pieces.put(tx, sides)
        tx.set_step(way_pieces.BY, "ran")
    return [(kind, key) for kind, key in store.db.execute("SELECT kind, key FROM journal ORDER BY seq, kind, key")]


PROPS_STEP, PEOPLE_STEP, ROOMS_STEP, SHELL_STEP, EDGES_STEP = "props", "people", "layout_rooms", "cave_shell_members", "edges"


def before_the_layout(store, *, answered=True):
    """What the steps before a land layout leave in the store, one piece a kind; `answered` whether step 6e ran."""
    from bake.layout_rooms import kinds as layout_kinds
    from bake.people import people_pieces
    with store.tx() as tx:
        for kind, key, value, by in (("room", "mm:1", {"map_id": 1}, "ingest"), ("props_room", "mm:1", {"baked_props": []}, PROPS_STEP), (people_pieces.KIND, "mm:1", {"id": 1, "people": "dwarf", "by": "words"}, PEOPLE_STEP),
                                     (layout_kinds.STAIR, "mm:1", {"up": end()}, ROOMS_STEP), ("shell_room", "mm:1", {"frame": "cave", "way": 2.6}, SHELL_STEP),
                                     ("shell_frame", "cave", {"order": 0}, SHELL_STEP), ("edge", "mm:1:east|", {"key": "1:east|"}, EDGES_STEP),
                                     ("side_row", "mm:1:east|", {"key": "1:east|"}, EDGES_STEP)):
            tx.put(kind, key, value, by)
        tx.set_step(people_pieces.NAME, "ran")
        tx.set_step(layout_kinds.NAME, "ran")
        if answered:
            tx.set_step(side_way_pieces.BY, "ran")


def laid(store, folder, stage, mode):
    """land_ways.laid_out() with the layout itself left out: what it asks the store, and what it hands the layout."""
    from unittest import mock

    from bake.layout_rooms import solve
    counts = {"pieces": 0, "changed": 0, "same": 0, "removed": 0}
    with mock.patch("bake.shared.map_seed.read_cached", side_effect=AssertionError("the map")), mock.patch.object(solve, "land_step", return_value="made") as step, \
            mock.patch.object(land_ways, "baked_ways", return_value={}), mock.patch.object(land_ways, "put", return_value=counts):
        land_ways.laid_out(store, folder, folder, say=lambda _m: None, stage=stage, mode=mode)
    return step.call_args


class LaidOut(unittest.TestCase):
    def test_a_layout_before_the_land_answered_the_edges_stops(self):
        from bake.layout import baked_layout
        store, folder = store_of(self)
        before_the_layout(store, answered=False)
        for stage, mode in ((baked_layout.LAND, "6w"), (baked_layout.SEAT, "8s")):
            with self.subTest(mode=mode), self.assertRaisesRegex(LookupError, "6e"):
                laid(store, folder, stage, mode)
        with store.tx() as tx:
            tx.set_step(side_way_pieces.BY, "ran")
        self.assertEqual(laid(store, folder, baked_layout.SEAT, "8s").args[0], "8s")

    def test_a_layout_opens_no_kind_its_steps_row_does_not_name(self):
        from bake import step_folders
        from bake.layout import baked_layout
        from bake.shared.store import recording
        store, folder = store_of(self)
        before_the_layout(store)
        for stage, mode, shell in ((baked_layout.LAND, "6w", {"mm:1": 2.6}), (baked_layout.SEAT, "8s", {"mm:1": 2.6})):
            with self.subTest(mode=mode):
                with recording() as opened:
                    handed = laid(store, folder, stage, mode)
                self.assertLessEqual({"props_room", "people", "layout_stair", "room"}, opened.read)
                self.assertEqual(handed.args[5], {"1": {"up": end()}})
                self.assertEqual(opened.read - set(step_folders.kind_reads(mode)), set())
                self.assertEqual(handed.kwargs["shell"], shell)


class Wakes(unittest.TestCase):
    """What a finished run of 6w and of 8s wakes for. The layout itself is left out: `laid` counts how often a step lays one out."""

    def begun(self, tag):
        from unittest import mock

        from bake.layout import baked_layout, land_layout
        from bake.tools import room_facts_fixture
        from bake.ways import seat_queue
        from tests.test_way_trace import ingest, made_up, run, stage_of
        store, folder = store_of(self)
        given, self.laid = made_up(), []
        land = os.path.join(folder, "land")
        os.makedirs(land)
        with open(os.path.join(land, "world.json"), "w", encoding="utf-8") as handle:
            json.dump({"box": {}}, handle)

        def lay(st, map_folder, land, say=print, stage=baked_layout.LAND, mode=land_ways.STEP):
            self.laid.append(mode)
            land_ways.put(st, stage_of(given), stage)
            return "made"

        def ways(tx, made, stage=baked_layout.LAND):
            return land_ways.ways_on(tx, room_facts_fixture.world_of(given), land_layout.SampledLand(folder, given["land"]), {}, stage)
        for name, stand_in in (("laid_out", lay), ("ways_of", ways)):
            patch = mock.patch.object(land_ways, name, side_effect=stand_in)
            patch.start()
            self.addCleanup(patch.stop)
        if tag == "6w":
            ingest(store, given)
            step = lambda: land_ways.step(store, folder, land, say=lambda _m: None)    # noqa: E731
        else:
            run(store, folder, given)
            step = lambda: seat_queue.seat(store, folder, land, say=lambda _m: None)    # noqa: E731
        return store, land, step

    def change(self, store, kind, key, value):
        from tests.test_way_trace import INPUTS
        by = {way_pieces.END: way_pieces.BY}.get(kind, INPUTS)
        with store.tx() as tx:
            self.assertTrue(tx.put(kind, key, value, by))

    def named(self, tag):
        from bake.ways import seat_pieces
        return land_ways.BASE_INPUTS if tag == "6w" else seat_pieces.inputs()

    def test_a_changed_door_decides_no_room_and_lays_nothing_out(self):
        from bake.edges import edge_pieces
        from bake.ways import gate_pieces, shell_pieces, wall_pieces
        for tag in ("6w", "8s"):
            store, _land, step = self.begun(tag)
            step()
            self.assertEqual(self.laid, [tag])
            before = {kind: store.reader().all_bytes(kind) for kind in ("way_end", "way_reads", "way_ground_seat", "way_height", "way_seat_reads")}
            for kind in edge_pieces.KINDS + (side_way_pieces.KIND, gate_pieces.KIND, wall_pieces.KIND, shell_pieces.WINDOW, shell_pieces.CROSSING):
                with self.subTest(tag=tag, kind=kind):
                    self.change(store, kind, "mm:1:east|", {"face": "b"})
                    step()
                    self.assertEqual(self.laid, [tag])
            self.assertEqual({kind: store.reader().all_bytes(kind) for kind in before}, before)

    def test_a_change_of_every_kind_the_row_names_wakes_the_step(self):
        for tag in ("6w", "8s"):
            store, _land, step = self.begun(tag)
            step()
            for kind in self.named(tag):
                with self.subTest(tag=tag, kind=kind):
                    laid = len(self.laid)
                    self.change(store, kind, "9", {"frame": "cave", "way": 2.3} if kind == "shell_room" else {"up": end(far="1")})
                    step()
                    self.assertEqual(len(self.laid), laid + 1)

    def test_no_path_of_a_step_opens_a_kind_its_row_does_not_name(self):
        from unittest import mock

        from bake import step_folders
        from bake.shared.store import recording
        from bake.ways import seat_queue
        for tag, owner in (("6w", land_ways), ("8s", seat_queue)):
            store, land, step = self.begun(tag)
            named = set(step_folders.kind_reads(tag)) | set(step_folders.kind_writes(tag))

            def opens(path, tag=tag, step=step, named=named):
                with self.subTest(tag=tag, path=path):
                    with recording() as opened:
                        step()
                    self.assertTrue(opened.read)
                    self.assertEqual(opened.read - named, set())
            opens("first run")
            opens("nothing changed")
            self.change(store, "layout_space", "space:x", {"display": "miniature"})
            opens("per edit")
            with open(os.path.join(land, "world.json"), "w", encoding="utf-8") as handle:
                json.dump({"box": {"x": 1}}, handle)
            with mock.patch.object(owner, "decided", side_effect=ValueError("stopped")), self.assertRaises(ValueError):
                step()
            opens("the run after a stopped one")


class LandWays(unittest.TestCase):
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
        def fake_laid_out(st, map_folder, land, say=print, stage=baked_layout.LAND, mode=land_ways.STEP):
            laid_calls.append(land)
            land_ways.put(st, stage_of(given), stage)
            return "made"
        def fake_ways_of(tx, made, stage=baked_layout.LAND):
            return land_ways.ways_on(tx, room_facts_fixture.world_of(given), land_layout.SampledLand(folder, given["land"]), {}, stage)
        with mock.patch.object(land_ways, "laid_out", side_effect=fake_laid_out), \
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
        with mock.patch.object(land_ways, "laid_out", side_effect=fake_laid_out), \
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
        def fake_laid_out(st, map_folder, land, say=print, stage=baked_layout.LAND, mode=land_ways.STEP):
            land_ways.put(st, stage_of(current[0]), stage)
            return "made"
        def fake_ways_of(tx, made, stage=baked_layout.LAND):
            return land_ways.ways_on(tx, room_facts_fixture.world_of(current[0]), land_layout.SampledLand(folder, current[0]["land"]), {}, stage)
        with mock.patch.object(land_ways, "laid_out", side_effect=fake_laid_out), \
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
        with mock.patch.object(land_ways, "laid_out", side_effect=fake_laid_out), \
                mock.patch.object(land_ways, "ways_of", side_effect=fake_ways_of):
            land_ways.step(cold, cold_folder, land_dir, say=lambda _m: None)
        self.assertEqual(pieces(store), pieces(cold))

    def test_recipe_reads_and_land_layout_field_contracts(self):
        import ast

        from bake import recipe
        from bake.edges import edge_pieces
        from bake.layout import baked_layout
        from bake.layout_py import godot_values as gv
        from bake.layout_py import ground_records
        from bake.ways import seat_pieces
        reads_6w = {kind for src, kind in recipe.RELEASE_STEPS["6w"].reads if src == "store"}
        self.assertEqual(reads_6w, set(land_ways.BASE_INPUTS) | {"land_surface.land"})
        reads_8s = {kind for src, kind in recipe.RELEASE_STEPS["8s"].reads if src == "store"}
        self.assertEqual(reads_8s, set(seat_pieces.inputs()))
        for reads in (reads_6w, reads_8s):
            self.assertEqual(reads & set(edge_pieces.KINDS), set())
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
            land_ways.decided(tx, ways, say=lambda _m: None)
        after = copy.deepcopy(given)
        after["overlay"] = {"rooms": {"1": {"place": {"exit:up": {"at": [3.0, -2.0]}}}}}
        ingest(store, after)
        land_ways.put(store, stage_of(after))
        with store.tx() as tx:
            ways = land_ways.ways_on(tx, room_facts_fixture.world_of(after), land_layout.SampledLand(folder, after["land"]), {})
            before = dict(tx.puts)
            made = land_ways.decided(tx, ways, say=lambda _m: None)
            touched = sum(tx.puts[k] - before[k] for k in ("changed", "same", "removed"))
        self.assertEqual(made.woken, {"1", "2"})
        self.assertLessEqual(touched, 6)
        cold, cold_folder = store_of(self)
        ingest(cold, after)
        land_ways.put(cold, stage_of(after))
        with cold.tx() as tx:
            ways = land_ways.ways_on(tx, room_facts_fixture.world_of(after), land_layout.SampledLand(cold_folder, after["land"]), {})
            land_ways.decided(tx, ways, say=lambda _m: None)
        self.assertEqual(pieces(store), pieces(cold))


if __name__ == "__main__":
    unittest.main()
