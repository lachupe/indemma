from __future__ import annotations

import json
import math
import re
import unittest
from pathlib import Path

import numpy as np

from tools.house_lab import part_mesh

ROOT = Path(__file__).resolve().parents[1]
PARTS = ROOT / "assets" / "house_parts"
KIT = ROOT / "data" / "house_kit"
READER = ROOT / "src" / "runtime" / "houses" / "house_kit_parts.gd"
CROWN = ROOT / "src" / "runtime" / "houses" / "house_kit_crown.gd"


def number(name: str) -> float:
    found = re.search(rf"^const {name}: \w+ = ([\d.]+)$", READER.read_text(encoding="utf-8"), re.MULTILINE)
    if found is None:
        raise AssertionError(f"house_kit_parts.gd has no {name}")
    return float(found[1])


def leaf_files() -> set[str]:
    found = {f"hobbit/{path.stem}" for path in (PARTS / "hobbit").glob("*-leaf.glb")}
    for spec in json.loads((KIT / "parts.json").read_text(encoding="utf-8"))["pieces"].values():
        if spec.get("hung"):
            found |= set(spec["files"])
    for path in (KIT / "outer").glob("*.json"):
        for plan in json.loads(path.read_text(encoding="utf-8")).get("spaces", {}).values():
            found |= {row["file"] for row in plan.get("placements", []) if row.get("part") == "door_leaf" and row.get("file")}
    return found


class RoundLeaves(unittest.TestCase):
    def spans(self, file: str) -> tuple[float, float]:
        points = np.concatenate([each["vertices"] for each in part_mesh.read(PARTS / f"{file}.glb")])[:, :2]
        low, high = points.min(0), points.max(0)
        flat = (points - (low + high) / 2) / ((high - low) / 2)
        reach, sides = np.hypot(flat[:, 0], flat[:, 1]), int(number("DISC_SIDES"))
        side = np.floor((np.arctan2(flat[:, 1], flat[:, 0]) / math.tau) % 1.0 * sides).astype(int) % sides
        return min(reach[side == k].max(initial=0.0) for k in range(sides)), reach.max()

    def test_the_shape_of_a_leaf_tells_whether_it_is_round(self) -> None:
        table = json.loads((KIT / "hobbit_houses.json").read_text(encoding="utf-8"))
        made_round = {f"hobbit/{house}-leaf" for house, spec in table["houses"].items() if '"door-round"' in json.dumps(spec)}
        self.assertTrue(made_round)
        found = set()
        for file in leaf_files():
            least, most = self.spans(file)
            if least >= number("DISC_LEAST") and most <= number("DISC_MOST"):
                found.add(file)
            else:
                self.assertGreater(most, number("DISC_MOST") + 0.2, file)
        self.assertEqual(found, made_round)

    def test_the_far_disc_is_as_true_as_its_level_asks(self) -> None:
        errors = re.search(r"^const LEVEL_ERRORS: Array\[float\] = \[[\d.]+, ([\d.]+)\]$", READER.read_text(encoding="utf-8"), re.MULTILINE)
        self.assertIsNotNone(errors)
        self.assertLess(1.04 * (1.0 - math.cos(math.pi / number("DISC_SIDES"))), float(errors[1]))

    def test_a_round_leaf_takes_no_far_box(self) -> None:
        body = CROWN.read_text(encoding="utf-8").split("static func _leaf_meshes(")[1].split("\nstatic func ")[0]
        self.assertRegex(body, r"if disc == null:\n\t+_append_box\(pour\.tool_of\(kind, colour, pour\.far\), size, pose\)")


if __name__ == "__main__":
    unittest.main()
