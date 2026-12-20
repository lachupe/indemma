from __future__ import annotations

import json
import os
import unittest

from tools.house_lab import bree, bree_crowns, plan

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CROWNS_PATH = os.path.join(ROOT, "data", "house_kit", "bree_crowns.json")


class BreeCrownsTest(unittest.TestCase):
    def test_a_way_does_not_merge_neighbouring_houses(self) -> None:
        plots = {str(i): [i, 0, 1, 1, 0, 0.3, 1, "", "roofed"] for i in range(1, 5)}
        plots["3"][8] = "open"
        plots["4"][2] = 0.5
        self.assertEqual(bree_crowns.building_plots(plots, {}), [["1"], ["2"]])
        self.assertEqual(bree_crowns.building_plots(plots, {"1": ["1", "2"]}), [["1", "2"]])
        for bad in ({"1": ["1", "3"]}, {"1": ["1", "4"]}, {"1": ["1", "2"], "2": ["2"]}):
            with self.assertRaises(ValueError):
                bree_crowns.building_plots(plots, bad)

    def test_shared_roof_uses_the_measured_rooms(self) -> None:
        plots = {"a": [2, 4, 1, 1, 0, 0.6], "b": [1, 4, 1, 1, 0, 0.6]}
        self.assertEqual(bree_crowns.plot_cells(plots, ["a", "b"]), [(0, 0), (-1, 0)])
        for x, height in ((2, 0.6), (0.5, 0.6), (1, 5.2)):
            plots["b"][0], plots["b"][5] = x, height
            with self.assertRaises(ValueError):
                bree_crowns.plot_cells(plots, ["a", "b"])

    def test_exterior_boards_do_not_replace_the_indoor_finish(self) -> None:
        fixture = bree._westhill_house("sample", "Sample", 1, "plank", "warm_cream", "kopfband", "shuttered")
        design = plan.build(fixture, 0)
        inner = {p["material"] for p in design["placements"]
                 if p["role"] == "interior" and p["storey"] == 0 and p["part"] == "wall"}
        crown = bree_crowns._extract_crown(fixture, (8.0, 8.0), ["sample"])
        outside = {p["material"] for p in crown["placements"] if p.get("ground") and p["part"] == "wall"}
        self.assertEqual({crown["lining"]}, inner)
        self.assertTrue(outside and outside.isdisjoint(inner))

    def test_ground_walls_start_at_the_room_floor_or_on_a_base_course(self) -> None:
        with open(CROWNS_PATH, encoding="utf-8") as handle:
            crowns = json.load(handle)["crowns"]
        for anchor, crown in crowns.items():
            ground = crown["miniature_ground"]
            feet = [p for p in ground if p["part"] == "plinth"]
            walls = [p for p in ground if p["part"] in ("wall", "wall_half")]
            self.assertTrue(feet and walls, anchor)
            for foot in feet:
                self.assertLess(foot["origin"][1] - foot["size"][1] / 2, 0, anchor)
                self.assertGreater(foot["origin"][1] + foot["size"][1] / 2, 0, anchor)
            for wall in walls:
                self.assertGreaterEqual(round(wall["origin"][1] - wall["size"][1] / 2, 4), 0, anchor)

    def test_linings_belong_to_the_room_and_face(self) -> None:
        with open(CROWNS_PATH, encoding="utf-8") as handle:
            crowns = json.load(handle)["crowns"]
        with open(bree_crowns.OUT_PATH.parent / "materials.json", encoding="utf-8") as handle:
            materials = json.load(handle)["materials"]
        exported = {}
        for plan_row in crowns.values():
            for rid, lining in plan_row.get("linings", {}).items():
                self.assertIn(rid, plan_row["rooms"])
                exported[rid] = lining
                self.assertLessEqual(lining.get("faces", {}).keys(), {"north", "south", "east", "west"})
                for face in [lining, *lining.get("faces", {}).values()]:
                    self.assertIn(face["lining"], materials)
                    if "wainscot" in face:
                        self.assertGreater(face["wainscot"], 0)
                        self.assertLess(face["wainscot"], plan_row["wall_top"])
                    self.assertRegex(face.get("inside_colour", "ffffff"), "^[0-9a-f]{6}$")
        self.assertEqual(exported, bree_crowns.LININGS)
        self.assertEqual(crowns["117705"]["finish"]["frame_colour"], "e8e4da")
        self.assertEqual(crowns["117691"]["finish"]["colour"], "2b2928")
        self.assertEqual(exported["117691"]["inside_colour"], "f2df9e")
        self.assertEqual(exported["117697"]["frame_colour"], "4c714e")
        self.assertEqual(exported["117699"]["lining"], "rubble")
        self.assertNotIn("117700", exported)
        self.assertEqual(exported["117079"]["lining"], "boards")
        self.assertEqual(exported["117682"]["faces"]["north"], {"lining": "stone"})

    def test_playable_ground_has_one_wall_and_door_owner(self) -> None:
        with open(CROWNS_PATH, encoding="utf-8") as handle:
            doc = json.load(handle)
        with open(os.path.join(ROOT, "data", "house_kit", "materials.json"), encoding="utf-8") as handle:
            materials = json.load(handle)["materials"]
        for crown in doc["crowns"].values():
            for rid in crown["rooms"]:
                self.assertNotIn(rid, doc.get("room_groups", {}))
                self.assertIn(crown["finish"]["material"], materials)
                self.assertIn(crown["finish"]["lining"], materials)
            framing = {p["part"] for p in crown["miniature_ground"]} & {"stud", "mid_rail", "brace"}
            self.assertEqual(crown["finish"]["framing"], sorted(framing))
            self.assertGreater(crown["wall_top"], 0)
            upper = [p for p in crown["placements"] if p["part"] in ("wall", "wall_half")]
            if upper:
                self.assertAlmostEqual(min(p["origin"][1] - p["size"][1] / 2 for p in upper),
                                       crown["wall_top"], places=4)
            for piece in crown["placements"]:
                self.assertFalse(piece.get("ground"), piece["key"])
                self.assertNotIn(piece["part"], ("door_leaf", "threshold", "plinth"))

    def test_crowns_file_has_prancing_pony_and_valid_pieces(self) -> None:
        with open(CROWNS_PATH, encoding="utf-8") as handle:
            doc = json.load(handle)
        self.assertEqual(doc.get("schema"), "house-kit-crowns-1")
        crowns = doc.get("crowns") or {}
        self.assertGreaterEqual(len(crowns), 40)
        self.assertIn("117079", crowns)
        self.assertTrue(bree_crowns.HIGHBLUFF_UNDER_ROCK.isdisjoint(crowns))
        self.assertNotIn("wall_finishes", doc)
        self.assertTrue(bree_crowns.HIGHBLUFF_UNDER_ROCK.isdisjoint(r for c in crowns.values() for r in c["rooms"]))
        self.assertGreater(len(crowns["117079"]["placements"]), 100)
        for anchor, entry in crowns.items():
            self.assertTrue(entry["placements"], f"empty crown for {anchor}")
            for p in entry["placements"]:
                self.assertIn("origin", p)
                self.assertIn("size", p)
                self.assertIn("shape", p)
                if p["shape"] == "hull":
                    self.assertIn("points", p)
                    self.assertIn("faces", p)


if __name__ == "__main__":
    unittest.main()
