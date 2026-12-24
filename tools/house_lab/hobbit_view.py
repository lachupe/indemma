from __future__ import annotations

import argparse
import json
import math
import random
from pathlib import Path

from tools.house_lab import hobbit_parts

ROOT = Path(__file__).resolve().parents[2]
SCENE = ROOT / "tools" / "house_lab" / "hobbit_ring_view.json"
PARTS = "house_parts/hobbit/"
EXTENT, SPACING, ROAD = 70.0, 0.5, 2.3
PLACES = {"great-house": ((-7.0, -11.5), 0.0), "stone-cottage": ((12.5, 9.2), math.pi - 0.12), "smial-front": ((12.0, -10.5), -0.14)}
EVENING, NOON, MORNING = -48, 20, 130
VIEWS = (
    "street:-22,1.2,6,2.4,-5,%d,0.2" % EVENING,
    "great-front:-4,5.5,-6,3.2,-11,%d,0.5" % EVENING,
    "great-door:-5.4,-1.9,-7,2.1,-7.6,%d,0" % EVENING,
    "great-corner:-22,3,-7,3.0,-11.5,%d,2.4" % EVENING,
    "smial-front:10.5,0.4,12,1.8,-10.5,%d,0" % EVENING,
    "smial-door:11.6,-6.1,12.1,1.4,-10.4,%d,0" % EVENING,
    "cottage-front:8.6,-1.4,12.5,2.0,9.2,%d,0.2" % MORNING,
    "cottage-near:11.0,2.4,12.6,1.5,6.0,%d,0" % MORNING,
    "above:-30,26,3,0.5,-3,%d,17" % EVENING,
    "far:-58,4,0,2.5,-6,%d,2" % EVENING,
    "old-models:-6,34,-6,2.6,50,%d,0.3" % MORNING,
    "levels-middle@2:-4,5.5,-6,3.2,-11,%d,0.5" % EVENING,
    "levels-far@3:-4,5.5,-6,3.2,-11,%d,0.5" % EVENING,
)


def turned(x, z, turn):
    return x * math.cos(turn) + z * math.sin(turn), -x * math.sin(turn) + z * math.cos(turn)


def look_of(table, spec, words):
    look = table["looks"][spec["look"]]
    return {surface: look[word] if isinstance(word, str) else word for surface, word in words.items()}


SIDE_TURN = {"front": 0.0, "east": math.pi / 2, "back": math.pi, "west": -math.pi / 2}


def openings_of(spec):
    """Every opening of a house: its name, its middle on the outside of the wall, the way it looks and its sill."""
    if "bank" in spec:
        return [(name, (at, sill, 0.0), 0.0) for name, at, sill in spec["bank"]["front"]]
    found = []
    for block in spec["blocks"]:
        a, b = block["half"]
        for side, turn in SIDE_TURN.items():
            for name, at, sill in block.get(side, []):
                x, z = {"front": (at, b), "back": (at, -b), "east": (a, at), "west": (-a, at)}[side]
                found.append((name, (x + block["at"][0], sill, z + block["at"][1]), turn))
    return found


def house(table, name):
    """The parts of a house in its own frame, the far one last."""
    spec, rows = table["houses"][name], []
    def put(file, look, at=(0.0, 0.0, 0.0), turn=0.0, levels=(1, 2)):
        rows.append({"file": PARTS + file, "at": list(at), "turn": turn, "look": look_of(table, spec, look), "levels": list(levels)})
    put(name + "-walls", {"body": "wall"})
    put(name + "-roof", {"body": "roof", "trim": "comb"})
    for opening, (x, y, z), turn in openings_of(spec):
        middle = (x, y + table["openings"][opening]["high"] / 2, z)
        if opening.startswith("door"):
            put(opening, {"trim": "frame"}, middle, turn)
            put(opening.replace("door", "leaf"), {"body": spec["door"], "trim": ["wrought_iron", ""], "accent": ["brass", ""]}, middle, turn)
            put(name + "-steps", {"trim": "frame"}, (x, 0.0, z), turn)
        else:
            put(opening, {"body": "timber", "trim": "frame", "accent": ["glass", ""]}, middle, turn)
    for i, (x, z, _) in enumerate(spec["chimneys"]):
        put(f"{name}-chimney-{i + 1}", {"body": "wall", "trim": "frame", "accent": ["tile", ""]}, (x, 0.0, z))
    put(name + "-far", {"body": "wall", "trim": "roof", "accent": ["white_plaster", "ffffff"]}, levels=(3,))
    return rows


def standing(table):
    rows = []
    for name, ((x, z), turn) in PLACES.items():
        for row in house(table, name):
            dx, dz = turned(row["at"][0], row["at"][2], turn)
            rows.append({**row, "at": [round(x + dx, 3), round(row["at"][1], 3), round(z + dz, 3)], "turn": round(row["turn"] + turn, 4), "about": [x, 2.0, z]})
    return rows


