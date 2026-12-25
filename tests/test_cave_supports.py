"""The support rule on made-up rows: table, record, band and hidden faces.

    python3 -m pytest tests/test_cave_supports.py
"""
import copy
import json
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.cave_shell import rooms as shell_rooms  # noqa: E402
from bake.room_rules import wall_kits  # noqa: E402
from bake.verification import way_rules  # noqa: E402
from bake.ways import shell_pieces, way_records  # noqa: E402


def room(rid, shell=True, terrain="CAVERN", west=9.5, south=9.5):
    return shell_rooms.Room(rid, "Cavern", terrain, west, south, 1.0, 1.0, 0, 0.0, "", "natural" if shell else "built", True)


def face(rid, far, direction, width=2.0, height=3.0, depth=0.6, **more):
    return dict({"room": rid, "far": far, "dir": direction, "window": {"at": [0.0, 0.0], "width": width, "height": height, "depth": depth}}, **more)


def place(rooms, framed):
    made = shell_rooms.Place("test", rooms)
    made.framed = framed
    return made


class Table(unittest.TestCase):
    def test_a_people_without_a_row_has_the_default_and_an_empty_row_has_none(self):
        from unittest import mock
        rows = {"default": {"post": "post", "beam": "cap"}, "elven": {"post": "carved", "beam": "lintel"}, "dwarven": None}
        with mock.patch.object(wall_kits, "part", lambda _name: rows):
            self.assertEqual([shell_pieces.support_pieces(people) for people in ("", "mannish", "elven", "dwarven")],
                             [{"post": "post", "beam": "cap"}, {"post": "post", "beam": "cap"}, {"post": "carved", "beam": "lintel"}, {}])
            made = shell_pieces.support_records({"k1": ("a", "1"), "k2": ("b", "2"), "k3": ("a", "3")}, {"1": "elven", "2": "dwarven"})
        self.assertEqual(made, {"k1": {"post": "carved", "beam": "lintel", "face": "a"}, "k3": {"post": "post", "beam": "cap", "face": "a"}})

    def test_every_piece_the_table_names_is_in_the_catalogue(self):
        with open(os.path.join(ROOT, "data", "props", "imported_pieces.json"), encoding="utf-8") as handle:
            known = json.load(handle)["pieces"]
        pieces = [piece for row in wall_kits.part("supports").values() if row for piece in (row["post"], row["beam"])]
        self.assertTrue(pieces)
        self.assertEqual([piece for piece in pieces if not piece or piece not in known], [])


class Record(unittest.TestCase):
    def test_one_support_a_row_and_a_stale_one_goes(self):
        doc = {"sides": {"rows": {"k1": {"faces": {"a": {}}}, "k2": {"faces": {"a": {}}, "support": {"old": 1}}}}}
        value = {"post": "timber", "beam": "cap", "face": "a"}
        way_records.set_shell_supports(doc, {"k1": value, "missing": value})
        self.assertEqual(doc["sides"]["rows"], {"k1": {"faces": {"a": {}}, "support": value}, "k2": {"faces": {"a": {}}}})

    def test_a_support_without_a_piece_or_on_no_face_is_refused(self):
        for bad in ({"post": "", "beam": "b", "face": "a"}, {"post": "p", "beam": "", "face": "a"}, {"post": "p", "face": "a"},
                    {"beam": "b", "face": "a"}, {"post": "p", "beam": "b", "face": "b"}, {"post": "p", "beam": "b"}):
            with self.assertRaises(ValueError):
                way_records.set_shell_supports({"sides": {"rows": {"k": {"faces": {"a": {}}}}}}, {"k": bad})

    def test_the_export_accepts_a_support_field_on_a_carried_row(self):
        row = {"key": "1:east|2:west", "drawer": "way_object", "kind": "open", "by": {"drawer": "WayObject"}, "frame": {"kind": "none"},
               "leaf": {"kind": "none"}, "faces": {"a": {"room": "1", "dir": "east", "window": {"at": [0.0, 0.0], "width": 2.0, "height": 3.0}}}}
        carried = copy.deepcopy(row)
        carried["support"] = {"post": "timber", "beam": "cap", "face": "a"}
        decided = {"schema": 1, "rows": {"k": row}}
        given = {"schema": 1, "rows": {"k": carried}}
        self.assertEqual(way_rules.drifted(decided, given), [])

    def test_the_framed_faces_are_one_support_a_row_and_the_hidden_stays_a_face(self):
        doc = {"sides": {"rows": {
            "unframed": {"frame": {"kind": "none"}, "leaf": {"kind": "none"}, "faces": {"a": face("1", "2", "east")}},
            "framed": {"frame": {"kind": "kit_gate"}, "leaf": {"kind": "none"},
                       "faces": {"a": face("1", "2", "east"), "b": face("2", "1", "west", width=2.4, height=3.2, depth=0.8, secret=True, covered=True)}},
            "elsewhere": {"frame": {"kind": "kit_gate"}, "leaf": {"kind": "none"}, "faces": {"a": face("9", "8", "east")}}}}}
        faces = way_records.framed_faces(doc, ["1", "2"])
        self.assertEqual([item[0] for item in faces], ["framed", "framed"])
        self.assertEqual([item[2] for item in faces], ["a", "b"])


