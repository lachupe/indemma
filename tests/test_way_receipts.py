"""Every way line of the hand layers has one receipt, read from the finished records (bake/ways/way_receipts.py, FIX.1297).

Rules on made-up records, not map state: `taken` where the record carries the line, `moved` with what stands, `waiting` where the line applies
to nothing; a ground way is judged by its piece and its own chosen_by, whatever that word is, from both ends; a second run over the same
records gives the same book, and the receipts of the stages before stay in the file.

    python3 -m unittest tests.test_way_receipts
"""
import json
import os
import tempfile
import unittest
from unittest import mock

from bake.inputs import hand_receipts as hr
from bake.layout import baked_layout
from bake.layout_py import godot_values as gv
from bake.shared.store import Store
from bake.ways import way_encode
from bake.ways import way_receipts as wr

HAND, READ = "layout_hand.json", "readings.json"


def end(way="stairs", origin="words", arrow=False, **ground):
    place = {"way": way, "way_origin": origin, "at": (0.0, 0.0), "facing": 0.0}
    if arrow:
        place["facing_way"] = "arrow"
    if ground:
        place["ground_way"] = ground
    return {"place": way_encode.gd_native(place), "way": way, "at": [0.0, 0.0], "facing": 0.0, "arrow": arrow, "ground": bool(ground)}


def room(rid, look=None, exits=None, **more):
    return dict({"id": rid, "look": look or {}, "exits": exits or {}, "floor_terrain": "FIELD", "aloft": False}, **more)


def road(style):
    return {"road": {"classification": "road", "style": style, "width": 1.0}}


def path(start, cells, offset=0.5):
    return {"from": start, "cells": cells, "crossings": [{"offset": offset}]}


def told(field, value, record, ends=None, paths=None):
    layers = {HAND: {"rooms": {"mume:a": {field: value}}}}
    book = wr.note_lines(hr.new_book(), layers, {"mume:a": record} if record else {}, {record["id"]: ends or {}} if record else {}, paths or {})
    rows = hr.receipts(book)
    assert len(rows) == 1, rows
    assert (rows[0]["file"], rows[0]["row"], rows[0]["field"]) == (HAND, "mume:a", field)
    return rows[0]["verdict"], rows[0]["why"]


class Ways(unittest.TestCase):

    def test_a_way_over_the_ground_is_taken_from_both_ends(self):
        for arrow in (False, True):
            ends = {"up": end("ladder", "hand", arrow, piece="ladder", chosen_by="hand")}
            self.assertEqual(told("ways", {"up": "climb"}, room("1"), ends)[0], "taken")

    def test_another_piece_is_moved_with_the_records_own_reason(self):
        for reason in ("any reason", "another reason"):
            for arrow in (False, True):
                verdict, why = told("ways", {"down": "ledge"}, room("1"),
                                    {"down": end("ladder", "hand", arrow, piece="ladder", chosen_by=reason)})
                self.assertEqual(verdict, "moved")
                self.assertIn(reason, why)

    def test_the_hands_piece_replaced_by_a_deck_flight_is_moved(self):
        self.assertEqual(told("ways", {"up": "ladder"}, room("1"), {"up": end("stairs", "hand", piece="steps", chosen_by="hand")})[0], "moved")

    def test_a_piece_with_no_reason_is_judged_by_what_stands(self):
        self.assertEqual(told("ways", {"up": "rope"}, room("1"), {"up": end("rope", "hand", piece="rope")})[0], "taken")
        self.assertEqual(told("ways", {"up": "ladder"}, room("1"), {"up": end("rope", "hand", piece="rope")})[0], "moved")

    def test_a_way_inside_is_judged_by_its_kind(self):
        self.assertEqual(told("ways", {"up": "stairs"}, room("1"), {"up": end("stairs", "hand")})[0], "taken")
        self.assertEqual(told("ways", {"up": "stairs"}, room("1"), {"up": end("stairs", "words")})[0], "moved")
        self.assertEqual(told("ways", {"up": "stairs"}, room("1"), {})[0], "moved")

    def test_one_side_that_does_not_hold_gives_the_line_its_verdict(self):
        verdict, why = told("ways", {"down": "ladder", "up": "ladder"}, room("1"), {"down": end("ladder", "hand"), "up": end("slope", "words")})
        self.assertEqual(verdict, "moved")
        self.assertIn("up", why)


