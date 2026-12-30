from __future__ import annotations

import json
import math
import struct
import unittest
from pathlib import Path
from typing import ClassVar

import numpy as np

from bake.room_rules import wall_kits
from bake.shared.grid import LEVEL_HEIGHT
from tools.house_lab import part_mesh

FOLDER = Path(__file__).resolve().parents[1] / "assets" / "house_parts" / "rivendell"
HAVENS = FOLDER.with_name("grey_havens")
DOOR_PARTS = ("corner", "gate", "door-leaf", "pillar-foot", "pillar-shaft", "pillar-head")
LEVELS = ("",)
HAVENS_PARTS = ("bay-plain", "bay-half", "bay-window", "balustrade-run", "balustrade-post", *DOOR_PARTS, *("gate-small" + level for level in LEVELS))
GREEN = FOLDER.with_name("rivendell_green")
GREEN_CAP, GREEN_PICTURE = 500, "leaves.png"
GREEN_BOXES = {
    "green-pier-ivy": ((-0.963, 0.05, -0.769), (0.983, 4.599, -0.201)),
    "green-pier-rose": ((-0.848, 0.046, -0.792), (0.792, 4.591, -0.2)),
    "green-wall-ivy": ((-0.794, 0.01, -0.571), (0.791, 3.362, 0.0)),
    "green-wall-rose": ((-0.796, 0.013, -0.537), (0.795, 3.719, 0.0)),
    "green-through-ivy": ((-0.78, 0.009, -0.587), (0.799, 4.599, 0.0)),
    "green-through-rose": ((-0.763, 0.005, -0.575), (0.774, 4.6, -0.002)),
    "green-hang-eave": ((-0.8, -2.124, -0.453), (0.812, -0.004, -0.036)),
    "green-hang-rail": ((-1.007, -0.606, -0.487), (1.083, 1.273, 0.002)),
    "green-post-a": ((-0.524, -0.934, -0.64), (0.582, 1.271, -0.131)),
    "green-post-b": ((-0.571, -0.283, -0.644), (0.482, 1.262, -0.126)),
    "green-bed": ((-0.6, 0.0, -1.12), (0.6, 0.484, -0.27)),
    "green-box": ((-0.686, 0.0, -0.507), (0.69, 0.548, 0.0)),
}
CAPS = {"bay-plain": 400, "bay-window": 900, "pier": 600, "arch": 1400, "balustrade-run": 600, "wooden-balustrade-run": 600, "balustrade-dark": 600, "balustrade-post": 600, "panel": 420, "panel-window": 430,
        "bay-half": 400, "panel-half": 400, "band": 600, "band-corner": 200, "eave-strut": 300,
        "corner": 700, "gate": 1604, "gate-small": 1999, "gate-carved": 1999, "door-leaf": 400, "pillar-foot": 600, "pillar-shaft": 112, "pillar-head": 600,
        "battlement": 6000, "battlement-ruined": 6000, "garden-wall": 688, "trellis": 7884,
        "ruin-wall": 8000, "ruin-wall-broken": 8000, "ruin-wall-window": 8000, "ruin-wall-half": 8000, "ruin-gate": 8000, "ruin-corner": 8000}
