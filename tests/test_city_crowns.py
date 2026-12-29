# reads: world
from __future__ import annotations

import gzip
import json
import os
import unittest
from typing import ClassVar
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FORNOST_PATH = os.path.join(ROOT, "data", "house_kit", "fornost_crowns.json")

WALLS = ("wall", "wall_half", "base_course", "quoin", "ashlar", "ashlar_half", "pier_corner", "pier_wall", "pier_inner")


def box_of(p: dict) -> tuple[list[float], list[float]]:
    wide, high, deep = p["size"]
    turned = round(p["yaw"]) % 180 == 90
    half = [(deep if turned else wide) / 2, high / 2, (wide if turned else deep) / 2]
    return [o - h for o, h in zip(p["origin"], half, strict=False)], [o + h for o, h in zip(p["origin"], half, strict=False)]


def hidden_way(a: str, dir_a: str, b: str, dir_b: str) -> dict:
    return {"a": a, "b": b, "dir_a": dir_a, "dir_b": dir_b, "discovery": {"hidden": True, "secret": True, "secret_a": True, "secret_b": True}}


def gaps_in(crown: dict, side: str, height: float, length: float) -> list[tuple[float, float]]:
    from tools.house_lab import city_crowns
    along, across, line = (0, 2, 8.0) if side == "south" else (2, 0, max(box_of(p)[1][0] for p in crown["placements"] if p["part"] == "plinth"))
    spans = []
    for piece in crown["placements"]:
        if piece["shape"] != "box":
            continue
        low, high = box_of(piece)
        lift = float(city_crowns.P.LEVEL)
        if low[1] + lift <= height <= high[1] + lift and low[across] <= line + 0.3 and high[across] >= line - 0.35:
            spans.append((low[along], high[along]))
    found, reached = [], -8.0
    for low, high in sorted(spans):
        if low > reached + 0.01:
            found.append((round(reached, 3), round(low, 3)))
        reached = max(reached, high)
    if reached < length - 8.0 - 0.01:
        found.append((round(reached, 3), length - 8.0))
    return found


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
            self.assertGreater(len(plinths), 0, f"missing plinths for {anchor}")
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

    def test_the_plots_the_words_call_white_are_drawn_white(self) -> None:
        def read(name: str) -> dict:
            with open(os.path.join(ROOT, "data", "house_kit", name), encoding="utf-8") as handle:
                return json.load(handle)

        plots, designs, looks = read("street_plots.json"), read("ring_houses.json"), read("materials.json")
        means = {layer["id"]: layer["mean"] for layer in looks["layers"]}

        def linear(tone: str) -> list[float]:
            shares = [int(tone[i:i + 2], 16) / 255 for i in (0, 2, 4)]
            return [share / 12.92 if share <= 0.04045 else ((share + 0.055) / 1.055) ** 2.4 for share in shares]

        def drawn(material: str, colour: str) -> list[float]:
            look = looks["materials"][material]
            mean = linear(means[look["layer"]])
            grain = mean[0] * 0.299 + mean[1] * 0.587 + mean[2] * 0.114
            grain += (0.78 - grain) * (0.5 + 0.5 * look.get("even", 0.0))
            return [(each + (grain - each) * look["coat"]) * tint for each, tint in zip(mean, linear(colour), strict=True)]

        def light(tone: list[float]) -> float:
            return tone[0] * 0.2126 + tone[1] * 0.7152 + tone[2] * 0.0722

        bare = light(drawn("stone", looks["materials"]["stone"]["tint"]))
        for key in ("mume:12905908", "mume:3061762"):
            house = designs[plots[key]["design"]]
            walls = [p for p in house["placements"] if p["part"] in ("base_course", "gable") and p["role"] != "anchor"]
            self.assertTrue(walls)
            for wall in walls:
                tone = drawn(wall["material"], wall["colour"])
                self.assertGreater(light(tone), 1.3 * bare, key)
                self.assertGreater(min(tone), 0.7 * max(tone), key)

    def test_fornost_crowns_valid(self) -> None:
        doc = self._check_city(FORNOST_PATH, 13, ("3914", "3888", "3858", "3929", "3863", "3870"))
        crowns = doc["crowns"]
        self.assertNotIn("3926", crowns)
        self.assertNotIn("3916", crowns)
        groups = doc["room_groups"]
        seen = set()
        for entry in crowns.values():
            members = entry.get("rooms") or []
            self.assertTrue(members)
            for rid in members:
                self.assertEqual(groups.get(rid), members)
                self.assertNotIn(rid, seen)
                seen.add(rid)
        self.assertEqual(set(groups), seen)
        walls = [entry for entry in crowns.values() if any(p["part"] == "roof_walk" for p in entry["placements"])]
        self.assertEqual(len(walls), 1)
        self.assertFalse(any(p["part"] in ("blind_glass", "window", "arrow_slit") for p in walls[0]["placements"]))
        with gzip.open(os.path.join(ROOT, "data", "world", "edges.json.gz"), "rt", encoding="utf-8") as handle:
            edge_table = json.load(handle)
        wall_rooms = set(walls[0]["rooms"])
        frame_rooms = edge_table["frames"]["space:fornost-erain"]["rooms"]
        open_ways = [edge for edge in edge_table["edges"]
                     if edge.get("kind") in ("open", "opening", "door") and edge.get("b")
                     and ((str(edge["a"]) in wall_rooms) != (str(edge["b"]) in wall_rooms))
                     and str(edge["a"]) in frame_rooms and str(edge["b"]) in frame_rooms
                     and not (edge.get("discovery") or {}).get("hidden")]
        portals = [p for p in walls[0]["placements"] if p["part"] in ("portal", "gate_arch") and p["shape"] == "anchor"]
        self.assertEqual(len(portals), len(open_ways))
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
            feet = [p for p in placements if p.get("ground") and p["part"] in (
                "wall", "wall_half", "base_course", "ashlar", "ashlar_half", "pier_corner", "pier_wall", "pier_inner")]
            self.assertTrue(feet, anchor)
            bottoms = [p["origin"][1] - p["size"][1] / 2 + level for p in feet]
            self.assertAlmostEqual(min(bottoms), 0.0, places=4, msg=anchor)
            body = [p for p in placements if p["part"] in city_crowns.WALL_BODY_PARTS]
            self.assertTrue(body, anchor)
            real_top = max(p["origin"][1] + p["size"][1] / 2 + level for p in body)
            self.assertAlmostEqual(real_top, entry["wall_top"], places=4, msg=anchor)
            self.assertAlmostEqual(city_crowns._wall_top(entry), entry["wall_top"], places=4, msg=anchor)
            plinths = [p for p in placements if p.get("ground") and p["part"] == "plinth"]
            self.assertTrue(plinths, anchor)
            self.assertLess(min(p["origin"][1] - p["size"][1] / 2 + level for p in plinths), 0.0, anchor)
            self.assertGreater(max(p["origin"][1] + p["size"][1] / 2 + level for p in plinths), 0.0, anchor)
            by_key = {p["key"]: p for p in placements}
            glass = [p for p in placements if p["part"] == "blind_glass"]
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

    def test_a_wall_cell_with_a_room_above_joins_the_wall_body(self):
        from tools.house_lab import city_crowns
        ed, _ = self.frame(
            {"1": self.row(217.5, -13.5, 1.0, 1.0), "2": self.row(218.5, -13.5, 1.0, 1.0),
             "3": self.row(217.5, -13.5, 1.0, 1.0, storey=1), "4": self.row(218.5, -12.5, 1.0, 1.0)},
            {},
        )
        frooms = ed["frames"]["space:fornost-erain"]["rooms"]
        bodies = city_crowns._split_bodies(["1", "2", "4"], frooms)
        self.assertEqual([(kind, body) for kind, body, _cells in bodies], [("wall", ["1", "2"]), ("building", ["4"])])
        wall_cells = bodies[0][2]
        self.assertIn(city_crowns._room_cell(frooms["1"]), wall_cells)
        fixture = city_crowns._wall_fixture(wall_cells)
        crown = city_crowns._extract_crown(
            fixture, city_crowns._anchor_at(wall_cells, wall_cells[0]), ["1", "2"],
            stone_colour=city_crowns.FORNOST_WALL_TONE,
            placements_of=lambda rows: city_crowns._wall_placements(wall_cells, rows),
        )
        cells = {city_crowns._room_cell(frooms[rid]) for rid in ("1", "2")}
        self.assertEqual(len(cells), 2)
        roof = [box_of(p) for p in crown["placements"] if p["part"] == "roof_walk"]
        self.assertTrue(roof)
        low, high = roof[0]
        self.assertGreater(high[0] - low[0], 16.0)


