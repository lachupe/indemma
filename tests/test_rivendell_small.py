from __future__ import annotations

import gzip
import json
import math
import struct
import unittest
from pathlib import Path
from unittest.mock import patch

import numpy as np

from tools.house_lab import rivendell_halls, rivendell_landmarks, rivendell_r9, rivendell_small
from tools.meshy_kit import bridge_walk

ROOT = Path(__file__).resolve().parents[1]


BUILDS = (rivendell_small.build_lod0, rivendell_small.build_lod1, rivendell_small.build_lod2)
TOWN_FRAME = np.array([-1.0, 1.0, -1.0])
PIXEL, GRID = 0.05, 420


def triangles_of(mesh) -> np.ndarray:
    return np.array(mesh.verts)[np.array(mesh.indices)].reshape(-1, 3, 3) * TOWN_FRAME


def sight(corners: np.ndarray, turn: float, down: float) -> tuple[np.ndarray, np.ndarray]:
    a, e = math.radians(turn), math.radians(down)
    way = -np.array([math.sin(a) * math.cos(e), math.sin(e), math.cos(a) * math.cos(e)])
    right = np.array([math.cos(a), 0.0, -math.sin(a)])
    held = corners - np.array([1.2, 1.5, 5.4])
    across, tall, deep = held @ right / PIXEL + GRID / 2, held @ np.cross(right, -way) / -PIXEL + GRID / 2, held @ way
    nearest, seen = np.full((GRID, GRID), np.inf), np.full((GRID, GRID), -1)
    for i, (x, y, d) in enumerate(zip(across, tall, deep, strict=True)):
        x0, x1, y0, y1 = math.ceil(x.min() - 0.5), math.floor(x.max() - 0.5), math.ceil(y.min() - 0.5), math.floor(y.max() - 0.5)
        size = (x[1] - x[0]) * (y[2] - y[0]) - (x[2] - x[0]) * (y[1] - y[0])
        if x1 < x0 or y1 < y0 or abs(size) < 1e-12:
            continue
        px, py = np.arange(x0, x1 + 1) + 0.5 - x[0], (np.arange(y0, y1 + 1) + 0.5 - y[0])[:, None]
        u, v = (px * (y[2] - y[0]) - (x[2] - x[0]) * py) / size, ((x[1] - x[0]) * py - px * (y[1] - y[0])) / size
        far = d[0] + u * (d[1] - d[0]) + v * (d[2] - d[0])
        field = slice(y0, y1 + 1), slice(x0, x1 + 1)
        held_in = (u >= 0) & (v >= 0) & (u + v <= 1) & (far < nearest[field])
        nearest[field][held_in] = far[held_in]
        seen[field][held_in] = i
    return seen, way


def of_tone(mesh, tone: np.ndarray) -> np.ndarray:
    colours = np.array(mesh.cols)[np.array(mesh.indices)[::3], :3]
    share = colours / tone
    return (np.ptp(share, axis=1) < 1e-6) & (np.abs(share.mean(axis=1) - 1.0) < 0.3)


