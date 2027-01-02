from __future__ import annotations

import json
import os
import sys
import unittest
from pathlib import Path

import numpy as np

ROOT = Path(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, str(ROOT))

from tools.house_lab import door_view, homes, outer_crowns, part_mesh

PIECES = json.loads((ROOT / "data" / "house_kit" / "parts.json").read_text(encoding="utf-8"))["pieces"]
STORED = json.loads((ROOT / "data" / "house_kit" / "outer" / "homes.json").read_text(encoding="utf-8"))["spaces"]
CROWNS = json.loads((ROOT / "data" / "house_kit" / "outer_crowns.json").read_text(encoding="utf-8"))["spaces"]
OWN_BUILDERS = {space: "its own builder lays roof and walls, the eave rule of the homes has no part in it" for space in (outer_crowns.KHUZUR, *outer_crowns.authored_crowns())}
UNDER_A_KNEE = 1.0
EAVES = 1.2
YARD = 3.0
OVER_THE_RIDGE = 1.0
OVER_THE_CHIMNEYS = 2.0
LEAST = 0.001
WALLS = ("wall", "board", "log")


def size_in(row: dict, spec: dict) -> list[float]:
    return [spec["made"][axis] if row["size"][axis] < LEAST else row["size"][axis] for axis in range(3)]


def piece_for(row: dict) -> dict:
    for spec in PIECES.values():
        if row["part"] not in spec.get("takes", []) and row["part"] not in spec.get("deep", {}):
            continue
        if ("tail" in spec and row["key"].rsplit("/", 1)[-1] != spec["tail"]) or ("roles" in spec and row.get("role") not in spec["roles"]):
            continue
        size = size_in(row, spec)
        if spec.get("along"):
            size = [max(size[0], size[1]), min(size[0], size[1]), size[2]]
        if "size" in spec and all(spec["size"][0][axis] - LEAST <= size[axis] <= spec["size"][1][axis] + LEAST for axis in range(3)):
            return spec
    return {}


def turned(row: dict) -> np.ndarray:
    pitch, yaw, roll = (np.radians(row.get(name, 0.0)) for name in ("pitch", "yaw", "roll"))
    about_x = np.array([[1, 0, 0], [0, np.cos(pitch), -np.sin(pitch)], [0, np.sin(pitch), np.cos(pitch)]])
    about_y = np.array([[np.cos(yaw), 0, np.sin(yaw)], [0, 1, 0], [-np.sin(yaw), 0, np.cos(yaw)]])
    about_z = np.array([[np.cos(roll), -np.sin(roll), 0], [np.sin(roll), np.cos(roll), 0], [0, 0, 1]])
    return about_y @ about_x @ about_z


