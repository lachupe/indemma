# reads: world
from __future__ import annotations

import json
import re
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT), str(ROOT / "tools")]

from bake.shared import outer_crowns  # noqa: E402
from bake.tools import place_walls_census  # noqa: E402
from bake.ways import way_records  # noqa: E402
from tools import house_drawers  # noqa: E402
from tools.house_lab import checks, laid_town, whole_houses, whole_plan  # noqa: E402

STEP, JOINT = 0.1, 0.02
SIDES = {"north": (0, -1), "south": (0, 1), "east": (1, 1), "west": (1, -1)}
CLOSING = {"wall", "wall_half", "plain_end", "window", "blind_glass", "window_pane", "post_outside", "post", "door", "gate", "plinth", "sill_beam"}
ROOFING = {"roof_plane", "gable", "thatch_eave", "mono_wall"}
GLASS = "glass"
CENTIMETRE = 0.01


def boxes(rows: list[dict], parts: set[str]) -> list[tuple]:
    return [checks.extents(row) for row in rows if row["part"] in parts and row["shape"] == "box"]


def on_side(box: tuple, side: str, reach: float) -> bool:
    across, sign = SIDES[side]
    low, high = (box[2], box[5]) if across == 0 else (box[0], box[3])
    return min(low * sign, high * sign) < reach + 0.1 and max(low * sign, high * sign) > reach - 0.5


def reach(plan: dict, side: str) -> float:
    return whole_plan.Body(*plan["body"]).line(side)


def holes(plan: dict, ground: list[dict], side: str) -> set[tuple[int, int]]:
    at = SIDES[side][0]
    spans = [(box[at * 2], box[at * 2 + 3], box[1], box[4]) for box in boxes(ground, CLOSING) if on_side(box, side, reach(plan, side))]
    low, high = whole_plan.Body(*plan["body"]).reach(side)
    return {(along, up) for along in range(round(low / STEP) + 1, round(high / STEP)) for up in range(2, int((plan["wall_top"] - 0.05) / STEP))
            if not any(a - JOINT <= along * STEP <= b + JOINT and foot - 1e-3 <= up * STEP <= head + 1e-3 for a, b, foot, head in spans)}


def in_doorway(point: tuple[int, int], way: whole_plan.Way) -> bool:
    return abs(point[0] * STEP - way.at) <= way.width / 2 + 1e-3 and point[1] * STEP <= way.height + 1e-3


def side_rows(plan: dict, side: str) -> list[dict]:
    return [plan["miniature_ground"][at] for at in plan["frames"][whole_plan.ROOM][side]["rows"]]


def roofed(rows: list[dict]) -> dict:
    return {"cover": {row["material"] for row in rows if row["part"] == "roof_plane"}, "chimney": any(row["part"] == "chimney" for row in rows),
            "dormers": sum(row["part"] == "dormer_wall" for row in rows) > 0, "gable": any(row["part"] == "gable" for row in rows), "mono": any(row["part"] == "mono_wall" for row in rows),
            "holed": any(row["part"] == "bare_rafter" for row in rows)}


