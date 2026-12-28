from __future__ import annotations

import glob
import json
import math
import os
import re
import struct
import unittest

import numpy as np

from tools.house_lab import beorn_farm as farm
from tools.house_lab import beorn_hall as hall
from tools.house_lab import beorn_outbuildings as fitted
from tools.house_lab.beorn_paint import faces_of
from tools.plant_levels import Model

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CELL = 16.0
FARM_SPACE = "space:beorns-farmstead"
COURTYARD = "mume:714704"
HALL_GROUND = (508.25, 509.75, -66.0, -64.5)
CLEAR = 3.0
CAPS = {"barn": (10000, 2200, 300), "byre": (6600, 1400, 300), "shed": (3600, 950, 300)}
SQUARE = {"barn": (2.7, 2.6), "byre": (1.4, 2.35), "shed": (1.3, 2.0)}


def read(path: str) -> dict:
    with open(os.path.join(ROOT, path), encoding="utf-8") as handle:
        return json.load(handle)


def glb_triangles(path: str) -> int:
    with open(path, "rb") as handle:
        data = handle.read()
    size = struct.unpack_from("<I", data, 12)[0]
    doc = json.loads(data[20:20 + size])
    return doc["accessors"][doc["meshes"][0]["primitives"][0]["indices"]]["count"] // 3


def file_of(name: str, level: int) -> str:
    return os.path.join(farm.FOLDER, f"beorn-{name}{farm.SUFFIX[level]}.glb")


def assert_levels_draw_the_full_picture(case, models: list, shapes: list, name: str) -> None:
    full = models[0]
    whole, = full.primitives()
    picture = full.picture(full.sheet(whole["material"], "color"))
    case.assertGreater(len(picture.getcolors(picture.width * picture.height)), 20)
    for level, (model, shape) in enumerate(zip(models, shapes, strict=True)):
        primitive, = model.primitives()
        case.assertNotIn("COLOR_0", primitive["attributes"])
        case.assertEqual(model.doc["materials"][primitive["material"]]["name"], full.doc["materials"][whole["material"]]["name"], (name, level))
        if level:
            case.assertFalse({"images", "textures", "samplers"} & set(model.doc), (name, level))
        rows, order = faces_of(shape)
        uv = model.read(primitive["attributes"]["TEXCOORD_0"])
        indices = model.read(primitive["indices"]).reshape(-1)
        sample = (uv[indices] * picture.width).astype(int)
        actual = np.asarray(picture)[sample[:, 1], sample[:, 0], :3]
        expected = rows[order.reshape(-1), 6:9]
        expected = np.where(expected <= 0.0031308, expected * 12.92, 1.055 * expected ** (1 / 2.4) - 0.055) * 255
        case.assertLessEqual(float(np.abs(actual - expected).max()), 4.0, (name, level))


def mesh_of(made: farm.Yard) -> tuple[np.ndarray, np.ndarray]:
    rows = np.array(made.shape.rows, float)
    return rows[:, :3], np.array(made.shape.faces)


def covered(made: farm.Yard, along: str, plane: float, points: list[tuple[float, float]]) -> list[bool]:
    verts, faces = mesh_of(made)
    flat = verts[:, [0, 1] if along == "x" else [2, 1]]
    depth = verts[:, 2 if along == "x" else 0]
    near = np.abs(depth[faces] - plane).max(axis=1) < 0.45
    a, b, c = (flat[faces[near][:, i]] for i in range(3))
    out = []
    for px, py in points:
        p = np.array((px, py))
        d0 = (b - a)[:, 0] * (p[1] - a[:, 1]) - (b - a)[:, 1] * (p[0] - a[:, 0])
        d1 = (c - b)[:, 0] * (p[1] - b[:, 1]) - (c - b)[:, 1] * (p[0] - b[:, 0])
        d2 = (a - c)[:, 0] * (p[1] - c[:, 1]) - (a - c)[:, 1] * (p[0] - c[:, 0])
        inside = ((d0 >= 0) & (d1 >= 0) & (d2 >= 0)) | ((d0 <= 0) & (d1 <= 0) & (d2 <= 0))
        area = (b - a)[:, 0] * (c - a)[:, 1] - (b - a)[:, 1] * (c - a)[:, 0]
        out.append(bool((inside & (np.abs(area) > 1e-9)).any()))
    return out


