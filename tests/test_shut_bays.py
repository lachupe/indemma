from __future__ import annotations

import gzip
import json
import unittest
from pathlib import Path, PurePosixPath

from tools.house_lab import plain_houses, shut_bays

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


def kit_houses() -> dict[str, dict]:
    homes = json.loads((KIT / "outer" / "homes.json").read_text(encoding="utf-8"))["spaces"]
    return dict(homes) | {path.stem: json.loads(path.read_text(encoding="utf-8")) for path in sorted((KIT / "plain").glob("*.json"))}


def folder(key: str) -> str:
    held = str(PurePosixPath(key).parent)
    return "" if held == "." else held


def home_in(key: str, homes: dict[str, bool]) -> str:
    home = folder(key)
    while home and home not in homes:
        home = folder(home)
    return home


def swapped(house: dict) -> list[dict]:
    """The pieces the client draws while every way of the house's shut bays is kept from outside."""
    homes = {folder(twin["key"]): False for twin in house["shut"] if "way" in twin or "face" in twin}
    dropped = {key for twin in house["shut"] if folder(twin["key"]) in homes for key in twin.get("drops", [])}
    kept = []
    for piece in house["placements"]:
        home = home_in(piece["key"], homes)
        if home and PurePosixPath(piece["key"]).name != "backing":
            homes[home] = True
        elif piece["key"] not in dropped:
            kept.append(piece)
    return kept + [twin for twin in house["shut"] if homes.get(home_in(twin["key"], homes))]


def uncovered(leaf: dict, pieces: list[dict], out: tuple[float, float], up: float | None) -> float:
    """The widest stretch of the leaf's width that no piece standing in that band of its wall covers."""
    spans = []
    for piece in pieces:
        along, away = zip(*(shut_bays.aside(leaf, {"origin": corner}) for corner in plain_houses.corners_of(piece)), strict=True)
        high = [corner[1] for corner in plain_houses.corners_of(piece)]
        if max(away) >= out[0] and min(away) <= out[1] and (up is None or min(high) < up < max(high)):
            spans.append((min(along), max(along)))
    at, end, widest = -leaf["size"][0] / 2, leaf["size"][0] / 2, 0.0
    for low, high in sorted(spans):
        if high > at and low < end:
            widest, at = max(widest, low - at), high
    return max(widest, end - at)


def front_door(house: dict) -> bool:
    return any(p["part"] == "door_leaf" and p.get("face") == "front" for p in house["placements"]) and \
        any(p["part"] in plain_houses.DOOR_ANCHORS and plain_houses.on_front(p["key"]) for p in house["placements"])


def covered_from_outside(homes: dict[str, dict]) -> set[str]:
    with gzip.open(KIT.parent / "world" / "edges.json.gz", "rt", encoding="utf-8") as handle:
        edges = json.load(handle)["edges"]
    told = {(str(edge[end]), str(edge[f"dir_{end}"])) for edge in edges for end in "ab"
            if edge.get(end) and (edge.get("discovery") or {}).get(f"covered_{end}") and (edge.get("discovery") or {}).get(f"secret_{end}")}
    return {name for name, house in homes.items() for end in house.get("way", "").split("|")
            if end and end.partition(":")[0] not in house["rooms"] and tuple(end.split(":")) in told}


class ShutBays(unittest.TestCase):
    def test_every_stored_house_that_may_stand_shut_has_its_plain_wall(self):
        houses = kit_houses()
        homes = {name: house for name, house in houses.items() if "rooms" in house}
        self.assertEqual(sorted(name for name in covered_from_outside(homes) if "shut" not in homes[name]), [])
        self.assertEqual(sorted(name for name, house in houses.items() if "shut" not in house and front_door(house)), [])

    def test_a_stored_shut_house_gets_every_twin_and_leaves_no_gap(self):
        for name, house in kit_houses().items():
            if "shut" not in house:
                continue
            keys = {p["key"] for p in house["placements"]}
            self.assertEqual([key for twin in house["shut"] for key in twin.get("drops", []) if key not in keys], [], name)
            drawn = swapped(house)
            self.assertEqual([twin["key"] for twin in house["shut"] if twin not in drawn], [], name)
            solid = [p for p in drawn if p["shape"] != "anchor" or p["size"][1] > 0.0]
            dropped = {key for twin in house["shut"] for key in twin.get("drops", [])}
            for leaf in (p for p in house["placements"] if p["part"] == "door_leaf" and p["key"] in dropped):
                self.assertLessEqual(uncovered(leaf, solid, (-0.4, 0.4), 1.0), 0.03, f"{name}: the wall")
                if "rooms" not in house:
                    self.assertLessEqual(uncovered(leaf, [p for p in drawn if p["part"] == "bank"], (0.0, 1.5), None), 0.03, f"{name}: the bank")
            for foot in (p for p in drawn if p["part"] == "plinth" and p["key"].split("/")[2:3] == ["south"]):
                self.assertGreaterEqual(foot["origin"][1] + foot["size"][1] / 2, plain_houses.PLINTH_TOP - 0.001, f"{name} {foot['key']}")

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
