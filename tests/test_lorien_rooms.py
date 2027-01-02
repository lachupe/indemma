from __future__ import annotations

import base64
import json
import math
import re
import struct
import sys
import tempfile
import unittest
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT)]

import numpy as np  # noqa: E402

from bake.inputs import hillside_spec  # noqa: E402
from bake.layout_py import overlay_check  # noqa: E402
from bake.shared import way_shape  # noqa: E402
from tests.hill_ground import grounds  # noqa: E402
from tools.house_lab import lorien_city as city  # noqa: E402
from tools.house_lab import lorien_flowers, lorien_grounds, lorien_rooms, part_mesh  # noqa: E402
from tools.house_lab import lorien_parts as parts  # noqa: E402
from tools.house_lab.lorien_parts import Fine  # noqa: E402
from tools.house_lab.rivendell_landmarks import EXACT_PIECE_KEYS, exact_item_world_aabbs, stand_clear_is_free, write_glb  # noqa: E402

KIT, HALF, PATH, REACH_UP = "lorien-rooms-1226", 8.0, 1.3, 2.4
MADE_SIZE_KITS = (KIT, "lorien-flet-1224")
FLOWER_KIT, CLUMP_TRIANGLES, ROOM_TRIANGLES = "lorien-flowers-1230", (400, 500), 30000
LOW, MIDDLE, RAIL, BOLE, OPENING = 0.25, 2.2, 7.6, 4.0, 2.2
FURNITURE = ("round-table", "flet-table", "flet-bench", "reading-table", "rope-rail")
SAME = 1e-5
DECK, WALL_FACE, WALL_TOP, TREE = 0.13, 0.6, 4.15, "trees_1119_mallorn"
LADDER, HALL = (6.2, 6.1), (7.0, 6.2)
SWAPPED = {"mume:9839529": ("forlond_lore_bookcase", "m3_elven_chair"), "mume:14949006": ("m3_elven_chair",)}
OUT = {"north": (0.0, 1.0), "south": (0.0, -1.0), "east": (1.0, 0.0), "west": (-1.0, 0.0)}


def read(path: str) -> dict:
    return json.loads((ROOT / path).read_text(encoding="utf-8"))


def texts() -> dict[str, str]:
    rooms = {}
    for path in (ROOT / "data/map/rooms").glob("*.txt"):
        for block in re.split(r"\n(?=room )", path.read_text(encoding="utf-8")):
            rooms[block.split("\n", 1)[0].removeprefix("room ").strip()] = block
    return rooms


def glb_parts(data: bytes) -> tuple[dict, list[np.ndarray], list[bytes]]:
    size = struct.unpack_from("<I", data, 12)[0]
    doc, held = json.loads(data[20:20 + size]), data[28 + size:]
    cut = [held[view.get("byteOffset", 0):view.get("byteOffset", 0) + view["byteLength"]] for view in doc["bufferViews"]]
    rows = []
    for accessor in doc["accessors"]:
        kind, width = np.dtype(part_mesh.KINDS[accessor["componentType"]]), part_mesh.WIDTH[accessor["type"]]
        rows.append(np.frombuffer(cut[accessor["bufferView"]], kind, accessor["count"] * width, accessor.get("byteOffset", 0)).reshape(-1, width))
    drawn = {accessor["bufferView"] for accessor in doc["accessors"]}
    doc["accessors"] = [{key: value for key, value in accessor.items() if key not in ("min", "max")} for accessor in doc["accessors"]]
    return doc, rows, [view for at, view in enumerate(cut) if at not in drawn]


def same_model(first: bytes, second: bytes) -> bool:
    (doc, rows, rest), (other_doc, other_rows, other_rest) = glb_parts(first), glb_parts(second)
    if doc != other_doc or rest != other_rest:
        return False
    return all(np.allclose(a, b, rtol=0.0, atol=SAME) if a.dtype.kind == "f" else np.array_equal(a, b) for a, b in zip(rows, other_rows, strict=True))


