from __future__ import annotations

import copy
import sys
import unittest
from pathlib import Path
from unittest import mock

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT), str(ROOT / "tools")]

from tools.house_lab import whole_houses, whole_plan, whole_record  # noqa: E402
from tools.house_lab.whole_plan import INSIDE_WINDOW, OUTSIDE_WINDOW, SIDES, NoPlan, Way  # noqa: E402

ROOM = "a made-up room"
TEXT = "A small hut of logs.\nThere is a small, round\nwindow beside the door, and no hearth."
DOOR = Way("east", 0.0, 2.0, 2.7, (0.0, 8.0, 2.0, 2.7))
SEEN = Way("east", 0.3, 1.2, 2.1, (0.0, 8.0, 1.2, 2.1))
LOOKS = {"kind": "hut", "size": "small", "state": "kept", "wall_material": "plank", "wall_colour": "8a6c50", "wall_pattern": "boards", "lining_material": "plank", "lining_colour": "8a7258",
         "tall": 3.4, "roof_form": "gable", "roof_cover": "shingle", "roof_pitch": 40, "roof_ends": "gable", "ridge": "along the door", "door": "house", "shutters": ""}
INSIDE = whole_plan.Body(5.2, 5.2, 5.2, 5.2)
LAND = whole_plan.Body(3.2, 3.2, 4.2, 4.2)


def form(**more) -> dict:
    made = {"key": "made-up"} | {name: {"is": value, "ours": "made up"} for name, value in LOOKS.items()} | {"not_shown": []}
    return made | {name: value if isinstance(value, dict) and "is" in value else {"is": value, "ours": "made up"} for name, value in more.items()}


def windows(asked: dict, **more) -> dict:
    return {"is": asked, "ours": "made up"} | more


def inside(said: dict) -> whole_plan.Laid:
    return whole_plan.laid(ROOM, said, INSIDE, "east", [DOOR], [], 3.4, INSIDE_WINDOW)


def outside(said: dict) -> whole_plan.Laid:
    return whole_plan.laid(ROOM, said, LAND, "east", [SEEN], [], 2.6, OUTSIDE_WINDOW, entered=False)


def panes(made: whole_plan.Laid) -> dict[str, list[dict]]:
    return {side: [row for row in rows if row["part"] == "blind_glass"] for side, rows in made.ground.items()}


def openings(made: whole_plan.Laid) -> dict[str, tuple[float, float]]:
    """The clear width and height of the first window of each side, from its lintel and its sill."""
    found = {}
    for side, rows in panes(made).items():
        if rows:
            bay = rows[0]["key"].rsplit("/", 1)[0]
            lintel, sill = (next(row for row in made.ground[side] if row["key"] == f"{bay}/{name}") for name in ("lintel", "sill"))
            found[side] = (lintel["size"][0], lintel["origin"][1] - lintel["size"][1] / 2 - sill["origin"][1] - sill["size"][1] / 2)
    return found


