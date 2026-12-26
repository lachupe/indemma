import json
import unittest
from pathlib import Path

from bake.edges import door_look
from tools.house_lab import ingrove_props, part_mesh

ROOT = Path(__file__).resolve().parents[1]


class MirroredHallwayTest(unittest.TestCase):
    def test_stately_plot_has_upper_storey_and_plank_lining(self):
        plot_path = (
            ROOT
            / "data"
            / "house_kit"
            / "plots"
            / "house-plank-kept-beorning-2.2.1.0.0-s2-100x100-0.0.w275x340.xs.le-n_street.corner0-s_in.held0to1600-w_in.corner0.json"
        )
        plan = json.loads(plot_path.read_text(encoding="utf-8"))
        self.assertEqual(plan["finish"]["lining"], "plank")
        self.assertTrue(any(p["key"].startswith("s1/") for p in plan["placements"]))

    def test_hallway_props_glbs_match_imported_pieces_bounds(self):
        imported = json.loads((ROOT / "data" / "props" / "imported_pieces.json").read_text(encoding="utf-8"))["pieces"]
        expected = ["hall-mirror", *ingrove_props.GUEST_DOORS.keys()]
        for name in expected:
            glb = ROOT / "assets" / "house_parts" / "vale_village" / f"{name}.glb"
            self.assertTrue(glb.is_file(), f"missing {glb}")
            low, high = part_mesh.bounds(part_mesh.read(glb))
            width = high[0] - low[0]
            height = high[1] - low[1]
            depth = high[2] - low[2]
            key = "vale_" + name.replace("-", "_")
            self.assertIn(key, imported)
            entry = imported[key]
            self.assertEqual(entry["path"], f"res://assets/house_parts/vale_village/{name}.glb")
            self.assertAlmostEqual(width, entry["width"], places=2)
            self.assertAlmostEqual(height, entry["height"], places=2)
            self.assertAlmostEqual(depth, entry["depth"], places=2)
            self.assertAlmostEqual(low[1], 0.0, places=3)

    def test_mirrored_hallway_reading_has_distinct_doors_and_mirrors(self):
        readings = json.loads((ROOT / "data" / "overlays" / "readings.json").read_text(encoding="utf-8"))["rooms"]
        entry = readings["mume:14394911"]
        self.assertTrue(entry["curated"])
        hand = entry["hand"]
        doors = [item["pieces"][0] for item in hand if item["pieces"][0].startswith("vale_guest_door_")]
        mirrors = [item["pieces"][0] for item in hand if item["pieces"][0] == "vale_hall_mirror"]
        self.assertEqual(len(doors), 6)
        self.assertEqual(len(set(doors)), 6)
        self.assertGreaterEqual(len(mirrors), 4)
        for item in hand:
            self.assertEqual(item["prop"], "wall_relief")
            x, y = item["at"]
            self.assertLessEqual(abs(x), 7.5)
            self.assertLessEqual(abs(y), 7.5)


class BearTrapTest(unittest.TestCase):
    def test_bear_trap_east_boundary_is_open_in_street_fences(self):
        fences = json.loads((ROOT / "data" / "house_kit" / "street_fences.json").read_text(encoding="utf-8"))
        self.assertIn("9569:west|9573:east", fences)
        self.assertEqual(fences["9569:west|9573:east"]["height"], 0.0)

    def test_bear_trap_cage_and_hidden_way_behavior(self):
        readings = json.loads((ROOT / "data" / "overlays" / "readings.json").read_text(encoding="utf-8"))["rooms"]
        entry = readings["mume:7949030"]
        cages = [item for item in entry["hand"] if item["pieces"] == ["vale_bear_cage"]]
        self.assertEqual(len(cages), 1)
        self.assertEqual(cages[0]["facing"], 180.0)
        barrels = [item for item in entry["hand"] if item["pieces"] == ["rustic_barrel"]]
        self.assertEqual(len(barrels), 3)

        plot_path = (
            ROOT
            / "data"
            / "house_kit"
            / "plots"
            / "house-plank-kept-beorning-0.1.2.1.0-s1-50x100-0.0.s275x340.xnw.he275x340-n_in.held0to800-w_in.held0to1600.json"
        )
        plan = json.loads(plot_path.read_text(encoding="utf-8"))
        east_doors = [d for d in plan.get("doors", []) if d.get("side") == "east"]
        self.assertTrue(east_doors, "9568 plot must carry hidden east door part for 9568:east|9573:west")
        self.assertIn("0.0", east_doors[0].get("ways", []))

        look = door_look.of({
            "door": {"named": "", "called": "", "cover": "wall", "flags": ["HIDDEN"]},
            "kit": {"cause": "building", "kit": "mannish"},
            "faces": 3,
            "hand_open": False,
        })
        self.assertEqual(look["cover"], "wall")
        self.assertTrue(look["walled"])


class IngroveDetailsTest(unittest.TestCase):
    def test_every_log_house_design_has_plank_plot(self):
        log_table = json.loads((ROOT / "data" / "house_kit" / "log_houses.json").read_text(encoding="utf-8"))
        self.assertTrue(log_table["houses"])
        for design in log_table["houses"]:
            plot_file = ROOT / "data" / "house_kit" / "plots" / f"{design}.json"
            self.assertTrue(plot_file.is_file(), f"missing plot {plot_file}")
            plan = json.loads(plot_file.read_text(encoding="utf-8"))
            self.assertGreater(plan.get("wall_top", 0.0), 0.0)
            self.assertEqual(plan["finish"]["lining"], "plank")

    def test_ingrove_stray_prop_suppressions(self):
        readings = json.loads((ROOT / "data" / "overlays" / "readings.json").read_text(encoding="utf-8"))["rooms"]
        self.assertIn("cage", readings["mume:386569"]["suppress"])
        for prop in ("counter", "shelf", "chest", "guild_banner"):
            self.assertIn(prop, readings["mume:8079938"]["suppress"])
        self.assertIn("archway", readings["mume:13718106"]["suppress"])
        self.assertIn("archway", readings["mume:12975040"]["suppress"])
        self.assertIn("statue", readings["mume:12975040"]["suppress"])
        self.assertIn("fountain", readings["mume:2126015"]["suppress"])


if __name__ == "__main__":
    unittest.main()