def bank_high(bank, x, z):
    """The ground of the hill the hole is cut in: level before the front, the wall's own top behind it."""
    (px, pz), turn = PLACES["smial-front"]
    u, v = turned(x - px, z - pz, -turn)
    reach = bank.spec["half"] + bank.spec["bend"]
    base, _ = bank.line(min(reach, max(-reach, u)))
    behind = base[1] - 0.8 - v
    crown = 4.0 * math.exp(-((u / 10.5) ** 2) - (((v + 7.0) / 7.5) ** 2))
    if abs(u) < base_reach(bank) and behind <= 0.0:
        return 0.0
    if abs(u) >= base_reach(bank):
        return max(0.0, crown * min(1.0, max(0.0, (-v - 1.6) / 3.0)))
    top = bank.top(u) + 0.12
    share = min(1.0, max(0.0, (behind - 0.7) / 3.5))
    return top * (1.0 - share) + max(crown, top * math.exp(-behind / 9.0)) * share


def base_reach(bank):
    return abs(float(bank.line(bank.spec["half"] + bank.spec["bend"])[0][0]))


def soil_at(x, z, lot):
    away = abs(z - 0.5 * math.sin(x / 11.0)) - ROAD
    paths = []
    for name, front in (("great-house", 5.9), ("stone-cottage", 3.6), ("smial-front", 0.6)):
        (px, pz), turn = PLACES[name]
        dx, dz = turned(-0.95 if name == "great-house" else 0.0, front, turn)
        ax, az, bx, bz = px + dx, pz + dz, px + dx * 1.3, 0.0
        t = min(1.0, max(0.0, ((x - ax) * (bx - ax) + (z - az) * (bz - az)) / max((bx - ax) ** 2 + (bz - az) ** 2, 1e-6)))
        paths.append(math.hypot(x - ax - (bx - ax) * t, z - az - (bz - az) * t) - 0.75)
    return round(9 * min(1.0, max(0.0, 1.0 - away / 0.9, 1.0 - min(paths) / 0.7)) * lot.uniform(0.75, 1.0))


def garden():
    """The tended beds the words tell of, a low fence and a thorn hedge, from pieces the project has."""
    lot, rows = random.Random("michel-delving"), []
    def thing(piece, x, z, high, turn=None):
        rows.append({"piece": piece, "at": [round(x, 2), 0.0, round(z, 2)], "height": high, "turn": round(lot.uniform(0, math.tau) if turn is None else turn, 3), "tint": "none"})
    flowers = ("towers_primrose_red", "towers_primrose_purple", "towers_wildflower_yellow_orange", "towers_wildflower_red", "forest_flowers_white_leafy", "m1121l_flower_patch")
    beds = {"great-house": ((-6.6, -2.7, 5.1), (2.0, 8.0, 7.7)), "stone-cottage": ((-4.4, -1.5, 3.95), (1.5, 4.4, 3.95)), "smial-front": ((-4.4, -1.5, 0.95), (1.5, 4.4, 0.95))}
    for name, runs in beds.items():
        (px, pz), turn = PLACES[name]
        for low, high, front in runs:
            along = low
            while along < high:
                x, z = turned(along, front + lot.uniform(-0.2, 0.25), turn)
                thing(lot.choice(flowers), px + x, pz + z, lot.uniform(0.32, 0.55))
                along += lot.uniform(0.35, 0.55)
    for i in range(5):
        thing("rustic_fence_low_braced", 5.2 + i * 2.05 + (1.6 if i > 1 else 0.0), -3.6, 0.8, 0.0)
    for x in (-19.0, -16.4, 3.0, 5.6, 19.5):
        thing("next_hedgerow_run_laid", x, 4.2, 1.1, 0.0)
    for model, x, high in (("Hobbit_Stone_Cottage", -17.0, 7.0), ("Hobbit_Thatched_Cottage", -5.0, 6.0), ("Hobbit_Hole", 6.0, 4.0)):
        thing("props/meshy-houses/" + model, x, 50.0, high, math.pi)
    return rows


def scene():
    table = json.loads(hobbit_parts.TABLE.read_text(encoding="utf-8"))
    bank = hobbit_parts.Bank(table, table["houses"]["smial-front"]["bank"])
    wide, lot = 2 * round(EXTENT / SPACING) + 1, random.Random("gravel")
    axis = [-EXTENT, SPACING, wide]
    spots = [(-EXTENT + i * SPACING, -EXTENT + j * SPACING) for j in range(wide) for i in range(wide)]
    trees = [{"piece": "trees_1119_elm", "at": [x, -0.1, z], "turn": turn, "height": high} for x, z, turn, high in ((-21.0, -20.0, 0.4, 13.0), (24.0, -25.0, 2.0, 12.0), (-14.0, 15.0, 1.1, 10.0), (30.0, 12.0, 3.0, 11.0))]
    return {"origin": [0.0, 0.0], "parts": standing(table), "props": garden(), "trees": trees,
            "land": {"x": axis, "z": axis, "height": [round(100 * bank_high(bank, x, z)) for x, z in spots], "soil": [soil_at(x, z, lot) for x, z in spots]}}


def main():
    parser = argparse.ArgumentParser(description="Writes the scene of the hobbit houses for tools/house_lab/ring_view.gd")
    parser.add_argument("--out", type=Path, default=SCENE)
    args = parser.parse_args()
    args.out.write_text(json.dumps(scene(), separators=(",", ":")) + "\n", encoding="utf-8")
    print(" ".join("--view=" + view for view in VIEWS))


if __name__ == "__main__":
    main()
