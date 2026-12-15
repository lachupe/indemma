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

    def test_export_replaces_placement_and_keeps_final_room_rows(self):
        def cells(*positions):
            return {"#": "d", "k": list(positions), "v": [[str(i + 1)] for i in range(len(positions))]}

        frame = {"layout/frames/frame_of": "p"}
        rows = {"room_rows/rooms": {"k": 31}}
        position = "layout/places/local"
        with self.store.tx() as tx:
            tx.put(baked.ROOM, "1", {**frame, **rows, position: [1, 2, 1]}, baked.WRITER)
            tx.put(baked.SPACE, "p", {portal_export.CELLS: cells([1, 2, 1]), "room_rows/feet": {}}, baked.WRITER)
            tx.put(portal_export.ROOM, "1", frame, baked.WRITER)
            tx.put(portal_export.SPACE, "p", {portal_export.CELLS: cells([2, 2, 1])}, baked.WRITER)
        room, space = portal_export.pieces(self.store.reader(), "1", "p")
        self.assertEqual(room, {**frame, **rows})
        self.assertIn("room_rows/feet", space)
        self.assertEqual(baked.plain(space[portal_export.CELLS]), {(2, 2, 1): ["1"]})
        with self.store.tx() as tx:
            tx.put(portal_export.SPACE, "p", {portal_export.CELLS: cells([2, 2, 1], [3, 2, 1])}, baked.WRITER)
        self.assertIsNone(portal_export.pieces(self.store.reader(), "1", "p"))

    def test_only_a_whole_uncontested_floor_can_be_translated(self):
        cells = {"1,2": [[0.5, 1.5, 1.5, 2.5, [["room:1", "seen:1"], ["surround", ""]]]]}
        record = {"frames": {"p": {"base": "surround", "storeys": {"1": cells}}}}
        change = {"frame": "p", "room": "1", "cell": [2, 2, 1]}
        self.assertTrue(owners.translated(record, change))
        self.assertEqual(cells["2,2"][0][:4], [1.5, 1.5, 2.5, 2.5])
        cells["2,2"][0][-1].insert(0, ["room:2", "seen:2"])
        self.assertFalse(owners.translated(record, change))
