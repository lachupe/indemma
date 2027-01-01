from __future__ import annotations

import json
import math
import unittest

from bake.edges import plots
from bake.layout_py import overlay_check
from tools.house_lab import whole_plan, whole_size

BARN = "mume:16177595"
OUT = 0.46
LOW = 1.2
LANE = 1.5
SILL = 1.17


def footprint(line: dict, pieces: dict, cells: tuple) -> whole_size.Block:
    piece = pieces[line["pieces"][0]]
    scale, turn = line["height"] / piece["height"] / 2, math.radians(line["facing"])
    across, along = abs(math.cos(turn)), abs(math.sin(turn))
    return whole_size.Block(line["at"][0] * cells[0], -line["at"][1] * cells[1], (across * piece["width"] + along * piece["depth"]) * scale,
                            (along * piece["width"] + across * piece["depth"]) * scale, False, line["height"])


class BarnStalls(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        pieces = json.loads((whole_plan.ROOT / "data/props/imported_pieces.json").read_text(encoding="utf-8"))["pieces"]
        cls.lines = json.loads((whole_plan.ROOT / "data/overlays/readings.json").read_text(encoding="utf-8"))["rooms"][BARN]["hand"]
        cls.designs = sorted((whole_plan.ROOT / plots.FOLDER).glob("barn-plank-kept-mannish-*-s1-200x100-0.0.s*.json"))
        cls.cells = plots.Plot.read(cls.designs[0].stem).size
        cls.blocks = [footprint(line, pieces, cls.cells) for line in cls.lines]

    def test_every_line_is_exact(self):
        self.assertEqual([found for line in self.lines if (found := overlay_check.exact_hand_error(line))], [])

    def test_things_stand_inside_and_leave_the_walk_open(self):
        self.assertTrue(self.designs)
        for path in self.designs:
            plot = plots.Plot.read(path.stem)
            self.assertEqual(plot.size, self.cells)
            wide, deep = (whole_plan.CELL * side / 2 + OUT for side in plot.size)
            way = plot.cells[(0, 0)]["south"]
            room = whole_size.Room({"kind": {"is": "barn"}}, whole_plan.Body(wide, wide, deep, deep), [whole_plan.Way("south", way.at, way.width, way.height)], [])
            placed: list[whole_size.Block] = []
            for line, block in zip(self.lines, self.blocks, strict=True):
                with self.subTest(design=path.stem, prop=line["prop"], at=line["at"]):
                    self.assertTrue(room.holds(block, placed))
                placed.append(block)
            self.assertTrue(room.walked(placed))

    def test_the_rails_are_low_and_part_the_barn(self):
        rails = [block for line, block in zip(self.lines, self.blocks, strict=True) if line["prop"] == "fence_run"]
        self.assertTrue(rails)
        self.assertLessEqual(max(rail.high for rail in rails), LOW)
        self.assertGreaterEqual(min(abs(rail.x) - rail.half_x for rail in rails), LANE)

    def test_nothing_tall_stands_before_a_window(self):
        for path in self.designs:
            glass = [row for row in json.loads(path.read_text(encoding="utf-8"))["miniature_ground"] if row["part"] == "blind_glass"]
            for block in self.blocks:
                if block.high <= SILL:
                    continue
                for pane in glass:
                    x, _, z = pane["origin"]
                    wide = pane["size"][0] / 2
                    if abs(z) > whole_plan.CELL * self.cells[1] / 2:
                        self.assertFalse(block.z * z > 0 and abs(block.x - x) < block.half_x + wide)
                    else:
                        self.assertFalse(block.x * x > 0 and abs(block.x) > whole_plan.CELL / 2 and abs(block.z - z) < block.half_z + wide)

    def test_the_bays_reach_both_ends(self):
        half = whole_plan.CELL * self.cells[0] / 2
        for end in (-1, 1):
            self.assertLess(half - max(end * block.x + block.half_x for block in self.blocks), LANE)


if __name__ == "__main__":
    unittest.main()
