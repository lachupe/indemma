# reads: world
"""The houses inside a place they share: every row that no longer fits the world is refused, and every room has one drawer."""
from __future__ import annotations

import sys
import unittest
from pathlib import Path
from unittest import mock

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT), str(ROOT / "tools")]

from tools.house_lab import laid_town, shared_place, whole_houses, whole_plan  # noqa: E402

FRAME = "space:a-row"
TABLES = {"bree_crowns": {"8": {"rooms": ["8"]}}, "fornost_crowns": {}, "elven_roofs": {"9": {}}, "beorn_crowns": {"6": {"rooms": ["6"]}}, "shack_crowns": {"7": {"rooms": ["7"]}},
          "tower_bodies": {"10": {"rooms": ["10"]}}, "roof_crowns": {"11": {"rooms": ["11"]}}}


def rect(x: float, y: float, storey: int = 0, floor: float = 0.0, cover: str = "roofed") -> list:
    return [x, y, 1.0, 1.0, storey, floor, 0.0, "", cover]


def row(room: str = "1", **more) -> dict:
    return {"rooms": [f"mume:{room}0"], "frame": FRAME, "replaces": "plot", "sides": {}, "source": "a fixture", "why": "a trial", **more}


def side(*rooms: str, stands: str = "clear") -> dict:
    return {"beside": [f"mume:{room}0" for room in rooms], "stands": stands}


class Place(unittest.TestCase):
    """A house of room 1 on a square of its own; 2 to its east and 3 to its north are streets until a test roofs them."""

    def setUp(self):
        self.rooms = {"1": rect(0, 0), "2": rect(1, 0, cover="open"), "3": rect(0, 1, cover="open"), "4": rect(1, 1)}
        self.frames = {FRAME: {"rooms": self.rooms}, "space:elsewhere": {"rooms": {"5": rect(0, 0)}}}
        self.forms = {room: {"key": f"mume:{room}0"} for room in ("1", "5", "6", "7", "8", "9", "10", "11")}
        self.records = {str(room): {"look": {"server_id": f"{room}0"}} for room in range(1, 12)}
        self.plots = [{"rooms": ["1"], "design": "house"}]
        held = mock.patch.object(shared_place, "crowns", TABLES.__getitem__)
        held.start()
        self.addCleanup(held.stop)

    def laid(self, *rows: dict) -> dict:
        return shared_place.buildings(list(rows), self.forms, self.frames, self.records, self.plots)

    def refused(self, words: str, *rows: dict) -> None:
        with self.assertRaisesRegex(shared_place.NoRow, words):
            self.laid(*rows)


class Rows(Place):
    def test_a_row_that_fits_is_taken_and_a_corner_is_no_neighbour(self):
        self.assertEqual(self.laid(row()), {"1": shared_place.Building("1", FRAME, "plot", {})})

    def test_a_row_that_matches_nothing_is_an_error(self):
        self.refused("mume:gone.*no room", row(rooms=["mume:gone"]))
        self.refused("mume:40.*room 4.*no form", row("4"))

    def test_a_key_or_a_place_that_moved_is_refused(self):
        self.forms["1"]["key"] = "mume:old"
        self.refused("room 1.*mume:10.*mume:old", row())
        self.forms["1"]["key"] = "mume:10"
        self.refused("mume:10.*room 1.*space:elsewhere", row(frame="space:elsewhere"))
        self.refused("to itself", row("5", frame="space:elsewhere"))

    def test_a_row_replaces_the_drawer_that_draws_the_room_and_no_other(self):
        self.refused("drawn today by plot.*old_roof", row(replaces="old_roof"))
        self.refused("drawn today by plot.*bree_crown", row(replaces="bree_crown"))
        self.refused("replaces is 'anything'", row(replaces="anything"))
        self.plots = []
        self.refused("drawn today by old_roof.*plot", row())
        self.assertIn("1", self.laid(row(replaces="old_roof")))
        for room, name in (("8", "bree_crown"), ("9", "elven_roof")):
            self.rooms[room] = rect(5, 5)
            self.assertIn(room, self.laid(row(room, replaces=name)))
            del self.rooms[room]

    def test_the_two_lists_hold_the_same_rooms(self):
        self.plots = [{"rooms": ["1", "4"], "design": "house"}]
        self.refused("shares its plot with 4", row())

    def test_a_crown_the_game_asks_later_and_a_named_model_are_refused(self):
        self.rooms["6"], self.rooms["7"] = rect(5, 5), rect(8, 8)
        self.refused("room 6.*Beorn", row("6", replaces="old_roof"))
        self.refused("room 7.*shack", row("7", replaces="old_roof"))
        self.rooms["10"], self.rooms["11"] = rect(11, 11), rect(14, 14)
        self.refused("room 10.*towers", row("10", replaces="old_roof"))
        self.refused("room 11.*roof crowns", row("11", replaces="old_roof"))
        self.records["1"]["house_model"] = "a model"
        self.refused("a model", row())

    def test_the_roofed_neighbours_are_named_side_by_side(self):
        self.rooms["2"] = rect(1, 0)
        self.refused("touch it are east 2", row())
        self.refused("touch it are east 2", row(sides={"west": side("2")}))
        self.refused("touch it are east 2", row(sides={"east": side("2", "4")}))
        self.assertEqual(self.laid(row(sides={"east": side("2")}))["1"].flush, ())
        self.assertEqual(self.laid(row(sides={"east": side("2", stands="flush")}))["1"].flush, ("east",))
        self.rooms["2"] = rect(1, 0, cover="open")
        self.refused("touch it are none", row(sides={"east": side("2")}))

    def test_a_house_of_several_storeys_or_of_three_rooms_waits(self):
        self.rooms["5"] = rect(0, 0, floor=4.6)
        self.refused("over or under 5", row())
        del self.rooms["5"]
        self.refused("3 rooms.*shown to the user first", row(rooms=["mume:10", "mume:40", "mume:50"]))

    def test_a_row_says_all_its_fields_and_stands_once(self):
        self.refused("fields", {name: value for name, value in row().items() if name != "why"})
        self.refused("fields", row(also=1))
        self.refused("source and why", row(why=""))
        self.refused("sides", row(sides={"up": side("2")}))
        self.refused("stands", row(sides={"east": side("2", stands="near")}))
        self.refused("two shared rows", row(), row())


