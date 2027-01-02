from __future__ import annotations

import unittest

from tools.house_lab import checks, elven_front, whole_plan, whole_record
from tools.house_lab.whole_openings import SIDES, WALL, on_side

OPEN_CASES = (
    ("1634", "west", "x", {"west": 8.25, "east": 8.25, "north": 8.0, "south": 8.0}, 5.10),
    ("1687", "east", "x", {"west": 8.25, "east": 8.25, "north": 8.25, "south": 8.25}, 4.97),
    ("1737", "east", "z", {"west": 8.25, "east": 8.25, "north": 8.25, "south": 8.0}, 4.97),
)


def open_form(room: str, ridge: str, body: dict[str, float], tall: float) -> dict:
    return {
        "key": f"mume:offline_{room}",
        "kind": {"is": "house", "ours": "offline open-passage fixture"},
        "state": {"is": "kept", "ours": "offline open-passage fixture"},
        "wall_material": {"is": "plaster", "ours": "offline open-passage fixture"},
        "wall_colour": {"is": "efdfbf", "ours": "offline open-passage fixture"},
        "lining_material": {"is": "carved_wood", "ours": "offline open-passage fixture"},
        "lining_colour": {"is": "e6d6b4", "ours": "offline open-passage fixture"},
        "body": {"is": body, "ours": "offline open-passage fixture"},
        "roof_kept": {"is": "elven_roof", "ours": "offline open-passage fixture"},
        "roof_form": {"is": "gable", "ours": "offline open-passage fixture"},
        "roof_cover": {"is": "shingle", "ours": "offline open-passage fixture"},
        "roof_pitch": {"is": 45, "ours": "offline open-passage fixture"},
        "roof_ends": {"is": "gable", "ours": "offline open-passage fixture"},
        "ridge": {"is": ridge, "ours": "offline open-passage fixture"},
        "tall": {"is": tall, "ours": "offline open-passage fixture"},
        "door": {"is": "empty", "ours": "offline open-passage fixture"},
        "wall_corners": {"is": "wall", "ours": "offline open-passage fixture"},
        "wall_pattern": {"is": "boards", "ours": "offline open-passage fixture"},
        "windows": {"is": {}, "ours": "offline open-passage fixture"},
        "shutters": {"is": "", "ours": "offline open-passage fixture"},
        "not_shown": [],
    }


def open_way(side: str, body: whole_plan.Body) -> whole_plan.Way:
    axis, sign, _ = SIDES[side]
    plane = sign * (body.line(side) - WALL * 0.5)
    window = (plane, 0.0, 1.7, 3.12) if axis == "x" else (0.0, plane, 1.7, 3.12)
    return whole_plan.Way(side, 0.0, 1.7, 3.12, window)


class ElvenOpenFixture(unittest.TestCase):
    def test_open_passage_elven_cases_seat_eaves_with_single_leafless_opening(self):
        for room, side, ridge, bounds, tall in OPEN_CASES:
            with self.subTest(room=room):
                form = open_form(room, ridge, bounds, tall)
                whole_record.checked(room, form)
                body = whole_plan.body_of(form, (1.0, 1.0), ())
                way = open_way(side, body)
                made = whole_plan.laid(room, form, body, side, [way], [], tall, whole_plan.INSIDE_WINDOW, (), True)
                ground, sides = whole_plan.seated(made.ground, [way])

                active_ways = [s for s, held in sides.items() if held["way"]]
                self.assertEqual(active_ways, [side])

                leaves = [r for r in ground if "leaf" in r["part"] or r["part"].startswith("door_")]
                self.assertEqual(leaves, [])

                arches = [r for r in ground if "arch" in r["part"]]
                self.assertEqual(arches, [])

                slopes = [dict(r, local={"origin": r["origin"]}) for r in made.roof if r["part"] == "roof_plane"]
                eave_sides = ("north", "south") if ridge == "x" else ("west", "east")
                for eave in eave_sides:
                    spot = on_side(eave, 0.0, 0.0, body.line(eave))
                    cuts = [cut[0] for row in slopes if (cut := checks.hull_section(row, spot[0], spot[2]))]
                    self.assertTrue(cuts, f"{room} missing roof slope over {eave} wall at {body.line(eave)}")
                    gap = min(cuts) - tall
                    self.assertGreaterEqual(gap, 0.0)
                    self.assertLessEqual(gap, elven_front.SEAT)

    def test_known_blockers_are_caught_cleanly(self):
        form_1634_overhang = open_form("1634", "x", {"west": 8.25, "east": 8.25, "north": 8.25, "south": 8.25}, 4.97)
        body = whole_plan.body_of(form_1634_overhang, (1.0, 1.0), ())
        way = open_way("west", body)
        with self.assertRaises(ValueError):
            whole_plan.laid("1634", form_1634_overhang, body, "west", [way], [], 4.97, whole_plan.INSIDE_WINDOW, (), True)

        form_entrance_empty = {**open_form("1687", "x", {"west": 8.25, "east": 8.25, "north": 8.25, "south": 8.25}, 4.97),
                               "entrance": {"is": "forked", "ours": "blocker probe"}}
        with self.assertRaises(whole_record.NoPlan):
            whole_record.checked("1687", form_entrance_empty)


if __name__ == "__main__":
    unittest.main()
