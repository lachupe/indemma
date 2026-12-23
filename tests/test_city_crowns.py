from __future__ import annotations

import json
import os
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FORNOST_PATH = os.path.join(ROOT, "data", "house_kit", "fornost_crowns.json")

WALLS = ("wall", "wall_half", "base_course", "quoin")


def box_of(p: dict) -> tuple[list[float], list[float]]:
    wide, high, deep = p["size"]
    turned = round(p["yaw"]) % 180 == 90
    half = [(deep if turned else wide) / 2, high / 2, (wide if turned else deep) / 2]
    return [o - h for o, h in zip(p["origin"], half, strict=False)], [o + h for o, h in zip(p["origin"], half, strict=False)]


class CityCrownsTest(unittest.TestCase):
    def _check_city(self, path: str, min_buildings: int, expected_anchors: tuple[str, ...]) -> dict:
        with open(path, encoding="utf-8") as handle:
            doc = json.load(handle)
        self.assertEqual(doc.get("schema"), "house-kit-crowns-1")
        crowns = doc.get("crowns") or {}
        room_groups = doc.get("room_groups") or {}
        self.assertGreaterEqual(len(crowns), min_buildings)
        for anchor in expected_anchors:
            self.assertIn(anchor, crowns)
        for anchor, entry in crowns.items():
            placements = entry.get("placements") or []
            self.assertTrue(placements, f"empty crown for {anchor}")
            plinths = [p for p in placements if p.get("part") == "plinth"]
            glass = [p for p in placements if p.get("part") == "blind_glass"]
            self.assertGreater(len(plinths), 0, f"missing plinths for {anchor}")
            self.assertGreater(len(glass), 0, f"missing blind_glass for {anchor}")
            for rid in entry.get("rooms") or []:
                self.assertIn(rid, room_groups)
            for p in placements:
                self.assertIn("origin", p)
                self.assertIn("size", p)
                self.assertIn("shape", p)
                if p["shape"] == "hull":
                    self.assertIn("points", p)
                    self.assertIn("faces", p)
        return doc

    def test_ring_houses_are_sealed_and_use_the_city_plan(self) -> None:
        from bake.side_pieces import city_ring
        from tools.house_lab import city_crowns
        with open(os.path.join(ROOT, "data", "house_kit", "ring_houses.json"), encoding="utf-8") as handle:
            designs = json.load(handle)
        self.assertEqual(designs, city_crowns.ring_houses())
        for entries in city_ring.RING_HOUSES.values():
            for _, _, _, design in entries:
                house = designs[design]
                self.assertFalse(house["rooms"])
                parts = {p["part"] for p in house["placements"]}
                self.assertTrue({"roof_plane", "base_course", "blind_glass"} <= parts)
                self.assertFalse(any("door" in part for part in parts))

    def test_sealed_storeys_meet_across_the_whole_footprint(self) -> None:
        from tools.house_lab import city_crowns
        for levels in (1, 2, 3):
            fixture, origin = city_crowns._build_fixture("sample", "Sample", [(0, 0)], levels, "x", "gable",
                                                         "shingle", 39, door_side="", old=True)
            cover = city_crowns._extract_crown(fixture, origin, [])
            floors = [p for p in cover["placements"] if p["part"] == "ceiling"]
            self.assertEqual(len(floors), levels - 1)
            for i, floor in enumerate(sorted(floors, key=lambda p: p["origin"][1])):
                x, y, z = floor["origin"]
                w, h, d = floor["size"]
                self.assertEqual((x, z), (0, 0))
                self.assertEqual((w, d), fixture.size)
                self.assertAlmostEqual(y - h / 2, float((i - 1) * city_crowns.P.LEVEL + city_crowns.P.STOREY))
                self.assertAlmostEqual(y + h / 2, float(i * city_crowns.P.LEVEL))

    def test_the_ground_storey_closes_round_every_corner(self) -> None:
        from tools.house_lab import city_crowns
        half = float(city_crowns.P.CELL) / 2
        with open(FORNOST_PATH, encoding="utf-8") as handle:
            houses = dict(json.load(handle)["crowns"])
        with open(os.path.join(ROOT, "data", "house_kit", "ring_houses.json"), encoding="utf-8") as handle:
            houses.update(json.load(handle))
        def side_of(key: str) -> str:
            for part in key.split("/"):
                name = part.split("-")[0]
                if name in ("north", "south", "east", "west"):
                    return name
            return ""

        for name, house in houses.items():
            ground = [box_of(p) for p in house["placements"] if p.get("ground") and p["shape"] == "box" and p["part"] != "plinth"]
            walls = [(p, box_of(p)) for p in house["placements"] if p["part"] in WALLS and p["role"] == "exterior"]
            under = max(high[1] for (_, high), p in ((box_of(p), p) for p in house["placements"]) if p.get("ground") and p["role"] == "exterior" and p["part"] in WALLS) - 0.05
            for axis, along, sides in ((0, 2, ("west", "east")), (2, 0, ("north", "south"))):
                for hand, side in zip((-1, 1), sides, strict=True):
                    faces: dict[float, list] = {}
                    for p, box in walls:
                        if side_of(p["key"]) != side:
                            continue
                        face = round(box[1][axis] if hand > 0 else box[0][axis], 3)
                        faces.setdefault(face, []).append(box)
                    for face, own in faces.items():
                        self.assertAlmostEqual(face % (2 * half), half, places=3, msg=f"{name} stands off its cell")
                        inside = face - hand * 0.02
                        first = min(low[along] for low, _ in own)
                        last = max(high[along] for _, high in own)
                        spans = sorted((low[along], high[along]) for low, high in ground
                                       if low[axis] < inside < high[axis] and low[1] < under < high[1]
                                       and high[axis] - low[axis] <= 1.5 and high[along] > first and low[along] < last)
                        self.assertTrue(spans, f"{name} has no ground wall on its {side} face")
                        reach = first
                        for start, end in spans:
                            self.assertLessEqual(start, reach + 1e-3, f"{name} has a slit in its wall")
                            reach = max(reach, end)
                        self.assertGreaterEqual(reach, last - 1e-3, name)

    def test_requested_street_plots_have_sealed_fronts(self) -> None:
        from tools.house_lab import city_crowns
        with open(os.path.join(ROOT, "data", "house_kit", "street_plots.json"), encoding="utf-8") as handle:
            plots = json.load(handle)
        designs = city_crowns.ring_houses()
        for key in ("mume:12905908", "mume:3061762", "mume:7826068"):
            self.assertEqual(plots[key]["side"], "north")
            house = designs[plots[key]["design"]]
            self.assertFalse(house["rooms"])
            parts = {p["part"] for p in house["placements"]}
            self.assertTrue({"roof_plane", "base_course", "blind_glass"} <= parts)
            self.assertFalse(any("door" in part for part in parts))

    def test_fornost_crowns_valid(self) -> None:
        doc = self._check_city(FORNOST_PATH, 13, ("3914", "3888", "3858", "3929"))
        crowns = doc["crowns"]
        self.assertNotIn("3926", crowns)
        self.assertNotIn("3916", crowns)
        has_parapet = any(
            p.get("part") == "roof_parapet"
            for entry in crowns.values()
            for p in entry["placements"]
        )
        has_thatch = any(
            p.get("material") == "thatch"
            for entry in crowns.values()
            for p in entry["placements"]
        )
        self.assertTrue(has_parapet)
        self.assertTrue(has_thatch)

    def test_fornost_crowns_stand_at_their_authored_footing(self) -> None:
        from tools.house_lab import city_crowns
        level = float(city_crowns.P.LEVEL)
        with open(FORNOST_PATH, encoding="utf-8") as handle:
            crowns = json.load(handle)["crowns"]
        self.assertTrue(crowns)
        for anchor, entry in crowns.items():
            placements = entry["placements"]
            feet = [p for p in placements if p.get("ground") and p["part"] in ("wall", "wall_half", "base_course")]
            self.assertTrue(feet, anchor)
            bottoms = [p["origin"][1] - p["size"][1] / 2 + level for p in feet]
            tops = [p["origin"][1] + p["size"][1] / 2 + level for p in feet]
            self.assertAlmostEqual(min(bottoms), 0.0, places=4, msg=anchor)
            self.assertAlmostEqual(max(tops), entry["wall_top"], places=4, msg=anchor)
            plinths = [p for p in placements if p.get("ground") and p["part"] == "plinth"]
            self.assertTrue(plinths, anchor)
            self.assertLess(min(p["origin"][1] - p["size"][1] / 2 + level for p in plinths), 0.0, anchor)
            self.assertGreater(max(p["origin"][1] + p["size"][1] / 2 + level for p in plinths), 0.0, anchor)
            by_key = {p["key"]: p for p in placements}
            glass = [p for p in placements if p["part"] == "blind_glass"]
            self.assertTrue(glass, anchor)
            for pane in glass:
                prefix = pane["key"][:-6]
                self.assertIn(prefix + "/hood", by_key, anchor)
                self.assertIn(prefix + "/sill-ledge", by_key, anchor)
                hood = by_key[prefix + "/hood"]
                ledge = by_key[prefix + "/sill-ledge"]
                hood_bottom = hood["origin"][1] - hood["size"][1] / 2 + level
                ledge_top = ledge["origin"][1] + ledge["size"][1] / 2 + level
                pane_bottom = pane["origin"][1] - pane["size"][1] / 2 + level
                pane_top = pane["origin"][1] + pane["size"][1] / 2 + level
                self.assertGreaterEqual(pane_bottom, ledge_top - 0.05, (anchor, pane["key"]))
                self.assertLessEqual(pane_top, hood_bottom + 0.05, (anchor, pane["key"]))
                self.assertLess(pane_bottom, pane_top, (anchor, pane["key"]))