BOXES = {
    **{"gate-carved" + level: ((-2.2, 0.0, -0.7), (2.2, 4.15, 0.7)) for level in LEVELS},
    "bay-plain": ((-2.0, 0.0, -0.6), (2.0, 4.15, 0.0)), "bay-window": ((-2.0, 0.0, -0.6), (2.0, 4.15, 0.0)),
    "panel": ((-2.0, 0.0, -0.15), (2.0, 4.15, 0.0)), "panel-window": ((-2.0, 0.0, -0.15), (2.0, 4.15, 0.0)),
    "pier": ((-0.3, 0.0, -0.3), (0.3, 4.15, 0.3)), "arch": ((-2.0, 1.83, -0.3), (2.0, 4.15, 0.3)),
    "wooden-balustrade-run": ((-1.0, 0.0, -0.15), (1.0, 1.0, 0.15)),
    "balustrade-dark": ((-1.0, 0.0, -0.15), (1.0, 1.0, 0.15)),
    "balustrade-run": ((-1.0, 0.0, -0.15), (1.0, 1.0, 0.15)), "balustrade-post": ((-0.2, 0.0, -0.2), (0.2, 1.15, 0.2)),
    "garden-wall": ((-2.0, 0.0, -0.25), (2.0, 1.0, 0.25)), "trellis": ((-2.0, 0.0, -0.15), (2.0, 1.05, 0.15)),
    "bay-half": ((-1.0, 0.0, -0.6), (1.0, 4.15, 0.0)), "panel-half": ((-1.0, 0.0, -0.15), (1.0, 4.15, 0.0)),
    "band": ((-2.0, 0.0, -0.08), (2.0, 0.3, 0.0)), "band-corner": ((-0.08, 0.0, -0.08), (0.0, 0.3, 0.0)), "eave-strut": ((-0.07, -1.47, -0.88), (0.07, 0.28, 0.02)),
    "corner": ((-1.15, 0.0, -1.15), (0.15, 4.15, 0.15)), "gate": ((-2.2, 0.0, -0.7), (2.2, 4.15, 0.7)), "door-leaf": ((-0.41, 0.0, -0.06), (0.41, 3.6, 0.06)),
    "pillar-foot": ((-0.882, 0.0, -0.861), (0.882, 0.75, 0.861)), "pillar-shaft": ((-0.362, 0.0, -0.362), (0.362, 2.0, 0.362)), "pillar-head": ((-0.655, 0.0, -0.655), (0.655, 0.9, 0.655)),
    "battlement": ((-2.0, 0.0, -0.3), (2.0, 1.35, 0.3)), "battlement-ruined": ((-2.0, 0.0, -0.3), (2.0, 1.35, 0.3)),
    "ruin-wall": ((-2.0, 0.0, -0.619), (2.0, 4.15, 0.019)), "ruin-wall-broken": ((-2.0, 0.0, -0.619), (2.0, 4.15, 0.019)),
    "ruin-wall-window": ((-2.0, 0.0, -0.619), (2.0, 4.15, 0.019)), "ruin-wall-half": ((-1.0, 0.0, -0.619), (1.0, 4.15, 0.019)),
    "ruin-gate": ((-2.2, 0.0, -0.717), (2.2, 4.15, 0.717)), "ruin-corner": ((-1.15, 0.02, -1.15), (0.15, 4.15, 0.15)),
}
GATE_BOX = ((-2.2, 0.0, -0.7), (2.2, 4.15, 0.7))
SMALL_BOXES = {"gate-small" + level: GATE_BOX for level in LEVELS}
RAISED_BY_THE_USER = {"panel": 420, "panel-window": 430}
FAMILIES = (("bay-plain", "bay-window", "bay-half"), ("panel", "panel-window", "panel-half"), ("band",))
OLD_KIT = "wallkits/elven/"
KITS = {"rivendell_house": "rivendell", "rivendell_panel": "rivendell", "havens_house": "grey_havens", "rivendell_wall": "rivendell",
        "havens_wall": "grey_havens"}
OPENINGS = {"bay-window": (-0.41, -0.26), "panel-window": None}
HALF, SILL, SPRING = 0.9, 1.1, 2.2
NEAR = 0.005
PICTURES = ["relief", "stone"]
RAILS = (0.14, 0.85)


def header(path: Path) -> dict:
    data = path.read_bytes()
    return json.loads(data[20:20 + struct.unpack_from("<I", data, 12)[0]])


def profile(mesh: list[dict], x: float) -> set[tuple[float, float]]:
    points = np.concatenate([each["vertices"] for each in mesh])
    return {(round(float(y), 3), round(float(z), 3)) for _, y, z in points[np.abs(points[:, 0] - x) < 1e-4]}


