from __future__ import annotations

import json
import unittest
from pathlib import Path

from tools.house_lab import shut_bays

KIT = Path(__file__).resolve().parents[1] / "data" / "house_kit"


def stored() -> dict[str, dict]:
    houses = {}
    for name in ("fornost_crowns", "bree_crowns"):
        held = json.loads((KIT / f"{name}.json").read_text(encoding="utf-8"))["crowns"]
        houses.update({f"{name}/{anchor}": crown for anchor, crown in held.items()})
    for path in sorted((KIT / "plots").glob("*.json")):
        houses[f"plots/{path.stem}"] = json.loads(path.read_text(encoding="utf-8"))
    return houses


def piece(key: str, part: str, shape: str, x: float, wide: float, high: float = 4.0) -> dict:
    return {"key": key, "part": part, "shape": shape, "role": "exterior", "layer": "walls", "origin": [x, 0.0, 8.0], "size": [wide, high, 0.3],
            "yaw": 180.0, "pitch": 0.0, "material": "plaster"}


class ShutBays(unittest.TestCase):
    def test_every_opening_of_an_outer_wall_has_a_plain_wall_of_its_own_width_in_every_town(self):
        houses = stored()
        self.assertEqual({name.partition("/")[0] for name in houses}, {"fornost_crowns", "bree_crowns", "plots"})
        for name, house in houses.items():
            twins = {p["key"]: p for p in house.get("shut", [])}
            for home, group in shut_bays.bays_of(house["placements"] + house.get("miniature_ground", [])).items():
                if "|" in home:
                    continue
                anchor = shut_bays.anchor_in(group)
                self.assertIn(home + "/shut", twins, name)
                twin = twins[home + "/shut"]
                self.assertEqual((twin["size"][0], twin["yaw"]), (anchor["size"][0], anchor["yaw"]), f"{name} {home}")
                self.assertAlmostEqual(shut_bays.aside(anchor, twin)[0], 0.0, places=3, msg=f"{name} {home}")
                self.assertNotIn(twin["part"], shut_bays.OPENING_ANCHORS)

    def test_a_bay_takes_the_nearest_plain_wall_and_one_without_any_gets_no_twin(self):
        wall = [piece("s1/south-1/0-4/plain", "wall", "box", 2.0, 4.0), piece("s1/south-1/12-16/plain", "wall", "box", 14.0, 4.0)]
        bay = [piece("s1/south-1/4-10/opening", "window", "anchor", 7.0, 6.0), piece("s1/south-1/4-10/glass", "blind_glass", "box", 7.0, 0.5, 0.8)]
        alone = [piece("s1/north-1/4-10/opening", "window", "anchor", 7.0, 6.0)]
        house = {"placements": wall + bay + alone}
        made = shut_bays.with_twins(house, {"s1/south-1/4-10": ["7", "south"]})
        self.assertEqual([(p["key"], p["origin"][0], p["size"][0], p.get("way")) for p in made["shut"]],
                         [("s1/south-1/4-10/shut", 7.0, 6.0, ["7", "south"])])
        self.assertEqual(made["placements"], house["placements"])


if __name__ == "__main__":
    unittest.main()
