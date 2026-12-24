from __future__ import annotations

import argparse
import json
import math
import random

from tools.house_lab import vale_parts

PARTS = "house_parts/vale_village/"
RUNS = ("wall-a", "wall-b", "wall-c")
SIDE_RUNS = 5
SHOULDER_AT = vale_parts.GATE_WIDE / 2 + vale_parts.SHOULDER + vale_parts.STAND_OFF
ELM = "trees_1119_elm"
TOWER_ELM, TOWER_HIGH, DECK = (-9.6, 0.1), 21.5, (-11.7, -0.9, 15.0)
TRUNK = (-0.69, 0.75)
HOUSE = (-9.4, -3.75)
ELMS = ((8.2, -0.5, 2.1, 15.5), (17.6, 0.5, 4.4, 17.5), (-20.6, -0.3, 0.9, 16.5), (26.8, -0.4, 5.6, 15.0), (-27.4, 0.3, 3.2, 17.0), (12.6, -9.0, 3.6, 14.0))
EXTENT, SPACING = 80.0, 1.0
SHUT, OPEN, MORNING, EVENING = 0, 84, 140, 20
VIEWS = (
    "shut-out:2.5,17,0,2.7,0,%d,0,%d" % (EVENING, SHUT),
    "open-out:2.5,17,0,2.7,0,%d,0,%d" % (EVENING, OPEN),
    "road-out:16,27,-5,6.5,0,%d,0,%d" % (EVENING, OPEN),
    "wall-near:11,6.2,7.5,2.3,0,%d,0,%d" % (EVENING, SHUT),
    "shut-in:2,-16,-0.5,2.7,0,%d,0,%d" % (MORNING, SHUT),
    "open-in:2,-16,-0.5,2.7,0,%d,0,%d" % (MORNING, OPEN),
    "guardroom:0.5,-11.5,-7.6,2.8,-2.5,%d,0,%d" % (MORNING, OPEN),
    "above:9,30,-2,1,-2,%d,20,%d" % (EVENING, OPEN),
)


def piece(name, at, turn=0.0, high=0.0):
    return {"file": PARTS + name, "at": [round(at[0], 3), round(high, 3), round(at[1], 3)], "turn": round(turn, 4), "mid": [0.0, 0.0, 0.0], "scale": [1.0, 1.0, 1.0]}


def elm(at, turn, high):
    share = high / 16.0
    x, z = TRUNK[0] * share, TRUNK[1] * share
    return {"piece": ELM, "at": [round(at[0] - x * math.cos(turn) - z * math.sin(turn), 3), -0.15, round(at[1] + x * math.sin(turn) - z * math.cos(turn), 3)], "turn": turn, "height": high}


def soil_at(x, z, lot):
    bend = 0.9 * math.sin(z / 9.0) * min(1.0, abs(z) / 10.0)
    road = 1.0 - max(0.0, abs(x - bend) - 1.7) / 1.5
    away = math.hypot(max(0.0, abs(x + 3.4) - 3.4), z + 3.75)
    path = 1.0 - max(0.0, away - 0.7) / 1.3
    return round(9 * min(1.0, max(0.0, road, path if z < 0 else 0.0)) * lot.uniform(0.72, 1.0))


def scene():
    pieces, start = [], vale_parts.RUN
    for i in range(SIDE_RUNS):
        far = start + vale_parts.RUN * (i + 0.5)
        pieces += [piece(RUNS[i % 3], (far, 0.0)), piece(RUNS[(i + 1) % 3], (-far, 0.0))]
    end = start + vale_parts.RUN * SIDE_RUNS + vale_parts.SHOULDER
    pieces += [piece("gate-shoulder-left", (-SHOULDER_AT, 0.0)), piece("gate-shoulder-right", (SHOULDER_AT, 0.0))]
    pieces += [piece("gate-shoulder-left", (end, 0.0)), piece("gate-shoulder-right", (-end, 0.0))]
    pieces += [piece("guard-house", HOUSE), piece("guard-roof", HOUSE), piece("guard-platform", DECK[:2], 0.3, DECK[2])]
    trees = [elm(TOWER_ELM, 0.0, TOWER_HIGH), *(elm((x, z), turn, high) for x, z, turn, high in ELMS)]
    wide, lot = 2 * int(EXTENT / SPACING) + 1, random.Random("vale-ground")
    axis = [-EXTENT, SPACING, wide]
    soil = [soil_at(-EXTENT + i * SPACING, -EXTENT + j * SPACING, lot) for j in range(wide) for i in range(wide)]
    return {"origin": [0.0, 0.0], "pieces": pieces, "trees": trees, "leaves": [{"gate": "ingrove", "at": [0.0, 0.0, 0.0], "turn": 0.0, "ahead": 0.0}], "houses": [], "land": {"x": axis, "z": axis, "height": [0] * wide ** 2, "soil": soil}}


def main():
    parser = argparse.ArgumentParser(description="Writes the scene of Ingrove's wall, gate, guardroom and elm for tools/house_lab/ring_view.gd")
    parser.add_argument("--out", required=True)
    args = parser.parse_args()
    with open(args.out, "w", encoding="utf-8") as handle:
        json.dump(scene(), handle, separators=(",", ":"))
    print(" ".join("--view=" + view for view in VIEWS))


if __name__ == "__main__":
    main()