class Pairs(Place):
    """Room 1 and room 4 south of it are the halves of one house; 2 is a street beside 1, 3 one north of it."""

    def setUp(self):
        super().setUp()
        self.rooms["4"] = rect(0, -1)
        body = {"is": {"west": 5.0, "east": 5.0, "north": 7.0, "south": 7.0}}
        for room in ("1", "4"):
            self.forms[room] = {"key": f"mume:{room}0", "body": body, "tall": {"is": 3.6}, "roof_pitch": {"is": 45}}
        self.plots = []

    def pair(self, **more) -> dict:
        return row(rooms=["mume:10", "mume:40"], replaces="old_roof", **more)

    def test_each_half_runs_to_the_line_of_the_other_and_to_no_other(self):
        found = self.laid(self.pair())
        self.assertEqual({room: made.flush for room, made in found.items()}, {"1": ("south",), "4": ("north",)})

    def test_two_smaller_rooms_of_one_scale_are_a_pair_and_of_two_scales_are_not(self):
        for room, south in (("1", 0.0), ("4", -0.5)):
            self.rooms[room] = [0.25, south, 0.5, 0.5, 0, 0.0, 0.5, "", "roofed"]
        self.assertEqual(set(self.laid(self.pair())), {"1", "4"})
        self.rooms["4"][6] = 0.65
        self.refused("scale", self.pair())

    def test_halves_that_do_not_touch_or_do_not_look_alike_are_refused(self):
        for name, value in (("tall", 3.4), ("roof_pitch", 40), ("body", {"west": 4.0, "east": 5.0, "north": 7.0, "south": 7.0})):
            with self.subTest(name=name), mock.patch.dict(self.forms, {"4": {**self.forms["4"], name: {"is": value}}}):
                self.refused(f"not one house: they differ in {name}", self.pair())
        self.rooms["4"] = rect(0, -2)
        with self.assertRaises(shared_place.NoRow):
            self.laid(self.pair())

    def test_a_neighbour_of_either_half_is_named_and_the_halves_are_not(self):
        self.rooms["6"] = rect(1, -1)
        self.refused("touch it are east 6", self.pair())
        found = self.laid(self.pair(sides={"east": side("6")}))
        self.assertEqual((found["1"].sides, found["4"].sides), ({"south": "flush"}, {"east": "clear", "north": "flush"}))

    def test_a_drawer_of_one_half_or_of_both_may_be_replaced_and_no_third_room(self):
        self.plots = [{"rooms": ["1", "4"], "design": "house"}]
        self.assertEqual(set(self.laid({**self.pair(), "replaces": "plot"})), {"1", "4"})
        self.plots = [{"rooms": ["1", "4", "5"], "design": "house"}]
        self.refused("shares its plot with", {**self.pair(), "replaces": "plot"})


