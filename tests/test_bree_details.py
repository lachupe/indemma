from __future__ import annotations

import json
import math
import struct
import tempfile
import unittest
from pathlib import Path

import numpy as np

from bake.layout_py import overlay_check
from tests import havens_models
from tools.house_lab import bree_details, part_mesh, rivendell_landmarks

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "assets" / "house_parts" / "bree_details"

PARTS = (
    ("bree_westhill_arch_pier_west", "westhill-arch-pier-west.glb", "post", 2),
    ("bree_westhill_arch_pier_east", "westhill-arch-pier-east.glb", "post", 2),
    ("bree_westhill_arch_beam", "westhill-arch-beam.glb", "arch", 2),
    ("bree_stone_passage_east", "stone-passage-east.glb", "wall", 2),
    ("bree_stone_passage_west", "stone-passage-west.glb", "wall", 2),
    ("bree_pond_pier", "pond-pier.glb", "block", 2),
    ("bree_wild_horse_statue", "wild-horse-statue.glb", "post", 3),
    ("bree_lane_plank_border", "lane-plank-border.glb", "block", 3),
    ("bree_walking_stick_statue", "walking-stick-statue.glb", "post", 3),
    ("bree_hitching_post", "hitching-post.glb", "fence", 3),
    ("bree_training_wooden_horse", "training-wooden-horse.glb", "block", 4),
    ("bree_climbing_wall", "climbing-wall.glb", "wall", 4),
    ("bree_animal_track_plaques", "animal-track-plaques.glb", "wall", 4),
    ("bree_water_saw_frame", "water-saw-frame.glb", "block", 4),
    ("bree_sawmill_log_bay", "sawmill-log-bay.glb", "post", 4),
)


def _header(path: Path) -> dict:
    raw = path.read_bytes()
    size = struct.unpack_from("<I", raw, 12)[0]
    return json.loads(raw[20:20 + size])


def _load(rel: str) -> dict:
    return json.loads((ROOT / rel).read_text(encoding="utf-8"))


def _tree_parts(item: dict, imported: dict) -> dict:
    """A placed tree from its GLB: the box of its trunk and root flare under 2 m, its top and its lowest leaf."""
    row = imported[item["pieces"][0]]
    _raw, doc, _start = havens_models.glb(row)
    points = havens_models.vertices(row)
    wooden, leafy, first = [], [], 0
    for mesh in doc["meshes"]:
        for primitive in mesh["primitives"]:
            count = doc["accessors"][primitive["attributes"]["POSITION"]]["count"]
            name = doc["materials"][primitive["material"]]["name"]
            (leafy if name == "leaves" else wooden).append(points[first:first + count])
            first += count
    scale = float(item["height"]) / float(np.ptp(points[:, 1]))
    turn = math.radians(180.0 - float(item["facing"]))
    c, s = math.cos(turn), math.sin(turn)

    def placed(local: np.ndarray) -> np.ndarray:
        x, y, z = (local * scale).T
        return np.stack([c * x + s * z + float(item["at"][0]), y, -s * x + c * z - float(item["at"][1])], axis=1)

    wood, leaves = placed(np.vstack(wooden)), placed(np.vstack(leafy))
    low = wood[wood[:, 1] < 2.0]
    cards, first = [], 0
    for mesh in doc["meshes"]:
        for primitive in mesh["primitives"]:
            count = doc["accessors"][primitive["attributes"]["POSITION"]]["count"]
            if doc["materials"][primitive["material"]]["name"] == "leaves":
                index = doc["accessors"][primitive["indices"]]
                view = doc["bufferViews"][index["bufferView"]]
                kind = {5123: "<u2", 5125: "<u4"}[index["componentType"]]
                offset = _start + view.get("byteOffset", 0) + index.get("byteOffset", 0)
                triangles = np.frombuffer(_raw, kind, index["count"], offset).reshape(-1, 3).astype(int)
                cards.append(placed(points[first:first + count])[triangles])
            first += count
    return {
        "roots": (low.min(axis=0), low.max(axis=0)), "top": float(leaves[:, 1].max()), "crown_foot": float(leaves[:, 1].min()),
        "leaves": leaves, "cards": np.concatenate(cards),
    }


