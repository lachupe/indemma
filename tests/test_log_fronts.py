from __future__ import annotations

import unittest

from tools.house_lab import whole_plan

BODY = whole_plan.Body(4.0, 4.0, 3.5, 3.5)
TALL = 2.6
STEP = 0.1


def built(room: str, land: bool) -> whole_plan.Laid:
    form = whole_plan.forms()[room]
    ways = [whole_plan.Way("south", 0.0, 1.1, 2.1)]
    return whole_plan.laid(room, form, BODY, "south", ways, [], TALL, whole_plan.OUTSIDE_WINDOW, land=land)


def clad(room: str) -> str:
    return whole_plan.group(whole_plan.forms()[room], "wall")["material"]


def span(row: dict, side: str) -> tuple[float, float, float, float, float]:
    axis, sign, _ = whole_plan.SIDES[side]
    at, along = (0, 2) if axis == "x" else (2, 0)
    wide, tall, deep = row["size"]
    return (row["origin"][along] - wide / 2, row["origin"][along] + wide / 2, row["origin"][1] - tall / 2, row["origin"][1] + tall / 2,
            sign * row["origin"][at] + deep / 2)


class LogFronts(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.logs = [room for room in ("18767", "9547", "126") if clad(room) == "log"]
        cls.made = {room: built(room, True) for room in cls.logs}

    def sides(self):
        for room, made in self.made.items():
            for side in whole_plan.SIDES:
                rows = [row for row in made.ground[side] if row["role"] != "interior" and "/reveal-" not in row["key"]]
                yield room, side, BODY.line(side), rows

    def test_the_houses_asked_about_are_log_houses(self):
        self.assertEqual(self.logs, ["18767", "9547", "126"])

    def test_no_flat_board_shows_in_the_front_of_a_log_wall(self):
        for room, side, line, rows in self.sides():
            for row in rows:
                if row["part"] in ("wall", "wall_half", "plain_end") and row["material"] == whole_plan.board_of("log"):
                    with self.subTest(room=room, key=row["key"]):
                        self.assertLess(span(row, side)[4], line - 0.2)

    def test_logs_cover_every_board_behind_them(self):
        for room, side, _, rows in self.sides():
            logs = [span(row, side) for row in rows if row["part"] == "vale_log"]
            posts = [span(row, side) for row in rows if row["part"] == "post_outside"]
            self.assertTrue(logs)
            for row in rows:
                if row["part"] not in ("wall", "wall_half", "plain_end") or row["material"] != whole_plan.board_of("log"):
                    continue
                low, high, foot, top, _ = span(row, side)
                across, up = (low + high) / 2, foot + STEP / 2
                if any(post[0] <= across <= post[1] for post in posts):
                    continue
                while up < top:
                    with self.subTest(room=room, key=row["key"], up=round(up, 2)):
                        self.assertTrue(any(log[0] - 1e-3 <= across <= log[1] + 1e-3 and log[2] - 0.06 <= up <= log[3] + 0.06 for log in logs))
                    up += STEP

    def test_no_log_crosses_the_door(self):
        for room, side, _, rows in self.sides():
            if side != "south":
                continue
            for row in rows:
                if row["part"] == "vale_log":
                    low, high, foot, _, _ = span(row, side)
                    with self.subTest(room=room, key=row["key"]):
                        self.assertFalse(low < 0.5 and high > -0.5 and foot < 2.0)

    def test_a_wall_of_another_kind_is_left_as_it_was(self):
        other = next(room for room in sorted(whole_plan.forms()) if clad(room) != "log")
        self.assertEqual(built(other, True), built(other, False))


if __name__ == "__main__":
    unittest.main()