def parts_of(mesh) -> list[np.ndarray]:
    corners = np.array(mesh.verts, float)[np.array(mesh.indices).reshape(-1, 3)]
    keys = {}
    ids = np.array([[keys.setdefault(tuple(np.round(p, 5)), len(keys)) for p in face] for face in corners])
    root = list(range(len(keys)))

    def top(i: int) -> int:
        while root[i] != i:
            root[i] = root[root[i]]
            i = root[i]
        return i

    for a, b, c in ids:
        root[top(b)] = top(a)
        root[top(c)] = top(a)
    whole = np.array([top(a) for a in ids[:, 0]])
    return [corners[whole == part] for part in np.unique(whole)]


def pierces(first: np.ndarray, second: np.ndarray) -> bool:
    start = first.reshape(-1, 3)
    way = first[:, [1, 2, 0]].reshape(-1, 3) - start
    a, ab, ac = second[:, 0], second[:, 1] - second[:, 0], second[:, 2] - second[:, 0]
    p = np.cross(way[:, None], ac[None])
    flat = (p * ab[None]).sum(axis=2)
    safe = np.where(np.abs(flat) < 1e-12, np.inf, flat)
    gap = start[:, None] - a[None]
    q = np.cross(gap, ab[None])
    u, v, t = (gap * p).sum(axis=2) / safe, (way[:, None] * q).sum(axis=2) / safe, (ac[None] * q).sum(axis=2) / safe
    return bool(np.any((np.abs(flat) >= 1e-12) & (u >= 0) & (v >= 0) & (u + v <= 1) & (t >= 0) & (t <= 1)))


