from __future__ import annotations

import argparse
import json
import math

PARTS = "house_parts/vale_village/"
RUNS = ("wall-a", "wall-b", "wall-c")
HALF_GATE = 2.5
RUN = 5.0
SIDE_RUNS = 5
BACK_RUNS = 4
POST_AT = 2.85
OUTER_FACE = 2.1
EXTENT = 60.0
SPACING = 2.0
VIEWS = (
    "gate-out:0,17,0,2.6,0,0,0",
    "wall-out:-17,11,-6,2.4,0,0,0",
    "wall-near:6.5,7.5,6.5,2.2,0,0,0",
    "gate-in:1,-13,0,2.6,0,0,0",
    "house-in:-3,-16,9,2.4,-4,0,0",
    "wall-in:-17,-6,-6,2.2,0,0,0",
    "tower-in:22,-15,11,6.0,-4,0,0",
    "above:8,22,6,0,-3,0,24",
)


def piece(name, at, turn=0.0):
    return {"file": PARTS + name, "at": [round(at[0], 3), -0.02, round(at[1], 3)], "turn": round(turn, 4), "mid": [0.0, 0.0, 0.0], "scale": [1.0, 1.0, 1.0]}


def scene():
    pieces = []
    for i in range(SIDE_RUNS):
        far = HALF_GATE + RUN * (i + 0.5)
        pieces.append(piece(RUNS[i % 3], (far, 0.0)))
        pieces.append(piece(RUNS[(i + 1) % 3], (-far, 0.0)))
    end = HALF_GATE + RUN * SIDE_RUNS
    for side, turn in ((-1, -math.pi / 2), (1, math.pi / 2)):
        for i in range(BACK_RUNS):
            pieces.append(piece(RUNS[(i + 2) % 3], (side * (end - OUTER_FACE), -RUN * (i + 0.5) + OUTER_FACE), turn))
    pieces += [piece("gate-post", (-POST_AT, 0.0)), piece("gate-post", (POST_AT, 0.0))]
    pieces += [piece("guard-house", (9.0, -4.3)), piece("guard-roof", (9.0, -4.3)), piece("elm-tower", (14.4, -3.6)), piece("guard-platform", (14.4, -3.6))]
    wide = int(EXTENT / SPACING)
    land = {"x": [-EXTENT, SPACING, 2 * wide + 1], "z": [-EXTENT, SPACING, 2 * wide + 1], "height": [0] * (2 * wide + 1) ** 2, "soil": [0] * (2 * wide + 1) ** 2}
    return {"origin": [0.0, 0.0], "pieces": pieces, "leaves": [{"gate": "ingrove", "at": [0.0, -0.02, 0.0], "turn": 0.0, "ahead": 0.0}], "houses": [], "land": land}


def main():
    parser = argparse.ArgumentParser(description="Writes the scene of Ingrove's wall, gate and guardroom for tools/house_lab/ring_view.gd")
    parser.add_argument("--out", required=True)
    args = parser.parse_args()
    with open(args.out, "w", encoding="utf-8") as handle:
        json.dump(scene(), handle, separators=(",", ":"))
    print(" ".join("--view=" + view for view in VIEWS))


if __name__ == "__main__":
    main()
