from __future__ import annotations

import json
import math
import struct
import tempfile
import unittest
from pathlib import Path
from types import SimpleNamespace
from unittest.mock import patch

import numpy as np

from bake.layout_py import overlay_check
from bake.room_rules.room_facts import presentation
from bake.room_rules.side_records import boundary
from bake.shared.grid import CELL_UNITS
from tools.house_lab import havens_quays, part_mesh

ROOT = Path(__file__).resolve().parents[1]


def _room_keys(wanted: set[str]) -> dict[str, str]:
    found: dict[str, str] = {}
    for path in sorted((ROOT / "data/map/rooms").glob("*.txt")):
        text = path.read_text(encoding="utf-8")
        for block in text.split("\nroom ")[1:]:
            lines = block.split("\n")
            if not lines:
                continue
            key = lines[0].strip()
            rid = next((row[3:].strip() for row in lines if row.startswith("id ")), "")
            if rid in wanted:
                found[rid] = key
    return found


def _read_single_mesh(path: Path):
    raw = path.read_bytes()
    length = struct.unpack_from("<I", raw, 12)[0]
    doc, blob = json.loads(raw[20:20 + length]), raw[28 + length:]
    prim, = doc["meshes"][0]["primitives"]

    def triples(idx, dt):
        view = doc["bufferViews"][doc["accessors"][idx]["bufferView"]]
        return np.frombuffer(blob, dt, count=view["byteLength"] // 4, offset=view["byteOffset"]).reshape(-1, 3)

    return [{"vertices": triples(prim["attributes"]["POSITION"], "<f4"),
             "normals": triples(prim["attributes"]["NORMAL"], "<f4"),
             "triangles": triples(prim["indices"], "<u4")}]


def _component_signed_volumes(mesh):
    verts = mesh[0]["vertices"]
    tris = mesh[0]["triangles"]
    keys = [tuple(np.round(v, 5)) for v in verts]
    by_key = {}
    for ti, tri in enumerate(tris):
        for vi in tri:
            by_key.setdefault(keys[vi], []).append(ti)
    seen = [False] * len(tris)
    vols = []
    for start in range(len(tris)):
        if seen[start]:
            continue
        stack = [start]
        seen[start] = True
        vol = 0.0
        while stack:
            ti = stack.pop()
            a, b, c = verts[tris[ti]]
            vol += float(np.dot(a, np.cross(b, c))) / 6.0
            for vi in tris[ti]:
                for nxt in by_key[keys[vi]]:
                    if not seen[nxt]:
                        seen[nxt] = True
                        stack.append(nxt)
        vols.append(vol)
    return vols


class HavensQuaysH5Test(unittest.TestCase):
    def test_barrier_and_mooring_loop_glbs_are_closed_reproducible_and_catalogued(self):
        catalogue = json.loads((ROOT / "data/props/imported_pieces.json").read_text(encoding="utf-8"))["pieces"]
        with tempfile.TemporaryDirectory() as folder:
            havens_quays.write_all(Path(folder))
            for path, piece_id in (
                (havens_quays.BARRIER_MODEL, "havens_pier_barrier"),
                (havens_quays.LOOP_MODEL, "havens_mooring_loop"),
            ):
                self.assertEqual(path.read_bytes(), (Path(folder) / path.name).read_bytes(), path.name)
                mesh = _read_single_mesh(path)
                self.assertEqual(part_mesh.turned_away(mesh), 0, piece_id)
                self.assertEqual(part_mesh.open_edges(mesh), 0, piece_id)
                vols = _component_signed_volumes(mesh)
                self.assertGreater(len(vols), 0, piece_id)
                self.assertTrue(all(v > 0.0 for v in vols), (piece_id, vols))
                low, high = part_mesh.bounds(mesh)
                self.assertAlmostEqual(low[1], 0.0, places=3, msg=piece_id)
                row = catalogue[piece_id]
                np.testing.assert_allclose(high - low, [row["width"], row["height"], row["depth"]], atol=0.001)

    def test_pier_barrier_rails_stop_inside_end_posts(self):
        mesh = havens_quays.pier_barrier()
        pale = havens_quays.srgb_hex(havens_quays.PALE)
        rail_xs = [
            float(mesh.verts[i + k][0])
            for i in range(0, len(mesh.verts), 3)
            if np.allclose(mesh.cols[i][:3], pale, atol=1e-4)
            and float(np.mean([mesh.verts[i + j][1] for j in range(3)])) < 0.95
            for k in range(3)
        ]
        self.assertTrue(rail_xs)
        self.assertLessEqual(max(abs(x) for x in rail_xs), 1.1 + 1e-5)
        glb = _read_single_mesh(havens_quays.BARRIER_MODEL)
        low, high = part_mesh.bounds(glb)
        self.assertAlmostEqual(float(high[0] - low[0]), 2.44, places=2)

    def test_h5_waterfronts_sea_edges_and_walkway_clearances(self):
        keys = _room_keys({"1662", "1653", "1707", "1646", "1650"})
        readings = json.loads((ROOT / "data/overlays/readings.json").read_text(encoding="utf-8"))["rooms"]
        sea = json.loads((ROOT / "data/overlays/sea_sides_hand.json").read_text(encoding="utf-8"))["rooms"]
        catalogue = json.loads((ROOT / "data/props/imported_pieces.json").read_text(encoding="utf-8"))["pieces"]

        expected_wf = {
            "1662": ("quay", "planks", ["west"]),
            "1653": ("pier", "stone", ["north", "south"]),
            "1707": ("pier", "stone", ["north", "south"]),
            "1646": ("jetty", "stone", ["north", "south"]),
            "1650": ("quay", "stone", ["west"]),
        }
        for rid, (kind, deck, sides) in expected_wf.items():
            entry = readings[keys[rid]]
            wf = entry["waterfront"]
            self.assertTrue(overlay_check.valid_waterfront(wf), rid)
            self.assertEqual((wf["kind"], wf["deck"], wf["water_sides"]), (kind, deck, sides), rid)
            if rid != "1707":
                self.assertEqual(sorted(sea[keys[rid]]["sides"]), sorted(sides), rid)

            world = SimpleNamespace(resolve=lambda _r, f=wf: {"waterfront": f}, sky=SimpleNamespace(indoor=lambda _: False),
                                    floors=SimpleNamespace(water_terrain=lambda _: "CITY"),
                                    catalogue=SimpleNamespace(field=lambda *_: "CITY"))
            if kind == "quay":
                self.assertEqual(presentation.wharf(world, rid), deck == "planks")
                with patch.object(boundary, "boundary", return_value={"kind": "none", "opening": False}):
                    self.assertEqual(boundary.quay_sides(world, rid), [0])
            else:
                self.assertTrue(presentation.waterfront_deck(world, rid))

        rules = json.loads((ROOT / "data/props/rules.json").read_text(encoding="utf-8"))["kinds"]

        def _inherited_centre(item):
            first = rules[item["prop"]]["pieces"][0]
            dx = float(first.get("dx", 0.0))
            dz = float(first.get("dz", 0.0))
            yaw = math.radians(float(item.get("facing", 0.0)))
            x, y = item["at"]
            return x + dx * math.cos(yaw) + dz * math.sin(yaw), y - dx * math.sin(yaw) + dz * math.cos(yaw)

        b_hand = readings[keys["1653"]].get("hand", [])
        self.assertEqual(len(b_hand), 2)
        for item in b_hand:
            self.assertEqual(overlay_check.exact_hand_error(item), "", item)
            self.assertEqual(len(rules[item["prop"]]["pieces"]), 1, item)
            row = catalogue[item["pieces"][0]]
            self.assertAlmostEqual(item["height"], row["height"])
            x, y = _inherited_centre(item)
            self.assertAlmostEqual(x, -6.8, places=4)
            self.assertAlmostEqual(abs(y), 3.0, places=4)
            self.assertLess(abs(x) + row["depth"] / 2, CELL_UNITS / 2)
            self.assertGreater(abs(y) - row["width"] / 2, 1.5)

        l_hand = readings[keys["1707"]].get("hand", [])
        self.assertEqual(len(l_hand), 4)
        for item in l_hand:
            self.assertEqual(overlay_check.exact_hand_error(item), "", item)
            self.assertEqual(len(rules[item["prop"]]["pieces"]), 1, item)
            row = catalogue[item["pieces"][0]]
            self.assertAlmostEqual(item["height"], row["height"])
            x, y = _inherited_centre(item)
            self.assertLess(abs(x) + row["width"] / 2, CELL_UNITS / 2)
            self.assertGreater(abs(y), 5.0)
            self.assertLessEqual(abs(y) + row["depth"] / 2, 6.0)


class HavensQuaysH6Test(unittest.TestCase):
    def test_light_court_tree_glb_and_1645_placement(self):
        catalogue = json.loads((ROOT / "data/props/imported_pieces.json").read_text(encoding="utf-8"))["pieces"]
        with tempfile.TemporaryDirectory() as folder:
            havens_quays.write_all(Path(folder))
            path = havens_quays.TREE_MODEL
            self.assertEqual(path.read_bytes(), (Path(folder) / path.name).read_bytes())
        mesh = _read_single_mesh(havens_quays.TREE_MODEL)
        self.assertEqual(part_mesh.turned_away(mesh), 0)
        self.assertEqual(part_mesh.open_edges(mesh), 0)
        vols = _component_signed_volumes(mesh)
        self.assertGreater(len(vols), 0)
        self.assertTrue(all(v > 0.0 for v in vols), vols)
        low, high = part_mesh.bounds(mesh)
        self.assertAlmostEqual(low[1], 0.0, places=3)
        row = catalogue["havens_light_court_tree"]
        # The court's row draws the approved tree of the havens-details kit; the built one keeps its width and height.
        np.testing.assert_allclose((high - low)[:2], [row["width"], row["height"]], atol=0.001)

        keys = _room_keys({"1645", "1731", "1732", "110637"})
        readings = json.loads((ROOT / "data/overlays/readings.json").read_text(encoding="utf-8"))["rooms"]
        court = readings[keys["1645"]]
        self.assertIn("boat", court.get("suppress", []))
        hand = court.get("hand", [])
        self.assertEqual(len(hand), 1)
        self.assertEqual(overlay_check.exact_hand_error(hand[0]), "")
        self.assertEqual(hand[0]["pieces"], ["havens_light_court_tree"])
        self.assertEqual(hand[0]["at"], [0.0, 0.0])
        self.assertAlmostEqual(hand[0]["height"], row["height"])
        verts = mesh[0]["vertices"]
        lower = verts[verts[:, 1] < 2.2]
        self.assertLessEqual(float(np.max(np.hypot(lower[:, 0], lower[:, 2]))), 0.85)
        self.assertGreater(CELL_UNITS / 2 - max(row["width"], row["depth"]) / 2, 6.0)

        prov = json.loads((ROOT / "data/asset-provenance.json").read_text(encoding="utf-8"))
        imported_paths = {entry.get("imported") for entry in prov.get("packs", [])}
        for rel in (
            "assets/house_parts/havens_harbour/pier-barrier.glb",
            "assets/house_parts/havens_harbour/mooring-loop.glb",
            "assets/house_parts/havens_harbour/light-court-tree.glb",
        ):
            self.assertIn(rel, imported_paths, rel)

        self.assertTrue(overlay_check.valid_waterfront(readings[keys["1731"]]["waterfront"]))
        self.assertTrue(overlay_check.valid_waterfront(readings[keys["1732"]]["waterfront"]))
        lh = json.loads((ROOT / "data/overlays/layout_hand.json").read_text(encoding="utf-8"))["rooms"]
        self.assertEqual(lh[keys["110637"]]["size"]["cells"], [1.0, 0.5])


if __name__ == "__main__":
    unittest.main()