def pieces(mesh: list[dict]) -> list[np.ndarray]:
    points = np.concatenate([each["vertices"] for each in mesh])
    spots: dict[tuple, int] = {}
    ids = [spots.setdefault(tuple(spot), len(spots)) for spot in np.round(points, 4).tolist()]
    above = list(range(len(spots)))

    def root(i: int) -> int:
        while above[i] != i:
            above[i] = above[above[i]]
            i = above[i]
        return i

    start = 0
    for each in mesh:
        for corners in each["triangles"] + start:
            first = root(ids[corners[0]])
            for corner in corners[1:]:
                above[root(ids[corner])] = first
        start += len(each["vertices"])
    owners = np.array([root(i) for i in ids])
    return [points[owners == own] for own in sorted(set(owners.tolist()))]


def window_ring(mesh: list[dict]) -> set[tuple[float, float]]:
    points = np.concatenate([each["vertices"] for each in mesh])
    flat = points[np.abs(points[:, 2]) < 1e-4]
    return {(round(float(x), 3), round(float(y), 3)) for x, y, _ in flat if abs(x) < 1.5 and SILL - 0.01 < y < 3.5}


def covered(corners: np.ndarray, x: float, y: float) -> bool:
    a, b, c = (corners[:, i, :2] for i in range(3))
    side = lambda p, q, u, v: (q[:, 0] - p[:, 0]) * (v - p[:, 1]) - (q[:, 1] - p[:, 1]) * (u - p[:, 0])
    turns = np.stack([side(a, b, x, y), side(b, c, x, y), side(c, a, x, y)])
    flat = np.abs(side(a, b, c[:, 0], c[:, 1])) > 1e-7
    return bool((flat & ((turns >= -1e-9).all(axis=0) | (turns <= 1e-9).all(axis=0))).any())