class FilledComponentsTest(unittest.TestCase):
    def row(self, x, y, w, h, storey=0, sky="roofed"):
        return [x, y, w, h, storey, 0.0, 1.0, "kkkk", sky, "CITY", "", ""]

    def frame(self, rows, exits, space="space:fornost-erain"):
        rooms = {rid: {"exits": {side: {"target": target} for side, target in ways.items()}, "look": {"server_id": None}}
                 for rid, ways in exits.items()}
        return {"frames": {space: {"rooms": rows}}}, rooms

    def test_two_halves_and_a_whole_cell_in_one_component_are_kept(self):
        from tools.house_lab import city_crowns
        ed, rooms = self.frame(
            {"1": self.row(217.5, -13.5, 1.0, 1.0), "2": self.row(218.5, -13.5, 0.5, 1.0), "3": self.row(219.0, -13.5, 0.5, 1.0)},
            {"1": {"east": "2"}, "2": {"west": "1", "east": "3"}, "3": {"west": "2"}},
        )
        _, kept = city_crowns._collect_components(ed, rooms, "space:fornost-erain", whole_cells=True)
        self.assertEqual(kept, [["1", "2", "3"]])

    def test_a_component_with_a_hole_or_a_lone_half_is_dropped(self):
        from tools.house_lab import city_crowns
        hole = self.frame(
            {"1": self.row(217.5, -13.5, 0.5, 0.5), "2": self.row(218.0, -13.5, 0.5, 0.5), "3": self.row(217.5, -13.0, 0.5, 0.5)},
            {"1": {"east": "2"}, "2": {"west": "1", "east": "3"}, "3": {"west": "2"}},
        )
        lone = self.frame({"1": self.row(217.5, -13.5, 0.5, 1.0)}, {"1": {}})
        for ed, rooms in (hole, lone):
            with self.subTest(rows=ed["frames"]["space:fornost-erain"]["rooms"]):
                _, kept = city_crowns._collect_components(ed, rooms, "space:fornost-erain", whole_cells=True)
                self.assertEqual(kept, [])

    def test_tharbad_still_drops_the_filled_half_cell_component(self):
        from tools.house_lab import city_crowns
        ed, rooms = self.frame(
            {"1": self.row(217.5, -13.5, 1.0, 1.0), "2": self.row(218.5, -13.5, 0.5, 1.0), "3": self.row(219.0, -13.5, 0.5, 1.0)},
            {"1": {"east": "2"}, "2": {"west": "1", "east": "3"}, "3": {"west": "2"}},
            "space:tharbad",
        )
        _, kept = city_crowns._collect_components(ed, rooms, "space:tharbad")
        self.assertEqual(kept, [])

    def test_a_component_with_a_leaves_or_joined_row_is_skipped(self):
        from tools.house_lab import city_crowns
        ed, rooms = self.frame(
            {"1": self.row(217.5, -13.5, 1.0, 1.0), "2": self.row(218.5, -13.5, 0.5, 1.0), "3": self.row(219.0, -13.5, 0.5, 1.0)},
            {"1": {"east": "2"}, "2": {"west": "1", "east": "3"}, "3": {"west": "2"}},
        )
        for table in ({"own_plans": {"space:fornost-erain": {"leaves": {"mm:2": {"room": "2"}}}}},
                      {"joined": {"houses": [{"rooms": ["mm:1", "mm:3"]}]}}):
            with self.subTest(table=table), mock.patch.object(city_crowns.plot_house, "table", return_value=table):
                _, kept = city_crowns._collect_components(ed, rooms, "space:fornost-erain", whole_cells=True)
                self.assertEqual(kept, [])

    def test_a_new_component_leaves_the_specs_of_the_old_ones_unchanged(self):
        from tools.house_lab import city_crowns
        ed, rooms = self.frame(
            {"4": self.row(217.5, -13.5, 0.5, 1.0), "5": self.row(218.0, -13.5, 0.5, 1.0),
             "20": self.row(220.5, -13.5, 1.0, 1.0)},
            {"4": {"east": "5"}, "5": {"west": "4"}, "20": {}},
        )
        _, kept = city_crowns._collect_components(ed, rooms, "space:fornost-erain", whole_cells=True)
        self.assertEqual([comp[0] for comp in kept], ["20", "4"])

    def test_no_roof_cell_stands_under_a_room_above(self):
        from tools.house_lab import city_crowns
        ed, _ = self.frame(
            {"1": self.row(217.5, -13.5, 1.0, 1.0), "2": self.row(218.5, -13.5, 1.0, 1.0),
             "3": self.row(217.5, -13.5, 1.0, 1.0, storey=1)},
            {},
        )
        frooms = ed["frames"]["space:fornost-erain"]["rooms"]
        self.assertEqual(city_crowns._roof_cells(["1", "2"], frooms), [(219, -13)])
        with open(FORNOST_PATH, encoding="utf-8") as handle:
            crown = json.load(handle)["crowns"]["3863"]
        for p in crown["placements"]:
            if p["layer"] != "roof":
                continue
            low, high = box_of(p)
            self.assertFalse(low[0] < 8.0 and high[0] > -8.0 and low[2] < 8.0 and high[2] > -8.0, p["key"])


if __name__ == "__main__":
    unittest.main()
