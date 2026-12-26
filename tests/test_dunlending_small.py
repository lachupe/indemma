from __future__ import annotations

import json
import math
import re
import tempfile
import unittest
from pathlib import Path

import numpy as np

from tools.blender import glb_share_picture
from tools.house_lab import dunlending_small as small
from tools.house_lab.rivendell_landmarks import model_stand_in_row

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets/house_parts/small_towns"
FILES = ("dunlending_village.glb", "dunlending_village_LOD1.glb", "dunlending_village_LOD2.glb")
LIMITS = (small.LOD0_LIMIT, small.LOD1_LIMIT, small.LOD2_LIMIT)
CIRCLE_ROOM = "mume:404773"
HEARTH_ROOM = "mume:10360777"
CAGE_ROOM = "mume:13530609"
CELL = 0.05


def map_room(key: str) -> str:
    for path in sorted((ROOT / "data/map/rooms").glob("*.txt")):
        text = path.read_text(encoding="utf-8")
        found = re.search(rf"^room {re.escape(key)}$.*?(?=^room |\Z)", text, re.MULTILINE | re.DOTALL)
        if found:
            return found.group(0)
    raise KeyError(key)


def door_sides(room: str) -> dict[str, str]:
    found = {}
    for side, body in re.findall(r"^exit (\w+)\n((?:  .*\n)*)", room, re.MULTILINE):
        if "exitflag DOOR" in body:
            found[side] = re.search(r"^  to (\d+)$", body, re.MULTILINE).group(1)
    return found


def map_id(room: str) -> str:
    return re.search(r"^id (\d+)$", room, re.MULTILINE).group(1)


def side_of(angle: float) -> str:
    way = np.array([math.cos(angle), math.sin(angle)])
    return max(small.SIDES, key=lambda side: float(way @ np.array(small.SIDES[side])))


def of_part(mesh: small.Mesh, *names: str) -> np.ndarray:
    return mesh.geometry()[[any(tag == name or tag.startswith(name + ".") for name in names) for tag in mesh.tags]]


def installed(name: str) -> tuple[np.ndarray, np.ndarray, dict]:
    document, binary = glb_share_picture.read((OUT / name).read_bytes())
    views = document["bufferViews"]
    corners, leans = (np.frombuffer(binary, "<f4", count=document["accessors"][i]["count"] * 3, offset=views[i]["byteOffset"]).reshape(-1, 3).astype(float) for i in (0, 1))
    row = document["accessors"][3]
    index = np.frombuffer(binary, "<u2" if row["componentType"] == 5123 else "<u4", count=row["count"], offset=views[3]["byteOffset"]).reshape(-1, 3)
    return corners[index], leans[index], document


def view_from(turn: float, tilt: float) -> tuple[np.ndarray, np.ndarray, np.ndarray]:
    towards = np.array([math.cos(tilt) * math.cos(turn), math.sin(tilt), math.cos(tilt) * math.sin(turn)])
    right = np.array([-math.sin(turn), 0.0, math.cos(turn)])
    return right, np.cross(towards, right), towards


def seen(triangles: np.ndarray, axes: tuple[np.ndarray, np.ndarray, np.ndarray], step: float, frame: float = 9.0) -> tuple[np.ndarray, np.ndarray]:
    right, up, towards = axes
    flat = np.stack((triangles @ right, triangles @ up), axis=2)
    depth = triangles @ towards
    facing = np.cross(triangles[:, 1] - triangles[:, 0], triangles[:, 2] - triangles[:, 0]) @ towards
    size = round(2.0 * frame / step)
    front, back = np.full((size, size), -np.inf), np.full((size, size), -np.inf)
    for corners, deep, face in zip(flat, depth, facing, strict=True):
        a, u, v = corners[0], corners[1] - corners[0], corners[2] - corners[0]
        area = u[0] * v[1] - u[1] * v[0]
        if abs(area) < 1e-9:
            continue
        i0, j0 = np.ceil((corners.min(axis=0) + frame) / step - 0.5).astype(int)
        i1, j1 = np.floor((corners.max(axis=0) + frame) / step - 0.5).astype(int)
        if i1 < i0 or j1 < j0:
            continue
        x, y = np.meshgrid((np.arange(i0, i1 + 1) + 0.5) * step - frame - a[0], (np.arange(j0, j1 + 1) + 0.5) * step - frame - a[1], indexing="ij")
        s, t = (x * v[1] - y * v[0]) / area, (y * u[0] - x * u[1]) / area
        hit = (s >= 0) & (t >= 0) & (s + t <= 1)
        found = np.where(hit, deep[0] + s * (deep[1] - deep[0]) + t * (deep[2] - deep[0]), -np.inf)
        held = front if face > 0 else back
        held[i0:i1 + 1, j0:j1 + 1] = np.maximum(held[i0:i1 + 1, j0:j1 + 1], found)
    return front, back


class DunlendingSmallTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.levels = small.build_levels()

    def test_check_current(self) -> None:
        self.assertEqual(0, small.main(["--check"]))

    def test_rebuild_gives_the_same_bytes(self) -> None:
        with tempfile.TemporaryDirectory() as folder:
            self.assertEqual(0, small.main(["--out", folder]))
            for name in FILES:
                self.assertEqual((OUT / name).read_bytes(), (Path(folder) / name).read_bytes(), name)

    def test_every_hut_stands_for_a_roofed_room_and_opens_on_its_real_side(self) -> None:
        goals = {map_id(map_room(key)) for key in (CIRCLE_ROOM, HEARTH_ROOM)}
        self.assertEqual(len(small.HUTS), len({hut.room for hut in small.HUTS}))
        for hut in small.HUTS:
            room = map_room(hut.room)
            self.assertIn("terrain INDOORS", room, hut.name)
            sides = [side for side, to in door_sides(room).items() if to in goals]
            self.assertIn(side_of(hut.door), sides, hut.name)
            way = np.array(small.SIDES[side_of(hut.door)])
            self.assertLess(float((np.array([hut.x, hut.z]) - small.CIRCLE) @ way), 0.0, f"{hut.name} stands behind its door")
            to_circle = np.array(small.CIRCLE) - (hut.x, hut.z)
            self.assertGreater(float(to_circle @ (math.cos(hut.door), math.sin(hut.door))), 0.0, f"{hut.name} faces the circle")

    def test_every_hut_shows_its_door_in_the_wall(self) -> None:
        for level in self.levels[:2]:
            for hut in small.HUTS:
                door = of_part(level, f"{hut.name}.door").reshape(-1, 3)
                self.assertGreater(len(door), 0, hut.name)
                away = door.mean(axis=0)[[0, 2]] - (hut.x, hut.z)
                turn = (math.atan2(away[1], away[0]) - hut.door + math.pi) % (2.0 * math.pi) - math.pi
                self.assertLess(abs(turn), 0.35, hut.name)
                self.assertLess(abs(float(np.hypot(*away)) - hut.radius), 0.3, hut.name)
                self.assertGreater(float(door[:, 1].max()), 0.6 * hut.wall, hut.name)
                self.assertLess(float(door[:, 1].max()), hut.wall, hut.name)

    def test_doorways_and_the_way_from_the_gate_are_free(self) -> None:
        level = self.levels[0]
        blocks = level.geometry()[[tag != "ground" for tag in level.tags]]
        tags = [tag for tag in level.tags if tag != "ground"]
        lines = [(f"{hut.name}.", small.door_spot(hut), np.array([math.cos(hut.door), 0.0, math.sin(hut.door)]), np.linspace(0.55, 0.9, 6)) for hut in small.HUTS]
        lines.append(("", np.array([0.0, 0.0, -small.YARD_HALF]), np.array([0.0, 0.0, 1.0]), np.linspace(0.0, 4.6, 40)))
        for own, start, way, reaches in lines:
            side = np.array([-way[2], 0.0, way[0]])
            for reach in reaches:
                middle = start + way * reach
                near = np.abs((blocks - middle) @ way).min(axis=1) < 0.12
                low, high = ((blocks - middle) @ side).min(axis=1), ((blocks - middle) @ side).max(axis=1)
                hit = near & (low < 0.2) & (high > -0.2) & (blocks[:, :, 1].min(axis=1) < 0.7) & (blocks[:, :, 1].max(axis=1) > 0.2)
                self.assertEqual([], [tags[i] for i in np.flatnonzero(hit) if not own or not tags[i].startswith(own)], (own, reach))

    def test_the_dog_cage_opens_through_a_grate_on_its_real_side(self) -> None:
        room = map_room(CAGE_ROOM)
        self.assertIn("a grate as the east wall", room.replace("\n|", " "))
        self.assertEqual(["east"], list(door_sides(room)))
        x0, x1, _z0, _z1 = small.CAGE
        for level in self.levels[:2]:
            frame = of_part(level, "cage.frame")
            bars = frame[(frame[:, :, 1].max(axis=1) - frame[:, :, 1].min(axis=1) > 0.5) & (np.ptp(frame[:, :, 2], axis=1) < 0.08)]
            self.assertTrue(np.any(bars[:, :, 0].mean(axis=1) > (x0 + x1) / 2.0))
            self.assertEqual(0, len(of_part(level, "cage.wall")[of_part(level, "cage.wall")[:, :, 0].min(axis=1) > x1 - 0.05]))

    def test_limits_footing_edge_and_clean_triangles(self) -> None:
        previous = math.inf
        for name, limit in zip(FILES, LIMITS, strict=True):
            corners, leans, document = installed(name)
            self.assertEqual(1, len(document["meshes"]))
            self.assertEqual(1, len(document["meshes"][0]["primitives"]))
            self.assertEqual(1, len(document["materials"]))
            self.assertNotIn("textures", document)
            self.assertLessEqual(len(corners), limit, name)
            self.assertLess(len(corners), previous, name)
            previous = len(corners)
            self.assertAlmostEqual(0.0, float(corners[:, :, 1].min()), places=4)
            self.assertLessEqual(float(np.abs(corners[:, :, (0, 2)]).max()), small.YARD_HALF + 1e-4, name)
            cross = np.cross(corners[:, 1] - corners[:, 0], corners[:, 2] - corners[:, 0])
            self.assertGreater(float(np.linalg.norm(cross, axis=1).min()), 1e-7, name)
            self.assertGreater(float(np.einsum("ij,ij->i", cross, leans.sum(axis=1)).min()), 0.0, name)

    def test_no_surface_shows_its_back(self) -> None:
        for name, level in zip(FILES, self.levels, strict=True):
            for turn in np.arange(8) * math.pi / 4.0 + 0.1:
                for tilt in (0.35, 0.9):
                    front, back = seen(level.geometry(), view_from(turn, tilt), 0.03)
                    covered = np.isfinite(front) | np.isfinite(back)
                    self.assertLess(np.count_nonzero(back > front + 0.004) / np.count_nonzero(covered), 0.001, (name, turn, tilt))

    def test_levels_keep_one_outline(self) -> None:
        shapes = [level.geometry()[[tag != "ground" for tag in level.tags]] for level in self.levels]
        for turn, tilt, least in [(0.0, 1.5, (0.93, 0.87))] + [(turn, 0.35, (0.94, 0.87)) for turn in np.arange(4) * math.pi / 4.0 + 0.2]:
            marks = []
            for shape in shapes:
                front, back = seen(shape, view_from(turn, tilt), CELL)
                marks.append(np.isfinite(front) | np.isfinite(back))
            for level, share in zip((1, 2), least, strict=True):
                both, either = np.count_nonzero(marks[0] & marks[level]), np.count_nonzero(marks[0] | marks[level])
                self.assertGreater(both / either, share, (level, turn, tilt))
        for level in shapes[1:]:
            self.assertAlmostEqual(float(shapes[0][:, :, 1].max()), float(level[:, :, 1].max()), delta=0.02)
        for hut in small.HUTS:
            boxes = [of_part(level, f"{hut.name}.roof").reshape(-1, 3) for level in self.levels]
            for box in boxes[1:]:
                self.assertLess(float(np.abs(box.min(axis=0) - boxes[0].min(axis=0)).max()), 0.13, hut.name)
                self.assertLess(float(np.abs(box.max(axis=0) - boxes[0].max(axis=0)).max()), 0.13, hut.name)

    def test_levels_keep_one_colour(self) -> None:
        fine = self.levels[0].part_tones()
        for level, stands_for in ((self.levels[1], {}), (self.levels[2], small.STANDS_FOR)):
            for tag, (mean, _weight) in level.part_tones().items():
                rows = [fine[name] for name in stands_for.get(tag, (tag,)) if name in fine]
                if tag == "ground" or not rows:
                    continue
                wanted = sum(row[0] * row[1] for row in rows) / sum(row[1] for row in rows)
                self.assertLess(float(np.abs(mean - wanted).max()), 0.02, tag)

    def test_the_rim_meets_the_land(self) -> None:
        for level in self.levels:
            ground = np.repeat([tag == "ground" for tag in level.tags], 3)
            corners, colours = level.geometry().reshape(-1, 3)[ground], np.asarray(level.colours)[ground, :3]
            rim = np.abs(corners[:, (0, 2)]).max(axis=1) > small.YARD_HALF - 1e-6
            self.assertTrue(rim.any())
            self.assertLess(float(np.abs(corners[rim, 1]).max()), 1e-9)
            self.assertLess(float(np.abs(colours[rim] - small.EREGION_GROUND).max()), 1e-6)

    def test_piece_and_stand_in_rows_hold_the_built_box(self) -> None:
        piece = json.loads((ROOT / "data/props/imported_pieces.json").read_text(encoding="utf-8"))["pieces"]["dunlending_village_small"]
        low, high = self.levels[0].bounds()
        for key, axis in (("width", 0), ("height", 1), ("depth", 2)):
            self.assertAlmostEqual(piece[key], high[axis] - low[axis], delta=0.005, msg=key)
        self.assertEqual(["res://assets/house_parts/small_towns/" + name for name in FILES], [piece["path"], *piece["lod"]])
        rows = json.loads((ROOT / "data/render/model_stand_ins.json").read_text(encoding="utf-8"))
        text = json.dumps(rows)
        for name in FILES:
            self.assertIn(json.dumps(model_stand_in_row(OUT / name, "block")), text, name)

    def test_gem_row(self) -> None:
        gems = json.loads((ROOT / "data/overlays/gems_hand.json").read_text(encoding="utf-8"))["gems"]
        row = next(gem for gem in gems if gem.get("id") == "gem.dunlending-village")
        self.assertEqual("dunlending_village_small", row.get("piece"))
        self.assertEqual("building:dunlending-village-small", row.get("model"))
        self.assertEqual([], row.get("parts"))
        self.assertEqual("palisade", row.get("enclosure", {}).get("kind"))
        self.assertEqual("north", row.get("enclosure", {}).get("gate_side"))
        self.assertIn("exit south", map_room(next(iter(row["rooms"]))))


if __name__ == "__main__":
    unittest.main()