def _crowns_apart(first: np.ndarray, second: np.ndarray) -> float:
    """The widest clear strip seen from above between two leaf crowns; below zero when they interlock."""
    ways = np.array([(math.cos(a), math.sin(a)) for a in np.linspace(0.0, math.tau, 360, endpoint=False)])
    return float(((second[:, [0, 2]] @ ways.T).min(axis=0) - (first[:, [0, 2]] @ ways.T).max(axis=0)).max())


def _lowest_over_roads(cards: np.ndarray, half_width: float = 2.0) -> float:
    """The lowest point of the leaf cards that lies over the north-south or the east-west road."""
    weights = np.array([(i / 8, j / 8, 1 - (i + j) / 8) for i in range(9) for j in range(9 - i)])
    spots = np.einsum("kj,tjc->tkc", weights, cards).reshape(-1, 3)
    over = (np.abs(spots[:, 0]) < half_width) | (np.abs(spots[:, 2]) < half_width)
    return float(spots[over, 1].min()) if over.any() else math.inf


def _mesh_triangles(path: Path) -> list[tuple[np.ndarray, np.ndarray, np.ndarray]]:
    mesh = part_mesh.read(path)
    out: list[tuple[np.ndarray, np.ndarray, np.ndarray]] = []
    for s in mesh:
        verts = s["vertices"]
        for tri in s["triangles"]:
            out.append((verts[tri[0]], verts[tri[1]], verts[tri[2]]))
    return out


def _triangles_overlap_2d(
    t1: tuple[np.ndarray, np.ndarray, np.ndarray],
    t2: tuple[np.ndarray, np.ndarray, np.ndarray],
    axis: int,
) -> bool:
    axes = [0, 1, 2]
    axes.remove(axis)
    p1 = np.array([[float(p[axes[0]]), float(p[axes[1]])] for p in t1], dtype=np.float64)
    p2 = np.array([[float(p[axes[0]]), float(p[axes[1]])] for p in t2], dtype=np.float64)
    for tri in (p1, p2):
        for i in range(3):
            edge = tri[(i + 1) % 3] - tri[i]
            normal = np.array([-edge[1], edge[0]], dtype=np.float64)
            length = float(np.linalg.norm(normal))
            if length < 1e-9:
                return False
            normal /= length
            d1 = p1 @ normal
            d2 = p2 @ normal
            if float(d1.max()) <= float(d2.min()) + 1e-5 or float(d2.max()) <= float(d1.min()) + 1e-5:
                return False
    return True


def _coplanar_overlaps(tris: list[tuple[np.ndarray, np.ndarray, np.ndarray]]) -> dict[tuple[float, float, float, float], int]:
    buckets: dict[tuple[float, float, float, float], list[tuple[np.ndarray, np.ndarray, np.ndarray]]] = {}
    for a, b, c in tris:
        n = np.cross(b - a, c - a)
        ln = float(np.linalg.norm(n))
        if ln < 1e-8:
            continue
        n = n / ln
        d = float(np.dot(n, a))
        key = (round(float(n[0]), 3), round(float(n[1]), 3), round(float(n[2]), 3), round(d, 4))
        buckets.setdefault(key, []).append((a, b, c))
    hits: dict[tuple[float, float, float, float], int] = {}
    for key, items in buckets.items():
        if len(items) < 2:
            continue
        axis = int(np.argmax(np.abs(key[:3])))
        count = 0
        for i in range(len(items)):
            for j in range(i + 1, len(items)):
                if _triangles_overlap_2d(items[i], items[j], axis):
                    count += 1
        if count:
            hits[key] = count
    return hits