class RivendellParts(unittest.TestCase):
    meshes: ClassVar[dict[str, list[dict]]] = {}

    @classmethod
    def setUpClass(cls):
        cls.meshes = {path.stem: part_mesh.read(path) for path in sorted(FOLDER.glob("*.glb"))}

    def test_every_part_has_its_size_and_place(self):
        self.assertEqual(set(self.meshes), set(BOXES))
        for name, mesh in self.meshes.items():
            for found, wanted in zip(part_mesh.bounds(mesh), BOXES[name], strict=True):
                self.assertTrue(np.allclose(found, wanted, rtol=0.0, atol=NEAR), (name, found, wanted))

    def test_every_part_is_closed_outward_and_within_its_cap(self):
        for name, mesh in self.meshes.items():
            self.assertEqual((part_mesh.open_edges(mesh), part_mesh.turned_away(mesh)), (0, 0), name)
            self.assertLessEqual(part_mesh.triangles(mesh), CAPS[name], name)

    def test_every_part_is_one_mesh_in_one_material_with_one_picture_and_its_relief(self):
        for name, mesh in self.meshes.items():
            doc = header(FOLDER / (name + ".glb"))
            self.assertEqual((len(doc["meshes"]), len(mesh), len(doc["materials"]), [image["name"] for image in doc["images"]]), (1, 1, 1, ["relief", "wood"] if name == "wooden-balustrade-run" else PICTURES), name)
            coords = mesh[0]["coords"]
            self.assertTrue(((coords >= 0.0) & (coords <= 1.0)).all(), name)

    def test_bays_of_one_kind_join_at_both_ends(self):
        for family in FAMILIES:
            ends = [profile(self.meshes[name], side * BOXES[name][1][0]) for name in family for side in (-1, 1)]
            self.assertTrue(all(end == ends[0] for end in ends), family)

    def test_only_the_two_panels_the_user_allowed_stand_above_400(self):
        for name in ("bay-plain", "bay-half", "panel", "panel-window", "panel-half"):
            self.assertEqual(CAPS[name], RAISED_BY_THE_USER.get(name, 400), name)

    def test_no_end_of_a_bay_lies_in_the_next_bays_face(self):
        for path in (folder / f"{name}.glb" for folder in (FOLDER, HAVENS) for family in FAMILIES[:2] for name in family):
            if path.exists():
                half = BOXES[path.stem][1][0]
                points = np.concatenate([each["vertices"] for each in part_mesh.read(path)])
                front = {round(float(y), 3): float(z) for x, y, z in points if abs(x - half) < 1e-4}
                tucked = points[np.abs(points[:, 0] - half + 0.06) < 0.001]
                self.assertGreater(len(tucked), 0, path.name)
                self.assertTrue(all(float(z) > front[round(float(y), 3)] + 0.039 for _, y, z in tucked), path.name)

    def test_a_window_is_open_through_wall_and_lining(self):
        for name, sash in OPENINGS.items():
            corners = np.concatenate([each["vertices"][each["triangles"]] for each in self.meshes[name]])
            if sash:
                corners = corners[~((corners[:, :, 2] > sash[0]) & (corners[:, :, 2] < sash[1])).all(axis=1)]
            for by, solid in ((-NEAR, False), (NEAR, True)):
                edge = [(side * (HALF + by), y) for side in (-1, 1) for y in np.linspace(SILL + 0.05, SPRING - 0.05, 9)]
                edge += [((HALF + by) * math.cos(t), SPRING + (HALF + by) * math.sin(t)) for t in np.linspace(0.02, math.pi - 0.02, 41)]
                edge += [(x, SILL - by if solid else SILL + 0.015) for x in np.linspace(-0.83, 0.83, 11)]
                for x, y in edge:
                    self.assertEqual(covered(corners, x, y), solid, (name, x, y))

    def test_wall_and_lining_have_one_window(self):
        wall, lining = (window_ring(self.meshes[name]) for name in OPENINGS)
        self.assertGreater(len(wall), 20)
        self.assertEqual(wall, lining)

    def test_the_woven_bands_reach_into_both_rails(self):
        woven = [points for points in pieces(self.meshes["balustrade-run"]) if np.ptp(points[:, 0]) > 1.9 and points[:, 1].min() > 0.01 and points[:, 1].max() < 0.99]
        self.assertEqual(len(woven), 2)
        for points in woven:
            self.assertLess(float(points[:, 1].min()), RAILS[0] - NEAR)
            self.assertGreater(float(points[:, 1].max()), RAILS[1] + NEAR)


class HavensParts(unittest.TestCase):
    def test_every_part_stands_as_rivendells_part_of_its_name(self):
        meshes = {path.stem: part_mesh.read(path) for path in HAVENS.glob("*.glb")}
        self.assertEqual(set(meshes), set(HAVENS_PARTS))
        for name, mesh in meshes.items():
            for found, wanted in zip(part_mesh.bounds(mesh), (BOXES | SMALL_BOXES)[name], strict=True):
                self.assertTrue(np.allclose(found, wanted, rtol=0.0, atol=NEAR), (name, found, wanted))
            self.assertEqual((part_mesh.open_edges(mesh), part_mesh.turned_away(mesh)), (0, 0), name)
            self.assertLessEqual(part_mesh.triangles(mesh), CAPS[name], name)
            self.assertEqual([image["name"] for image in header(HAVENS / (name + ".glb"))["images"]], PICTURES, name)
        bays = [name for name in FAMILIES[0] if name in meshes]
        ends = [profile(meshes[name], side * BOXES[name][1][0]) for name in bays for side in (-1, 1)]
        self.assertTrue(all(end == ends[0] for end in ends))


