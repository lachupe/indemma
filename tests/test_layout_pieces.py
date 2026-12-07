"""The layout step's pieces (bake/transform_layout_rooms.py) on a made-up layout: a room's facts are its own piece, a frame's space
record is its own piece, and what holds for the whole map is the one `meta` piece, so a change of one frame moves one piece.

    python3 -m unittest tests.test_layout_pieces
"""
import copy
import os
import shutil
import sys
import tempfile
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT, os.path.join(ROOT, "tools")]
from bake import transform, transform_layout_rooms as T  # noqa: E402
from bake.store import Store  # noqa: E402
from tests import step_codes  # noqa: E402
from tests.test_room_facts import BASE, QUIET, write_map, write_project  # noqa: E402


def made_for(catalogue_ids):
    return {"schema": T.SCHEMA, "paths_drawn": True, "has_elevation": False,
            "rooms": {str(i): {"frame": "space:inn" if i == 9 else "", "floor": 0.0} for i in catalogue_ids},
            "spaces": {"space:inn": {"display": "miniature", "members": ["9"]}, "space:mine": {"display": "portal", "members": []}}}


class Pieces(unittest.TestCase):
    def test_a_space_is_its_own_piece_and_the_meta_piece_holds_none(self):
        made = made_for([1, 9])
        out = T.pieces(made, {"1": "k1", "9": "k9"})
        self.assertEqual(out[(T.SPACE, "space:inn")], made["spaces"]["space:inn"])
        self.assertEqual(out[(T.SPACE, "space:mine")], made["spaces"]["space:mine"])
        self.assertEqual(set(out[(T.OUTPUT, T.META)]), {"paths_drawn", "has_elevation"})
        self.assertEqual(sorted(k for k in out if k[0] == T.OUTPUT), [(T.OUTPUT, "k1"), (T.OUTPUT, "k9"), (T.OUTPUT, T.META)])

    def test_every_piece_has_a_call_that_makes_it(self):
        out = T.pieces(made_for([1, 9]), {"1": "k1", "9": "k9"})
        for (kind, key), value in out.items():
            calls = T.makers(kind, key, value)
            self.assertEqual(len(calls), 1)
            self.assertIn(calls[0], {"k1", "k9", T.META})

    def test_a_room_key_spelled_as_a_space_is_no_call_of_that_space(self):
        made = made_for([1])
        made["spaces"] = {"k1": {"display": "portal"}}
        with mock.patch.object(T, "produce", return_value=made):
            T.RUN.update(map="unused")
            got = mock.Mock(keys={1: "k1"})
            self.assertEqual(set(T.compute({"k1"}, None, got)), {(T.OUTPUT, "k1")})
            self.assertEqual(set(T.compute({T.META}, None, got)), {(T.OUTPUT, T.META), (T.SPACE, "k1")})


class Runs(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.mkdtemp(prefix="layout_pieces_")
        write_map(os.path.join(self.tmp, "map"), BASE)
        write_project(os.path.join(self.tmp, "project"))
        self.store = Store(os.path.join(self.tmp, "store.db"))
        T.RUN.update(map=os.path.join(self.tmp, "map"))
        self.code = step_codes.codes({T.NAME: "code"})
        self.code.start()

    def tearDown(self):
        self.code.stop()
        self.store.close()
        shutil.rmtree(self.tmp, ignore_errors=True)

    def run_with(self, made):
        with mock.patch.object(T, "produce", return_value=copy.deepcopy(made)), mock.patch.object(T, "SKIPPABLE", False):
            return transform.run(T, self.store, T.RUN["map"], os.path.join(self.tmp, "out"), os.path.join(self.tmp, "project/data/world/readings"),
                                 os.path.join(self.tmp, "project"), say=QUIET)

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


if __name__ == "__main__":
    unittest.main()