class GarrisonBodiesTest(unittest.TestCase):
    def row(self, x, y, w, h, storey=0, sky="roofed"):
        return [x, y, w, h, storey, 0.0, 1.0, "kkkk", sky, "CITY", "", ""]

    def frames(self, rows):
        return {"frames": {"space:fornost-erain": {"rooms": rows}}}

    def test_a_whole_cell_component_splits_on_the_row_of_a_room_above(self):
        from tools.house_lab import city_crowns
        rows = {
            "1": self.row(217.5, -13.5, 1.0, 1.0),
            "2": self.row(218.5, -13.5, 1.0, 1.0),
            "3": self.row(219.5, -13.5, 1.0, 1.0),
            "4": self.row(220.5, -13.5, 1.0, 1.0),
            "10": self.row(218.5, -12.5, 1.0, 0.5),
            "11": self.row(218.5, -12.0, 1.0, 0.5),
            "12": self.row(219.5, -12.5, 1.0, 0.5),
            "13": self.row(219.5, -12.0, 1.0, 0.5),
            "14": self.row(220.5, -12.5, 1.0, 0.5),
            "15": self.row(220.5, -12.0, 1.0, 0.5),
            "16": self.row(221.5, -12.5, 1.0, 1.0),
            "99": self.row(217.5, -13.5, 1.0, 1.0, storey=1),
        }
        bodies = city_crowns._split_bodies(["1", "2", "3", "4", "10", "11", "12", "13", "14", "15", "16"], rows)
        self.assertEqual([body[0] for body in bodies], ["wall", "building"])
        self.assertEqual(bodies[0][1], ["1", "2", "3", "4"])
        self.assertEqual(len(bodies[0][2]), 4)
        self.assertEqual(bodies[1][1], ["10", "11", "12", "13", "14", "15", "16"])
        self.assertEqual(len(bodies[1][2]), 4)
        flat = {"1": self.row(10.5, 0.5, 1.0, 1.0), "2": self.row(11.5, 0.5, 1.0, 1.0)}
        kept = city_crowns._split_bodies(["1", "2"], flat)
        self.assertEqual([(body[0], body[1]) for body in kept], [("house", ["1", "2"])])

    def test_wall_body_is_a_windowless_pale_battlemented_walk(self):
        from tools.house_lab import city_crowns
        cells = [(10, 0), (11, 0), (12, 0)]
        fixture = city_crowns._wall_fixture(cells)
        crown = city_crowns._extract_crown(
            fixture, city_crowns._anchor_at(cells, cells[0]), ["2", "3", "4"],
            stone_colour=city_crowns.FORNOST_WALL_TONE,
            placements_of=lambda rows: city_crowns._wall_placements(cells, rows),
        )
        top = round(float(city_crowns.CITY_WALL_HEIGHT), 4)
        self.assertEqual(city_crowns._wall_top(crown), top)
        parts = {p["part"] for p in crown["placements"]}
        self.assertFalse(parts & {"window", "arrow_slit", "blind_glass", "door"})
        roof = [p for p in crown["placements"] if p["layer"] == "roof"]
        self.assertTrue(roof)
        self.assertTrue(all(p.get("colour") == city_crowns.FORNOST_WALL_TONE for p in roof))
        walk = next(p for p in roof if p["part"] == "roof_walk")
        self.assertEqual(walk["material"], "stone")
        high = {p["part"]: box_of(p)[1][1] + float(city_crowns.P.LEVEL) for p in roof}
        self.assertAlmostEqual(high["roof_walk"], top, places=4)
        north = [p for p in roof if p["key"].startswith("battlement/north/")]
        south = [p for p in roof if p["key"].startswith("battlement/south/")]
        self.assertEqual([p["part"] for p in north], ["parapet"])
        self.assertEqual(south[0]["part"], "parapet")
        self.assertGreater(len([p for p in south if p["part"] == "merlon"]), 1)
        self.assertTrue(all(p["part"] in ("parapet", "merlon") for p in south))
        self.assertFalse(any(p["key"].startswith(("battlement/east/", "battlement/west/")) for p in roof))
        north_top = max(box_of(p)[1][1] for p in north) + float(city_crowns.P.LEVEL)
        self.assertGreater(north_top, top)
        north_boxes = [box_of(p) for p in north]
        self.assertAlmostEqual(min(b[0][0] for b in north_boxes), -8.0, places=4)
        self.assertAlmostEqual(max(b[1][0] for b in north_boxes), 40.0, places=4)
        south_boxes = [box_of(p) for p in south]
        self.assertTrue(all(b[0][1] + float(city_crowns.P.LEVEL) >= top - 1e-4 for b in south_boxes))
        breast = box_of(south[0])
        self.assertAlmostEqual(breast[0][1] + float(city_crowns.P.LEVEL), top, places=4)
        self.assertAlmostEqual(breast[0][0], -8.0, places=4)
        self.assertAlmostEqual(breast[1][0], 40.0, places=4)
        merlons = [box_of(p) for p in south if p["part"] == "merlon"]
        self.assertTrue(all(b[0][0] >= -8.0 - 1e-4 and b[1][0] <= 40.0 + 1e-4 for b in merlons))
        self.assertTrue(all(b[0][1] + float(city_crowns.P.LEVEL) >= top + float(city_crowns.P.BREAST) - 1e-4 for b in merlons))
        self.assertGreater(min(b[0][0] for b in merlons), -8.0)
        self.assertLess(max(b[1][0] for b in merlons), 40.0)
        self.assertGreater(max(b[0][0] for b in merlons) - min(b[0][0] for b in merlons), 30.0)

    COURSE: ClassVar[dict] = {"parts": [
        {"kind": "stone", "points": [[20.5, 6.5], [20.5, -2.5], [5.5, -2.5]], "reason": "quoted"},
        {"kind": "palisade", "points": [[5.5, -2.5], [5.5, 6.5], [20.5, 6.5]], "reason": "quoted"}], "towers": []}

    def walked(self, cells, course):
        from tools.house_lab import city_crowns
        crown = city_crowns._extract_crown(
            city_crowns._wall_fixture(cells), (0.0, 0.0), ["2"], stone_colour=city_crowns.FORNOST_WALL_TONE,
            placements_of=lambda rows: city_crowns._wall_placements(cells, rows, city_crowns._ring_runs(cells, [course])),
        )
        level = float(city_crowns.P.LEVEL)
        boxes = [(p["key"], *box_of(p)) for p in crown["placements"] if p["layer"] == "roof" or p["part"] in city_crowns.WALL_BODY_PARTS]
        return [(key, low, high, high[1] + level) for key, low, high in boxes]

    def tops_at(self, boxes, x, z):
        return [top for _key, low, high, top in boxes if low[0] < x < high[0] and low[2] < z < high[2]]

    def test_the_ring_wall_owns_the_merlons_where_it_runs_along_the_row_and_the_walks_meet(self):
        from tools.house_lab import city_crowns
        cells = [(10, -2), (11, -2), (12, -2)]
        self.assertEqual(city_crowns._ring_runs(cells, [self.COURSE]), {"south": ((0.0, 48.0),)})
        boxes = self.walked(cells, self.COURSE)
        self.assertFalse([b[0] for b in boxes if b[0].startswith("battlement/south")])
        self.assertTrue([b[0] for b in boxes if b[0].startswith("battlement/north")])
        walk = float(city_crowns.CITY_WALL_HEIGHT)
        for x in (0.2, 0.6, 1.5, 20.3, 46.5, 47.4, 47.9):
            for z in (1.3, 8.1, 14.9, 15.2, 15.5, 15.8, 15.99):
                tops = self.tops_at(boxes, x, z)
                self.assertTrue(tops, (x, z))
                self.assertAlmostEqual(max(tops), walk, places=4, msg=(x, z))
        flat = [(low, high) for _key, low, high, top in boxes if abs(top - walk) < 1e-3]
        for i, (low, high) in enumerate(flat):
            for other_low, other_high in flat[i + 1:]:
                over = [min(high[k], other_high[k]) - max(low[k], other_low[k]) for k in (0, 2)]
                self.assertLessEqual(min(over), 1e-3, (low, high, other_low, other_high))

    def test_a_row_the_ring_wall_leaves_half_way_keeps_its_battlement_on_the_rest(self):
        from tools.house_lab import city_crowns
        cells = [(19, -2), (20, -2), (21, -2), (22, -2)]
        self.assertEqual(city_crowns._ring_runs(cells, [self.COURSE]), {"south": ((0.0, 32.0),)})
        south = [b for b in self.walked(cells, self.COURSE) if b[0].startswith("battlement/south")]
        self.assertAlmostEqual(min(b[1][0] for b in south), 32.0, places=4)
        self.assertAlmostEqual(max(b[2][0] for b in south), 64.0, places=4)
        self.assertGreater(len(south), 10)

    def test_only_a_stone_run_on_the_rows_own_edge_joins_it(self):
        from tools.house_lab import city_crowns
        for cells in ([(10, -1), (11, -1)], [(10, -3), (11, -3)], [(10, 6), (11, 6)]):
            self.assertEqual(city_crowns._ring_runs(cells, [self.COURSE]), {}, cells)
        self.assertEqual(city_crowns._ring_runs([(10, -2)], []), {})

    def test_the_written_rows_battlements_leave_the_ring_courses_edge_free(self):
        from tools.house_lab import city_crowns
        crowns = json.loads(city_crowns.FORNOST_OUT.read_text(encoding="utf-8"))["crowns"]
        course = city_crowns.ring_course.read(city_crowns.OVERLAYS)[city_crowns.FORNOST]
        with gzip.open(city_crowns.EDGES_PATH, "rt", encoding="utf-8") as handle:
            frooms = json.load(handle)["frames"][city_crowns.FORNOST]["rooms"]
        rows = [c for c in crowns.values() if c["key"] == "fornost-wall-row"]
        self.assertTrue(rows)
        for crown in rows:
            cells = sorted({city_crowns._room_cell(frooms[rid]) for rid in crown["rooms"]})
            for side, runs in city_crowns._ring_runs(cells, course).items():
                sides = [p["key"] for p in crown["placements"] if p["key"].startswith(f"battlement/{side}")]
                width = (cells[-1][0] - cells[0][0] + 1) * 16
                self.assertEqual(bool(sides), bool(city_crowns._free_runs(width, runs)), sides)

    def test_building_body_is_a_two_storey_stone_house_with_high_small_windows(self):
        from tools.house_lab import city_crowns
        cells = [(10, 0), (11, 0), (12, 0), (13, 0)]
        touch = city_crowns._touch_span(cells, [(10, -1), (11, -1), (12, -1)])
        window_sides = {(10, 0): {"north", "west"}, (11, 0): {"south"}, (13, 0): {"east"}}
        fixture = city_crowns._building_fixture("madeup-house", "Made up stone house", cells, {"west"}, touch, window_sides)
        self.assertEqual(sorted((o.side, o.at) for o in fixture.openings),
                         [("east", city_crowns.q(8)), ("north", city_crowns.q(8))])
        self.assertTrue(all(o.kind == "window" and "-s1-" in o.room for o in fixture.openings))
        crown = city_crowns._extract_crown(
            fixture, city_crowns._anchor_at(cells, cells[0]), ["10", "11"],
            stone_colour=city_crowns.FORNOST_HOUSE_TONE, shutter_colour=city_crowns.FORNOST_SHUTTER_TONE,
            placements_of=city_crowns._building_placements,
        )
        self.assertEqual(crown["family"], "castle")
        parts = {p["part"] for p in crown["placements"]}
        self.assertTrue({"ashlar", "plinth", "gable", "roof_plane", "ridge", "blind_glass"} <= parts)
        self.assertTrue(any(p["part"] == "roof_plane" and p["material"] == "slate" for p in crown["placements"]))
        glass = [p for p in crown["placements"] if p["part"] == "blind_glass"]
        self.assertEqual(len(glass), 2)
        for pane in glass:
            low, high = box_of(pane)
            self.assertGreater(low[1] + float(city_crowns.P.LEVEL), float(city_crowns.P.LEVEL))
            self.assertLessEqual(max(high[0] - low[0], high[2] - low[2]), 0.6)
        self.assertFalse(any(p["part"] in ("blind_glass", "arrow_slit", "door") and "west" in p["key"] for p in crown["placements"]))
        for height in (1.3, 3.5, 5.5, 8.0):
            self.assertEqual(gaps_in(crown, "south", height, 64.0), [], height)

    def test_wall_and_building_touch_in_one_wall_without_a_slit(self):
        from tools.house_lab import city_crowns
        wall_cells = [(9, -1), (10, -1), (11, -1), (12, -1)]
        build_cells = [(10, 0), (11, 0), (12, 0), (13, 0)]
        touch = city_crowns._touch_span(build_cells, wall_cells)
        self.assertEqual(touch, (("south", city_crowns.q(0), city_crowns.q(48)),))
        wall_fix = city_crowns._wall_fixture(wall_cells)
        wall = city_crowns._extract_crown(
            wall_fix, city_crowns._anchor_at(wall_cells, wall_cells[0]), ["2", "3", "4"],
            stone_colour=city_crowns.FORNOST_WALL_TONE,
            placements_of=lambda rows: city_crowns._wall_placements(wall_cells, rows),
        )
        build_fix = city_crowns._building_fixture("madeup-house", "Made up stone house", build_cells, {"west"}, touch)
        house = city_crowns._extract_crown(
            build_fix, city_crowns._anchor_at(build_cells, build_cells[0]), ["10", "11"],
            stone_colour=city_crowns.FORNOST_HOUSE_TONE, shutter_colour=city_crowns.FORNOST_SHUTTER_TONE,
            placements_of=city_crowns._building_placements,
        )
        walk_top = float(city_crowns.CITY_WALL_HEIGHT)
        north = max(box_of(p)[1][1] + float(city_crowns.P.LEVEL) for p in wall["placements"]
                    if p["key"].startswith("battlement/north/"))
        eave = max(p["origin"][1] + v[1] + float(city_crowns.P.LEVEL)
                   for p in house["placements"] if p["layer"] == "roof" and p["shape"] == "hull"
                   for v in p["points"] if abs(p["origin"][2] + v[2] - 8.0) < 1e-3)
        wall_top = max(box_of(p)[1][1] + float(city_crowns.P.LEVEL) for p in house["placements"]
                       if p["part"] in ("ashlar", "ashlar_half", "pier_corner", "pier_wall"))
        self.assertAlmostEqual(walk_top, 9.0, places=4)
        self.assertAlmostEqual(wall_top, 8.75, places=4)
        self.assertAlmostEqual(north, 9.6, places=4)
        self.assertGreater(north, eave)
        self.assertGreater(walk_top, wall_top)

    def test_hidden_way_sides_are_never_openings(self):
        from tools.house_lab import city_crowns
        edge = {"a": "1", "b": "2", "dir_a": "east", "dir_b": "west",
                "discovery": {"hidden": True, "secret": True, "secret_a": True, "secret_b": False}}
        self.assertEqual(city_crowns._hidden_outer_sides(["2"], {"edges": [edge]}), {"west"})
        inner = {"a": "2", "b": "3", "dir_a": "north", "dir_b": "south",
                 "discovery": {"hidden": True, "secret": True, "secret_a": True, "secret_b": True}}
        self.assertEqual(city_crowns._hidden_outer_sides(["2", "3"], {"edges": [inner]}), set())
        cells = [(10, 0), (11, 0)]
        fixture = city_crowns._building_fixture("hidden-house", "Made up hidden house", cells, {"west"}, (),
                                               {(10, 0): {"west", "north"}, (11, 0): {"north"}})
        self.assertFalse(any(o.side == "west" for o in fixture.openings))
        self.assertTrue(any(o.side == "north" for o in fixture.openings))

    def test_a_wall_row_reserves_a_door_bay_for_every_outer_way_a_hidden_one_too(self):
        from tools.house_lab import city_crowns
        frooms = {"1": self.row(9.5, -0.5, 1, 1), "2": self.row(9.5, 0.5, 1, 1), "3": self.row(10.5, -0.5, 1, 1)}
        rooms = {"1": {"exits": {"north": {"target": "2"}, "east": {"target": "3"}}}, "3": {"exits": {}}}
        ways = {"edges": [hidden_way("1", "north", "2", "south")]}
        cells, body = [(10, 0), (11, 0)], ["1", "3"]
        doors = city_crowns._way_doors("wall-row", body, cells, frooms, rooms, ways)
        self.assertEqual([(o.kind, o.side, float(o.at)) for o in doors], [("door", "north", 8.0)])
        crown = city_crowns._extract_crown(
            city_crowns._wall_fixture(cells, doors), city_crowns._anchor_at(cells, cells[0]), body,
            stone_colour=city_crowns.FORNOST_WALL_TONE,
            placements_of=lambda rows: city_crowns._wall_placements(cells, rows),
        )
        self.assertTrue(any(p["part"] in ("portal", "gate_arch") for p in crown["placements"]))
        self.assertEqual([p["way"] for p in crown["shut"] if "way" in p], [["1", "north"]])

    def wall_row_under_an_upper_way(self, secret: bool):
        from tools.house_lab import city_crowns
        frooms = {"1": self.row(9.5, -0.5, 1, 1), "3": self.row(10.5, -0.5, 1, 1), "5": self.row(9.5, -0.5, 1, 1, 1), "6": self.row(8.5, -0.5, 1, 1, 1),
                  "7": self.row(9.5, -0.5, 1, 1, 3), "8": self.row(8.5, -0.5, 1, 1, 3)}
        rooms = {"5": {"exits": {"west": {"target": "6"}}}, "7": {"exits": {"west": {"target": "8"}}}}
        way = hidden_way("5", "west", "6", "east") if secret else {"a": "5", "b": "6", "dir_a": "west", "dir_b": "east"}
        cells, body = [(10, 0), (11, 0)], ["1", "3"]
        gaps = city_crowns._upper_gaps(cells, frooms, rooms, {"edges": [{**way, "doorway": {"opening": {"width": 2.8, "height": 3.4}}}]})
        return city_crowns._extract_crown(
            city_crowns._wall_fixture(cells), city_crowns._anchor_at(cells, cells[0]), body, stone_colour=city_crowns.FORNOST_WALL_TONE,
            placements_of=lambda rows: city_crowns._wall_placements(cells, rows, gaps=gaps))

    def west_solids(self, crown: dict, height: float) -> list[tuple[float, float]]:
        from tools.house_lab import city_crowns
        boxes = [box_of(p) for p in crown["placements"] if p["shape"] == "box" and p["layer"] != "roof"]
        at = height - float(city_crowns.P.LEVEL)
        return sorted((low[2], high[2]) for low, high in boxes if low[0] < -7.5 and low[1] < at < high[1])

    def test_a_wall_row_leaves_the_way_of_a_room_standing_over_it_open(self):
        crown = self.wall_row_under_an_upper_way(False)
        for height, shut in ((2.0, True), (4.5, True), (5.0, False), (7.9, False), (8.2, True)):
            self.assertEqual(any(low < 0.0 < high or -1.3 < low < 1.3 for low, high in self.west_solids(crown, height)), shut, height)
        self.assertEqual([p["part"] for p in crown["placements"] if p["part"] == "blind_glass"], [])
        feet = [(p["origin"], p["size"]) for p in crown["placements"] if p["part"] == "plinth"]
        self.assertEqual(len(feet), len({str(foot) for foot in feet}))

    def test_a_hidden_way_over_a_wall_row_is_never_walled_in_silence(self):
        with self.assertRaises(ValueError):
            self.wall_row_under_an_upper_way(True)

    def test_window_words_name_the_room_sides_and_not_neighbouring_doors(self):
        from tools.house_lab import city_crowns
        self.assertEqual(city_crowns._window_sides("Small windows high on the northern wall."), {"north"})
        self.assertEqual(city_crowns._window_sides("Small windows high on the southern wall. A door is in the northern wall."), {"south"})
        self.assertEqual(city_crowns._window_sides("A door is in the northern wall."), set())

    def house_with_ways(self) -> dict:
        from tools.house_lab import city_crowns
        cells, body = [(10, 0), (11, 0), (12, 0)], ["10", "11", "12", "20"]
        frooms = {"10": self.row(9.5, -0.5, 1, 1), "11": self.row(10.5, -0.5, 1, 1), "12": self.row(11.5, -0.5, 1, 0.5),
                  "20": self.row(10.5, -0.5, 1, 1, 1), "1": self.row(9.5, -1.5, 1, 1), "2": self.row(11.5, -1.5, 1, 1),
                  "3": self.row(12.5, -0.5, 1, 1), "4": self.row(10.5, -1.5, 1, 1, 1)}
        rooms = {"10": {"exits": {"south": {"target": "1"}, "east": {"target": "11"}}}, "11": {"exits": {"up": {"target": "20"}}},
                 "12": {"exits": {"south": {"target": "2"}, "east": {"target": "3"}}},
                 "20": {"exits": {"south": {"target": "4"}}}}
        doors = city_crowns._way_doors("madeup-house-s{level}-r{cell}", body, cells, frooms, rooms,
                                       {"edges": [hidden_way("12", "east", "3", "west")]}, city_crowns.HOUSE_DOOR)
        fixture = city_crowns._building_fixture("madeup-house", "Made up stone house", cells, {"east"},
                                                city_crowns._touch_span(cells, [(10, -1), (11, -1), (12, -1)]), doors=doors)
        return city_crowns._extract_crown(
            fixture, city_crowns._anchor_at(cells, cells[0]), body,
            stone_colour=city_crowns.FORNOST_HOUSE_TONE, shutter_colour=city_crowns.FORNOST_SHUTTER_TONE,
            placements_of=city_crowns._building_placements,
        )

    def test_a_house_touching_a_wall_is_solid_on_both_storeys_but_for_a_door_bay_at_each_way(self):
        crown = self.house_with_ways()
        self.assertEqual(gaps_in(crown, "south", 1.3, 48.0), [(-0.55, 0.55), (31.45, 32.55)])
        self.assertEqual(gaps_in(crown, "south", 3.0, 48.0), [])
        self.assertEqual(gaps_in(crown, "south", 4.6 + 1.3, 48.0), [(15.45, 16.55)])
        self.assertEqual(gaps_in(crown, "south", 4.6 + 3.0, 48.0), [])

    def test_a_hidden_way_of_a_half_cell_room_has_its_door_bay_at_the_middle_of_the_room(self):
        crown = self.house_with_ways()
        self.assertEqual(gaps_in(crown, "east", 1.3, 16.0), [(3.45, 4.55)])
        self.assertEqual(gaps_in(crown, "east", 3.0, 16.0), [])
        ways = [p["way"] for p in crown["shut"] if "way" in p]
        self.assertEqual(ways, [["12", "east"]])

    def test_a_house_looks_as_its_own_stable_key_says(self):
        from tools.house_lab import city_crowns
        with open(FORNOST_PATH, encoding="utf-8") as handle:
            crowns = json.load(handle)["crowns"]
        rooms = city_crowns._load_rooms()
        held = 0
        for anchor, crown in crowns.items():
            if crown["key"] != f"fornost-{anchor}":
                continue
            look = city_crowns._fornost_look(city_crowns._stable_key(anchor, rooms))
            tones = {(p["part"], p.get("colour", "")) for p in crown["placements"] if p["part"] in ("base_course", "shutter")}
            self.assertEqual(tones, {("base_course", look["stone_tone"]), ("shutter", look["shutter_tone"])}, anchor)
            self.assertEqual(any(p["part"] == "roof_parapet" for p in crown["placements"]), look["roof_form"] == "flat", anchor)
            self.assertEqual(crown["old"], look["old"], anchor)
            storeys = 1 + max(int(p["key"][1]) for p in crown["placements"] if p["key"][:1] == "s" and p["key"][1:2].isdigit())
            self.assertEqual(storeys, look["storeys"], anchor)
            held += 1
        self.assertGreater(held, 1)

    def test_the_stored_fornost_crowns_are_what_the_generator_builds_from_todays_world(self):
        from tools.house_lab import city_crowns
        with open(FORNOST_PATH, encoding="utf-8") as handle:
            stored = json.load(handle)
        self.assertEqual(stored, json.loads(json.dumps(city_crowns.build_fornost_crowns())))

    def test_upper_glass_stays_glass_without_duplicate_keys(self):
        from tools.house_lab import city_crowns, plan
        for path in (FORNOST_PATH, os.path.join(ROOT, "data", "house_kit", "ring_houses.json")):
            with open(path, encoding="utf-8") as handle:
                doc = json.load(handle)
            entries = doc.get("crowns", doc)
            for name, entry in entries.items():
                keys = [p["key"] for p in entry["placements"]]
                self.assertEqual(len(keys), len(set(keys)), f"{path}:{name}")
                for p in entry["placements"]:
                    if p["key"].endswith("/glass"):
                        self.assertEqual(p["part"], "blind_glass", f"{path}:{name}:{p['key']}")
                        self.assertEqual(p["material"], "glass", f"{path}:{name}:{p['key']}")
        fix, _axz = city_crowns._build_fixture("glass-check", "Glass check", [(0, 0)], 2, "x", "gable", "shingle", 40, door_side="south", old=True)
        built = plan.build(fix, 0)
        glass = [p for p in built["placements"] if p["key"].endswith("/glass")]
        self.assertTrue(glass)
        for p in glass:
            self.assertEqual(p["part"], "blind_glass")
            self.assertEqual(p["material"], "glass")

    def test_fornost_fallback_anchor_uses_component_grid(self):
        from tools.house_lab import city_crowns
        frooms = {"1": [100.5, -50.5, 1.0, 1.0, 0, 0.0, 0.0, "", "closed"]}
        rooms = {"1": {"exits": {}}}
        real_fix = city_crowns._fornost_spec("1", "k", [(0, 0)], "south")[0]
        with (
            mock.patch.object(city_crowns, "_collect_components", return_value=(frooms, [["1"]])),
            mock.patch.object(city_crowns, "_split_bodies", return_value=[("house", ["1"], [])]),
            mock.patch.object(city_crowns, "_whole_cells", return_value=None),
            mock.patch.object(city_crowns, "_component_cells", return_value=[(0, 0)]),
            mock.patch.object(city_crowns, "_anchor_at", wraps=city_crowns._anchor_at) as anchor_at,
            mock.patch.object(city_crowns, "_fornost_spec", return_value=(real_fix, (8.0, 8.0), "", "")),
            mock.patch.object(city_crowns, "higher_rooms", return_value=()),
            mock.patch.object(city_crowns, "_extract_crown", return_value={"key": "k", "rooms": ["1"], "placements": [{"part": "wall", "ground": True, "origin": [0.0, 0.0, 0.0], "size": [1.0, 3.0, 1.0]}]}),
            mock.patch.object(city_crowns.laid_town, "laid", return_value=(None, mock.MagicMock(catalogue=mock.MagicMock(keys={"1": "mume:1"})))),
            mock.patch.object(city_crowns, "_load_rooms", return_value=rooms),
            mock.patch.object(city_crowns.kit_house, "roof_over", return_value=None),
            mock.patch.object(city_crowns.plots, "roof_mark", return_value=None),
            mock.patch.object(city_crowns.ring_course, "read", return_value={}),
        ):
            city_crowns.build_fornost_crowns()
        anchor_at.assert_called_once_with([(0, 0)], (0, 0))

    def test_battlement_clamps_merlon_to_short_run(self):
        from tools.house_lab import city_crowns
        rows = city_crowns._battlement("south", [(0.0, 0.5)], 16.0, 12.0)
        merlons = [p for p in rows if p["part"] == "merlon"]
        self.assertEqual(len(merlons), 1)
        low, high = box_of(merlons[0])
        self.assertLessEqual(merlons[0]["size"][0], 0.5 + 1e-6)
        self.assertGreaterEqual(low[0], -1e-6)
        self.assertLessEqual(high[0], 0.5 + 1e-6)


if __name__ == "__main__":
    unittest.main()
