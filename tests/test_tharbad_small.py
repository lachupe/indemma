import json
import unittest
from collections import defaultdict

import numpy as np

from bake.inputs import hand_layers
from bake.sockets import socket_bed, waterway
from tools.house_lab import small_ground
from tools.house_lab import tharbad_small as small


def coplanar_overlaps(triangles):
    groups = defaultdict(list)
    normals = np.cross(triangles[:, 1] - triangles[:, 0], triangles[:, 2] - triangles[:, 0])
    normals /= np.linalg.norm(normals, axis=1)[:, None]
    planes = np.column_stack((normals, np.einsum("ij,ij->i", normals, triangles[:, 0])))
    for index, plane in enumerate(np.round(planes, 4)):
        groups[tuple(plane)].append(index)
    overlaps = []
    for plane, indices in groups.items():
        if len(indices) < 2:
            continue
        points = np.delete(triangles[indices], np.argmax(np.abs(plane[:3])), axis=2)
        lows, highs = points.min(axis=1), points.max(axis=1)
        for i in range(len(points)):
            nearby = np.flatnonzero(np.all(np.minimum(highs[i], highs[i + 1:]) - np.maximum(lows[i], lows[i + 1:]) > 2e-5, axis=1)) + i + 1
            for j in nearby:
                edges = np.concatenate((np.roll(points[i], -1, axis=0) - points[i], np.roll(points[j], -1, axis=0) - points[j]))
                axes = np.column_stack((-edges[:, 1], edges[:, 0]))
                axes /= np.linalg.norm(axes, axis=1)[:, None]
                first, second = (pts @ axes.T for pts in (points[i], points[j]))
                if np.all(np.minimum(first.max(axis=0), second.max(axis=0)) - np.maximum(first.min(axis=0), second.min(axis=0)) > 2e-5):
                    overlaps.append((indices[i], indices[j]))
    return overlaps


