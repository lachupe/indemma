# reads: world
from __future__ import annotations

import json
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT), str(ROOT / "tools")]

from bake.edges.plots_beside import concealed  # noqa: E402
from bake.tools import place_walls_census  # noqa: E402
from bake.ways import way_records  # noqa: E402
from tools import house_drawers  # noqa: E402
from tools.house_lab import checks, laid_town, plot_houses, whole_houses  # noqa: E402

HALF_CELL = 8.0
STEP = 0.1
JOINT = 0.02
SIDES = {"north": (0, -1), "south": (0, 1), "east": (1, 1), "west": (1, -1)}
CLOSING = {"wall", "wall_half", "plain_end", "window", "blind_glass", "window_pane", "post_outside", "door", "plinth", "sill_beam"}
ROOFING = {"roof_plane", "gable", "thatch_eave"}
GLASS = "glass"


def boxes(rows: list[dict], parts: set[str]) -> list[tuple]:
    return [checks.extents(row) for row in rows if row["part"] in parts and row["shape"] == "box"]


def on_side(box: tuple, side: str, half: float) -> bool:
    across, sign = SIDES[side]
    low, high = (box[2], box[5]) if across == 0 else (box[0], box[3])
    return min(low * sign, high * sign) < half + 0.5 and max(low * sign, high * sign) > half - 0.3


def outer_face(ground: list[dict], side: str, half: float) -> float:
    across, sign = SIDES[side]
    at = 2 - 2 * across
    return max(max(box[at] * sign, box[at + 3] * sign) for box in boxes(ground, {"wall", "wall_half", "plain_end"}) if on_side(box, side, half))


def holes(ground: list[dict], side: str, half: float, top: float) -> set[tuple[int, int]]:
    at = SIDES[side][0]
    spans = [(box[at * 2], box[at * 2 + 3], box[1], box[4]) for box in boxes(ground, CLOSING) if on_side(box, side, half)]
    reach = round((half - 0.05) / STEP)
    return {(along, up) for along in range(-reach, reach + 1) for up in range(2, int((top - 0.05) / STEP))
            if not any(low - JOINT <= along * STEP <= high + JOINT and foot - 1e-3 <= up * STEP <= head + 1e-3 for low, high, foot, head in spans)}


def openings(ways: list[dict], room: str, hidden: bool) -> dict[str, dict]:
    found = {}
    for way in ways:
        faces = list(way["faces"].values())
        if concealed(faces) == hidden:
            found.update({face["dir"]: face["window"] for face in faces if face["room"] == room and face["dir"] in SIDES})
    return found


def in_doorway(point: tuple[int, int], side: str, window: dict) -> bool:
    along, up = point[0] * STEP, point[1] * STEP
    middle = window["at"][0] if side in ("north", "south") else -window["at"][1]
    return abs(along - middle) <= window["width"] / 2 + 1e-3 and up <= window["height"] + 1e-3


class WholeHouses(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.rows = whole_houses.stored()
        cls.plans = {row["rooms"][0]: json.loads((plot_houses.OUT / f"{row['design']}.json").read_text(encoding="utf-8")) for row in cls.rows}
        cls.ways = list(way_records.read_sides(way_records.path_in(laid_town.WORLD)).values())
        cls.world = house_drawers.Baked(str(laid_town.WORLD.parents[1]))
        cls.frames = cls.world.plain_frames

    def test_the_stored_houses_are_what_the_baked_world_asks_for(self):
        self.assertEqual(whole_houses.OUT.read_text(encoding="utf-8"), whole_houses.text_of(whole_houses.from_bake()), "python3 -m tools.house_lab.whole_houses")

    def test_every_house_file_is_what_its_name_builds(self):
        for row in self.rows:
            with self.subTest(room=row["rooms"][0]):
                self.assertEqual((plot_houses.OUT / f"{row['design']}.json").read_text(encoding="utf-8"), plot_houses.text_of(row["design"]))

    def test_every_house_stands_for_the_words_of_its_room(self):
        for row in self.rows:
            with self.subTest(room=row["rooms"][0]):
                self.assertIn(row["words"], " ".join(self.world.rooms[row["rooms"][0]]["text"].split()))

    def test_a_house_fills_one_roofed_room_at_full_scale_and_nothing_else_draws_it(self):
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
                self.assertEqual([set(cluster["rooms"]) for cluster in self.world.clusters.values() if room in cluster["rooms"]], [{room}])
                self.assertFalse(any(room in table for table in others) or room in baked)
                self.assertNotIn(room, inside_only)

    def test_each_wall_is_closed_but_for_the_doors_a_player_may_see(self):
        for room, plan in self.plans.items():
            seen, unseen = openings(self.ways, room, False), openings(self.ways, room, True)
            for side in SIDES:
                with self.subTest(room=room, side=side):
                    half = HALF_CELL * plan["size"][0]
                    open_at = holes(plan["miniature_ground"], side, half, plan["wall_top"])
                    if side in seen and side not in unseen:
                        self.assertEqual([point for point in open_at if not in_doorway(point, side, seen[side])], [])
                        clear = {point for point in open_at if in_doorway(point, side, seen[side])}
                        self.assertGreater(len(clear) * STEP * STEP, 0.6 * seen[side]["width"] * seen[side]["height"])
                    else:
                        self.assertEqual(open_at, set())

    def test_a_hidden_door_is_told_apart_and_never_in_the_house_as_first_seen(self):
        for row in self.rows:
            room, plan = row["rooms"][0], self.plans[row["rooms"][0]]
            unseen = openings(self.ways, room, True)
            with self.subTest(room=room):
                self.assertEqual({part["side"] for part in plan.get("doors", ())}, set(unseen))
                self.assertFalse(plan.get("painted"))
                bare = plot_houses.crown_of(plot_houses.plots.Plot.read(row["design"]).base)
                self.assertEqual(json.loads(json.dumps([bare["placements"], bare["miniature_ground"]])), [plan["placements"], plan["miniature_ground"]])

    def test_every_wall_meets_the_roof(self):
        for room, plan in self.plans.items():
            roof = [dict(row, local={"origin": row["origin"]}) for row in plan["placements"] if row["part"] in ROOFING and row["shape"] == "hull"]
            half, top = HALF_CELL * plan["size"][0], plan["wall_top"]
            for side, (across, sign) in SIDES.items():
                with self.subTest(room=room, side=side):
                    face, gaps = outer_face(plan["miniature_ground"], side, half), []
                    for step in range(round(-half / 0.5) + 1, round(half / 0.5)):
                        along, over = step * 0.5 + 0.013, sign * (face - 0.007)
                        point = (along, over) if across == 0 else (over, along)
                        cuts = [cut for piece in roof if (cut := checks.hull_section(piece, *point))]
                        if not cuts or min(cut[0] for cut in cuts) > top + 0.05 or max(cut[1] for cut in cuts) <= top:
                            gaps.append(point)
                    self.assertEqual(gaps, [])

    def test_the_house_is_made_of_the_kit_s_textured_materials(self):
        materials = json.loads((ROOT / "data" / "house_kit" / "materials.json").read_text(encoding="utf-8"))["materials"]
        textured = {name for name, row in materials.items() if "layer" in row or "picture" in row}
        for room, plan in self.plans.items():
            with self.subTest(room=room):
                self.assertEqual({row["material"] for row in [*plan["placements"], *plan["miniature_ground"]]} - textured - {GLASS}, set())


if __name__ == "__main__":
    unittest.main()