class Fields(unittest.TestCase):
    def refused(self, said: dict, *words: str, text=None) -> None:
        with self.assertRaises(NoPlan) as found:
            whole_record.checked(ROOM, said, text)
        for word in (ROOM, *words):
            self.assertIn(word, str(found.exception))

    def test_a_form_of_known_fields_and_values_is_taken(self):
        whole_record.checked(ROOM, form(windows=windows({"east": 1, "west": {"count": 2, "shape": "round"}}, shape="narrow")), lambda _: TEXT)
        for room, said in whole_plan.forms().items():
            with self.subTest(room=room):
                whole_record.checked(room, said)

    def test_what_no_house_can_be_built_from_is_refused_by_room_field_and_value(self):
        for more, words in (
            ({"windows": windows({"up": 1})}, ("windows.up", "1")),
            ({"windows": windows({"east": -1})}, ("windows.east", "-1")),
            ({"windows": windows({"east": 1.0})}, ("windows.east", "1.0")),
            ({"windows": windows({"east": True})}, ("windows.east", "True")),
            ({"windows": windows({"east": "one"})}, ("windows.east", "one")),
            ({"windows": windows({"east": {"shape": "round"}})}, ("windows.east", "None")),
            ({"windows": windows({"east": {"count": 1, "shape": "oval"}})}, ("windows.east.shape", "oval")),
            ({"windows": windows({"east": {"count": 1, "glass": "red"}})}, ("windows.east", "glass")),
            ({"windows": windows({"east": 1}, shape="oval")}, ("windows.shape", "oval")),
            ({"windows": windows({"east": 1}, at="left")}, ("windows", "at")),
            ({"windows": {"is": 1, "ours": "made up"}}, ("windows", "1")),
            ({"windows": windows({"east": 1}, shape="round"), "window_shape": "round"}, ("window_shape", "round")),
            ({"window_shape": "oval"}, ("window_shape", "oval")),
            ({"roof_cover": "plank"}, ("roof_cover", "plank")),
            ({"roof_cover": "moss"}, ("roof_cover", "moss")),
            ({"hearth": "none"}, ("hearth", "none")),
            ({"wall_colour": "8A6C50"}, ("wall_colour", "8A6C50")),
            ({"tall": 0}, ("tall", "0")),
            ({"porch": "north"}, ("porch", "north")),
            ({"tall": {"is": 3.4}}, ("tall", "3.4", "reason")),
        ):
            with self.subTest(more=more):
                self.refused(form(**more), *words)

    def test_words_that_are_no_exact_quote_of_the_room_are_refused(self):
        def text_of(room):
            return {ROOM: TEXT, "next": "A shed of boards."}[room]
        for row in ({"is": "hut", "words": "small hut of logs"}, {"is": "hut", "elsewhere": {"room": "next", "words": "shed of boards"}}):
            whole_record.checked(ROOM, form(kind=row), text_of)
        whole_record.checked(ROOM, form(windows={"is": {"east": 1}, "shape": "round", "words": "a small, round window"}), text_of)
        self.refused(form(kind={"is": "hut", "words": "a hut of stone"}), "kind", "a hut of stone", text=text_of)
        self.refused(form(kind={"is": "hut", "words": "A Small Hut", "ours": "made up"}), "kind", text=text_of)
        self.refused(form(kind={"is": "hut", "words": "", "ours": "made up"}), "kind", text=text_of)
        self.refused(form(kind={"is": "hut", "elsewhere": {"room": "next", "words": "small hut"}}), "kind", "next", text=text_of)
        self.refused(form(not_shown=[]) | {"not_shown": [{"words": "a cellar", "why": "made up"}]}, "not_shown", "a cellar", text=text_of)

    def test_the_command_refuses_a_form_before_it_builds_from_it(self):
        frames = {"space": {"rooms": {ROOM: [0.0, 0.0, 1.0, 1.0]}}}
        for said, words in ((form(kind={"is": "hut", "words": "a stone tower"}), "a stone tower"), (form(hearth="west", windows=windows({"west": 1})), "windows.west")):
            with self.subTest(words=words), mock.patch.dict(whole_plan.forms(), {ROOM: said}, clear=True), self.assertRaisesRegex(whole_houses.NoHouse, f"{ROOM}.*{words}"):
                whole_houses.Site(frames, [], {}, {ROOM: {"text": TEXT}})


