"""The room rows' rules in the layout port (bake/layout_py/ground_model.py, road_offsets.py): the road offsets and path offset bytes
of tests/fixtures/parity/road_offsets.json, which RoadOffsets and GroundModel give too (tests/road_offsets_parity_smoke.gd), and the
rooms behind a secret way. Made-up rooms, no map."""
import json
import os
import sys
import types
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.layout_py import ground_model, road_offsets  # noqa: E402
from bake.layout_py.godot_values import Rect2, Vector2  # noqa: E402

FIXTURE = os.path.join(ROOT, "tests", "fixtures", "parity", "road_offsets.json")


def read_fixture():
    with open(FIXTURE, encoding="utf-8") as handle:
        return json.load(handle)


def snapshot(row):
    sides = [{"next": side["next"], "targets": side["targets"], "secret": side["secret"], "back": bytes(side["back"]),
              "crossing": [None if at is None else Vector2(*at) for at in side["crossing"]]} for side in row["sides"]]
    return {"id": "1", "rect": Rect2(*map(float, row["rect"])), "dims": Vector2(*map(float, row["dims"])), "sides": sides, "near": []}


def way(*targets, secret=False):
    entry = {"flags": ["EXIT"], "outgoing": list(targets)}
    if secret:
        entry["flags"].append("DOOR")
        entry["door_flags"] = ["HIDDEN"]
    return entry


def rooms(ways):
    return {rid: {"exits": exits} for rid, exits in ways.items()}


class RoadOffsetsParity(unittest.TestCase):
    def test_the_offsets(self):
        for row in read_fixture()["offsets"]:
            with self.subTest(row["name"]):
                self.assertEqual(list(road_offsets.offsets(snapshot(row), row["enabled"], row["secrets"])), row["bytes"])

    def test_the_path_bytes(self):
        for row in read_fixture()["path_bytes"]:
            with self.subTest(row=row):
                self.assertEqual(ground_model.path_offset_byte(row["side"], row["offset"], row["width"]), row["byte"])


class RoadOffsetRules(unittest.TestCase):
    def test_a_side_with_no_partner_keeps_its_middle(self):
        lone = {"next": [], "targets": [], "secret": False, "back": b"", "crossing": []}
        facts = {"id": "1", "rect": Rect2(3.5, 2.5, 1.0, 1.0), "dims": Vector2(1.0, 1.0), "sides": [lone] * 4, "near": []}
        self.assertEqual(road_offsets.offsets(facts), road_offsets.zero())

    def test_a_path_byte_stays_inside_the_cell_and_mirrors_across(self):
        width = 1.6
        far = ground_model.path_offset_byte(1, 10.0, width)
        self.assertEqual(far, ground_model.path_offset_byte(1, 0.5, width))
        self.assertLess(far, 255)
        for offset in (0.05, 0.2, 0.4):
            north = ground_model.path_offset_byte(1, offset, width) - road_offsets.OFFSET_ZERO
            west = ground_model.path_offset_byte(0, offset, width) - road_offsets.OFFSET_ZERO
            self.assertEqual(north, -west)


class BehindRooms(unittest.TestCase):
    def test_the_smaller_part_past_a_secret_way_is_behind(self):
        found = ground_model.behind_rooms(rooms({
            "1": {"east": way("2")}, "2": {"west": way("1"), "east": way("3", secret=True)}, "3": {"west": way("2", secret=True)}}))
        self.assertEqual(found, {"3": True})

    def test_equal_parts_keep_the_one_whose_first_room_sorts_first(self):
        found = ground_model.behind_rooms(rooms({"a": {"east": way("b", secret=True)}, "b": {"west": way("a", secret=True)}}))
        self.assertEqual(found, {"b": True})

    def test_a_part_reached_by_an_open_way_is_never_behind(self):
        found = ground_model.behind_rooms(rooms({
            "1": {"east": way("2", secret=True), "north": way("2")}, "2": {"west": way("1", secret=True)}}))
        self.assertEqual(found, {})

    def test_secret_sides_are_one_bit_a_side(self):
        catalogue = type("Catalogue", (), {"rooms": rooms({"1": {"west": way("2", secret=True), "south": way("3", secret=True),
                                                                  "north": way("4")}})})
        self.assertEqual(ground_model.secret_sides(catalogue, "1"), 0b1001)


def watch_layout(case):
    return types.SimpleNamespace(
        doors=types.SimpleNamespace(front_ways={space["id"]: space["front"] for space in case["spaces"] if space["front"]}),
        frames=types.SimpleNamespace(spaces={space["id"]: {"members": space["members"]} for space in case["spaces"]}, groups={}))


class Watchers(unittest.TestCase):
    def test_the_lists_are_the_ones_the_game_makes(self):
        for case in read_fixture()["foot_watch"]:
            with self.subTest(case["name"]):
                found = ground_model.watchers(types.SimpleNamespace(rooms=rooms({rid: {} for rid in case["rooms"]})),
                                              watch_layout(case), {space["id"]: [] for space in case["spaces"]})
                self.assertEqual({space: list(held) for space, held in found.items()}, case["watch"])

    def test_the_feet_the_bake_writes_carry_them(self):
        case = read_fixture()["foot_watch"][0]
        layout = watch_layout(case)
        layout.claimed = types.SimpleNamespace(cells={ground_model.ml.WORLD: {(0, 0, 0): "s"}})
        catalogue = types.SimpleNamespace(rooms=rooms({rid: {} for rid in case["rooms"]}))
        rule = {"rects": [], "blend": False, "paint": True, "colour": None, "kind": 0}
        with mock.patch.object(ground_model.ground_edges, "stands_on_land", return_value=False), \
                mock.patch.object(ground_model.foot_read, "under_land", return_value=False), \
                mock.patch.object(ground_model.layout_land, "ground_cells", side_effect=lambda _l, _s, cells: cells), \
                mock.patch.object(ground_model.foot_read, "beside_rooms", return_value=[]), \
                mock.patch.object(ground_model, "foot_rule", return_value=rule), \
                mock.patch.object(ground_model, "foot_hidden", return_value=False):
            made = ground_model.feet(catalogue, layout, {})
        self.assertEqual(list(made["s"]["watch"]), ["1", "2"])


if __name__ == "__main__":
    unittest.main()