STAIR_LINE = {"up": "some_stair"}


class WayModels(unittest.TestCase):
    def test_taken_moved(self):
        carries = room("1", {"way_models": STAIR_LINE})
        self.assertEqual(told("way_models", STAIR_LINE, carries, {"up": end()})[0], "taken")
        self.assertEqual(told("way_models", STAIR_LINE, carries, {"up": end(arrow=True, piece="model", model="some_stair")})[0], "taken")
        self.assertEqual(told("way_models", STAIR_LINE, carries, {"up": end(arrow=True)})[0], "moved")
        self.assertEqual(told("way_models", STAIR_LINE, carries, {})[0], "moved")
        self.assertEqual(told("way_models", STAIR_LINE, room("1", {"way_models": {"up": "other"}}), {"up": end()})[0], "moved")


PATH_CELLS = [[1, 0], [2, 0]]


class Paths(unittest.TestCase):
    def test_cells(self):
        line = {"east": PATH_CELLS}
        self.assertEqual(told("path_course", line, room("1"), paths={"1|east": path("1", PATH_CELLS)})[0], "taken")
        self.assertEqual(told("path_course", line, room("1"), paths={"1|east": path("2", PATH_CELLS[::-1])})[0], "taken")
        self.assertEqual(told("path_course", line, room("1"), paths={"1|east": path("1", [[1, 1]])})[0], "moved")
        self.assertEqual(told("path_course", line, room("1"))[0], "waiting")

    def test_straight(self):
        self.assertEqual(told("path_course", {"east": "straight"}, room("1"), paths={"1|east": path("1", [], 0.0)})[0], "taken")
        self.assertEqual(told("path_course", {"east": "straight"}, room("1"), paths={"1|east": path("1", [], 0.4)})[0], "moved")


class Roads(unittest.TestCase):

    def test_trodden(self):
        self.assertEqual(told("trodden", {"east": "trail"}, room("1", exits={"east": road("trail")}))[0], "taken")
        self.assertEqual(told("trodden", {"east": "trail"}, room("1", exits={"east": road("paved")}))[0], "moved")
        self.assertEqual(told("trodden", {"east": "trail"}, room("1", exits={"east": {"road": {}}}))[0], "waiting")
        self.assertEqual(told("trodden", {"east": "trail"}, room("1"))[0], "waiting")

    def test_road_style(self):
        self.assertEqual(told("road_style", "paved", room("1", exits={"east": road("paved"), "west": {"road": {}}}))[0], "taken")
        self.assertEqual(told("road_style", "paved", room("1", exits={"east": road("dirt")}))[0], "moved")
        self.assertEqual(told("road_style", "paved", room("1", exits={"east": {"road": {}}})), ("waiting", wr.NO_ROAD))

    def test_a_trodden_side_keeps_its_own_style(self):
        exits = {"east": road("trail"), "west": road("paved")}
        self.assertEqual(told("road_style", "paved", room("1", {"trodden": {"east": "trail"}}, exits))[0], "taken")
        self.assertEqual(told("road_style", "paved", room("1", {"trodden": {"east": "trail"}}, {"east": road("trail")}))[0], "waiting")


class Rooms(unittest.TestCase):

    def test_streets(self):
        self.assertEqual(told("streets", "gravel", room("1", {"street_floor": "gravel"}, floor_terrain="CITY"))[0], "taken")
        self.assertEqual(told("streets", "paved", room("1", floor_terrain="CITY"))[0], "taken")
        self.assertEqual(told("streets", "gravel", room("1", {"street_floor": "earth"}, floor_terrain="CITY"))[0], "moved")
        self.assertEqual(told("streets", "gravel", room("1", floor_terrain="CITY"))[0], "moved")
        self.assertEqual(told("streets", "gravel", room("1"))[0], "waiting")

    def test_up_a_tree(self):
        for asked in (True, False):
            self.assertEqual(told("up_a_tree", asked, room("1", aloft=asked))[0], "taken")
            self.assertEqual(told("up_a_tree", asked, room("1", aloft=not asked))[0], "moved")

    def test_a_room_the_map_has_not_waits(self):
        for field, value in (("ways", {"up": "stairs"}), ("road_style", "paved")):
            verdict, why = told(field, value, None)
            self.assertEqual(verdict, "waiting")
            self.assertIn("mume:a", why)