class Windows(unittest.TestCase):
    def test_each_side_has_the_windows_the_form_counts_and_a_side_left_out_has_none(self):
        asked = {"north": 2, "south": 0, "west": 1}
        for name, lay in (("inside", inside), ("outside", outside)):
            with self.subTest(name=name):
                self.assertEqual({side: len(rows) for side, rows in panes(lay(form(windows=windows(asked)))).items()}, {"north": 2, "south": 0, "west": 1, "east": 0})

    def test_no_windows_at_all_is_an_answer_of_its_own(self):
        for asked in ({}, dict.fromkeys(SIDES, 0)):
            self.assertFalse(any(panes(inside(form(windows=windows(asked)))).values()))
        self.assertTrue(any(panes(inside(form())).values()))

    def test_each_side_may_have_a_shape_of_its_own(self):
        said = form(windows=windows({"north": {"count": 1, "shape": "round"}, "south": 1, "west": {"count": 1, "shape": "square"}}, shape="narrow"))
        for lay, plain in ((inside, INSIDE_WINDOW), (outside, OUTSIDE_WINDOW)):
            made = lay(said)
            high = plain.head - plain.foot
            with self.subTest(plain=plain):
                self.assertEqual({side for side, rows in made.ground.items() if any(row["part"] == "round_casing" for row in rows)}, {"north"})
                for side, wanted in (("north", (plain.wide, high)), ("south", (round(plain.wide * 2 / 3, 2), high)), ("west", (plain.wide, plain.wide))):
                    for found, asked in zip(openings(made)[side], wanted, strict=True):
                        self.assertAlmostEqual(found, asked, places=3)

    def test_a_shape_changes_no_place_of_a_window(self):
        places = [[row["origin"][0] for row in panes(inside(form(windows=windows({"north": 2}, shape=shape))))["north"]] for shape in whole_record.SHAPES]
        self.assertTrue(all(found == places[0] for found in places))

    def test_a_stated_window_on_a_wall_already_taken_is_an_error_and_zero_is_not(self):
        for field in ("hearth", "shelves"):
            said = form(windows=windows({"west": 1}), **{field: "west"})
            with self.subTest(field=field), self.assertRaisesRegex(NoPlan, f"{ROOM}: windows.west is 1: the {field}"):
                whole_plan.asked_for(ROOM, said, ())
            with self.subTest(field=field), self.assertRaisesRegex(NoPlan, "windows.west"):
                whole_plan.windows_on(said, "west", "east", ())
            whole_plan.asked_for(ROOM, form(windows=windows({"west": 0}), **{field: "west"}), ())
        with self.assertRaisesRegex(NoPlan, "next room"):
            whole_plan.asked_for(ROOM, form(windows=windows({"west": 1})), ("west",))

    def test_without_a_record_a_taken_wall_still_has_none(self):
        self.assertEqual([whole_plan.windows_on(form(hearth="west"), side, "east", ("north",)) for side in ("west", "north", "south")], [0, 0, 1])

    def test_more_windows_than_a_wall_holds_are_refused_with_the_measure(self):
        with self.assertRaisesRegex(NoPlan, "at most 2"):
            whole_plan.asked_for(ROOM, form(windows=windows({"west": 3})), ())
        with self.assertRaisesRegex(NoPlan, r"8\.\d\d m between its corner posts.*5 windows of 2\.00 m"):
            whole_plan.spots(5, whole_plan.Body(5.0, 5.0, 5.0, 5.0)._replace(north=4.9), "west", [], [], INSIDE_WINDOW)
        with self.assertRaisesRegex(NoPlan, r"room for 2 windows beside its doorway: a window takes 1\.20 m, the wall is clear for [\d.]+ and [\d.]+ m"):
            whole_plan.spots(2, LAND._replace(north=2.0, south=2.0), "east", [SEEN], [], OUTSIDE_WINDOW, True)

    def test_windows_leave_the_doorway_where_it_is(self):
        bare, lit = (inside(form(windows=windows(asked))) for asked in ({}, {"east": 2, "west": 2}))
        frames = [[(row["origin"], row["size"]) for row in made.ground["east"] if row["part"] in ("door", "gate")] for made in (bare, lit)]
        self.assertTrue(frames[0])
        self.assertEqual(frames[0], frames[1])

    def test_a_form_is_not_changed_by_building_from_it(self):
        said = form(windows=windows({"north": {"count": 1, "shape": "round"}}))
        before = copy.deepcopy(said)
        inside(said)
        self.assertEqual(said, before)


if __name__ == "__main__":
    unittest.main()