class Band(unittest.TestCase):
    def test_both_shell_rooms_give_one_support(self):
        rooms = {"1": room("1"), "2": room("2", west=10.5)}
        row = {"drawer": "way_object", "frame": {"kind": "kit_gate"}, "leaf": {"kind": "none"}, "faces": {}}
        framed = [("k", row, "a", face("1", "2", "east", width=2.7, height=3.4, depth=1.2)),
                  ("k", row, "b", face("2", "1", "west", width=2.2, height=3.0, depth=1.0))]
        found = shell_rooms.supports_of(place(rooms, framed))
        self.assertEqual(list(found), ["k"])
        self.assertEqual(found["k"], ("a", "1"))

    def test_a_face_nothing_is_drawn_on_leaves_the_support_to_the_other(self):
        rooms = {"1": room("1"), "2": room("2", west=10.5)}
        row = {"drawer": "way_object", "frame": {"kind": "kit_gate"}, "leaf": {"kind": "none"}, "faces": {}}
        framed = [("k", row, "a", face("1", "2", "east", falls=True)), ("k", row, "b", face("2", "1", "west"))]
        self.assertEqual(shell_rooms.supports_of(place(rooms, framed)), {"k": ("b", "2")})

    def test_a_built_covered_room_across_draws_its_own_frame_and_gets_no_support(self):
        rooms = {"1": room("1"), "2": room("2", shell=False, west=10.5)}
        row = {"drawer": "way_object", "frame": {"kind": "kit_gate"}, "leaf": {"kind": "none"}, "faces": {}}
        framed = [("k", row, "a", face("1", "2", "east"))]
        self.assertEqual(shell_rooms.supports_of(place(rooms, framed)), {})

    def test_open_sky_and_out_ends_close_the_band_and_get_a_support(self):
        row = {"drawer": "way_object", "frame": {"kind": "kit_gate"}, "leaf": {"kind": "none"}, "faces": {}}
        open_rooms = {"1": room("1"), "2": room("2", shell=False, terrain="FIELD", west=10.5)}
        self.assertIn("k", shell_rooms.supports_of(place(open_rooms, [("k", row, "a", face("1", "2", "east"))])))
        out_rooms = {"1": room("1")}
        self.assertIn("k", shell_rooms.supports_of(place(out_rooms, [("k", row, "a", face("1", "", "east"))])))

    def test_an_unframed_opening_and_a_model_frame_get_no_support(self):
        rooms = {"1": room("1"), "2": room("2", west=10.5)}
        unframed = {"drawer": "way_object", "frame": {"kind": "none"}, "leaf": {"kind": "none"}, "faces": {}}
        doc = {"sides": {"rows": {"k": dict(unframed, faces={"a": face("1", "2", "east")})}}}
        self.assertEqual(way_records.framed_faces(doc, ["1", "2"]), [])
        model = {"drawer": "model:space:hut", "frame": {"kind": "kit_gate"}, "leaf": {"kind": "none"}, "faces": {}}
        self.assertEqual(shell_rooms.supports_of(place(rooms, [("k", model, "a", face("1", "2", "east"))])), {})

    def test_a_hidden_framed_opening_still_records_a_support_for_the_game_to_hide(self):
        rooms = {"1": room("1"), "2": room("2", west=10.5)}
        row = {"drawer": "way_object", "frame": {"kind": "kit_gate"}, "leaf": {"kind": "none"}, "faces": {}}
        framed = [("k", row, "a", face("1", "2", "east", secret=True, covered=True))]
        self.assertIn("k", shell_rooms.supports_of(place(rooms, framed)))


class Pieces(unittest.TestCase):
    def test_the_shell_pieces_carry_supports_and_lay_writes_them(self):
        support = {"post": "timber", "beam": "cap", "face": "a"}
        made = shell_pieces.pieces({}, {}, {}, {"k": support})
        self.assertEqual(made[shell_pieces.SUPPORT], {"k": support})

        class Tx:
            def all(self, kind):
                return {"k": support} if kind == shell_pieces.SUPPORT else {}

        doc = {"ends": {}, "sides": {"rows": {"k": {"faces": {"a": {}}}}}}
        shell_pieces.lay(doc, Tx())
        self.assertEqual(doc["sides"]["rows"]["k"]["support"], support)


if __name__ == "__main__":
    unittest.main()
