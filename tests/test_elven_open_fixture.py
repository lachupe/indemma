from __future__ import annotations

import unittest
from unittest import mock

from tools.house_lab import checks, elven_front, whole_houses, whole_plan, whole_record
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

    def test_shared_pair_1676_1689_through_site_inside(self):
        pair_forms = {
            "1676": open_form("1676", "x", {"west": 8.25, "east": 8.0, "north": 8.0, "south": 8.0}, 5.10),
            "1689": open_form("1689", "x", {"west": 8.0, "east": 8.25, "north": 8.0, "south": 8.0}, 5.10),
        }
        frames = {"space:test-1676-1689": {"rooms": {"1676": [0.0, 0.0, 1.0, 1.0], "1689": [1.0, 0.0, 1.0, 1.0]}}}
        sides = [
            {"faces": {"a": {"room": "1676", "dir": "west", "exit": True, "window": {"at": [-8.0, 0.0], "width": 1.7, "height": 3.12}}}, "leaf": {"kind": "none"}},
            {"faces": {"a": {"room": "1689", "dir": "east", "exit": True, "window": {"at": [8.0, 0.0], "width": 1.7, "height": 3.12}}}, "leaf": {"kind": "none"}},
        ]
        records = {
            "1676": {"text": "faldor's fine weapons", "look": {"baked_props": [{"prop": "counter"}, {"prop": "weapon_rack"}]}},
            "1689": {"text": "hunter's guild", "look": {"baked_props": [{"prop": "shelf"}, {"prop": "weapon_rack"}]}},
        }
        with mock.patch.object(whole_plan, "forms", return_value=pair_forms), mock.patch.object(whole_plan, "shared", return_value=[]):
            site = whole_houses.Site(frames, sides, {}, records)
            self.assertEqual(site.touch("1676"), ("east",))
            self.assertEqual(site.touch("1689"), ("west",))
            plans = {"1676": site.inside("1676"), "1689": site.inside("1689")}

        self.assertEqual(plans["1676"]["body"], [8.25, 8.0, 8.0, 8.0])
        self.assertEqual(plans["1689"]["body"], [8.0, 8.25, 8.0, 8.0])

        for rid, open_side, party in (("1676", "west", "east"), ("1689", "east", "west")):
            plan = plans[rid]
            ways = [s for s, held in plan["frames"][whole_plan.ROOM].items() if held["way"]]
            self.assertEqual(ways, [open_side])
            self.assertEqual(plan["frames"][whole_plan.ROOM][party]["way"], [])
            ground = plan["miniature_ground"]
            self.assertEqual([r for r in ground if "leaf" in r["part"] or r["part"].startswith("door_")], [])
            self.assertEqual([r for r in ground if "arch" in r["part"]], [])
            self.assertEqual([r for r in ground if r["part"] == "blind_glass"], [])
            self.assertTrue(any(r["part"] == "gable_light" for r in plan["placements"]))

        s1676 = [dict(r, local={"origin": r["origin"]}) for r in plans["1676"]["placements"] if r["part"] == "roof_plane"]
        s1689 = [dict(r, local={"origin": r["origin"]}) for r in plans["1689"]["placements"] if r["part"] == "roof_plane"]
        for z in range(-8, 9):
            c1 = [c for r in s1676 if (c := checks.hull_section(r, 7.99, float(z)))]
            c2 = [c for r in s1689 if (c := checks.hull_section(r, -7.99, float(z)))]
            self.assertTrue(c1 and c2, f"missing roof continuity at z={z}")
            self.assertAlmostEqual(min(c[0] for c in c1), min(c[0] for c in c2), places=2)
            self.assertAlmostEqual(max(c[1] for c in c1), max(c[1] for c in c2), places=2)

        bad_1676 = open_form("1676", "x", {"west": 8.25, "east": 8.0, "north": 8.25, "south": 8.25}, 4.97)
        body_1676 = whole_plan.body_of(bad_1676, (1.0, 1.0), ("east",))
        with self.assertRaises(ValueError):
            whole_plan.laid("1676", bad_1676, body_1676, "west", [open_way("west", body_1676)], [], 4.97, whole_plan.INSIDE_WINDOW, ("east",), True)

        for field, value in (("sign", {"side": "west", "emblem": "sword"}), ("ceiling", "open"), ("beams", 3), ("gable_light", "east")):
            with self.subTest(blocker=field), self.assertRaises(whole_record.NoPlan):
                whole_record.checked("1689", {**pair_forms["1689"], field: {"is": value, "ours": "blocker probe"}})


if __name__ == "__main__":
    unittest.main()
