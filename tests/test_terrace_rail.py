from __future__ import annotations

import io
import json
import struct
import unittest
from itertools import pairwise
from pathlib import Path
from unittest import mock

import numpy as np
from PIL import Image

from bake.edges import kit_face
from bake.edges.step import kit_table
from bake.layout_py import overlay_check
from bake.room_rules.room_facts.catalogue import SIDES
from bake.side_pieces import side_kits as sk
from bake.side_pieces.side_pieces import Geo
from tests.test_edges_doors import door, emitted, piece, way, world
from tests.test_side_pieces import flat_ground, pieces_of, room

ROOT = Path(__file__).resolve().parents[1]
WOOD_RAIL = "kit:house_parts/rivendell/wooden-balustrade-run"
STONE_RAIL = "kit:house_parts/rivendell/balustrade-run"


def terrace_fields():
    spec = json.loads((ROOT / "tools/place_by_hand/rivendell_child_walls.json").read_text())
    return next(row["fields"] for row in spec["rooms"] if row["room"] == "map:111194")


def decoded(path):
    raw = path.read_bytes()
    size = struct.unpack_from("<I", raw, 12)[0]
    doc = json.loads(raw[20:20 + size])
    body = raw[28 + size:]
    return doc, [body[row.get("byteOffset", 0):row.get("byteOffset", 0) + row["byteLength"]] for row in doc["bufferViews"]]


class TerraceRailTest(unittest.TestCase):
    def test_wooden_rail_has_the_carved_geometry_and_its_own_wood_atlas(self):
        folder = ROOT / "assets/house_parts/rivendell"
        stone, s = decoded(folder / "balustrade-run.glb")
        wooden, w = decoded(folder / "wooden-balustrade-run.glb")
        self.assertEqual(stone["accessors"], wooden["accessors"])
        different = wooden["images"][1]["bufferView"]
        self.assertEqual([i for i, (a, b) in enumerate(zip(s, w, strict=True)) if a != b], [different])
        self.assertEqual(wooden["materials"][0]["name"], "carved_wood")
        rgb = np.asarray(Image.open(io.BytesIO(w[different])).convert("RGB"), dtype=float).mean(axis=(0, 1))
        self.assertGreater(rgb[0] - rgb[2], 35.0)

    def test_end_gaps_are_only_positive_distances_along_a_rail(self):
        valid = {"kind": "railing", "make": "rivendell_wood_rail", "end_gaps": {"west": 1.6}}
        self.assertTrue(overlay_check.valid_side_kinds({"south": valid}))
        for malformed in ({"north": 1.6}, {"west": -1.0}, {"west": True}, {"west": "1.6"}, {}):
            self.assertFalse(overlay_check.valid_side_kinds({"south": dict(valid, end_gaps=malformed)}))
        self.assertFalse(overlay_check.valid_side_kinds({"south": {"kind": "parapet", "end_gaps": {"west": 1.6}}}))

    def test_the_southwestern_view_is_open_and_the_north_wall_and_east_way_remain(self):
        patch = terrace_fields()
        near = {**patch, "sky": "roofed"}
        shrine = {"wall_kit": "rivendell_house", "sky": "roofed", "materials": {"walls": "rough_stone", "how": {"walls": "stated"}}}
        ordinary = {"wall_kit": "rivendell_wall", "side_kinds": {"south": {"kind": "railing", "make": "rivendell_rail"}}}
        ways = {"1": {"north": door(["2"], "door"), "east": way(["3"])}, "2": {"south": door(["1"], "door")}, "3": {"west": way(["1"])}, "4": {}}
        step = world(ways, [("1", "north", "2"), ("1", "east", "3")], hand={"1": near, "2": shrine, "4": ordinary},
                     terrain={"1": "CITY", "2": "INDOORS", "3": "CITY", "4": "CITY"})
        coords = {"1": (0, 0), "2": (0, 1), "3": (1, 0), "4": (2, 0)}
        for rid, (x, y) in coords.items():
            piece(step, rid).update({"cell": [x, y, 0], "centre": [x, y], "size": [1.0, 1.0]})
        edges = emitted(step)
        selected = [edge for key, edge in edges.items() if key.startswith("1:") or key == "4:south|"]
        self.assertEqual(edges["1:north|2:south"]["kit_a"]["look"], "rough")
        self.assertGreater(edges["1:north|2:south"]["doorway"]["opening"]["width"], 0.0)
        self.assertTrue(edges["1:north|2:south"]["door"]["leaf"])
        self.assertIsNone(edges["1:east|3:west"].get("doorway"))
        with mock.patch.dict(sk.TABLE, clear=True):
            sk.use({"edges": selected, "kit_table": kit_table()})
            _, _, result = pieces_of({rid: room(x, y, "INDOORS" if rid == "2" else "CITY") for rid, (x, y) in coords.items()}, selected, flat_ground())
        for side, corner in (("south", "west"), ("west", "south")):
            key = f"1:{side}|"
            rails = sorted(result["pieces"][key], key=lambda part: part.u)
            self.assertEqual({rail.mesh for rail in rails}, {WOOD_RAIL})
            gap = patch["side_kinds"][side]["end_gaps"][corner]
            self.assertAlmostEqual(rails[0].u - rails[0].wr, gap, places=5)
            self.assertAlmostEqual(rails[-1].u + rails[-1].wr, result["geos"][key].L, places=5)
            for previous, following in pairwise(rails):
                self.assertAlmostEqual(previous.u + previous.wr, following.u - following.wr, places=5)
        self.assertFalse(result["pieces"].get("1:east|3:west"))
        north = result["pieces"]["1:north|2:south"]
        self.assertTrue(any(p.mesh.startswith("kit:look/rough/") and p.role == "kit_wall" for p in north))
        self.assertTrue(any(p.role == "kit_door" for p in north))
        ordinary_rail = result["pieces"]["4:south|"]
        self.assertEqual({rail.mesh for rail in ordinary_rail}, {STONE_RAIL})
        self.assertAlmostEqual(min(p.u - p.wr for p in ordinary_rail), 0.0)
        self.assertTrue(all(not failures for failures in result["failures"].values()), result["failures"])

    def test_the_corner_gap_does_not_repeat_on_a_subdivided_side(self):
        step = world({"1": {}}, hand={"1": terrace_fields()}, terrain="CITY")
        piece(step, "1").update({"centre": [0.0, 0.0], "size": [2.0, 1.0]})
        face = {"crest_gaps": kit_face.crest_gaps(step.layout, "1", SIDES.index("south"), terrace_fields())}
        first = Geo("first", (-16.0, -8.0), (0.0, -8.0), (0, -1), -0.5, 0.5, {})
        later = Geo("later", (0.0, -8.0), (16.0, -8.0), (0, -1), -0.5, 0.5, {})
        centre, half = sk.crest_gaps(first, {"a": face})[0]
        self.assertAlmostEqual(centre, 0.8)
        self.assertAlmostEqual(half, 0.8)
        self.assertEqual(sk.crest_gaps(later, {"a": face}), [])


if __name__ == "__main__":
    unittest.main()
