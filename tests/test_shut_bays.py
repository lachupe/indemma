from __future__ import annotations

import gzip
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


def hidden_ways() -> set[tuple[str, str]]:
    with gzip.open(KIT.parent / "world" / "edges.json.gz", "rt", encoding="utf-8") as handle:
        edges = json.load(handle)["edges"]
    return {(str(edge[end]), str(edge[f"dir_{end}"])) for edge in edges for end in "ab"
            if edge.get(end) and any((edge.get("discovery") or {}).get(told) for told in ("hidden", "secret", "secret_a", "secret_b"))}


class ShutBays(unittest.TestCase):
    def test_a_plain_wall_waits_only_in_the_bay_of_a_hidden_way_and_fills_it(self):
        houses, hidden = stored(), hidden_ways()
        self.assertEqual({name.partition("/")[0] for name in houses}, {"fornost_crowns", "bree_crowns", "plots"})
        for name, house in houses.items():
            anchors = {shut_bays.home_of(p): p for p in house["placements"] if p["shape"] == "anchor" and p["part"] in shut_bays.OPENING_ANCHORS}
            walls = {p["key"]: p for p in house.get("shut", []) if "way" in p}
            self.assertEqual({p["key"].partition("/shut")[0] + "/shut" for p in house.get("shut", [])}, set(walls), name)
            for key, wall in walls.items():
                anchor = anchors[shut_bays.home_of(wall)]
                self.assertIn(tuple(wall["way"]), hidden, f"{name} {key}")
                self.assertEqual((wall["size"][0], wall["yaw"]), (anchor["size"][0], anchor["yaw"]), f"{name} {key}")
                self.assertAlmostEqual(shut_bays.aside(anchor, wall)[0], 0.0, places=3, msg=f"{name} {key}")
                self.assertNotIn(wall["part"], shut_bays.OPENING_ANCHORS)

    def test_a_bay_takes_the_nearest_plain_wall_and_one_without_any_gets_no_twin(self):
        wall = [piece("s1/south-1/0-4/plain", "wall", "box", 2.0, 4.0), piece("s1/south-1/12-16/plain", "wall", "box", 14.0, 4.0)]
        bay = [piece("s1/south-1/4-10/opening", "window", "anchor", 7.0, 6.0), piece("s1/south-1/4-10/glass", "blind_glass", "box", 7.0, 0.5, 0.8)]
        alone = [piece("s1/north-1/4-10/opening", "window", "anchor", 7.0, 6.0)]
        house = {"placements": wall + bay + alone}
        made = shut_bays.with_twins(house, {"s1/south-1/4-10": ["7", "south"]})
        self.assertEqual([(p["key"], p["origin"][0], p["size"][0], p.get("way")) for p in made["shut"]],
                         [("s1/south-1/4-10/shut", 7.0, 6.0, ["7", "south"])])
        self.assertEqual(made["placements"], house["placements"])
        self.assertIs(shut_bays.with_twins(house, {}), house)
        self.assertIs(shut_bays.with_twins(house, {"s1/north-1/4-10": ["7", "north"]}), house)


if __name__ == "__main__":
    unittest.main()
