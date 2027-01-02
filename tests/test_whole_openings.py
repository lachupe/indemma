from __future__ import annotations

import json
import math
import unittest

from tools.house_lab import homes, whole_houses, whole_plan


def faces(room: str, plan: dict, outside: dict):
    yield "room", plan["miniature_ground"]
    yield "yard", [{**p, "key": p["key"].removeprefix(room + "/")} for p in outside["placements"] if p["key"].startswith(room + "/")]


class Openings(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.outside = whole_houses.outsides()
        cls.homes = json.loads((whole_houses.KIT / "outer" / "homes.json").read_text())["spaces"]
        cls.rows = {r["rooms"][0]: r for r in whole_houses.stored()}

    def test_all_new_opening_faces_stay_beyond_the_floor_edge_including_the_irons(self):
        for room, row in self.rows.items():
            plan = whole_houses.plan_of(row)
            for piece in plan["miniature_ground"]:
                if "/bay/" not in piece["key"] and piece["part"] not in ("round_casing", "glazing_bar"):
                    continue
                side = piece["key"].split("/", 1)[0]
                axis, sign, yaw = whole_plan.SIDES[side]
                edge = plan["inside"][whole_plan.Body._fields.index(side)]
                with self.subTest(room=room, key=piece["key"]):
                    self.assertEqual(piece["yaw"], yaw)
                    self.assertEqual(piece["pitch"], 0.0)
                    self.assertEqual(piece.get("roll", 0.0), 0.0)
                    near = min(point[2] for point in piece["points"]) if piece["shape"] == "hull" else -piece["size"][2] / 2
                    depth = piece["origin"][0 if axis == "x" else 2] * sign + near
                    self.assertGreaterEqual(depth, edge - 1e-6)

    def test_a_work_bay_has_one_stove_reached_from_both_sides_and_no_way(self):
        for room, row in self.rows.items():
            side = whole_plan.choice(whole_plan.forms()[room], "work_bay")
            if not side:
                continue
            plan = whole_houses.plan_of(row)
            self.assertEqual(side, plan["hearth"]["side"])
            self.assertFalse(plan["frames"][whole_plan.ROOM][side]["way"])
            self.assertNotIn(side, [item["side"] for item in plan.get("doors", [])])
            for face, rows in faces(room, plan, self.outside[row["frame"]]):
                with self.subTest(room=room, face=face):
                    bay = [p for p in rows if p["key"].startswith(side + "/")]
                    self.assertFalse(any(p["part"] in ("door", "blind_glass", "sill_beam") for p in bay))
                    fire, = [p for p in bay if p["part"] == "firebox"]
                    hatches = [p for p in bay if p["part"] == "stoke_hatch"]
                    axis = 0 if whole_plan.SIDES[side][0] == "x" else 2
                    reach = [p["origin"][axis] - fire["origin"][axis] for p in hatches]
                    self.assertEqual(len(reach), 2)
                    self.assertLess(min(reach), -fire["size"][2] / 2)
                    self.assertGreater(max(reach), fire["size"][2] / 2)
                    gap, = [p for p in bay if p["part"] == "bay_recess"]
                    pin, = [p for p in bay if p["part"] == "hide_pin"]
                    toward = whole_plan.SIDES[side][1] * (1 if face == "yard" else -1)
                    self.assertGreater(toward * (pin["origin"][axis] - gap["origin"][axis]), pin["size"][2] / 2)
                    folds = [v[0] for p in bay if p["part"] == "hide_fold" for v in p["points"]]
                    self.assertLess(max(folds) - min(folds), gap["size"][0] * 0.65)
                    self.assertGreater(max(folds) - min(folds), gap["size"][0] * 0.4)
                    self.assertEqual([p["view"] for p in bay if p["part"] == "bay_light"], [whole_plan.choice(whole_plan.forms()[room], "view")] if face == "room" else [])

    def test_round_casings_enclose_the_pane_on_both_faces(self):
        for room, row in self.rows.items():
            if whole_plan.choice(whole_plan.forms()[room], "window_shape") != "round":
                continue
            for face, rows in faces(room, whole_houses.plan_of(row), self.outside[row["frame"]]):
                panes = [p for p in rows if p["part"] == "blind_glass"]
                self.assertTrue(panes)
                for glass in panes:
                    bay = glass["key"].rsplit("/", 1)[0]
                    with self.subTest(room=room, face=face, bay=bay):
                        casing = [p for p in rows if p["key"].startswith(bay + "/round-")]
                        self.assertGreaterEqual(len(casing), 12)
                        radial = [math.hypot(*p["points"][0][:2]) for p in casing]
                        self.assertLess(max(radial) - min(radial), 0.001)
                        self.assertLess(max(radial), min(glass["size"][:2]) / 2)
                        for i, p in enumerate(casing):
                            self.assertEqual(p["points"][3], casing[(i + 1) % len(casing)]["points"][0])
                            self.assertEqual(p["points"][7], casing[(i + 1) % len(casing)]["points"][4])
                            self.assertEqual(p["yaw"], glass["yaw"])
                            axis = 0 if p["yaw"] in (90, 270) else 2
                            casing_ends = [abs(p["origin"][axis]) + point[2] for point in p["points"]]
                            pane_centre = abs(glass["origin"][axis])
                            self.assertLess(min(casing_ends), pane_centre - glass["size"][2] / 2)
                            self.assertGreater(max(casing_ends), pane_centre + glass["size"][2] / 2)
                        self.assertEqual("view" in glass, face == "room")

    def test_the_yard_gate_keeps_its_own_leaf_and_an_open_return(self):
        for space, exterior in self.outside.items():
            home = self.homes.get(space, {})
            for word in home.get("look", {}).get("extra_doors", []):
                with self.subTest(space=space, side=word):
                    side = homes.COMPASS[(homes.LOCAL_SIDES.index(word) + homes.COMPASS.index(home["door_side"])) % 4]
                    keys = [p["key"] for p in exterior["placements"]]
                    self.assertTrue(any(key.endswith(f"/{side}/threshold") for key in keys))
                    self.assertTrue(any(key.endswith(f"/doorway/{word}/hall/back") for key in keys))
                    self.assertFalse(any("/edoor/" in key for key in keys))
                    self.assertTrue(whole_houses.plan_of(self.rows[exterior["rooms"][0]])["frames"][whole_plan.ROOM][side]["way"])

    def test_surveyed_window_limits_keep_the_posts_on_the_site(self):
        for room, row in self.rows.items():
            if "window_limits" not in whole_plan.forms()[room]:
                continue
            space = row["frame"]
            home = self.homes[space]
            look = home["look"]
            size = [look["length"], look["depth"]]
            if (look["front"] == "long") != (home["door_side"] in ("south", "north")):
                size.reverse()
            posts = [p for p in self.outside[space]["placements"] if p["part"] == "post_outside"]
            self.assertEqual(len(posts), 4)
            for p in posts:
                for axis, length in zip((0, 2), size, strict=True):
                    self.assertAlmostEqual(abs(p["origin"][axis]) + p["size"][axis] / 2, length / 2, places=3)