class WithinThePlot(unittest.TestCase):
    def held(self, stands: str, body: float, piece: float) -> None:
        piece_there = [{"key": "a-piece", "origin": [piece - 0.1, 1.0, 0.0], "size": [0.2, 0.2, 0.2], "yaw": 0.0, "pitch": 0.0}]
        plan = {"size": [1.0, 1.0], "body": [6.4, body, 6.4, 6.4], "placements": piece_there, "miniature_ground": []}
        shared_place.within_plot(shared_place.Building("1", FRAME, "plot", {"east": stands}), plan)

    def test_a_flush_wall_reaches_the_line_and_nothing_hangs_over_it(self):
        self.held("flush", 8.0, 8.0)
        self.held("clear", 6.4, 7.0)
        with self.assertRaisesRegex(shared_place.NoRow, "short of the line"):
            self.held("flush", 6.4, 6.4)
        for stands, body in (("flush", 8.0), ("clear", 6.4)):
            with self.subTest(stands=stands), self.assertRaisesRegex(shared_place.NoRow, "a-piece passes the line"):
                self.held(stands, body, 8.45)

    def test_over_a_street_hangs_a_free_wall_with_its_eave_and_no_more(self):
        far = 8.0 + shared_place.OVER_STREET
        for at, (side, sign) in enumerate((("west", -1), ("east", 1), ("north", -1), ("south", 1))):
            for reach, passes in ((far, False), (far + 0.1, True)):
                origin = [0.0, 1.0, 0.0]
                origin[0 if at < 2 else 2] = sign * (reach - 0.1)
                plan = {"size": [1.0, 1.0], "body": [8.46] * 4, "placements": [{"key": "an-eave", "origin": origin, "size": [0.2, 0.2, 0.2], "yaw": 0.0, "pitch": 0.0}], "miniature_ground": []}
                with self.subTest(side=side, reach=reach):
                    if passes:
                        with self.assertRaisesRegex(shared_place.NoRow, f"no neighbour on the {side}.*an-eave"):
                            shared_place.within_plot(shared_place.Building("1", FRAME, "plot", {}), plan)
                    else:
                        shared_place.within_plot(shared_place.Building("1", FRAME, "plot", {}), plan)

    def test_a_wall_at_the_line_has_neither_window_nor_verge(self):
        form = whole_plan.forms()["21422"]
        with self.assertRaisesRegex(whole_plan.NoPlan, "windows.west"):
            whole_plan.asked_for("21422", form, ("west",))
        blind = {**form, "windows": {"is": {"north": 2, "east": 2, "south": 2, "west": 0}, "ours": "a fixture"}}
        way = whole_plan.Way("east", 0.0, 2.0, 2.7, (0.0, 0.0, 2.0, 2.7))
        with mock.patch.dict(whole_plan.forms(), {"21422": blind}), self.assertRaisesRegex(whole_plan.NoPlan, "gable_light"):
            whole_plan.inside("21422", (1.0, 1.0), [way], [], ("west",))


@unittest.skipUnless((laid_town.WORLD / "edges.json.gz").is_file() and (laid_town.WORLD / "rooms.json.gz").is_file(), "needs a baked world")
class OneDrawer(unittest.TestCase):
    """Over every list the game asks: two entries for one room only where a shared row says which gives way, and then with the same anchor and rooms."""

    @classmethod
    def setUpClass(cls):
        cls.shared = whole_houses.from_bake().shared
        cls.drawn = shared_place.drawers(laid_town.baked("edges.json.gz")["plots"])
        for table, name in (("beorn_crowns", "beorn"), ("shack_crowns", "shack")):
            for crown in shared_place.crowns(table).values():
                for room in crown["rooms"]:
                    cls.drawn.setdefault(room, []).append(shared_place.Drawer(name, tuple(crown["rooms"])))
        for table, name in (("roof_crowns", "roof_crown"), ("tower_bodies", "tower")):
            for crown in shared_place.crowns(table).values():
                for room in crown["rooms"]:
                    cls.drawn.setdefault(room, [shared_place.Drawer(name, tuple(crown["rooms"]))])
        cls.whole = {room: tuple(entry["rooms"]) for entry in whole_houses.stored() for room in entry["rooms"]}

    def test_every_room_has_one_owner(self):
        for room in sorted(self.drawn.keys() | self.whole.keys()):
            lists = self.drawn.get(room, [])
            with self.subTest(room=room):
                if room in self.shared:
                    name = self.shared[room].replaces
                    self.assertEqual([drawer.name for drawer in lists], [] if name == "old_roof" else [name])
                    self.assertEqual({drawer.rooms for drawer in lists} | {self.whole[room]}, {(room,)})
                else:
                    self.assertEqual(len(lists) + (room in self.whole), 1, lists)

    def test_every_crown_is_listed_under_its_first_room(self):
        for table in ("bree_crowns", "fornost_crowns", "beorn_crowns", "shack_crowns", "roof_crowns", "tower_bodies"):
            for anchor, crown in shared_place.crowns(table).items():
                self.assertEqual(anchor, crown["rooms"][0], table)


if __name__ == "__main__":
    unittest.main()
