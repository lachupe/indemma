from __future__ import annotations

import tempfile
import unittest
from pathlib import Path
from types import SimpleNamespace
from unittest.mock import patch

from bake.ground_owners import portal_export as owners
from bake.layout import baked_layout as baked, portal_export
from bake.shared.store import Store
from bake.ways import way_pieces, way_trace


class PortalQueue(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.store = Store(str(Path(folder.name) / "pieces.sqlite"))
        self.addCleanup(self.store.close)

    def test_cells_and_way_readers_are_indexed_and_removed_without_testing_other_rooms(self):
        with self.store.tx() as tx:
            for room, tokens, cells in (("2", ["end:1"], []), ("3", [], ["cell_rooms:f|1,2,3"]), ("4", [], ["cell_rooms:g|1,2,3"])):
                tx.put(way_pieces.READS, room, dict(read=tokens, checked=dict.fromkeys(cells, "old")), way_pieces.BY)
            tx.refresh_index(way_pieces.READS, way_trace.dependencies)
        catalogue = SimpleNamespace(keys={"2": "k2", "3": "k3", "4": "k4"})
        def selected():
            tx = self.store.reader()
            with patch.object(tx, "all", side_effect=AssertionError):
                return way_trace.woken(tx, catalogue, None, {}, baked.LAND, {"seen": tx.seq_now()}, False, {"cell_rooms:f|1,2,3"})
        self.assertEqual(selected(), {"3"})
        with self.store.tx() as tx:
            self.assertEqual(set(tx.readers(way_pieces.READS, ("end:1",))), {"2"})
            tx.remove(way_pieces.READS, "3", way_pieces.BY)
            tx.refresh_index(way_pieces.READS, way_trace.dependencies)
        self.assertEqual(selected(), set())

    def test_portal_faces_do_not_depend_on_the_static_side_encoder(self):
        from bake.shared import code_ran
        from bake.side_pieces import side_portals
        edge = dict(a="first", b="second", dir_a="east", dir_b="west", kind="drawn", one_way=True, exit_a=True)
        with code_ran.Run("split", callers=False) as run:
            for x in (1, 3):
                rows = {"first": [0, 0, 1, 1], "second": [x, 0, 1, 1]}
                for check in side_portals.long_lone, side_portals.far_jump:
                    self.assertEqual(check(edge, {}, rows), x == 3)
        self.assertIn("bake/inputs/rect_points.py", run.code())
        self.assertIn("bake/side_pieces/frame_rect.py", run.code())
        self.assertNotIn("bake/side_pieces/side_frames.py", run.code())

    def test_repeated_edits_keep_one_copy_of_each_distinct_file_read(self):
        from bake import step_folders
        a, b = ["f", "source", "a"], ["f", "source", "b"]
        held = dict(reads=[a, a, b], data={}, code={}, transformers=[])
        for _ in range(3):
            record = dict(reads=[a], data={}, code={}, transformers=[])
            step_folders._include_previous(record, held)
            self.assertEqual(record["reads"], [a, b])
            held = record

    def test_export_replaces_placement_and_keeps_final_room_rows(self):
        def cells(*positions):
            return {"#": "d", "k": list(positions), "v": [[str(i + 1)] for i in range(len(positions))]}

        frame = {"layout/frames/frame_of": "p"}
        rows = {"room_rows/rooms": {"k": 31}}
        position = "layout/places/local"
        pose = {"layout/frames/chain": [0.25], "layout/frames/spaces": {"scale": 0.25}}
        with self.store.tx() as tx:
            tx.put(baked.ROOM, "1", {**frame, **rows, position: [1, 2, 1]}, baked.WRITER)
            tx.put(baked.SPACE, "p", {portal_export.CELLS: cells([1, 2, 1]), "room_rows/feet": {}}, baked.WRITER)
            tx.put(portal_export.ROOM, "1", frame, baked.WRITER)
            tx.put(portal_export.SPACE, "p", {**pose, portal_export.CELLS: cells([2, 2, 1])}, baked.WRITER)
        room, space = portal_export.pieces(self.store.reader(), "1", "p")
        self.assertEqual(room, {**frame, **rows})
        self.assertIn("room_rows/feet", space)
        self.assertEqual({k: space[k] for k in pose}, pose)
        self.assertEqual(baked.plain(space[portal_export.CELLS]), {(2, 2, 1): ["1"]})
        with self.store.tx() as tx:
            tx.put(portal_export.SPACE, "p", {portal_export.CELLS: cells([2, 2, 1], [3, 2, 1])}, baked.WRITER)
        self.assertIsNone(portal_export.pieces(self.store.reader(), "1", "p"))

    def test_ground_way_can_disappear_or_change_at_either_end(self):
        from bake.layout_rooms import solve
        from bake.ways import ground_asks
        encode = baked.Encoder().value
        views = {"1": {"steps": {"up": {}}}, "2": {"steps": {"down": {}}}, "3": {"steps": {"west": {}}}}
        with self.store.tx() as tx:
            tx.put(baked.GROUND, "1", {"gw": encode({"up": 0}), "f": 2.0}, baked.WRITER)
            tx.put(baked.GROUND, "2", {"f": 1.0}, baked.WRITER)
        with patch.object(solve, "rule_catalogue"), patch.object(portal_export.land_layout.LandLayout, "of_state"), \
                patch.object(ground_asks.GroundAsks, "way_sides", side_effect=[{}, {"down": 2}]):
            changes = portal_export.grounds(self.store.reader(), SimpleNamespace(layout=None), views, "")
        self.assertEqual(changes, {"1": {"f": 2.0}, "2": {"f": 1.0, "gw": encode({"down": 2})}})

    def test_only_a_whole_uncontested_floor_can_be_translated(self):
        cells = {"1,2": [[0.5, 1.5, 1.5, 2.5, [["room:1", "seen:1"], ["surround", ""]]]]}
        record = {"frames": {"p": {"base": "surround", "storeys": {"1": cells}}}}
        change = {"frame": "p", "room": "1", "cell": [2, 2, 1]}
        self.assertTrue(owners.translated(record, change))
        self.assertEqual(cells["2,2"][0][:4], [1.5, 1.5, 2.5, 2.5])
        cells["2,2"][0][-1].insert(0, ["room:2", "seen:2"])
        self.assertFalse(owners.translated(record, change))