class TheBook(unittest.TestCase):

    def test_the_table_names_these_receipts_and_no_other(self):
        self.assertEqual(sorted(wr.FIELDS), sorted(f for f, (_kind, by) in hr.ROOM_FIELD_ANSWERS.items() if by == hr.WAY_RECEIPTS))

    def test_a_path_is_read_from_the_seats_stored_layout(self):
        crossing = gv.GodotObject("", {"cell": gv.Vector2i(0, 0), "side": 1, "offset": 0.0})
        record = gv.GodotObject("PathRecord", {"from": "1", "to": "2", "dir": "east", "cells": [gv.Vector2i(1, 0), gv.Vector2i(2, 0)],
                                               "crossings": [crossing]})
        encoder = baked_layout.Encoder()
        with tempfile.TemporaryDirectory() as folder:
            store = Store(os.path.join(folder, "pieces.sqlite"))
            self.addCleanup(store.close)
            with store.tx() as tx:
                tx.put(wr.SEAT_FIELD, wr.PATHS, encoder.field("paths", {"1|east": record, "2|west": record}, None), "test")
            paths = wr.paths_of(store.reader())
        self.assertEqual(encoder.refused, [])
        self.assertEqual(told("path_course", {"east": [[1, 0], [2, 0]]}, room("1"), paths=paths)[0], "taken")
        self.assertEqual(told("path_course", {"west": [[2, 0], [1, 0]]}, room("2"), paths=paths)[0], "taken")
        self.assertEqual(told("path_course", {"east": "straight"}, room("1"), paths=paths)[0], "taken")

    def test_the_file_keeps_the_stages_before_and_a_second_run_gives_the_same_book(self):
        layers = {HAND: {"rooms": {"mume:a": {"ways": {"up": "stairs"}, "road_style": "paved"}, "mm:2": {"trodden": {"east": "trail"}}}},
                  READ: {"rooms": {"mume:a": {"ways": {"up": "stairs"}}, "mume:gone": {"streets": "sand"}}}}
        with tempfile.TemporaryDirectory() as folder:
            store = Store(os.path.join(folder, "pieces.sqlite"))
            self.addCleanup(store.close)
            with store.tx() as tx:
                tx.put(wr.ROOM_FACT, "mume:a", room("1", exits={"east": road("paved")}), "test")
                tx.put(wr.ROOM_FACT, "mume:b", room("2", exits={"east": road("trail")}), "test")
                encoder = baked_layout.Encoder()
                tx.put(wr.SEAT_FIELD, wr.PATHS, encoder.field("paths", {}, None), "test")
            ends = {"1": {"up": end("stairs", "hand")}}
            source, first, second = (os.path.join(folder, name) for name in ("in", "one", "two"))
            for each in (source, first, second):
                os.makedirs(each)
            before = hr.new_book()
            hr.note(before, "f", "r", "elevation", "moved", "by 0.3")
            hr.write(source, before)
            with mock.patch.object(hr, "room_layers", return_value=layers):
                wr.carry(store.reader(), ends, source, first)
                wr.carry(store.reader(), ends, first, second)
            book = hr.read(first)
            self.assertEqual(book, hr.read(second))
            self.assertEqual({(r["file"], r["row"], r["field"]): r["verdict"] for r in hr.receipts(book)}, {
                ("f", "r", "elevation"): "moved", (HAND, "mume:a", "ways"): "taken", (HAND, "mume:a", "road_style"): "taken",
                (HAND, "mm:2", "trodden"): "taken", (READ, "mume:a", "ways"): "taken", (READ, "mume:gone", "streets"): "waiting"})
            with open(os.path.join(first, hr.FILE), encoding="utf-8") as handle:
                self.assertEqual(len(json.load(handle)["receipts"]), len(book))


if __name__ == "__main__":
    unittest.main()
