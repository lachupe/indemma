import unittest
from itertools import combinations

import numpy as np

from bake.inputs.hand_layers import gem_fault
from bake.sockets import socket_bed, waterway
from tools.blender import glb_share_picture
from tools.house_lab import tharbad_small as small


class TharbadSmall(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.town = small.read_town(small.WORLD)
        cls.gem = small.gem_row()
        cls.houses = small.house_plans(cls.town, cls.gem)

    def test_buildings_fit_dry_city_without_blocking_road_or_bridges(self):
        occupied = small.roads(self.town, self.gem) + small.gate_boxes(self.gem) + list(small.bridge_boxes(self.town, self.gem).values())
        self.assertEqual(sorted(b["rooms"] for b in self.town["buildings"]), sorted(b["rooms"] for b in self.houses))
        self.assertTrue(all(not small.on_water(self.gem["waterway"], r) for r in small.roads(self.town, self.gem)))
        for building in self.houses:
            with self.subTest(rooms=building["rooms"]):
                box = building["box"]
                self.assertFalse(small.on_water(self.gem["waterway"], box))
                self.assertFalse(any(small.gap(box, other) for other in occupied))
        self.assertFalse(any(small.gap(a["box"], b["box"]) for a, b in combinations(self.houses, 2)))

    def test_bridges_cross_live_channel_and_join_dry_land(self):
        for rect in small.bridge_boxes(self.town, self.gem).values():
            x0, y0, x1, y1 = rect
            self.assertTrue(small.on_water(self.gem["waterway"], rect))
            for y in (y0, y1):
                self.assertFalse(small.on_water(self.gem["waterway"], (x0, y, x1, y)))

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
        self.assertEqual(gem_fault(gem), "")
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

    def test_current_single_surface_lods_keep_both_land_entrances_open(self):
        self.assertTrue(small.check_existing())
        old = float("inf")
        for lod, path in enumerate(small.targets(small.OUT)):
            document, binary = glb_share_picture.read(path.read_bytes())
            self.assertEqual(len(document["meshes"][0]["primitives"]), 1)
            pos = np.frombuffer(binary, "<f4", count=document["accessors"][0]["count"] * 3).reshape(-1, 3)
            view = document["bufferViews"][3]
            indices = np.frombuffer(binary, "<u4", count=document["accessors"][3]["count"], offset=view["byteOffset"]).reshape(-1, 3)
            self.assertLess(len(indices), old)
            self.assertLessEqual(len(indices), small.LOD_LIMITS[lod])
            old = len(indices)
            triangles = pos[indices]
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
