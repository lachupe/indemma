"""The seat on the final land (release step 8s, bake/ways/seat_pieces.py): the ground ends are decided again in Python on the final land's
layout, only they are seated, and every end's heights are reckoned over the records through the cave shell with the seated ends laid in.

    python3 -m unittest tests.test_way_seat
"""
import os
import sys
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.ways import seat_pieces, way_heights  # noqa: E402


class Catalogue:
    def __init__(self, ids):
        self.keys = ids


class World:
    def __init__(self, ids):
        self.catalogue = Catalogue(ids)


class Ways:
    def __init__(self, records):
        self._records = records
        self.w = World(list(records))
        self.laid = "final land"

    def records(self, rid):
        return self._records[rid]

    def far(self, rid, direction):
        return ""


def end(way, ground=False, **more):
    return dict({"way": way, "ground": ground}, **more)


class Seat(unittest.TestCase):
    def seated(self, records, shell_ends):
        held = {}

        def heights(laid, rooms, far, ends):
            held.update(laid=laid, rooms=rooms, ends=ends)
            return {"heights": True}
        with mock.patch.object(way_heights, "of_records", heights):
            out = seat_pieces.seated_of(Ways(records), {"ends": shell_ends})
        return out, held

    def test_only_the_ground_ends_are_seated(self):
        out, _held = self.seated({"1": {"up": end("ledge", True, at=[1.0, 0.0]), "down": end("hole")}, "2": {"down": end("ladder")}},
                                 {"1": {"up": end("ledge", True, at=[0.0, 0.0]), "down": end("hole", shell_cut=True)}, "2": {"down": end("ladder")}})
        self.assertEqual(out["ends"], {"1": {"up": end("ledge", True, at=[1.0, 0.0])}})

    def test_the_heights_are_reckoned_over_the_shells_records_with_the_seated_ends_laid_in(self):
        out, held = self.seated({"1": {"up": end("ledge", True, at=[1.0, 0.0]), "down": end("hole")}, "2": {"down": end("ladder")},
                                 "3": {"up": end("path", True)}},
                                {"1": {"up": end("ledge", True, at=[0.0, 0.0]), "down": end("hole", shell_cut=True)}, "2": {"down": end("ladder")}})
        self.assertEqual(out["heights"], {"heights": True})
        self.assertEqual(held["laid"], "final land")
        self.assertEqual(held["rooms"], {"1", "2", "3"})
        self.assertEqual(held["ends"], {"1": {"up": end("ledge", True, at=[1.0, 0.0]), "down": end("hole", shell_cut=True)},
                                        "2": {"down": end("ladder")}, "3": {"up": end("path", True)}})

    def test_the_shells_records_are_not_changed(self):
        shell = {"1": {"up": end("ledge", True, at=[0.0, 0.0])}}
        self.seated({"1": {"up": end("ledge", True, at=[1.0, 0.0])}}, shell)
        self.assertEqual(shell, {"1": {"up": end("ledge", True, at=[0.0, 0.0])}})


if __name__ == "__main__":
    unittest.main()
