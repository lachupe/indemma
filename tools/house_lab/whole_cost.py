from __future__ import annotations

import argparse
import json
import struct
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
if not __package__:
    sys.path.insert(0, str(ROOT))

from tools.house_lab import whole_houses

PARTS = ROOT / "data" / "house_kit" / "parts.json"
BOX = 24


def glb_vertices(path: Path) -> int:
    held = path.read_bytes()
    told = json.loads(held[20:20 + struct.unpack("<I", held[12:16])[0]])
    return sum(told["accessors"][piece["attributes"]["POSITION"]]["count"] for mesh in told["meshes"] for piece in mesh["primitives"])


def model_vertices(parts: dict) -> dict[str, int]:
    """The heaviest of the models each piece may be drawn with."""
    folder = ROOT / parts["folder"].removeprefix("res://")
    found = {}
    for slots in (parts["pieces"], parts["bays"]["slots"]):
        for name, spec in slots.items():
            held = [glb_vertices(path) for file in spec.get("files", []) if (path := folder / f"{file}.glb").exists()]
            if held:
                found[name] = max(held)
    return found


def vertices_of(row: dict, models: dict[str, int]) -> int:
    if row["shape"] == "anchor":
        return models.get(row["part"], 0)
    return BOX if row["shape"] == "box" else 0


def main() -> int:
    parser = argparse.ArgumentParser(description="What the ground walls of the whole houses cost: rows and vertices of each side, and the time to read their plans. "
                                                 "A box counts as a plain box, so a post or beam drawn with a model costs more than it says. "
                                                 "The time to pour them is printed by tests/whole_house_smoke.gd")
    parser.add_argument("--sides", action="store_true", help="every side by itself")
    asked = parser.parse_args()
    models = model_vertices(json.loads(PARTS.read_text()))
    spent = 0.0
    heaviest = (0, "")
    for path in sorted(whole_houses.PLANS.glob("*.json")):
        began = time.perf_counter()
        plan = json.loads(path.read_text())
        spent += time.perf_counter() - began
        ground, total, count = plan["miniature_ground"], 0, 0
        for side, frame in next(iter(plan["frames"].values())).items():
            rows = [ground[at] for at in frame["rows"]]
            made = sum(vertices_of(row, models) for row in rows)
            total, count = total + made, count + len(rows)
            heaviest = max(heaviest, (made, f"{path.stem} {side}"))
            if asked.sides:
                print(f"  {path.stem} {side}: {len(rows)} rows, {made} vertices")
        print(f"{path.stem}: {count} rows, {total} vertices, {path.stat().st_size // 1024} KiB")
    print(f"heaviest side: {heaviest[1]}, {heaviest[0]} vertices; all plans read in {spent * 1000:.1f} ms")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