class RivendellSmallTests(unittest.TestCase):
    def test_check_current(self) -> None:
        self.assertEqual(0, rivendell_small.main(["--check"]))

    def test_glb_invariants(self) -> None:
        limits = (
            ("rivendell.glb", rivendell_small.LOD0_LIMIT),
            ("rivendell_LOD1.glb", rivendell_small.LOD1_LIMIT),
            ("rivendell_LOD2.glb", rivendell_small.LOD2_LIMIT),
        )
        for name, limit in limits:
            path = ROOT / "assets/house_parts/small_towns" / name
            self.assertTrue(path.exists(), str(path))
            raw = path.read_bytes()
            jlen = struct.unpack_from("<I", raw, 12)[0]
            j = json.loads(raw[20:20 + jlen].decode("utf-8"))
            blob = raw[28 + jlen:]
            v_acc, n_acc, c_acc, i_acc = j["accessors"]
            self.assertAlmostEqual(0.0, float(v_acc["min"][1]), places=4)
            v = np.frombuffer(blob, dtype="<f4", count=v_acc["count"] * 3, offset=j["bufferViews"][0]["byteOffset"]).reshape(-1, 3)
            n = np.frombuffer(blob, dtype="<f4", count=n_acc["count"] * 3, offset=j["bufferViews"][1]["byteOffset"]).reshape(-1, 3)
            idtype = "<u2" if i_acc["componentType"] == 5123 else "<u4"
            idx = np.frombuffer(blob, dtype=idtype, count=i_acc["count"], offset=j["bufferViews"][3]["byteOffset"]).reshape(-1, 3)
            self.assertLessEqual(len(idx), limit)
            e1 = v[idx[:, 1]] - v[idx[:, 0]]
            e2 = v[idx[:, 2]] - v[idx[:, 0]]
            cr = np.cross(e1, e2)
            navg = n[idx[:, 0]] + n[idx[:, 1]] + n[idx[:, 2]]
            bad = int(np.sum(np.sum(cr * navg, axis=1) <= 0.0))
            self.assertEqual(0, bad, name)
            colours = np.frombuffer(blob, dtype="<f4", count=c_acc["count"] * 4,
                                    offset=j["bufferViews"][2]["byteOffset"]).reshape(-1, 4)
            palette = np.array(rivendell_small.GLASS_PALETTE)
            glass = np.any(np.all(np.isclose(colours[:, None, :3], palette[None], atol=1e-5), axis=2), axis=1)
            self.assertGreater(int(np.count_nonzero(glass)), 100, name)
            roof = v[glass]
            centre = -np.array(rivendell_small.OBSERVATORY_CENTRE)
            np.testing.assert_allclose((roof[:, [0, 2]].min(axis=0) + roof[:, [0, 2]].max(axis=0)) / 2, centre, atol=1e-5)
            self.assertTrue((n[glass, 1] > 0).all(), name)
            outward = n[glass][:, [0, 2]] * (roof[:, [0, 2]] - centre)
            self.assertTrue((outward.sum(axis=1) > 0).all(), name)
            self.assertGreater(float(roof[:, 1].max()), 3.85)

    def test_house_roofs_leave_the_glass_dome_exposed(self) -> None:
        self.assertEqual(rivendell_small.observatory_plan(), rivendell_r9.observatory_roof())
        centre = -np.array(rivendell_small.OBSERVATORY_CENTRE)
        half = rivendell_small.OBSERVATORY_HALF
        x = np.linspace(centre[0] - half, centre[0] + half, 61)
        z = np.linspace(centre[1] - half, centre[1] + half, 61)
        palette = np.array(rivendell_small.GLASS_PALETTE)
        for detail in range(3):
            house, dome = rivendell_small.MeshBuilder(), rivendell_small.MeshBuilder()
            rivendell_small.add_main_house_roofs(house, detail)
            rivendell_small.add_observatory(dome, detail)
            colours = np.array(dome.cols)
            glass = np.any(np.all(np.isclose(colours[:, None, :3], palette[None], atol=1e-5), axis=2), axis=1)
            faces = np.array(dome.indices).reshape(-1, 3)
            with patch.object(bridge_walk, "UP_FACING", 0.0):
                glass_y = bridge_walk.heights(np.array(dome.verts), faces[glass[faces].all(axis=1)], x, z)
                roof_y = bridge_walk.heights(np.array(house.verts), np.array(house.indices).reshape(-1, 3), x, z)
            overlap = np.isfinite(glass_y) & np.isfinite(roof_y)
            self.assertTrue(overlap.any())
            self.assertTrue((glass_y[overlap] > roof_y[overlap]).all())

    def test_stand_ins_match_the_regenerated_geometry(self) -> None:
        records = json.loads((ROOT / "data/render/model_stand_ins.json").read_text())["models"]
        for name in ("rivendell.glb", "rivendell_LOD1.glb", "rivendell_LOD2.glb"):
            path = ROOT / "assets/house_parts/small_towns" / name
            self.assertEqual(records[f"res://{path.relative_to(ROOT)}"], rivendell_landmarks.model_stand_in_row(path, "block"))

    def test_every_roof_wears_the_curve_of_its_own_kit_roof(self) -> None:
        kit = json.loads((ROOT / "data/house_kit/elven_roofs.json").read_text())["roofs"]
        specs = [*rivendell_small.MAIN_ROOFS, *(hall["roof"] for hall in rivendell_small.HALLS)]
        for spec in specs:
            points = []
            for row in kit[spec["room"]]["placements"]:
                if row["part"] == "roof_plane":
                    axis = 2 if row["key"].split("/")[1].split("-")[0] in ("north", "south") else 0
                    points += [(abs(p[axis] + row["origin"][axis]), p[1] + row["origin"][1]) for p in row["points"]]
            tops = {}
            for u, y in points:
                tops[round(u, 3)] = max(y, tops.get(round(u, 3), -math.inf))
            wide, low, high = max(tops), tops[max(tops)], tops[min(tops)]
            mesh = rivendell_small.MeshBuilder()
            rivendell_halls.add_roof(mesh, spec, 0)
            corners = np.array(mesh.verts) * TOWN_FRAME
            x0, z0, x1, z1 = spec["rect"]
            middle, half = ((z0 + z1) / 2, (z1 - z0) / 2 + spec["out"]) if spec["along_x"] else ((x0 + x1) / 2, (x1 - x0) / 2 + spec["out"])
            across = corners[:, 2 if spec["along_x"] else 0] - middle
            self.assertGreaterEqual(len(tops), 6, "a kit roof is curved in several facets")
            for u, y in tops.items():
                wanted = np.array([u / wide * half, spec["eave"] + (y - low) / (high - low) * (spec["ridge"] - spec["eave"])])
                for lean in (-1.0, 1.0):
                    self.assertLess(np.abs(np.stack([lean * across, corners[:, 1]], axis=1) - wanted).sum(axis=1).min(), 1e-3, (spec["room"], u))
            for end, (room, side) in spec["ends"].items():
                own = {row["part"] for row in kit[room]["placements"] if row["key"].split("/")[1].split("-")[0] == side}
                self.assertIn("gable", own, (spec["room"], end))
                design = rivendell_halls.end_design(room, side)
                self.assertEqual(any(part.startswith("gable_tracery") for part in own), bool(design["tracery"]))
                self.assertEqual("look_window" in own and not design["tracery"], bool(design["lights"]))

    def test_doors_stand_on_the_sides_where_the_real_house_shows_a_way_out(self) -> None:
        edges = json.loads(gzip.decompress((ROOT / "data/world/edges.json.gz").read_bytes()))
        rooms = edges["frames"]["space:rivendell-2"]["rooms"]
        out = set()
        for edge in edges["edges"]:
            if edge["kind"] == "closed" or edge.get("discovery", {}).get("secret"):
                continue
            for seen in edges["sides"]["rows"].get(edge["key"], {}).get("faces", {}).values():
                if seen["room"] in rooms and seen["far"] in rooms and rooms[seen["far"]][8] == "open":
                    out.add((seen["room"], seen["dir"]))
        doors = [door for hall in rivendell_small.HALLS for door in hall["doors"]]
        self.assertTrue(doors)
        for door in doors:
            self.assertEqual(door["side"], door["way"][1])
            self.assertIn(door["way"], out)
        placed = rivendell_halls.openings(list(rivendell_small.HALLS), rivendell_small.solids())
        self.assertEqual(len(doors), sum(row["door"] for row in placed))

    def test_windows_doors_and_timber_bands_show_at_the_near_and_the_middle_level(self) -> None:
        for turn, down in ((0.0, 18.0), (180.0, 18.0), (0.0, 35.0)):
            shares = []
            for build in BUILDS[:2]:
                mesh = build()
                seen, _ = sight(triangles_of(mesh), turn, down)
                whole = np.count_nonzero(seen >= 0)
                shares.append([np.count_nonzero(of_tone(mesh, tone)[seen[seen >= 0]]) / whole for tone in (rivendell_halls.GLOW, rivendell_halls.TIMBER)])
            for near, middle in zip(*shares, strict=True):
                self.assertGreater(near, 0.003, (turn, down))
                self.assertGreater(middle, near * 0.5, (turn, down))

    def test_the_levels_keep_one_outline_and_show_no_back_face(self) -> None:
        for turn, down in ((0.0, 0.0), (90.0, 0.0), (0.0, 25.0), (45.0, 20.0), (135.0, 35.0), (225.0, 20.0), (270.0, 25.0), (0.0, 80.0)):
            outlines = []
            for build, slack in zip(BUILDS, (0.0, 0.04, 0.12), strict=True):
                corners = triangles_of(build())
                seen, way = sight(corners, turn, down)
                outlines.append(seen >= 0)
                size = np.count_nonzero(outlines[0])
                self.assertLessEqual(np.count_nonzero(outlines[-1] ^ outlines[0]), size * slack, (turn, down, build.__name__))
                turned = np.cross(corners[:, 1] - corners[:, 0], corners[:, 2] - corners[:, 0])[seen[seen >= 0]]
                self.assertLess(np.mean(turned @ way > 1e-9), 0.005, (turn, down, build.__name__))

    def test_no_triangle_is_flat_and_a_rebuild_is_the_installed_model(self) -> None:
        for build, suffix in zip(BUILDS, ("", "_LOD1", "_LOD2"), strict=True):
            one, other = build(), build()
            self.assertEqual((one.verts, one.norms, one.cols, one.indices), (other.verts, other.norms, other.cols, other.indices))
            corners = triangles_of(one)
            turned = np.cross(corners[:, 1] - corners[:, 0], corners[:, 2] - corners[:, 0])
            self.assertGreater(np.linalg.norm(turned, axis=1).min(), 1e-5)
            raw = (ROOT / "assets/house_parts/small_towns" / f"rivendell{suffix}.glb").read_bytes()
            start = 28 + struct.unpack_from("<I", raw, 12)[0]
            np.testing.assert_allclose(np.frombuffer(raw, "<f4", count=len(one.verts) * 3, offset=start).reshape(-1, 3), one.verts, atol=1e-5)

    def test_the_near_bridge_is_closed_from_below(self) -> None:
        mesh = rivendell_small.MeshBuilder()
        rivendell_halls.add_bridge(mesh, rivendell_small.BRIDGE, 28, 0)
        corners = triangles_of(mesh)
        turned = np.cross(corners[:, 1] - corners[:, 0], corners[:, 2] - corners[:, 0])
        for turn, down in ((0.0, -20.0), (90.0, -35.0), (180.0, -20.0), (270.0, -35.0), (0.0, -80.0)):
            seen, way = sight(corners, turn, down)
            shown = turned[seen[seen >= 0]] @ way
            self.assertGreater(len(shown), 1000)
            self.assertLess(np.mean(shown > 1e-9), 0.002, (turn, down))

    def test_the_bridge_is_one_span_without_rail_or_kerb(self) -> None:
        spec = rivendell_small.BRIDGE
        for detail, steps in ((0, 28), (1, 16), (2, 5)):
            mesh = rivendell_small.MeshBuilder()
            rivendell_halls.add_bridge(mesh, spec, steps, detail)
            corners = np.array(mesh.verts) * TOWN_FRAME
            line = np.array(rivendell_halls.bridge_line(spec, steps))
            self.assertLessEqual((corners[:, 1] - np.interp(corners[:, 2], line[:, 0], line[:, 1])).max(), 1e-9)
            middle = np.abs(corners[:, 2] - (spec["z0"] + spec["z1"]) / 2) < (spec["z1"] - spec["z0"]) * 0.25
            self.assertGreater(corners[middle, 1].min(), 0.5)

    def test_gem_row(self) -> None:
        gh = json.loads((ROOT / "data/overlays/gems_hand.json").read_text(encoding="utf-8"))
        row = next(g for g in gh["gems"] if g.get("id") == "gem.rivendell-house")
        self.assertEqual("rivendell_small", row.get("piece"))
        self.assertEqual("building:rivendell-small", row.get("model"))
        self.assertEqual([], row.get("parts"))
        self.assertEqual([[386, -76]], row.get("cells"))


if __name__ == "__main__":
    unittest.main()