class DoorsAndPosts(unittest.TestCase):
    def test_the_kits_take_every_piece_from_their_own_family(self):
        for kit, folder in KITS.items():
            row = wall_kits.table()["kits"][kit]
            named = [*(file for key, file in row["files"].items() if key != "gate_hewn"), row["own_leaf"]["file"], *row["pillar_parts"].values()]
            for file in named:
                self.assertTrue(wall_kits.kit_file(file).startswith("house_parts/%s/" % folder), (kit, file))

    def test_doorway_and_leaf_open_as_the_elven_ones_do(self):
        openings = json.loads((FOLDER.parents[2] / "data" / "doorway_openings.json").read_text(encoding="utf-8"))
        for folder in set(KITS.values()):
            self.assertEqual(openings["openings"]["house_parts/%s/gate" % folder], openings["openings"][OLD_KIT + "gate-open"])
            self.assertEqual(openings["leaves"]["house_parts/%s/door-leaf" % folder], openings["leaves"][OLD_KIT + "door-leaf"])


class Arches(unittest.TestCase):
    CLEAR: ClassVar[dict] = {"gate-small": (HAVENS, 1.8, 2.4), "gate-carved": (FOLDER, 1.7, 3.3)}

    def test_each_arch_is_one_light_part_the_import_makes_its_levels_of(self):
        for name, (folder, _, _) in self.CLEAR.items():
            self.assertLess(part_mesh.triangles(part_mesh.read(folder / (name + ".glb"))), 2000, name)
            self.assertFalse(list(folder.glob(name + "-*.glb")), name)

    def test_every_level_cuts_the_same_opening_the_table_has(self):
        openings = json.loads((FOLDER.parents[2] / "data" / "doorway_openings.json").read_text(encoding="utf-8"))["openings"]
        for name, (folder, width, height) in self.CLEAR.items():
            for level in LEVELS:
                found = openings["house_parts/%s/%s%s" % (folder.name, name, level)]
                self.assertEqual((found["width"], found["height"], found["shape"]), (width, height, "arch"), name + level)

    def test_the_city_wall_kits_take_the_arch_of_their_words(self):
        rows = wall_kits.table()["kits"]
        self.assertTrue(rows["havens_wall"]["files"]["gate_small"].endswith("grey_havens/gate-small"))
        self.assertTrue(rows["rivendell_wall"]["files"]["gate_carved"].endswith("rivendell/gate-carved"))
        for kit in ("rivendell_wall", "havens_wall"):
            self.assertEqual(rows[kit]["files"]["wall_detail"], rows[kit]["files"]["wall"])
            self.assertNotIn("front", rows[kit])


class RivendellGreen(unittest.TestCase):
    def test_every_plant_is_there_in_its_place(self):
        found = {path.stem: path for path in GREEN.glob("*.glb")}
        self.assertEqual(set(found), set(GREEN_BOXES))
        for name, path in found.items():
            for own, wanted in zip(part_mesh.bounds(part_mesh.read(path)), GREEN_BOXES[name], strict=True):
                self.assertTrue(np.allclose(own, wanted, rtol=0.0, atol=NEAR), (name, own, wanted))

    def test_no_plant_leaves_its_storey_or_its_side_of_the_stone(self):
        for name, (low, high) in GREEN_BOXES.items():
            self.assertLessEqual(high[1], LEVEL_HEIGHT, name)
            self.assertLessEqual(high[2], 0.15 if name == "green-hang-rail" else 0.0, name)
            if "hang" not in name and "post" not in name:
                self.assertGreaterEqual(low[1], 0.0, name)

    def test_every_plant_is_a_light_two_sided_cut_out_in_the_one_picture(self):
        self.assertTrue((GREEN / GREEN_PICTURE).is_file())
        for path in sorted(GREEN.glob("*.glb")):
            doc = header(path)
            self.assertEqual([image.get("uri") for image in doc["images"]], [GREEN_PICTURE], path.name)
            self.assertEqual([(made.get("alphaMode"), made.get("doubleSided")) for made in doc["materials"]], [("MASK", True)], path.name)
            self.assertLessEqual(part_mesh.triangles(part_mesh.read(path)), GREEN_CAP, path.name)


if __name__ == "__main__":
    unittest.main()