class WholeHouses(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.rows = whole_houses.stored()
        cls.plans = {row["rooms"][0]: whole_houses.plan_of(row) for row in cls.rows}
        cls.outsides = whole_houses.outsides()
        cls.sides = list(way_records.read_sides(way_records.path_in(laid_town.WORLD)).values())
        cls.world = house_drawers.Baked(str(laid_town.WORLD.parents[1]))
        cls.frames = cls.world.plain_frames

    def test_the_stored_houses_are_what_the_baked_world_and_the_words_ask_for(self):
        self.assertEqual(whole_houses.stale(whole_houses.from_bake().files()), [], "python3 -m tools.house_lab.whole_houses")

    def test_every_choice_quotes_its_room_or_says_it_is_ours(self):
        for room, form in whole_plan.forms().items():
            for name, choice in form.items():
                if not isinstance(choice, dict):
                    continue
                with self.subTest(room=room, choice=name):
                    self.assertIn("is", choice)
                    where = choice.get("elsewhere", {"room": room, "words": choice.get("words")})
                    if where["words"]:
                        self.assertIn(where["words"], " ".join(self.world.rooms[where["room"]]["text"].split()))
                    else:
                        self.assertTrue(choice.get("ours") or choice.get("drawn"))

    def test_a_house_fills_one_roofed_room_and_nothing_else_draws_it(self):
        others = [self.world.bree, self.world.fornost, self.world.room_crowns, self.world.towers]
        baked = {room for plot in laid_town.baked("edges.json.gz")["plots"] for room in plot["rooms"]}
        head, _ = place_walls_census.read_pieces(str(laid_town.WORLD / "side_pieces.bin"))
        inside_only = {room for edge in head["inside_only"] for room in str(edge).replace(":", "|").split("|")}
        for row in self.rows:
            room = row["rooms"][0]
            with self.subTest(room=room):
                rect = self.frames[row["frame"]]["rooms"][room]
                self.assertEqual(rect[2:4], self.plans[room]["size"])
                self.assertEqual((rect[6], rect[7], rect[8]), (1.0, "kkkk", "roofed"))
                self.assertFalse(any(room in table for table in others) or room in baked)
                self.assertNotIn(room, inside_only)

    def test_the_game_takes_every_whole_plan(self):
        lids = {room: cluster for cluster in self.world.clusters.values() for room in cluster["rooms"]}
        self.assertEqual(len({room for row in self.rows for room in row["rooms"]}), sum(len(row["rooms"]) for row in self.rows))
        for row in self.rows:
            room = row["rooms"][0]
            plan = self.plans[room]
            with self.subTest(room=room):
                self.assertEqual((len(row["rooms"]), plan["offsets"]), (1, [[0, 0]]))
                self.assertTrue(plan["finish"])
                self.assertGreater(plan["wall_top"], 0)
                self.assertEqual((self.world.rooms[room]["sky"], self.world.frame_of[room]), ("roofed", row["frame"]))
                self.assertEqual(set(map(str, lids[room]["rooms"])), {room})
                self.assertFalse(lids[room]["roof"].get("unwalled"))

    def test_each_wall_is_closed_but_for_the_doorways_first_seen(self):
        for room, plan in self.plans.items():
            shown, _ = whole_houses.ways_of(self.sides, room)
            for side in SIDES:
                with self.subTest(room=room, side=side):
                    way = next((way for way in shown if way.side == side), None)
                    open_at = holes(plan, side_rows(plan, side) + [row for row in plan["miniature_ground"] if row["key"].startswith("post/")], side)
                    if way is None:
                        self.assertEqual(open_at, set())
                        self.assertEqual(plan["frames"][whole_plan.ROOM][side]["way"], [])
                        continue
                    self.assertEqual({point for point in open_at if not in_doorway(point, way)}, set())
                    self.assertGreater(len(open_at) * STEP * STEP, 0.8 * way.width * way.height)
                    stored = plan["frames"][whole_plan.ROOM][side]["way"]
                    self.assertTrue(all(abs(a - b) <= CENTIMETRE for a, b in zip(stored, way.window, strict=True)))

    def test_a_doorway_found_later_opens_only_in_its_own_part(self):
        for room, plan in self.plans.items():
            _, kept = whole_houses.ways_of(self.sides, room)
            with self.subTest(room=room):
                self.assertEqual({part["side"] for part in plan.get("doors", ())}, {way.side for way in kept})
            for way in kept:
                part = next(part for part in plan["doors"] if part["side"] == way.side)
                corners = [row for row in plan["miniature_ground"] if row["key"].startswith("post/")]
                with self.subTest(room=room, side=way.side):
                    opened = holes(plan, part["ground"] + corners, way.side)
                    self.assertGreater(len(opened) * STEP * STEP, 0.8 * way.width * way.height)
                    self.assertTrue(all(in_doorway(point, way) for point in opened))

    def test_four_corner_posts_stand_at_the_ends_of_the_walls(self):
        for room, plan in self.plans.items():
            posts = {tuple(round(float(v), 1) for v in row["key"].split("/")[2].split(",")) for row in plan["miniature_ground"] if row["key"].startswith("post/")}
            with self.subTest(room=room):
                wide, deep = whole_plan.Body(*plan["body"]).size
                self.assertEqual(posts, {(x, z) for x in (0.0, round(wide, 1)) for z in (0.0, round(deep, 1))})

    def test_every_wall_meets_the_roof(self):
        for room, plan in self.plans.items():
            roof = [dict(row, local={"origin": row["origin"]}) for row in plan["placements"] if row["part"] in ROOFING and row["shape"] == "hull"]
            high_walls = boxes(plan["placements"], {"mono_wall"})
            for side, (across, sign) in SIDES.items():
                low, high = whole_plan.Body(*plan["body"]).reach(side)
                gaps = []
                for step in range(int((high - low) / 0.5) - 1):
                    along, over = low + 0.513 + step * 0.5, sign * (reach(plan, side) - 0.007)
                    point = (along, over) if across == 0 else (over, along)
                    cuts = [cut for piece in roof if (cut := checks.hull_section(piece, *point))]
                    cuts += [(box[1], box[4]) for box in high_walls if box[0] <= point[0] <= box[3] and box[2] <= point[1] <= box[5]]
                    if not cuts or min(cut[0] for cut in cuts) > plan["wall_top"] + 0.05 or max(cut[1] for cut in cuts) <= plan["wall_top"]:
                        gaps.append(point)
                with self.subTest(room=room, side=side):
                    self.assertEqual(gaps, [])

    def test_a_chimney_stands_only_over_a_hearth_the_room_has(self):
        for room, plan in self.plans.items():
            stacks = [row for row in plan["placements"] if row["part"] == "chimney"]
            text = self.world.rooms[room]["text"]
            with self.subTest(room=room):
                self.assertEqual(len(stacks), int("hearth" in plan))
                form = whole_plan.forms()[room]
                if re.search(r"fireplace|hearth|chimney", text):
                    self.assertIn("hearth", form)
                if stacks:
                    self.assertTrue(form["hearth"].get("words") or form["hearth"].get("drawn"))
                    x, z = plan["hearth"]["at"]
                    self.assertLess(max(abs(stacks[0]["origin"][0] - x), abs(stacks[0]["origin"][2] - z)), 0.9)

    def test_no_window_stands_behind_the_hearth_or_the_shelves(self):
        for room, plan in self.plans.items():
            for side in filter(None, (plan.get("hearth", {}).get("side"), plan.get("shelves"))):
                with self.subTest(room=room, side=side):
                    self.assertFalse([row for row in side_rows(plan, side) if row["part"] == "blind_glass"])
                    self.assertNotIn(side, whole_plan.choice(whole_plan.forms()[room], "windows", {}))

    def test_the_land_shows_the_same_house_as_the_inside(self):
        for row in self.rows:
            room, space = row["rooms"][0], row["frame"]
            seen = [piece for piece in self.outsides[space]["placements"] if piece["key"].startswith(f"{room}/")]
            with self.subTest(room=room):
                self.assertEqual(roofed(seen), roofed(self.plans[room]["placements"]))
                self.assertEqual(any("barn-door" in piece["key"] for piece in seen), whole_plan.choice(whole_plan.forms()[room], "door") == "barn")
                self.assertEqual(any("stable-door" in piece["key"] for piece in seen), whole_plan.choice(whole_plan.forms()[room], "door") == "stable")

    def test_the_way_and_the_leaf_stay_those_of_the_home_the_bake_read(self):
        homes = outer_crowns.kit_plans(str(ROOT))
        self.assertEqual(set(self.outsides), {row["frame"] for row in self.rows})
        for space, drawn in self.outsides.items():
            with self.subTest(space=space):
                self.assertEqual(set(drawn), {"rooms", "key", "placements"})
                self.assertEqual([row for row in drawn["placements"] if row["part"] == "door_leaf"], [row for row in homes[space]["placements"] if row["part"] == "door_leaf"])

    def test_the_kinds_are_told_apart_by_form(self):
        forms = whole_plan.forms()
        looks = {}
        for form in forms.values():
            looks.setdefault(form["kind"], set()).add((whole_plan.choice(form, "roof")["form"], whole_plan.choice(form, "door"), "body" in form))
        for kind in ("shed", "shack", "stable", "barn", "farmhouse"):
            others = set().union(*(looks[other] for other in looks if other != kind))
            with self.subTest(kind=kind):
                self.assertFalse(looks[kind] & others - (looks["cottage"] | looks["cabin"] if kind == "farmhouse" else set()))

    def test_the_house_is_made_of_the_kit_s_textured_materials(self):
        materials = json.loads((ROOT / "data" / "house_kit" / "materials.json").read_text(encoding="utf-8"))["materials"]
        textured = {name for name, row in materials.items() if "layer" in row or "picture" in row}
        for name, rows in [(room, plan["placements"] + plan["miniature_ground"] + plan.get("yard", [])) for room, plan in self.plans.items()] + [(space, row["placements"]) for space, row in self.outsides.items()]:
            with self.subTest(name=name):
                self.assertEqual({row["material"] for row in rows if "material" in row} - textured - {GLASS}, set())


if __name__ == "__main__":
    unittest.main()