class LorienRooms(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.grounds = grounds()

    def over_ground(self, room: str, line: dict) -> np.ndarray:
        """Each vertex of a line by its height over the ground under it: a holder stands at the ground's height at its `at`."""
        spots = self.placed(line)
        if room in self.grounds:
            ground = self.grounds[room]
            spots[:, 2] += ground(*line["at"]) - ground(spots[:, 0], spots[:, 1])
        return spots

    def underfoot(self, room: str, line: dict) -> bool:
        return all(self.imported[name].get("flight") for name in line["pieces"]) and self.over_ground(room, line)[:, 2].max() <= LOW

    def setUp(self):
        self.pieces = {key: row for key, row in read("data/props/imported_pieces.json")["pieces"].items() if row.get("kit") == KIT}
        self.rooms = {room: [line for line in row.get("hand", []) if (line.get("pieces") or [""])[0] in (*self.pieces, *SWAPPED.get(room, ()))]
                      for room, row in read("data/overlays/readings.json")["rooms"].items()}
        self.rooms = {room: lines for room, lines in self.rooms.items() if lines}
        self.made = {room: [line for line in lines if line["pieces"][0] in self.pieces] for room, lines in self.rooms.items()}
        self.kinds, self.imported = read("data/props/rules.json")["kinds"], read("data/props/imported_pieces.json")["pieces"]
        hand = read("data/overlays/readings.json")["rooms"]
        self.exact = {room: [line for line in hand[room]["hand"] if "at" in line and all(name in self.imported for name in line["pieces"])] for room in self.rooms}
        self.trees = {room: line for room, row in read("data/overlays/readings.json")["rooms"].items() for line in row.get("hand", []) if line.get("pieces") == [TREE]}

    def vertices(self, key: str) -> np.ndarray:
        path = ROOT / self.imported[key]["path"].removeprefix("res://")
        return np.concatenate([part["vertices"] for part in part_mesh.read(path)])

    def placed(self, line: dict) -> np.ndarray:
        spots = self.vertices(line["pieces"][0]).astype(float)
        if line["pieces"] == [TREE]:
            spots[:, [0, 2]] -= (spots[:, [0, 2]].min(axis=0) + spots[:, [0, 2]].max(axis=0)) / 2
        spots *= line["height"] / np.ptp(spots[:, 1])
        spots[:, 1] -= max(0.0, spots[:, 1].min())
        own = {key: value for key, value in (self.kinds[line["prop"].split(":")[0]].get("pieces") or [{}])[0].items() if key in EXACT_PIECE_KEYS}
        self.assertFalse({"dx", "dz", "roll", "stretch"} & set(own), line["prop"])
        turn = np.radians(180.0 - line["facing"]) + own.get("yaw", 0.0)
        x = spots[:, 0] * np.cos(turn) + spots[:, 2] * np.sin(turn)
        south = -spots[:, 0] * np.sin(turn) + spots[:, 2] * np.cos(turn)
        return np.stack([x + line["at"][0], line["at"][1] - south, spots[:, 1]], axis=1)

    def standing(self, line: dict) -> np.ndarray:
        spots = self.placed(line)
        return spots[spots[:, 2] < REACH_UP] if line["pieces"] == [TREE] else spots

    def test_every_model_is_the_one_its_tool_makes_and_stands_somewhere(self):
        used = {line["pieces"][0] for lines in self.made.values() for line in lines}
        self.assertEqual(used, set(self.pieces))
        for room, names in SWAPPED.items():
            self.assertLessEqual(set(names), {line["pieces"][0] for line in self.rooms[room]}, room)
        self.assertEqual({row["path"].rsplit("/", 1)[1] for row in self.pieces.values()}, {f"{name}.glb" for name in {**lorien_rooms.PARTS, **lorien_grounds.PARTS}})
        with tempfile.TemporaryDirectory() as folder:
            for name, (make, rough) in lorien_rooms.PARTS.items():
                write_glb(Path(folder) / f"{name}.glb", make(), name, "indemma-lorien-rooms", roughness=rough)
                self.assertTrue(same_model((Path(folder) / f"{name}.glb").read_bytes(), (lorien_rooms.FOLDER / f"{name}.glb").read_bytes()), name)
        for name in lorien_grounds.PARTS:
            self.assertTrue(same_model(lorien_grounds.made_part(name)[0], (lorien_grounds.FOLDER / f"{name}.glb").read_bytes()), name)

    def test_models_are_the_same_only_within_the_last_digits(self):
        make, rough = lorien_rooms.PARTS["bronze-bells"]

        def made(field: str = "", at: int = 0, change: float = 0.0, name: str = "bells") -> bytes:
            mesh = make()
            if field:
                rows = np.array(getattr(mesh, field))
                rows.reshape(-1)[at] += change
                setattr(mesh, field, rows.tolist())
            with tempfile.TemporaryDirectory() as folder:
                write_glb(Path(folder) / "made.glb", mesh, name, "indemma-lorien-rooms", roughness=rough)
                return (Path(folder) / "made.glb").read_bytes()

        plain = made()
        for field in ("verts", "norms", "uvs", "cols"):
            self.assertTrue(same_model(plain, made(field, 4, 1e-7)), field)
            self.assertFalse(same_model(plain, made(field, 4, 1e-3)), field)
        self.assertFalse(same_model(plain, made("indices", 4, 1)))
        self.assertFalse(same_model(plain, made(name="other")))

    def test_every_flower_clump_is_the_one_its_tool_makes_and_is_small(self):
        flowers = {row["path"].rsplit("/", 1)[1]: row for row in self.imported.values() if row.get("kit") == FLOWER_KIT}
        self.assertEqual(set(flowers), {f"{name}.glb" for name in lorien_flowers.PARTS})
        with tempfile.TemporaryDirectory() as folder:
            for name in lorien_flowers.PARTS:
                said = write_glb(Path(folder) / f"{name}.glb", lorien_flowers.made(name), name, "indemma-lorien-flowers", roughness=0.85)
                self.assertTrue(same_model((Path(folder) / f"{name}.glb").read_bytes(), (lorien_flowers.FOLDER / f"{name}.glb").read_bytes()), name)
                self.assertTrue(CLUMP_TRIANGLES[0] <= said["triangles"] <= CLUMP_TRIANGLES[1], (name, said["triangles"]))
                self.assertAlmostEqual(said["size"][1], flowers[f"{name}.glb"]["height"], delta=0.001, msg=name)

    def test_a_garden_room_stays_within_its_triangles(self):
        counts = {}
        for room, row in read("data/overlays/readings.json")["rooms"].items():
            names = [name for line in row.get("hand", []) for name in line.get("pieces") or []]
            if any(self.imported.get(name, {}).get("kit") == FLOWER_KIT for name in names):
                for name in set(names) & set(self.imported):
                    if name not in counts:
                        counts[name] = part_mesh.triangles(part_mesh.read(ROOT / self.imported[name]["path"].removeprefix("res://")))
                self.assertLessEqual(sum(counts.get(name, 0) for name in names), ROOM_TRIANGLES, room)

    def test_no_flower_of_a_garden_grows_on_its_paths(self):
        for piece, paths in (("lorien_garden_knot", lorien_grounds.knot_paths()), ("lorien_garden_fields", lorien_grounds.field_paths())):
            for room in (room for room, lines in self.rooms.items() if lines[0]["pieces"] == [piece]):
                beds = [line for line in read("data/overlays/readings.json")["rooms"][room]["hand"] if line["prop"] == "bush"]
                self.assertTrue(beds, room)
                for line in beds:
                    self.assertGreater(paths.off(line["at"][0], -line["at"][1]), 0.2, (room, line["at"]))

    def test_the_walk_of_the_mirror_runs_from_the_bridge_and_closes_around_the_basin(self):
        (line,) = self.rooms["mume:13325595"]
        spots, paths = self.placed(line), lorien_grounds.mirror_paths()
        west = spots[spots[:, 0] < -HALF + 0.21]
        self.assertAlmostEqual(west[:, 1].min(), -west[:, 1].max(), delta=0.02)
        self.assertGreater(np.ptp(west[:, 1]), 1.2)
        self.assertLess(np.ptp(west[:, 1]), self.imported["br1219_elven_ornate"]["walk"]["width"])
        for x in np.arange(-HALF + 0.2, -1.25, 0.1):
            self.assertLess(paths.off(x, 0.0), 0.0, x)
        basin = self.vertices("lorien_stone_basin")
        step = np.hypot(basin[:, 0], basin[:, 2])[basin[:, 1] < 0.06].max()
        kerb = spots[spots[:, 2] > lorien_grounds.KERB_HIGH - 0.001]
        turns = np.arctan2(kerb[:, 1], kerb[:, 0])[np.hypot(kerb[:, 0], kerb[:, 1]) > 2.1]
        for turn in np.arange(0.0, math.tau, math.tau / 36):
            self.assertLess(paths.off(step * math.cos(turn), step * math.sin(turn)), 0.0, turn)
            if abs(turn - math.pi) > 0.5:
                self.assertLess(np.abs(np.angle(np.exp(1j * (turns - turn)))).min(), 0.12, turn)

    def test_every_part_of_a_piece_of_furniture_is_joined_to_the_rest(self):
        for name in FURNITURE:
            parts = parts_of(lorien_rooms.PARTS[name][0]())
            joined, waiting = {0}, [0]
            while waiting:
                part = parts[waiting.pop()]
                for other in set(range(len(parts))) - joined:
                    if pierces(part, parts[other]) or pierces(parts[other], part):
                        joined.add(other)
                        waiting.append(other)
            loose = [np.round(np.array([parts[k].reshape(-1, 3).min(axis=0), parts[k].reshape(-1, 3).max(axis=0)]), 3).tolist() for k in set(range(len(parts))) - joined]
            self.assertEqual(loose, [], name)

    def test_a_piece_keeps_its_made_size_and_stands_on_the_floor(self):
        for room, lines in self.made.items():
            for line in lines:
                spots = self.vertices(line["pieces"][0])
                self.assertTrue(-0.05 <= spots[:, 1].min() <= 0.001, room)

    def test_a_line_of_the_city_draws_its_piece_at_the_height_it_was_made(self):
        made = {name for name, row in self.imported.items() if row.get("kit") in MADE_SIZE_KITS}
        heights = {}
        for room, row in read("data/overlays/readings.json")["rooms"].items():
            for line in row.get("hand", []):
                for name in made.intersection(line.get("pieces") or []):
                    heights.setdefault(name, float(np.ptp(self.vertices(name)[:, 1])))
                    self.assertAlmostEqual(line["height"], heights[name], delta=0.01, msg=(room, name))
        self.assertIn("lorien_stone_basin", heights)

    def test_a_piece_stays_in_its_room_and_leaves_the_paths_free(self):
        blocks = texts()
        for room, lines in self.rooms.items():
            ways = [side for side in OUT if re.search(rf"^exit {side}$", blocks[room], re.M)]
            for line in lines:
                spots = self.over_ground(room, line)
                self.assertLess(np.abs(spots[:, :2]).max(), HALF, (room, line["pieces"]))
                body = spots[(spots[:, 2] > LOW) & (spots[:, 2] < REACH_UP)]
                for side in ways:
                    along, across = body[:, :2] @ np.array(OUT[side]), body[:, :2] @ np.array(OUT[side][::-1])
                    self.assertFalse(np.any((along > MIDDLE) & (np.abs(across) < PATH)), (room, side, line["pieces"]))

    def test_a_body_can_stand_all_along_every_way(self):
        blocks, flets = texts(), read("data/house_kit/mallorn_frames.json")["flets"]
        for room in {*self.rooms, *self.trees}:
            floor = DECK if re.search(r"^id (\d+)$", blocks[room], re.M)[1] in flets else 0.0
            boxes = []
            for line in self.exact.get(room, []):
                if self.underfoot(room, line):
                    continue
                bounds = {name: (self.vertices(name).min(axis=0), self.vertices(name).max(axis=0)) for name in line["pieces"]}
                boxes += exact_item_world_aabbs(line, [1.0, 1.0], bounds, self.kinds, self.imported, floor)
            if room in self.trees:
                spots = self.placed(self.trees[room])[:, [0, 2, 1]]
                roots = spots[spots[:, 1] < WALL_TOP]
                boxes.append((TREE, roots.min(axis=0), roots.max(axis=0)))
            for side in (side for side in OUT if re.search(rf"^exit {side}$", blocks[room], re.M)):
                for along in np.arange(MIDDLE + 0.6, HALF + 0.6, 0.2):
                    east, north = np.array(OUT[side]) * along
                    self.assertTrue(stand_clear_is_free(boxes, (east, floor, -north)), (room, side, round(float(along), 2)))

    def test_the_steps_of_the_hill_are_let_into_the_ground_that_rises_under_them(self):
        flights = {(room, line["pieces"][0]): line for room, lines in self.made.items() for line in lines if self.imported[line["pieces"][0]].get("flight")}
        self.assertEqual({name for _, name in flights}, {"lorien_hill_stair", "lorien_hill_steps"})
        for (room, name), line in flights.items():
            spots = self.vertices(name)
            ground = self.grounds[room]
            self.assertEqual(line["facing"], 180.0, room)
            for k in range(lorien_grounds.FLIGHTS[name.removeprefix("lorien_").replace("_", "-")]):
                back = lorien_grounds.RUN * (k + 1)
                level = ground(line["at"][0], line["at"][1] + back) - ground(*line["at"])
                tread = spots[(np.abs(spots[:, 0]) < lorien_grounds.TREAD_HALF - 0.1) & (np.abs(spots[:, 2] + back - lorien_grounds.RUN / 2) < lorien_grounds.RUN / 2 - 0.01), 1].max()
                self.assertAlmostEqual(tread, level, delta=0.01, msg=(room, k))
            self.assertLess(self.over_ground(room, line)[:, 2].max(), lorien_grounds.RISE + lorien_grounds.CURB_OVER + 0.01, room)

    def test_a_tree_keeps_inside_the_walls_and_off_what_stands_by_it(self):
        self.assertTrue(self.trees)
        rows, pieces = read("data/overlays/readings.json")["rooms"], read("data/props/imported_pieces.json")["pieces"]
        for room, line in self.trees.items():
            spots = self.placed(line)
            low = spots[spots[:, 2] < WALL_TOP]
            self.assertLess(np.abs(low[:, :2]).max(), HALF - WALL_FACE, room)
            for other in rows[room]["hand"]:
                if other is not line and other["pieces"][0] in pieces and "at" in other and other["pieces"] != [TREE]:
                    near = self.placed(other)
                    apart = np.linalg.norm(near[:, None, :2] - low[None, :, :2], axis=2).min()
                    self.assertGreater(apart, 0.1, (room, other["pieces"]))

    def test_what_stands_on_the_lawn_leaves_room_to_walk_round_the_winding_stair(self):
        blocks, flets = texts(), read("data/house_kit/mallorn_frames.json")["flets"]
        winding = [np.array(tree["at"]) for tree in read("data/house_kit/lorien_city.json")["trees"] if tree["stair"]]
        self.assertTrue(winding)
        near = 0
        for room, lines in self.exact.items():
            if re.search(r"^id (\d+)$", blocks[room], re.M)[1] in flets:
                continue
            cell = [int(part) for part in re.search(r"^coord (.+)$", blocks[room], re.M)[1].split()]
            middle = np.array(city.spot(cell[:2]))
            if min(np.linalg.norm(middle - tree) for tree in winding) > 2 * 2 * HALF:
                continue
            for line in lines:
                spots = self.placed(line)
                low = spots[spots[:, 2] < parts.HIGH, :2] * [1.0, -1.0] + middle
                clear = min(np.linalg.norm(low - tree, axis=1).min() for tree in winding) - parts.STEP_OUT
                near += 1
                self.assertGreater(clear, PATH, (room, line["pieces"]))
        self.assertGreater(near, 0)

    def test_what_stands_on_a_flet_keeps_clear_of_rail_ladder_and_trunk(self):
        blocks, flets = texts(), read("data/house_kit/mallorn_frames.json")["flets"]
        for room, lines in self.rooms.items():
            flet = flets.get(re.search(r"^id (\d+)$", blocks[room], re.M)[1])
            if not flet:
                continue
            for line in lines:
                spots = self.placed(line)[:, :2]
                if "stands" in flet:
                    self.assertLess(((spots / np.array(HALL)) ** 2).sum(axis=1).max(), 1.0, room)
                    continue
                if line["pieces"][0].startswith("lorien_rope_"):
                    way = next(side for side, ahead in OUT.items() if np.dot(line["at"], ahead) > 2.0)
                    self.assertRegex(blocks[room], rf"(?m)^exit {way}$")
                    self.assertLess(np.abs(spots @ np.array(OUT[way][::-1])).max(), OPENING, room)
                    continue
                self.assertLess(np.abs(spots).max(), RAIL, (room, line["pieces"]))
                self.assertFalse(np.any((spots[:, 0] > LADDER[0]) & (spots[:, 1] > LADDER[1])), (room, line["pieces"]))
                bole = np.array([flet["trunk"][0], -flet["trunk"][1]]) * HALF
                self.assertGreater(np.linalg.norm(spots - bole, axis=1).min(), BOLE, (room, line["pieces"]))

    def rampart_over(self, room: str):
        self.assertTrue(read("data/house_kit/mallorn_frames.json")["frames"]["space:lorien"]["city"].endswith("lorien_city.json"))
        cell = [int(part) for part in re.search(r"^coord (.+)$", room, re.M)[1].split()]
        middle, line = np.array(city.spot(cell[:2])), []
        for row in read("data/house_kit/lorien_city.json")["wall"]:
            radius, stretch = row["curve"][:2]
            for x in np.linspace(-HALF * stretch, HALF * stretch, 161):
                turn = row["turn"] + (x / radius if radius else 0.0)
                out, along = np.array([math.sin(turn), math.cos(turn)]), np.array([math.cos(turn), -math.sin(turn)])
                line.append([*(np.array(row["at"]) + (out * radius if radius else along * x)), *out])
        line = np.array(line)

        def turf(x: float, south: float) -> float:
            apart = middle + [x, south] - line[:, :2]
            near = np.hypot(*apart.T).argmin()
            return float(np.interp(apart[near] @ line[near, 2:], *np.array(parts.PROFILE).T))

        return turf

    def test_no_wild_side_grows_where_the_green_wall_closes_a_room(self):
        blocks, hand = texts(), read("data/overlays/layout_hand.json")["rooms"]
        for room in ("mume:10019152", "mume:6532217"):
            turf = self.rampart_over(blocks[room])
            for x in np.arange(-HALF, HALF + 0.1, 0.5):
                self.assertGreater(max(turf(x, south) for south in np.arange(5.0, HALF + 0.6, 0.1)), parts.WALK - 0.25, (room, x))
            self.assertEqual(hand[room]["boundaries"]["south"], "none", room)

    def test_the_crown_of_a_large_mallorn_hangs_over_the_benches_at_its_foot(self):
        readings, seen = read("data/overlays/readings.json")["rooms"], 0
        for room, tree in self.trees.items():
            seats = [line for line in readings[room]["hand"] if line["prop"] in ("bench", "table")]
            if "at the foot of a large mallorn" not in texts()[room].replace("\n|", " ") or not seats:
                continue
            spots = self.placed(tree)
            crown = spots[spots[:, 2] > 0.43 * tree["height"], :2]
            for line in seats:
                seen += 1
                self.assertLess(np.hypot(*(crown - line["at"]).T).min(), 1.0, (room, line["at"]))
        self.assertGreater(seen, 3)

    def test_a_ladder_that_is_the_way_up_stands_only_once(self):
        self.assertIn("exit up", texts()["mume:10019152"])
        self.assertIn("ladder", read("data/overlays/readings.json")["rooms"]["mume:10019152"]["suppress"])

    def test_the_lawn_stands_on_the_hillside_of_its_town(self):
        hill = hillside_spec.Hillside(hillside_spec.read()["space:lorien"])
        west, south, east, north = hill.area
        centre = read("data/house_kit/mallorn_frames.json")["frames"]["space:lorien"]["centre"]
        found = 0
        for group in read("data/house_kit/lorien_city.json")["lawn"]:
            plants = np.frombuffer(base64.b64decode(group["rows"]), "<i2").reshape(-1, 6)
            x, y = centre[0] + plants[:, 0] / 20.0 / (2 * HALF), centre[1] - plants[:, 2] / 20.0 / (2 * HALF)
            on = (x > west) & (x < east) & (y > south) & (y < north)
            found += int(on.sum())
            self.assertLess(float(np.abs(plants[on, 1] / 100.0 - hill.height(x[on], y[on])).max(initial=0.0)), 0.1, group["file"])
        self.assertGreater(found, 0)

    def test_a_way_the_city_draws_keeps_its_arrows_at_the_foot_and_the_head_of_the_stair(self):
        placed = {"at": [1.0, 2.0], "facing": 90.0, "drawn_by": "city"}
        self.assertTrue(overlay_check.valid_placement(placed, overlay_check.WAY_PLACEMENT_KEYS))
        self.assertFalse(overlay_check.valid_placement({**placed, "drawn_by": "nobody"}, overlay_check.WAY_PLACEMENT_KEYS))
        tree = next(np.array(row["at"]) for row in read("data/house_kit/lorien_city.json")["trees"] if row.get("stair"))
        frames = read("data/house_kit/mallorn_frames.json")["frames"]
        foot = re.search(r"\ncoord (-?\d+) (-?\d+)", texts()["mume:4637073"])
        buried = float(hillside_spec.Hillside(hillside_spec.read()["space:lorien"]).height(int(foot[1]), int(foot[2]))) / parts.STEP_RISE
        for key, direction, space, step in (("mume:4637073", "up", "space:lorien", parts.STAIR_STEPS - 0.5 - buried), ("mume:4805400", "down", "space:on-a-great-talan", 0.5)):
            room = re.search(r"\ncoord (-?\d+) (-?\d+)", texts()[key])
            centre = frames[space]["centre"]
            way = read("data/overlays/layout_hand.json")["rooms"][key]["place"]["exit:" + direction]
            self.assertEqual(way["drawn_by"], "city")
            arrow = np.array((int(room[1]) - centre[0], centre[1] - int(room[2]))) * 2 * HALF + np.array((way["at"][0], -way["at"][1]))
            turn = -step * parts.STEP_TURN
            end = tree + np.array((math.cos(turn), -math.sin(turn))) * (parts.STEP_IN + parts.STEP_OUT) / 2
            self.assertLess(float(np.linalg.norm(arrow - end)), 2.0, key)
            self.assertGreaterEqual(float(np.linalg.norm(arrow - tree)), parts.STEP_OUT, key)

    def test_every_run_of_kerb_stones_is_closed(self):
        for name, paths in (("knot", lorien_grounds.knot_paths()), ("fields", lorien_grounds.field_paths()), ("mirror", lorien_grounds.mirror_paths())):
            made = Fine(name)
            lorien_grounds.kerbs(made, paths, lorien_grounds.KERB_WIDE, lorien_grounds.KERB_HIGH, lambda rng: (1.0, 1.0, 1.0))
            welded, spot = {}, []
            for corner in np.array(made.rows, float)[:, :3].round(4):
                spot.append(welded.setdefault(tuple(corner), len(welded)))
            points, edges = list(welded), Counter()
            for face in made.faces:
                ring = [spot[i] for i in face]
                edges.update(tuple(sorted(pair)) for pair in zip(ring, ring[1:] + ring[:1], strict=True) if pair[0] != pair[1])
            loose = [edge for edge, uses in edges.items() if uses == 1 and max(points[edge[0]][1], points[edge[1]][1]) > 0.0]
            self.assertEqual(len(loose), 0, (name, [points[edge[0]] for edge in loose[:4]]))

    def test_the_ladder_of_the_peleryn_stands_before_the_green_wall_that_closes_its_south(self):
        hand, room = read("data/overlays/layout_hand.json")["rooms"]["mume:10019152"], texts()["mume:10019152"]
        self.assertEqual(hand["boundaries"], {"north": "hedge", "east": "none", "south": "none", "west": "none"})
        turf = self.rampart_over(room)
        for x in np.arange(-HALF, HALF + 0.1, 0.5):
            self.assertLess(turf(x, 2.0), 0.0, x)
            self.assertGreater(max(turf(x, south) for south in np.arange(5.0, HALF + 0.6, 0.1)), parts.WALK - 0.2, x)
        seat = hand["place"]["exit:up"]
        self.assertEqual(seat["facing"], 0.0)
        top = way_shape.table()["sizes"]["ladder"][1] / 2 - seat["at"][1] - 0.08
        for high in np.arange(0.5, 4.3, 0.1):
            south = top - way_shape.number("ladder_lean") * (1.0 - high / parts.WALK)
            self.assertLess(turf(seat["at"][0], south), high, high)
            self.assertGreater(turf(seat["at"][0], south + 0.8), high, high)

    def test_a_piece_that_fills_the_middle_reserves_its_floor(self):
        kinds = read("data/props/rules.json")["kinds"]
        for room, lines in self.rooms.items():
            for line in lines:
                spots = self.placed(line)
                body = spots[(spots[:, 2] > LOW) & (spots[:, 2] < REACH_UP), :2]
                if line["at"] == [0.0, 0.0] and len(body):
                    self.assertGreaterEqual(kinds[line["prop"]]["footprint"] + 0.05, np.linalg.norm(body, axis=1).max(), room)

    def test_pieces_of_a_room_do_not_stand_in_each_other(self):
        turns = np.radians(np.arange(0.0, 180.0, 5.0))
        ways = np.vstack([np.stack([np.cos(turns), np.sin(turns), np.zeros_like(turns)], axis=1), [0.0, 0.0, 1.0]])
        for room, lines in self.exact.items():
            shadows = [self.standing(line) @ ways.T for line in lines]
            spans = [(shadow.min(axis=0), shadow.max(axis=0)) for shadow in shadows]
            for index, (low, high) in enumerate(spans):
                for before, (other_low, other_high) in enumerate(spans[:index]):
                    if any(line["prop"] == "rug" and line["height"] <= LOW for line in (lines[index], lines[before])):
                        continue
                    self.assertTrue(np.any(low >= other_high) or np.any(high <= other_low), (room, lines[index]["pieces"]))

    def test_the_words_of_a_line_are_the_words_of_its_room(self):
        blocks = {room: " ".join(re.sub(r"^\|", "", row) for row in block.split("\n")) for room, block in texts().items() if room in self.rooms}
        for room, lines in self.rooms.items():
            for line in lines:
                quote = re.search(r'the words: "(.+?)"', line["evidence"])[1]
                self.assertIn(quote, blocks[room], room)


if __name__ == "__main__":
    unittest.main()
