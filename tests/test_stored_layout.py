"""Store-backed layout queries agree with a fully materialised layout, including what each query depends on."""
import os
import tempfile
import unittest
from types import SimpleNamespace
from unittest import mock

from bake.inputs import input_view
from bake.room_rules.room_facts import reads
from bake.room_rules.room_facts.layout import Layout
from bake.room_rules.room_facts.stored_layout import KIND, StoredLayout
from bake.shared.store import Store


class LayoutReads(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.store = Store(os.path.join(tmp.name, "pieces.sqlite"))
        self.addCleanup(self.store.close)
        self.rooms = {"1": {"frame": "court", "space": "hall", "family": "house"},
                      "2": {"frame": "court", "space": "court", "family": "space"},
                      "3": {"frame": "", "space": "", "family": ""},
                      "4": {"frame": "hall", "space": "hall", "family": "house"}}
        keys = {rid: "k" + rid for rid in self.rooms}
        self.catalogue = SimpleNamespace(keys=keys, ids={k: rid for rid, k in keys.items()})
        with self.store.tx() as tx:
            tx.put(KIND, "meta", {"schema": 1}, "layout_rooms")
            for rid, view in self.rooms.items():
                tx.put(KIND, keys[rid], view, "layout_rooms")
            tx.refresh_index(KIND, input_view.spaces_of)

    def test_same_queries_and_traces_after_index_upgrade(self):
        queries = (lambda l: l.of("2"), lambda l: l.of("absent"), lambda l: "1" in l.rooms, lambda l: "absent" in l.rooms,
                   lambda l: l.space_rooms(""), lambda l: l.frame_rooms(""), lambda l: l.family_of("hall"),
                   lambda l: l.space_rooms("hall"), lambda l: l.frame_rooms("court"), lambda l: l.frames())
        with self.store.tx() as tx:
            held = StoredLayout(tx, self.catalogue, {})
            full = Layout(self.rooms)
            for query in queries:
                self.assertEqual(reads.apart(lambda: query(held)), reads.apart(lambda: query(full)))

    def test_move_and_remove_update_both_memberships(self):
        with self.store.tx() as tx:
            self.assertEqual(StoredLayout(tx, self.catalogue, {}).frame_rooms("court"), ["1", "2"])
        with self.store.tx() as tx:
            tx.put(KIND, "k1", {"frame": "hall", "space": "hall"}, "layout_rooms")
            tx.remove(KIND, "k2", "layout_rooms")
            held = StoredLayout(tx, self.catalogue, {})
            self.assertEqual(held.frame_rooms("court"), [])
            self.assertEqual(held.space_rooms("court"), [])
            self.assertEqual(held.frame_rooms("hall"), ["1", "4"])
            self.assertNotIn("2", held.rooms)

    def test_one_request_fetches_only_one_view(self):
        with self.store.tx() as tx:
            held = StoredLayout(tx, self.catalogue, {})
            with mock.patch.object(tx, "all", side_effect=AssertionError), mock.patch.object(tx, "keys", side_effect=AssertionError), \
                    mock.patch.object(tx, "get", wraps=tx.get) as read:
                self.assertEqual(held.frame_rooms("court"), ["1", "2"])
                self.assertEqual(held.space_of("1"), "hall")
                self.assertEqual(held.frame_of("1"), "court")
                read.assert_called_once_with(KIND, "k1")