class OuterHomeBounds(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.meshes: dict[str, tuple[np.ndarray, np.ndarray]] = {}
        cls.pieces: dict[str, list[dict]] = {}

    def mesh_bounds(self, spec: dict) -> tuple[np.ndarray, np.ndarray]:
        lows, highs = [], []
        for file in spec.get("files", []):
            if file not in self.meshes:
                self.meshes[file] = part_mesh.bounds(part_mesh.read(ROOT / "assets" / "house_parts" / f"{file}.glb"))
            lows.append(self.meshes[file][0])
            highs.append(self.meshes[file][1])
        return np.min(lows, axis=0), np.max(highs, axis=0)

    def drawn(self, row: dict) -> np.ndarray | None:
        """The corners of what the game draws for a row: its part stretched to the row's size, or else a plain box of that size."""
        spec = piece_for(row)
        if spec and spec.get("files") and not spec.get("hung"):
            size = np.array(size_in(row, spec))
            turn = turned(row)
            if spec.get("along") and size[1] > size[0]:
                turn = turn @ np.array([[0, -1, 0], [1, 0, 0], [0, 0, 1]])
                size = size[[1, 0, 2]]
            low, high = (held * size / np.array(spec["made"]) for held in self.mesh_bounds(spec))
        elif min(row["size"]) > LEAST:
            turn = turned(row)
            low, high = -np.array(row["size"]) / 2, np.array(row["size"]) / 2
        else:
            return None
        corners = np.array([[x, y, z] for x in (low[0], high[0]) for y in (low[1], high[1]) for z in (low[2], high[2])])
        return corners @ turn.T + np.array(row["origin"])

    def test_every_drawn_piece_stays_within_its_house_and_its_eaves(self) -> None:
        for space, plan in STORED.items():
            look = plan["look"]
            walls = np.array([row["origin"] for row in plan["placements"] if row["part"] in WALLS or row["part"].endswith("_wall")])
            least, most = walls.min(axis=0), walls.max(axis=0)
            ridge = homes.eaves_of(homes.Look.from_saved(look), look["seed"].rpartition(":")[2]).plate + look["depth"] / 2 * homes.PITCH
            for row in plan["placements"]:
                corners = self.drawn(row)
                if corners is None:
                    continue
                roof = row["part"].startswith("home_thatch_")
                out, up = (EAVES, OVER_THE_RIDGE) if roof else (YARD, OVER_THE_CHIMNEYS)
                with self.subTest(space=space, key=row["key"]):
                    for axis in (0, 2):
                        self.assertGreaterEqual(corners[:, axis].min(), least[axis] - out)
                        self.assertLessEqual(corners[:, axis].max(), most[axis] + out)
                    self.assertLessEqual(corners[:, 1].max(), ridge + up)

    def test_every_roof_is_made_of_a_roof_part(self) -> None:
        for space, plan in STORED.items():
            roof = [row for row in plan["placements"] if "/roof/run" in row["key"] or "/roof/end" in row["key"]]
            planes = [row for row in plan["placements"] if row["part"] == "roof_plane"]
            self.assertTrue(roof or planes, space)
            for row in roof:
                with self.subTest(space=space, key=row["key"]):
                    self.assertTrue(row["part"].startswith("home_thatch_"))
                    self.assertTrue(piece_for(row).get("files"), row["size"])

    def faces(self, row: dict) -> list[np.ndarray]:
        """The faces of what the game draws for a piece row, of each of its variants."""
        spec = piece_for(row)
        size = np.array(size_in(row, spec)) / np.array(spec["made"])
        found = []
        for file in spec["files"]:
            if file not in self.pieces:
                self.pieces[file] = part_mesh.read(ROOT / "assets" / "house_parts" / f"{file}.glb")
            for surface in self.pieces[file]:
                found += list((surface["vertices"] * size @ turned(row).T + np.array(row["origin"]))[surface["triangles"]])
        return found

    def framed(self, look: homes.Look, row: dict) -> door_view.Doorway:
        """A doorway by the frame piece that stands round it: its casing above the steps."""
        side = next(end for end, yaw in homes.SIDES.items() if yaw == row["yaw"])
        word, along = homes.ROUGH_SIDES[side], 0 if side in ("zp", "zn") else 2
        points = np.concatenate(self.faces(row))
        casing = points[points[:, 1] > UNDER_A_KNEE]
        face = door_view.SIDES[word][1] * (homes.halves(look)[side] - door_view.THROUGH)
        return door_view.Doorway(row["key"], word, casing[:, along].min(), casing[:, along].max(), 0.0, round(float(casing[:, 1].max()), 4), face)

    def margins(self, plan: dict) -> list[float]:
        """How far over each casing of a stored home the lowest edge of its roof stands."""
        look = homes.Look.from_saved(plan["look"])
        front = homes.front_of(look)
        back = homes.SIDES[front] - homes.FACING[plan["door_side"]]
        rows = [row | {"origin": homes.turned(tuple(row["origin"]), back), "yaw": round((row["yaw"] + back) % 360.0, 2)} for row in plan["placements"]]
        if homes.is_rough(look):
            side = homes.ROUGH_SIDES[front]
            door = door_view.cased(rows, side, -look.shift if front == "xp" else look.shift, *homes.table()["doors"][look.door], homes.halves(look)[front] * door_view.SIDES[side][1])
            doors, roof = [door], [face for row in rows if row["layer"] == "roof" and row["shape"] != "anchor" and row["part"] not in door_view.TRIM for face in door_view.faces_of(row)]
        else:
            doors = [self.framed(look, row) for row in rows if row["part"] in ("home_door_frame", "barn_door_frame")]
            roof = [face for row in rows if row["part"].startswith("home_thatch_") for face in self.faces(row)]
        self.assertTrue(roof, "no roof was found")
        self.assertEqual(len(doors), 1 + len(look.doorways) + len(look.extra_doors), "a doorway was not found")
        return [door_view.lowest(roof, door) - door.head for door in doors]

    def test_no_eave_hangs_before_a_doorway_or_its_casing(self) -> None:
        for space, plan in (*STORED.items(), *CROWNS.items()):
            with self.subTest(space=space):
                if space in OWN_BUILDERS:
                    self.assertNotIn("look", plan)
                    continue
                for margin in self.margins(plan):
                    self.assertGreaterEqual(round(margin, 4), door_view.CLEAR)


if __name__ == "__main__":
    unittest.main()