def room_words(room_id: str) -> str:
    for path in sorted(glob.glob(os.path.join(ROOT, "data", "map", "rooms", "*.txt"))):
        with open(path, encoding="utf-8") as handle:
            text = handle.read()
        block = re.search(r"^id %s\n(.*?)(?=^room )" % room_id, text, re.S | re.M)
        if block:
            body = block.group(1).split("description\n", 1)[1].split("contents", 1)[0]
            return " ".join(line[1:] for line in body.split("\n") if line.startswith("|"))
    raise AssertionError(room_id)


def map_rooms() -> tuple[dict[str, str], dict[str, list[str]]]:
    keys, exits = {}, {}
    for path in sorted(glob.glob(os.path.join(ROOT, "data", "map", "rooms", "*.txt"))):
        key = ident = None
        with open(path, encoding="utf-8") as handle:
            for line in handle:
                line = line.rstrip("\n")
                if line.startswith("room "):
                    key = line[5:]
                elif line.startswith("id "):
                    ident = line[3:]
                    keys[ident] = key
                    exits[ident] = []
                elif line.startswith("  to ") and ident:
                    exits[ident].append(line[5:])
    return keys, exits


def farm_ways() -> tuple[dict[str, tuple[float, float]], list[tuple[tuple[float, float], tuple[float, float]]]]:
    layout = read("data/overlays/layout_hand.json")
    wanted = set(layout["spaces"][FARM_SPACE]["rooms"]) | {COURTYARD}
    at = {key: (layout["rooms"][key]["local"]["at"][0] * CELL, -layout["rooms"][key]["local"]["at"][1] * CELL) for key in wanted if key in layout["rooms"]}
    keys, exits = map_rooms()
    by_key = {key: ident for ident, key in keys.items()}
    lines = []
    for key in at:
        for target in exits.get(by_key.get(key, ""), []):
            other = keys.get(target)
            if other in at and key < other:
                lines.append((at[key], at[other]))
    return at, lines


def rect_of(row: dict, spot: tuple[float, float], facing: float) -> tuple[float, float, float, float]:
    piece = read("data/props/imported_pieces.json")["pieces"][row["pieces"][0]]
    box = read("data/render/model_stand_ins.json")["models"][piece["path"]]
    (x0, _y0, z0), (w, _h, d) = box[1], box[2]
    yaw = math.radians(180.0 - facing)
    xs, zs = [], []
    for x, z in ((x0, z0), (x0 + w, z0), (x0, z0 + d), (x0 + w, z0 + d)):
        xs.append(x * math.cos(yaw) + z * math.sin(yaw))
        zs.append(-x * math.sin(yaw) + z * math.cos(yaw))
    return spot[0] + min(xs), spot[0] + max(xs), spot[1] + min(zs), spot[1] + max(zs)


def far_from_point(rect: tuple[float, float, float, float], p: tuple[float, float]) -> float:
    x0, x1, z0, z1 = rect
    return math.hypot(max(x0 - p[0], 0.0, p[0] - x1), max(z0 - p[1], 0.0, p[1] - z1))


def far_from_line(rect: tuple[float, float, float, float], a: tuple[float, float], b: tuple[float, float]) -> float:
    x0, x1, z0, z1 = rect
    samples = [(a[0] + (b[0] - a[0]) * t / 400, a[1] + (b[1] - a[1]) * t / 400) for t in range(401)]
    return min(far_from_point(rect, p) for p in samples)


def placements() -> list[tuple[str, str, dict]]:
    found = []
    for key, entry in read("data/overlays/readings.json")["rooms"].items():
        for row in entry.get("hand", []):
            if row.get("pieces", [""])[0].startswith("vale_beorn_"):
                found.append((key, row["pieces"][0][len("vale_beorn_"):], row))
    return found


def fitted_rects(at: dict) -> list[tuple[str, tuple[float, float, float, float], float]]:
    found = []
    for house in fitted.HOUSES:
        plan = fitted.crown(house)
        low, high = hall.bounds(plan["placements"] + plan["miniature_ground"])
        x, z = at[house.key]
        found.append((house.name, (x + low[0], x + high[0], z + low[2], z + high[2]), high[1]))
    return found