def _way_corridor_is_free(
    boxes: list[tuple[str, object, object]],
    p0: tuple[float, float],
    p1: tuple[float, float],
    half_width: float = 1.0,
    samples: int = 41,
) -> bool:
    for i in range(samples):
        t = i / (samples - 1) if samples > 1 else 0.0
        px = p0[0] + (p1[0] - p0[0]) * t
        pz = p0[1] + (p1[1] - p0[1]) * t
        for _name, lo, hi in boxes:
            if (
                float(hi[0]) > px - half_width
                and float(lo[0]) < px + half_width
                and float(hi[1]) > rivendell_landmarks.STAND_LOW
                and float(lo[1]) < rivendell_landmarks.STAND_HIGH
                and float(hi[2]) > pz - half_width
                and float(lo[2]) < pz + half_width
            ):
                return False
    return True


class BreeDetailsTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.readings = _load("data/overlays/readings.json")["rooms"]
        cls.layout = _load("data/overlays/layout_hand.json")["rooms"]
        cls.rules_kinds = _load("data/props/rules.json")["kinds"]
        cls.imported = _load("data/props/imported_pieces.json")["pieces"]
        cls.stand_ins = _load("data/render/model_stand_ins.json")["models"]
        cls.provenance = _load("data/asset-provenance.json")["packs"]
        cls.bounds = {key: part_mesh.bounds(part_mesh.read(ASSETS / fname)) for key, fname, _shape, _batch in PARTS}

    def _world_boxes(
        self,
        room_key: str,
        dims: list[float] | None = None,
        room_scale: float | None = None,
    ) -> list[tuple[str, object, object]]:
        boxes = []
        size = [1.0, 1.0] if dims is None else dims
        for item in self.readings[room_key]["hand"]:
            boxes.extend(
                bree_details.room_item_world_aabbs(
                    item,
                    size,
                    self.bounds,
                    self.rules_kinds,
                    self.imported,
                    room_scale=room_scale,
                )
            )
        return boxes

    def _world_boxes_of(self, row: dict, piece: str) -> list[tuple[str, object, object]]:
        return [
            box
            for item in row["hand"]
            if item["pieces"] == [piece]
            for box in bree_details.room_item_world_aabbs(item, [1.0, 1.0], self.bounds, self.rules_kinds, self.imported)
        ]

    def test_glbs_are_deterministic_watertight_single_node_with_zero_floor_clear(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            out_dir = Path(tmp)
            bree_details.generate(out_dir)
            for _key, fname, _shape, _batch in PARTS:
                path = ASSETS / fname
                self.assertEqual((out_dir / fname).read_bytes(), path.read_bytes(), fname)
                mesh = part_mesh.read(path)
                doc = _header(path)
                self.assertEqual((len(doc["meshes"]), len(doc["nodes"]), len(doc["materials"])), (1, 1, 1), fname)
                attrs = doc["meshes"][0]["primitives"][0]["attributes"]
                self.assertIn("TEXCOORD_0", attrs, fname)
                self.assertIn("COLOR_0", attrs, fname)
                self.assertEqual((part_mesh.open_edges(mesh), part_mesh.turned_away(mesh)), (0, 0), fname)
                self.assertEqual(rivendell_landmarks.floor_clear_lift_for_mesh(mesh), 0.0, fname)
                lo, _hi = part_mesh.bounds(mesh)
                self.assertAlmostEqual(float(lo[1]), 0.0, places=4, msg=fname)

    def test_glbs_and_westhill_assembly_have_no_coplanar_overlaps(self) -> None:
        by_key = {key: fname for key, fname, _shape, _batch in PARTS}
        for _key, fname, _shape, _batch in PARTS:
            self.assertEqual(_coplanar_overlaps(_mesh_triangles(ASSETS / fname)), {}, fname)
        placed_tris: list[tuple[np.ndarray, np.ndarray, np.ndarray]] = []
        for item in self.readings["mume:7258631"]["hand"]:
            side = str(item["side"])
            ox, _oy, oz = bree_details.OUTWARD[side]
            run = -bree_details.ROOM_HALF + float(item["along"]) * bree_details.ROOM_HALF * 2.0
            line_x, line_z = (run, oz * bree_details.ROOM_HALF) if side in ("north", "south") else (ox * bree_details.ROOM_HALF, run)
            off = float(item["off"])
            pos = np.array([line_x - ox * off, float(item["up"]), line_z - oz * off], dtype=np.float64)
            yaw = math.radians(180.0 - (bree_details.INTO_ROOM[side] + float(item.get("facing", 0.0))))
            c, s = math.cos(yaw), math.sin(yaw)

            def _xf(pt: np.ndarray, pos: np.ndarray = pos, c: float = c, s: float = s) -> np.ndarray:
                return np.array([pos[0] + c * pt[0] + s * pt[2], pos[1] + pt[1], pos[2] - s * pt[0] + c * pt[2]], dtype=np.float64)

            for a, b, cc in _mesh_triangles(ASSETS / by_key[item["pieces"][0]]):
                placed_tris.append((_xf(a), _xf(b), _xf(cc)))
        self.assertEqual(_coplanar_overlaps(placed_tris), {})

    def test_catalogue_stand_ins_and_provenance_match_glbs(self) -> None:
        for key, fname, shape, _batch in PARTS:
            path = ASSETS / fname
            res_path = f"res://assets/house_parts/bree_details/{fname}"
            lo, hi = part_mesh.bounds(part_mesh.read(path))
            size = hi - lo
            row = self.imported[key]
            self.assertEqual(row["path"], res_path)
            self.assertFalse(row["centre"])
            self.assertAlmostEqual(row["width"], float(size[0]), delta=0.001)
            self.assertAlmostEqual(row["height"], float(size[1]), delta=0.001)
            self.assertAlmostEqual(row["depth"], float(size[2]), delta=0.001)
            self.assertEqual(self.stand_ins[res_path], rivendell_landmarks.model_stand_in_row(path, shape))
        matching = [p for p in self.provenance if p.get("imported") == "assets/house_parts/bree_details"]
        self.assertEqual(len(matching), 1)

    def test_117667_westhill_wooden_archway_clears_road_and_all_exits(self) -> None:
        key = "mume:7258631"
        row = self.readings[key]
        self.assertEqual(overlay_check.patch_error(row), "")
        for item in row["hand"]:
            self.assertEqual(overlay_check.exact_hand_error(item), "")
            self.assertEqual(item["prop"], "wall_relief")
        boxes = self._world_boxes(key)
        self.assertEqual(len(boxes), 3)
        by_name = {name: (lo, hi) for name, lo, hi in boxes}
        west_lo, west_hi = by_name["bree_westhill_arch_pier_west"]
        east_lo, east_hi = by_name["bree_westhill_arch_pier_east"]
        beam_lo, _beam_hi = by_name["bree_westhill_arch_beam"]
        self.assertGreaterEqual(float(east_lo[0]) - float(west_hi[0]), 4.10)
        self.assertGreaterEqual(float(beam_lo[1]), 3.20)
        self.assertGreater(float(beam_lo[1]), rivendell_landmarks.STAND_HIGH)
        self.assertGreaterEqual(float(west_hi[1]), float(beam_lo[1]))
        self.assertGreaterEqual(float(east_hi[1]), float(beam_lo[1]))
        self.assertGreater(float(west_lo[2]), 6.0)
        self.assertLess(float(east_hi[2]), 8.0)
        self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes, (0.0, 0.0, 0.0)))
        for x in (-1.5, 0.0, 1.5):
            for z in (-7.5, -4.0, 0.0, 4.0, 7.0, 7.5):
                self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes, (x, 0.0, z)), (x, z))
        self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes, (-7.5, 0.0, -5.33)))
        self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes, (7.5, 0.0, 0.0)))

    def test_117618_stone_passage_steps_down_east_to_west_and_clears_offset_north_way(self) -> None:
        key = "mume:11144691"
        row = self.readings[key]
        self.assertEqual(overlay_check.patch_error(row), "")
        self.assertNotIn("suppress", row)
        layout_row = self.layout[key]
        dims = layout_row["size"]["cells"]
        self.assertEqual(dims, [0.75, 1.0])
        room_scale = float(layout_row["scale"])
        self.assertEqual(room_scale, 1.0)
        for item in row["hand"]:
            self.assertEqual(overlay_check.exact_hand_error(item), "")
            self.assertEqual(item["prop"], "wall_relief")
        boxes = self._world_boxes(key, dims=dims, room_scale=room_scale)
        self.assertEqual(len(boxes), 2)
        by_name = {name: (lo, hi) for name, lo, hi in boxes}
        east_lo, east_hi = by_name["bree_stone_passage_east"]
        west_lo, west_hi = by_name["bree_stone_passage_west"]
        self.assertGreater(float(east_hi[0]), 6.0)
        self.assertGreaterEqual(float(east_lo[0]), 1.60)
        self.assertGreater(float(east_hi[1]), 3.05)
        self.assertLess(float(west_lo[0]), -6.0)
        self.assertLessEqual(float(west_hi[0]), -1.60)
        self.assertGreaterEqual(float(west_hi[1]), 2.0)
        self.assertGreaterEqual(float(east_lo[0]) - float(west_hi[0]), 3.20)
        east_mesh = part_mesh.read(ASSETS / "stone-passage-east.glb")
        west_mesh = part_mesh.read(ASSETS / "stone-passage-west.glb")
        east_end_top = max(
            float(s["vertices"][:, 1][s["vertices"][:, 0] > 0.5].max())
            for s in east_mesh
            if (s["vertices"][:, 0] > 0.5).any()
        )
        west_end_top = max(
            float(s["vertices"][:, 1][s["vertices"][:, 0] < -1.2].max())
            for s in west_mesh
            if (s["vertices"][:, 0] < -1.2).any()
        )
        self.assertGreaterEqual(east_end_top, 3.30)
        self.assertLessEqual(west_end_top, 1.05)
        self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes, (0.0, 0.0, 0.0)))
        for x in (-1.1, 0.0, 1.1):
            for z in (-7.5, -4.0, 0.0, 2.2, 4.0, 7.5):
                self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes, (x, 0.0, z)), (x, z))
        for pt in ((3.8, 0.0, -7.5), (2.5, 0.0, -4.0), (1.0, 0.0, -1.5)):
            self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes, pt), pt)

    def test_117730_pond_pier_juts_from_east_bank_clear_of_water_and_arrival(self) -> None:
        key = "mume:12254511"
        row = self.readings[key]
        self.assertEqual(overlay_check.patch_error(row), "")
        self.assertEqual(row["suppress"], ["landing"])
        for item in row["hand"]:
            self.assertEqual(overlay_check.exact_hand_error(item), "")
            self.assertEqual(item["prop"], "wall_relief")
        boxes = self._world_boxes(key)
        self.assertEqual(len(boxes), 1)
        _name, lo, hi = boxes[0]
        self.assertGreaterEqual(float(lo[0]), 0.60)
        self.assertLessEqual(float(lo[0]), 1.20)
        self.assertGreater(float(hi[0]), 5.90)
        mesh = part_mesh.read(ASSETS / "pond-pier.glb")
        deck_tops = []
        for s in mesh:
            for tri in s["triangles"]:
                pts = s["vertices"][tri]
                if (
                    float(pts[:, 0].max()) < 1.80
                    and 0.34 <= float(pts[:, 1].min()) <= 0.50
                    and 0.34 <= float(pts[:, 1].max()) <= 0.50
                ):
                    deck_tops.append(float(pts[:, 1].min()))
        self.assertTrue(deck_tops)
        self.assertGreaterEqual(min(deck_tops), 0.34)
        self.assertLessEqual(float(hi[2]), -1.0)
        self.assertTrue(_way_corridor_is_free(boxes, (8.0, 0.0), (0.0, 0.0)))
        for x in (0.0, 1.5, 3.0, 4.5, 6.0, 7.5):
            self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes, (x, 0.0, 0.0)), x)

    def test_117707_hummock_lane_wild_horses_and_plank_borders_clear_lane_and_doors(self) -> None:
        key = "mume:15911067"
        row = self.readings[key]
        self.assertEqual(overlay_check.patch_error(row), "")
        self.assertEqual(row["suppress"], ["statue"])
        layout_row = self.layout[key]
        dims = layout_row["size"]["cells"]
        self.assertEqual(dims, [0.5, 1.0])
        room_scale = float(layout_row["scale"])
        self.assertEqual(room_scale, 1.0)
        for item in row["hand"]:
            self.assertEqual(overlay_check.exact_hand_error(item), "")
            self.assertEqual(item["prop"], "wall_relief")
        boxes = self._world_boxes(key, dims=dims, room_scale=room_scale)
        horses = [b for b in boxes if b[0] == "bree_wild_horse_statue"]
        planks = [b for b in boxes if b[0] == "bree_lane_plank_border"]
        self.assertEqual((len(horses), len(planks)), (4, 4))
        for _name, lo, hi in horses:
            self.assertGreaterEqual(float(hi[1]), 2.5)
            self.assertGreaterEqual(min(abs(float(lo[0])), abs(float(hi[0]))), 2.0)
            self.assertLessEqual(max(abs(float(lo[0])), abs(float(hi[0]))), 3.6)
            clear_of_doors = float(hi[2]) < -2.0 or float(lo[2]) > 2.0
            self.assertTrue(clear_of_doors, (lo, hi))
        for _name, lo, hi in planks:
            self.assertLess(float(hi[1]), rivendell_landmarks.STAND_LOW)
            self.assertGreaterEqual(min(abs(float(lo[0])), abs(float(hi[0]))), 1.40)
            self.assertLessEqual(max(abs(float(lo[0])), abs(float(hi[0]))), 2.05)
            self.assertTrue(float(hi[2]) < -2.4 or float(lo[2]) > 2.4, (lo, hi))
        for x in (-0.9, 0.0, 0.9):
            for z in (-7.5, -4.5, 0.0, 4.5, 7.5):
                self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes, (x, 0.0, z)), (x, z))
        for pt in ((-3.5, 0.0, 0.0), (3.5, 0.0, 0.0), (-1.8, 0.0, 7.5), (-1.2, 0.0, 5.5)):
            self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes, pt), pt)
        self.assertTrue(_way_corridor_is_free(boxes, (0.0, -8.0), (0.0, 8.0)))
        self.assertTrue(_way_corridor_is_free(boxes, (-4.0, 0.0), (4.0, 0.0)))
        self.assertTrue(_way_corridor_is_free(boxes, (-2.0, 8.0), (0.0, 0.0)))

    def test_117711_oak_hill_road_twin_oaks_frame_statue_and_keep_crossroads_clear(self) -> None:
        key = "mume:7066839"
        row = self.readings[key]
        self.assertEqual(overlay_check.patch_error(row), "")
        self.assertEqual(row["suppress"], ["tree", "statue"])
        for item in row["hand"]:
            self.assertEqual(overlay_check.exact_hand_error(item), "")
            self.assertEqual(item["prop"], "wall_relief")
        trees = [_tree_parts(item, self.imported) for item in row["hand"] if self.imported.get(item["pieces"][0], {}).get("tree")]
        trees.sort(key=lambda parts: float(parts["roots"][0][0]))
        statues = [b for b in self._world_boxes_of(row, "bree_walking_stick_statue")]
        self.assertEqual((len(trees), len(statues)), (2, 1))
        statue_lo, statue_hi = statues[0][1], statues[0][2]
        self.assertGreaterEqual(float(statue_hi[1]), 1.4)
        self.assertLessEqual(float(statue_hi[1]), 1.85)
        west, east = trees
        self.assertGreater(float(statue_lo[0] - west["roots"][1][0]), 0.2)
        self.assertGreater(float(east["roots"][0][0] - statue_hi[0]), 0.2)
        for parts in trees:
            self.assertGreaterEqual(parts["top"], 8.0, "a humongous oak")
            self.assertGreater(parts["crown_foot"], float(statue_hi[1]) + 0.3, "the crown swallows the statue")
        self.assertGreater(float(west["roots"][0][0]), -7.5)
        self.assertLess(float(east["roots"][1][0]), 7.40)
        self.assertGreater(_crowns_apart(west["leaves"], east["leaves"]), 0.1, "the two crowns interlock")
        for parts in trees:
            self.assertGreaterEqual(_lowest_over_roads(parts["cards"]), 2.5, "leaves hang low over a road")
            leaves = parts["leaves"]
            self.assertLess(float(np.abs(leaves[:, [0, 2]]).max()), 8.25, "the crown reaches into a neighbouring room")
            for out, across in ((0, 2), (2, 0)):
                beyond = leaves[(np.abs(leaves[:, out]) > 8.0) & (np.abs(leaves[:, across]) < 2.0)]
                self.assertEqual(len(beyond), 0, "the crown stands in a neighbour's road")
        boxes = [("light_oak", parts["roots"][0], parts["roots"][1]) for parts in trees] + statues
        self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes, (0.0, 0.0, 0.0)))
        self.assertTrue(_way_corridor_is_free(boxes, (0.0, -8.0), (0.0, 8.0)))
        self.assertTrue(_way_corridor_is_free(boxes, (-8.0, 4.0), (8.0, 4.0)))
        self.assertTrue(_way_corridor_is_free(boxes, (-8.0, 0.0), (8.0, 0.0)))
        self.assertTrue(_way_corridor_is_free(boxes, (-8.0, 4.0), (0.0, 0.0)))
        self.assertTrue(_way_corridor_is_free(boxes, (8.0, 4.0), (0.0, 0.0)))
        for x in (-7.5, -4.0, 0.0, 4.0, 7.5):
            self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes, (x, 0.0, 4.0)), (x, 4.0))
        for z in (-7.5, -2.4, 0.0, 4.0, 7.5):
            self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes, (-5.5, 0.0, z)), (-5.5, z))
        for z in (-7.5, 0.0, 4.0, 7.5):
            self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes, (5.5, 0.0, z)), (5.5, z))
        for pt in ((0.0, 0.0, -7.5), (0.0, 0.0, -3.8), (0.0, 0.0, 7.5)):
            self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes, pt), pt)

    def test_117728_western_square_corner_hitching_post_clears_square_and_east_exit(self) -> None:
        key = "mume:4555806"
        row = self.readings[key]
        self.assertEqual(overlay_check.patch_error(row), "")
        self.assertNotIn("suppress", row)
        for item in row["hand"]:
            self.assertEqual(overlay_check.exact_hand_error(item), "")
            self.assertEqual(item["prop"], "wall_relief")
        boxes = self._world_boxes(key)
        self.assertEqual(len(boxes), 1)
        _name, lo, hi = boxes[0]
        self.assertGreater(float(lo[0]), -7.5)
        self.assertLess(float(hi[0]), -1.5)
        self.assertGreater(float(lo[2]), 3.5)
        self.assertLess(float(hi[2]), 7.5)
        self.assertGreaterEqual(float(hi[0]) - float(lo[0]), 3.4)
        self.assertGreaterEqual(float(hi[1]), 1.0)
        self.assertLessEqual(float(hi[1]), 1.4)
        for x in (0.0, 2.0, 4.0, 6.0, 7.5):
            self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes, (x, 0.0, 0.0)), x)

    def test_117703_woodsman_yard_training_gear_clears_east_tents_and_offset_south_gate(self) -> None:
        key = "mume:2654619"
        row = self.readings[key]
        self.assertEqual(overlay_check.patch_error(row), "")
        self.assertNotIn("suppress", row)
        dims = self.layout[key]["size"]["cells"]
        self.assertEqual(dims, [1.5, 1.0])
        wall_top = float(_load("data/house_kit/bree_crowns.json")["crowns"]["117703"]["wall_top"])
        for item in row["hand"]:
            self.assertEqual(overlay_check.exact_hand_error(item), "")
            self.assertEqual(item["prop"], "wall_relief")
        boxes = self._world_boxes(key, dims=dims, room_scale=1.0)
        self.assertEqual(len(boxes), 3)
        by_name = {name: (lo, hi) for name, lo, hi in boxes}
        for name, lo, hi in boxes:
            self.assertGreaterEqual(float(lo[0]), -11.4, name)
            self.assertLessEqual(float(hi[0]), 6.5, name)
            self.assertLess(float(hi[1]), wall_top, name)
        plaques_lo, plaques_hi = by_name["bree_animal_track_plaques"]
        self.assertLess(float(plaques_lo[2]), -7.70)  # timber face at 0.30 m from the north edge
        self.assertGreater(float(plaques_hi[2]), -7.40)
        self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes, (0.0, 0.0, 0.0)))
        for pt in ((4.0, 0.0, 7.5), (4.0, 0.0, 4.0), (2.0, 0.0, 2.0), (8.5, 0.0, -4.0), (8.5, 0.0, 0.0), (8.5, 0.0, 4.0)):
            self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes, pt), pt)

    def test_117706_sawmill_water_saw_and_log_bays_fit_under_roof_and_clear_west_gate(self) -> None:
        key = "mume:9628124"
        row = self.readings[key]
        self.assertEqual(overlay_check.patch_error(row), "")
        self.assertEqual(row["suppress"], ["column"])
        wall_top = float(_load("data/house_kit/bree_crowns.json")["crowns"]["117706"]["wall_top"])
        for item in row["hand"]:
            self.assertEqual(overlay_check.exact_hand_error(item), "")
            self.assertEqual(item["prop"], "wall_relief")
        boxes = self._world_boxes(key)
        saw_list = [b for b in boxes if b[0] == "bree_water_saw_frame"]
        bays = sorted([b for b in boxes if b[0] == "bree_sawmill_log_bay"], key=lambda b: float(b[1][2]))
        self.assertEqual((len(saw_list), len(bays)), (1, 2))
        for name, lo, hi in boxes:
            self.assertGreaterEqual(float(lo[0]), -7.4, name)
            self.assertLessEqual(float(hi[0]), 7.4, name)
            self.assertGreaterEqual(float(lo[2]), -7.4, name)
            self.assertLessEqual(float(hi[2]), 7.4, name)
            self.assertLess(float(hi[1]), wall_top, name)
        for _name, _lo, hi in bays:
            self.assertGreaterEqual(float(hi[1]), 3.90)
        saw_lo, saw_hi = saw_list[0][1], saw_list[0][2]
        north_bay_hi = bays[0][2]
        south_bay_lo = bays[1][1]
        self.assertLess(float(north_bay_hi[2]), float(saw_lo[2]))
        self.assertLess(float(saw_hi[2]), float(south_bay_lo[2]))
        self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes, (0.0, 0.0, 0.0)))
        self.assertTrue(_way_corridor_is_free(boxes, (-8.0, 0.0), (0.0, 0.0)))
        for pt in ((-7.5, 0.0, 0.0), (-4.0, 0.0, 0.0), (-1.5, 0.0, 0.0), (2.0, 0.0, -3.0), (2.0, 0.0, 3.0)):
            self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes, pt), pt)


if __name__ == "__main__":
    unittest.main()