class TharbadSmall(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.gem = small.gem_row()

    def test_lot_touches_the_frontage_and_keeps_a_whole_cell(self):
        for side, w, h, expected in [
            ("east", 0.625, 1, [3, 5, 4, 6]),
            ("west", 0.625, 1, [1.375, 5, 2.375, 6]),
            ("north", 1, 0.75, [2.375, 5.75, 3.375, 6.75]),
            ("south", 1, 0.75, [2.375, 4, 3.375, 5]),
        ]:
            self.assertEqual(small.adjoining_lot(2.375, 5, w, h, side), expected)
            inset = small.adjoining_lot(2.375, 5, w, h, side, 2)
            self.assertEqual(inset, [expected[0] + 0.125, expected[1] + 0.125, expected[2] - 0.125, expected[3] - 0.125])
            with self.assertRaises(ValueError):
                small.adjoining_lot(2.375, 5, h, w, side)

    def test_short_and_deep_lots_keep_a_shared_wall(self):
        hall = small.adjoining_lot(1, 0, 1, 0.75, "north", depth_m=24)
        wing = small.adjoining_lot(2.25, 1, 0.75, 1, "west", depth_m=4)
        self.assertEqual(hall, [1, 0.75, 2, 2.25])
        self.assertEqual(wing, [hall[2], 1, 2.25, 2])
        with self.assertRaises(ValueError):
            small.adjoining_lot(2.25, 1, 0.75, 1, "west", inset_m=2, depth_m=4)

    def test_town_ground_leaves_the_sentry_house_floor_to_its_room(self):
        town = {"bridges": {"11530": [0.0, 6.0, 2.0, 2.0], "11526": [0.0, 2.0, 2.0, 2.0]}}
        patch = np.zeros((2 * small_ground.REACH + 3, 2 * small_ground.REACH + 3, 3))
        west, south, east, north = small.SENTRY
        for lod in range(3):
            with self.subTest(lod=lod):
                mesh = small.MeshBuilder()
                small.add_ground(mesh, town, self.gem, patch, lod)
                corners = np.asarray(mesh.verts)[np.asarray(mesh.indices).reshape(-1, 3)]
                middles = corners.mean(axis=1)
                x, y = -middles[:, 0], middles[:, 2]
                self.assertFalse(np.any((x > west + 0.2) & (x < east - 0.2) & (y > south + 0.2) & (y < north - 0.2)))
                if lod < 2:
                    self.assertTrue(np.any((x > west) & (x < east) & (y > south - 1.0) & (y < south)))

    def test_water_arches_are_not_covered_by_ring(self):
        for opening in self.gem["waterway"]["openings"]:
            wall = opening["wall"]
            x, y = wall["at"]
            horizontal = opening["side"] in ("north", "south")
            axis, cross = (x, y) if horizontal else (y, x)
            self.assertEqual(wall["half"] * 2, self.gem["waterway"]["width"])
            for along, lo, hi, low, high in small.wall_intervals(self.gem):
                if along == horizontal and low <= cross <= high:
                    self.assertFalse(lo < axis + wall["frame"] and axis - wall["frame"] < hi)

    def test_piece_resolves_to_land_gate_offsets_and_live_water_portals(self):
        gem = self.gem
        self.assertEqual(hand_layers.gem_fault(gem), "")
        keys = set(gem["rooms"]) | {gem["waterway"]["inlet"], gem["waterway"]["outlet"], *waterway.portals(gem["waterway"])}
        ids = {key: str(i + 1) for i, key in enumerate(sorted(keys))}
        ids.update({"map:" + e["key"].split()[0]: e["key"].split()[0] for e in gem["exits"]})
        rows, refused = socket_bed.resolve([gem], ids, socket_bed.gem_pieces())
        self.assertEqual(refused, [])
        row = rows[0]
        self.assertEqual(row["size"], tuple(gem["size"]))
        self.assertEqual(row["waterway"]["path"], gem["waterway"]["path"])
        for raw, resolved in zip(gem["waterway"]["openings"], row["waterway"]["openings"], strict=True):
            self.assertEqual(raw["wall"], resolved["wall"])
            if raw.get("portal"):
                self.assertEqual(resolved["portal"], ids[raw["portal"]])
        rooms = {}
        center = (247.5, -173.5)
        for entry in row["exits"]:
            x = center[0] + entry["at"] / 16.0
            north = entry["side"] == "N"
            y = center[1] + (1.5 if north else -.5)
            rooms[entry["room"]] = {"rect": (x - .5, y - .5, 1.0, 1.0),
                                     "cx": x, "cy": y, "exits": [(entry["direction"], ["1"], ["EXIT"])]}
        approaches = socket_bed.approaches(row, rooms, list(rooms), center, (15.5, 16.0), [])
        self.assertEqual(waterway.approach_faults(row["exits"], rooms, approaches), [])

    def test_surveyed_street_designs_are_rendered_in_each_lod(self):
        plots = json.loads((small.KIT / "street_plots.json").read_text())
        designs = json.loads((small.KIT / "ring_houses.json").read_text())
        expected = {key: plot["design"] for key, plot in plots.items() if plot["frame"] == small.FRAME}
        for lod, path in enumerate(small.targets(small.OUT)):
            document, _, _, colours, _ = small_ground.read_glb(path.read_bytes())
            colours = colours[:, :3]
            self.assertEqual(document["asset"]["extras"]["street_plots"], expected)
            for design in expected.values():
                parts = ("gable", "roof_plane", "shutter") if lod < 2 else ("gable", "roof_plane")
                for part in parts:
                    appearance = next(p["colour"] for p in designs[design]["placements"] if p["part"] == part)
                    self.assertTrue(np.any(np.all(np.isclose(colours, small.srgb_hex(appearance)), axis=1)),
                                    (path.name, design, part, appearance))

    def test_a_distant_roof_is_six_outward_triangles_without_a_base(self):
        wall, roof = np.array([.4, .3, .2]), np.array([.7, .1, .1])
        for along_x in (True, False):
            with self.subTest(along_x=along_x):
                mesh = small.MeshBuilder()
                small.add_ridge(mesh, (2.0, 3.0, 5.0, 8.0), 4.0, wall, roof, along_x)
                points = np.array(mesh.verts, dtype=float) * (-1, 1, -1)
                faces = points[np.array(mesh.indices).reshape(-1, 3)]
                self.assertEqual(len(faces), 6)
                np.testing.assert_allclose(points.min(axis=0), (2, 0, -8))
                np.testing.assert_allclose(points.max(axis=0), (5, 4, -3))
                normals = np.cross(faces[:, 1] - faces[:, 0], faces[:, 2] - faces[:, 0])
                normals /= np.linalg.norm(normals, axis=1)[:, None]
                self.assertTrue(np.all(np.einsum("ij,ij->i", normals, faces.mean(axis=1) - (3.5, 1.0, -5.5)) > 0))
                self.assertEqual(np.count_nonzero(np.isclose(normals[:, 1], 0)), 2)
                self.assertEqual(np.count_nonzero(normals[:, 1] > .1), 4)
                top = points[np.isclose(points[:, 1], 4)]
                self.assertEqual(np.ptp(top[:, 0 if along_x else 2]), 3 if along_x else 5)
                tones = np.array(mesh.cols)[np.array(mesh.indices).reshape(-1, 3)][:, :, :3]
                for face, normal, seen in zip(faces, normals, tones, strict=True):
                    for point, tone in zip(face, seen, strict=True):
                        wanted = wall if abs(normal[1]) < 1e-6 else roof if point[1] > 0 else (0.5142, 0.2583, 0.1762)
                        np.testing.assert_allclose(tone, wanted, atol=1e-3)

    def test_river_frontages_follow_full_size_bank_models_at_near_lods(self):
        gems = hand_layers.gems()
        expected = {row["id"] for row in gems if row.get("piece") in ("tharbad_river_wide_front", "tharbad_river_narrow_front")}
        for lod, path in enumerate(small.targets(small.OUT)):
            document, _, _, colours, _ = small_ground.read_glb(path.read_bytes())
            colours = colours[:, :3]
            self.assertEqual(set(document["asset"]["extras"]["river_buildings"]), expected if lod < 2 else set())
            if lod < 2:
                for appearance in (small.river.ROOF, small.river.TIMBER, small.river.RUST, small.river.IRON):
                    self.assertTrue(np.any(np.all(np.isclose(colours, small.srgb_hex(appearance)), axis=1)),
                                    (path.name, appearance))

    def test_gate_fixtures_are_recessed_and_land_leaves_are_open(self):
        for lod, path in enumerate(small.targets(small.OUT)):
            _, pos, _, colours, _ = small_ground.read_glb(path.read_bytes())
            colours = colours[:, :3]
            for entry in self.gem["exits"]:
                x = -entry["at"]
                y = small.GATE_NORTH if entry["side"] == "N" else small.GATE_SOUTH
                for sign in (-1, 1):
                    hinge = x + sign * small.GATE_HALF
                    leaf = (np.abs(pos[:, 0] - hinge) < .15) & (np.abs(pos[:, 2] - y) < 2) & (pos[:, 1] > .05) & (pos[:, 1] <= 2)
                    wood = pos[leaf & np.all(np.isclose(colours, small.WOOD), axis=1)]
                    self.assertGreater(len(wood), 0, path.name)
                    self.assertGreaterEqual(float(np.max(sign * (wood[:, 0] - hinge))), -1e-5, path.name)
                    stone = pos[(np.all(np.isclose(colours, small.STONE_LIGHT), axis=1) | np.all(np.isclose(colours, small.STONE), axis=1)) & np.isclose(pos[:, 0], hinge) & (np.abs(pos[:, 2] - y) < 3.2)]
                    self.assertGreater(len(stone), 0, path.name)
                    self.assertLess(float(stone[:, 1].min()), float(wood[:, 1].min()), path.name)
                    self.assertGreater(float(stone[:, 1].max()), float(wood[:, 1].max()), path.name)
            if lod == 2:
                continue
            for opening in self.gem["waterway"]["openings"]:
                wall = opening["wall"]
                x, y = wall["at"]
                east = opening["side"] == "east"
                inset = wall["depth"] / 2 + .25
                plane = -x + inset if east else y + inset
                across = pos[:, 0] if east else pos[:, 2]
                along = pos[:, 2] if east else pos[:, 0]
                centre = y if east else -x
                iron = np.all(np.isclose(colours, small.srgb_hex(small.river.RUST)), axis=1)
                section = iron & (np.abs(across - plane) < wall["depth"]) & (np.abs(along - centre) < wall["half"])
                edges = np.unique(np.round(along[section], 4))
                count = 11 if lod == 0 else 7
                self.assertEqual(len(edges), 2 * count, path.name)
                centres = edges.reshape(-1, 2).mean(axis=1)
                np.testing.assert_allclose(centres, centre + np.linspace(-wall["half"] + .22, wall["half"] - .22, count), atol=.0001)
                self.assertTrue(np.all(np.abs(across[section] - plane) < .06), path.name)

    def test_lods_keep_both_land_entrances_open(self):
        old = float("inf")
        for lod, path in enumerate(small.targets(small.OUT)):
            document, pos, _, _, indices = small_ground.read_glb(path.read_bytes())
            self.assertEqual([m["name"] for m in document["materials"]], ["TharbadStone", small_ground.MATERIAL])
            self.assertLess(len(indices), old)
            self.assertLessEqual(len(indices), small.LOD_LIMITS[lod])
            old = len(indices)
            triangles = pos[indices]
            self.assertEqual(coplanar_overlaps(triangles.astype(float)), [], f"{path.name}: overlapping co-facing triangles")
            for entry in self.gem["exits"]:
                x = -entry["at"]
                z = small.GATE_NORTH if entry["side"] == "N" else small.GATE_SOUTH
                for t in (z - .5, z, z + .5):
                    for face in triangles:
                        if not np.all(face.min(axis=0) <= [x, 1.0, t]) or not np.all(face.max(axis=0) >= [x, 1.0, t]):
                            continue
                        normal = np.cross(face[1] - face[0], face[2] - face[0])
                        point = np.array([x, 1.0, t])
                        self.assertGreater(abs(float(np.dot(normal, point - face[0]))), 1e-6,
                                           f"{path.name}: gate opening meets a triangle at {point}")


if __name__ == "__main__":
    unittest.main()