class BeornFarmParts(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.built = {(n, lv): farm.build(n, lv) for n in farm.NAMES for lv in (farm.NEAR, farm.MIDDLE, farm.FAR)}

    def test_every_trunk_is_as_thick_as_the_halls_logs(self):
        for (name, level), made in self.built.items():
            self.assertGreater(len(made.trunks), 20, (name, level))
            for t in made.trunks:
                self.assertGreaterEqual(t["dia"], hall.ROUND_MIN, (name, level, t["role"]))
                self.assertLessEqual(t["dia"], hall.ROUND_MAX, (name, level, t["role"]))
                self.assertGreaterEqual(t["thin"], hall.ROUND_MIN - 1e-6, (name, level, t["role"]))
                self.assertLessEqual(t["thick"], hall.ROUND_MAX + 1e-6, (name, level, t["role"]))

    def test_the_files_are_the_models(self):
        for name in farm.NAMES:
            levels = [self.built[name, level] for level in (farm.NEAR, farm.MIDDLE, farm.FAR)]
            for level, data in enumerate(farm.glbs_of(levels)):
                with open(file_of(name, level), "rb") as handle:
                    self.assertEqual(handle.read(), data, (name, level))

    def test_distance_levels_draw_the_full_models_real_colour_texture(self):
        for name in farm.NAMES:
            models = []
            for level in (farm.NEAR, farm.MIDDLE, farm.FAR):
                with open(file_of(name, level), "rb") as handle:
                    models.append(Model(handle.read()))
            assert_levels_draw_the_full_picture(self, models, [self.built[name, level].shape for level in (farm.NEAR, farm.MIDDLE, farm.FAR)], name)

    def test_levels_are_present_and_fall(self):
        for name in farm.NAMES:
            counts = [glb_triangles(file_of(name, level)) for level in (farm.NEAR, farm.MIDDLE, farm.FAR)]
            self.assertGreater(counts[0], counts[1], name)
            self.assertGreater(counts[1], counts[2], name)
            self.assertGreater(counts[2], 100, name)
            for count, cap in zip(counts, CAPS[name], strict=True):
                self.assertLessEqual(count, cap, name)
            self.assertLessEqual(counts[1], counts[0] * 0.3, name)

    def test_far_shell_preserves_bounds_and_openings(self):
        for name in farm.NAMES:
            near, far = (farm.build(name, level, doors=False) for level in (farm.NEAR, farm.FAR))
            near_low, near_high = near.bounds()
            far_low, far_high = far.bounds()
            span = near_high - near_low
            self.assertTrue(np.all(np.abs(near_low - far_low) < span * 0.1), name)
            self.assertTrue(np.all(np.abs(near_high - far_high) < span * 0.1), name)
            opening, = far.openings
            c, w, h = opening["centre"], opening["width"], opening["height"]
            inside = [(c + sx * (w / 2 - 0.06), y) for sx in (-1, 0, 1) for y in (0.2, h / 2, h - 0.06)]
            self.assertFalse(any(covered(far, opening["along"], opening["plane"], inside)), name)
            frame = [(c + sx * (w / 2 + 0.08), y) for sx in (-1, 1) for y in (0.3, h / 2, h - 0.1)]
            frame += [(c + x, h + 0.1) for x in np.linspace(-w / 2, w / 2, 9)]
            self.assertTrue(all(covered(far, opening["along"], opening["plane"], frame)), name)

    def test_far_gables_reach_both_roof_slopes(self):
        for name in farm.NAMES:
            far = self.built[name, farm.FAR]
            spec = far.spec
            top = far.course_y(spec.courses - 1, farm.STEP / 2) + 0.3
            slope = math.tan(math.radians(spec.pitch))
            edge = spec.width / 2 + 0.3
            samples = [(sign * x, top + (edge - x) * slope - 0.04)
                       for sign in (-1, 1) for x in np.linspace(0.0, edge - 0.1, 20)]
            for side in (-1, 1):
                self.assertTrue(all(covered(far, "z" if spec.turn else "x", side * spec.depth / 2, samples)), name)

    def test_openings_are_square_with_straight_lintels(self):
        for name, (width, height) in SQUARE.items():
            if name not in farm.NAMES:
                continue
            made = farm.build(name, farm.NEAR, doors=False)
            self.assertEqual(len(made.openings), 1, name)
            o = made.openings[0]
            self.assertAlmostEqual(o["width"], width, delta=0.1, msg=name)
            self.assertAlmostEqual(o["height"], height, delta=0.15, msg=name)
            c, w, h = o["centre"], o["width"], o["height"]
            inside = [(c + sx * (w / 2 - 0.06), y) for sx in (-1, 0, 1) for y in (0.2, h / 2, h - 0.06)] + [(c + x, h - 0.06) for x in np.linspace(-w / 2 + 0.06, w / 2 - 0.06, 9)]
            self.assertFalse(any(covered(made, o["along"], o["plane"], inside)), name)
            frame = [(c + sx * (w / 2 + 0.08), y) for sx in (-1, 1) for y in (0.3, h / 2, h - 0.1)] + [(c + x, h + 0.1) for x in np.linspace(-w / 2, w / 2, 9)]
            self.assertTrue(all(covered(made, o["along"], o["plane"], frame)), name)
            for t in made.trunks:
                if t["role"] in ("jamb",):
                    self.assertAlmostEqual(float(t["a"][1]), 0.0, places=6)
                    self.assertAlmostEqual(float(t["b"][0] - t["a"][0]) ** 2 + float(t["b"][2] - t["a"][2]) ** 2, 0.0, places=6)

    def test_provenance_covers_the_folder(self):
        rows = [row for row in read("data/asset-provenance.json")["packs"] if row.get("imported") == "assets/house_parts/beorn_farm"]
        self.assertEqual(len(rows), 1)
        self.assertIn("glb", rows[0]["imported_formats"])
        self.assertTrue(rows[0]["author"] and rows[0]["license"])
        for name in farm.NAMES:
            for level in (farm.NEAR, farm.MIDDLE, farm.FAR):
                self.assertTrue(os.path.exists(file_of(name, level)), name)

    def test_each_part_has_its_rows_and_true_size(self):
        pieces = read("data/props/imported_pieces.json")["pieces"]
        models = read("data/render/model_stand_ins.json")["models"]
        for name in farm.NAMES:
            row = pieces[f"vale_beorn_{name}"]
            near = farm.build(name, farm.NEAR)
            lo, hi = near.bounds()
            self.assertAlmostEqual(row["width"], float(hi[0] - lo[0]), places=3, msg=name)
            self.assertAlmostEqual(row["height"], float(hi[1] - lo[1]), places=3, msg=name)
            self.assertAlmostEqual(row["depth"], float(hi[2] - lo[2]), places=3, msg=name)
            self.assertEqual(len(row["lod"]), 2)
            for path in [row["path"], *row["lod"]]:
                self.assertIn(path, models, path)
                self.assertTrue(os.path.exists(os.path.join(ROOT, path[len("res://"):] + ".import")), path)


class BeornFarmPlacement(unittest.TestCase):
    def test_every_part_stands_somewhere_with_the_rooms_words(self):
        stood = {name for _key, name, _row in placements()}
        self.assertEqual(stood, set(farm.NAMES))
        self.assertFalse(stood & {house.name for house in fitted.HOUSES})
        for house in fitted.HOUSES:
            self.assertNotIn(f"vale_beorn_{house.name}", read("data/props/imported_pieces.json")["pieces"])
        for key, _name, row in placements():
            quote = re.search(r'the words: "(.+)"$', row["evidence"])
            self.assertTrue(quote, row["evidence"])
            ident = {v: k for k, v in map_rooms()[0].items()}[key]
            self.assertIn(quote.group(1), room_words(ident), row["evidence"])

    def test_buildings_keep_three_metres_from_every_way_and_room_middle(self):
        at, lines = farm_ways()
        self.assertGreater(len(lines), 6)
        for key, name, row in placements():
            spot = (at[key][0] + row["at"][0], at[key][1] - row["at"][1])
            rect = rect_of(row, spot, row["facing"])
            for middle in at.values():
                self.assertGreaterEqual(far_from_point(rect, middle), CLEAR - 1e-6, (name, key, middle))
            for a, b in lines:
                self.assertGreaterEqual(far_from_line(rect, a, b), CLEAR - 1e-6, (name, key, a, b))

    def test_nothing_stands_over_the_hall_ground(self):
        at, _lines = farm_ways()
        x0, x1, z0, z1 = HALL_GROUND[0] * CELL, HALL_GROUND[1] * CELL, -HALL_GROUND[3] * CELL, -HALL_GROUND[2] * CELL
        for key, name, row in placements():
            spot = (at[key][0] + row["at"][0], at[key][1] - row["at"][1])
            a0, a1, b0, b1 = rect_of(row, spot, row["facing"])
            self.assertTrue(a1 <= x0 or a0 >= x1 or b1 <= z0 or b0 >= z1, (name, key))

    def test_actual_rooms_are_the_fitted_stable_and_granary(self):
        layer = read("data/overlays/layout_hand.json")["rooms"]
        readings = read("data/overlays/readings.json")["rooms"]
        plans = read("data/house_kit/beorn_crowns.json")
        own_plans = read("data/house_kit/plot_houses.json")["own_plans"]
        self.assertIn(FARM_SPACE, own_plans)
        spec = read("tools/place_by_hand/beorn_outbuildings_fit.json")
        moves = {move["room"]: move for move in spec["rooms"]}
        self.assertEqual(plans, fitted.table())
        for house in fitted.HOUSES:
            row, neighbour = layer[house.key], layer[house.neighbour]
            self.assertFalse(any(piece.startswith("vale_beorn_") for hand in readings[house.key].get("hand", []) for piece in hand["pieces"]))
            plan = plans["crowns"][house.room]
            self.assertEqual(plan["rooms"], [house.room])
            self.assertEqual(plan["size"], row["size"]["cells"])
            self.assertEqual(row["size"]["in"], "local")
            move = moves[f"map:{house.room}"]
            self.assertEqual(move["at"], row["local"]["at"])
            self.assertEqual(move["size"], row["size"]["cells"])
            self.assertEqual(move["frame"], row["local"]["space"])
            x, y, _ = row["local"]["at"]
            next_x, next_y, _ = neighbour["local"]["at"]
            next_width = neighbour.get("size", {}).get("cells", [1.0, 1.0])[0]
            sign = 1 if house.door_side == "east" else -1
            self.assertAlmostEqual(x + sign * house.width / 2 / CELL, next_x - sign * next_width / 2)
            self.assertEqual(y, next_y)
            self.assertEqual(row["local"]["space"], neighbour["local"]["space"])
            description = "little long building" if house.name == "stable" else "high square building"
            self.assertIn(description, room_words(house.room))
            for side, frame in plan["frames"][house.room].items():
                rows = [plan["miniature_ground"][i] for i in frame["rows"]]
                low, high = hall.bounds(rows)
                axis = 0 if side in ("east", "west") else 2
                half = (house.width if axis == 0 else house.depth) / 2
                middle = (low[axis]+high[axis])/2
                self.assertAlmostEqual(abs(middle), half + fitted.WALL_PROUD, delta=0.08)
                self.assertGreaterEqual(high[1], house.wall_top - 0.06)
                self.assertLessEqual(high[1], house.wall_top + 0.06)
            roof_low, roof_high = hall.bounds(plan["placements"])
            self.assertGreater(roof_high[1], house.wall_top)
            self.assertLess(roof_low[1], house.wall_top)
            self.assertGreaterEqual(roof_high[0], house.width / 2 + fitted.WALL_PROUD)
            self.assertGreaterEqual(roof_high[2], house.depth / 2 + fitted.WALL_PROUD)

    def test_hung_entrance_bays_use_the_real_way_line_and_covered_variant(self):
        for house in fitted.HOUSES:
            plan = fitted.crown(house)
            side = house.door_side
            frame = plan["frames"][house.room][side]
            if house.covered:
                self.assertEqual(frame["way"], [])
                self.assertEqual(len(plan["doors"]), 1)
                variant = plan["doors"][0]
                self.assertEqual(variant["ways"], [house.room])
                self.assertEqual(variant["side"], side)
                painted = plan["painted"]
                self.assertEqual(painted["ways"], [])
                self.assertEqual(painted["side"], side)
                self.assertEqual(painted["front"], house.room)
                self.assertEqual(painted["frames"][house.room][side]["way"], [])
                leaf, = [row for row in painted["hung"] if row["part"] == "painted_leaf"]
                self.assertEqual(leaf["size"][:2], [1.1, 2.6])
                frame = variant["frames"][house.room][side]
                rows = variant["ground"]
            else:
                rows = plan["miniature_ground"]
            sign = 1 if side == "east" else -1
            self.assertEqual(frame["way"], [sign * house.width/2, 0.0, fitted.DOOR_WIDTH, fitted.DOOR_HEIGHT])
            for index in frame["rows"]:
                row = rows[index]
                low, high = hall.bounds([row])
                if low[1] < fitted.DOOR_HEIGHT - 0.03 and high[1] > 0.03:
                    self.assertTrue(high[2] <= -fitted.DOOR_WIDTH/2 + 0.03 or low[2] >= fitted.DOOR_WIDTH/2 - 0.03, (house.name, row["key"]))

    def test_buildings_do_not_stand_on_each_other(self):
        at, _lines = farm_ways()
        rects = [(name, rect) for name, rect, _height in fitted_rects(at)]
        for key, name, row in placements():
            spot = (at[key][0] + row["at"][0], at[key][1] - row["at"][1])
            rects.append((name, rect_of(row, spot, row["facing"])))
        for i, (n1, a) in enumerate(rects):
            for n2, b in rects[i + 1:]:
                self.assertTrue(a[1] <= b[0] or b[1] <= a[0] or a[3] <= b[2] or b[3] <= a[2], (n1, n2))


if __name__ == "__main__":
    unittest.main()
