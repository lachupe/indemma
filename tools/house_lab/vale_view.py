from __future__ import annotations

import argparse
import functools
import json
import math
import random
from pathlib import Path

from tools.house_lab import plot_houses, vale_parts

PARTS = "house_parts/vale_village/"
RUNS = ("wall-a", "wall-b", "wall-c")
SHOULDER_AT = vale_parts.GATE_WIDE / 2 + vale_parts.SHOULDER + vale_parts.STAND_OFF
ROOT = Path(__file__).resolve().parents[2]
CELL, SPACE, HEART = 16.0, "space:homestead-road", (517.0, -65.0)
LINE = {"west": -56.0, "east": 40.0, "north": -40.0, "south": 40.0}
WALL_OUT = vale_parts.OUT
ELM = "trees_1119_elm"
TRUNK = (-0.69, 0.75)
WATCH, WATCH_TREE, TREE_HIGH, TREE_DECK, SINK, DECK_TOP, STOREY_HIGH = "9550", "tree_platform_eriador", 15.0, 7.06, 0.3, 0.13, 4.6
ELMS = ((12.0, 23.0, 2.1, 12.5), (20.5, 10.8, 0.9, 14.0), (6.4, -37.0, 3.2, 12.0), (-6.3, -26.5, 4.4, 11.0))
KEYS = {"9548": "mume:4451917", "9551": "mume:9019252", "9556": "mume:11097505", "9558": "mume:12975040", "9559": "mume:15320102", "9563": "mume:5239464", "9566": "mume:16695686",
        "9569": "mume:13718106", "9570": "mume:3827442", "9571": "mume:7297459", "9572": "mume:2126015", "9573": "mume:7949030"}
LAMPS = (((-47.0, 3.6), 0), ((3.6, 25.5), 90), ((-7.0, 6.9), 45), ((3.4, -21.5), 90))
EXTENT, SPACING = 90.0, 1.0
SHUT, OPEN, MORNING, EVENING = 0, 84, 140, -60
VIEWS = (
    "road-shut:-84,3,-58,3.0,-2,%d,0,%d" % (EVENING, SHUT),
    "gate-through:-69,1.5,-40,2.4,0,%d,0,%d" % (EVENING, OPEN),
    "street:-41,0.8,0,2.4,-0.5,%d,0,%d" % (EVENING, OPEN),
    "square:-13.5,5.5,4,3.0,-3.5,%d,0.4,%d" % (EVENING, OPEN),
    "houses-near:-5.5,-14.5,-22,2.6,-24,%d,0,%d" % (MORNING, OPEN),
    "couple-near:-37,3.5,-24,2.4,16,-150,0,%d" % OPEN,
    "stately-near:9.5,3.2,30,4.4,-3,%d,0,%d" % (EVENING, OPEN),
    "park:4.5,9.0,24,1.6,21,%d,0,%d" % (EVENING, OPEN),
    "guardroom:-41,2.5,-51,4.2,-15,%d,0,%d" % (EVENING, OPEN),
    "smithy:-31,3.5,-36,2.8,-14,%d,0,%d" % (EVENING, OPEN),
    "yard:25.6,-9.6,34,1.2,-20,%d,0,%d" % (EVENING, OPEN),
    "above:-62,58,-6,0,2,%d,48,%d" % (EVENING, OPEN),
    "wall-far:-150,24,-30,2.0,0,%d,5,%d" % (EVENING, SHUT),
    "bear:-16,8.5,-16.2,0,0,%d,8,%d" % (EVENING, OPEN),
    "night-square:-13.5,5.5,4,3.0,-3.5,%d,0.4,%d,night" % (EVENING, SHUT),
    "night-gate:-70,6,-56,2.6,-2,%d,0,%d,night" % (EVENING, SHUT),
)


def piece(name, at, turn=0.0, high=0.0):
    return {"file": PARTS + name, "at": [round(at[0], 3), round(high, 3), round(at[1], 3)], "turn": round(turn, 4), "mid": [0.0, 0.0, 0.0], "scale": [1.0, 1.0, 1.0]}


def prop(name, at, high, turn=0.0, up=0.0, tint="none"):
    """An installed thing `high` metres tall, or one of the village's own at its made size where `high` is 0."""
    return {"piece": name, "at": [at[0], up, at[1]], "turn": round(math.radians(turn), 4), "height": high, "tint": tint}


def elm(at, turn, high):
    share = high / 16.0
    x, z = TRUNK[0] * share, TRUNK[1] * share
    return {"piece": ELM, "at": [round(at[0] - x * math.cos(turn) - z * math.sin(turn), 3), -0.15, round(at[1] + x * math.sin(turn) - z * math.cos(turn), 3)], "turn": turn, "height": high}


@functools.lru_cache(maxsize=1)
def frame():
    """The rooms and plot houses of the village as the next bake lays them."""
    rows, frames, _ = plot_houses.planned()
    rooms = frames[SPACE]["rooms"]
    return rooms, [row for row in rows if set(row["rooms"]) & set(rooms)]


def spot(row):
    return [(row[0] + row[2] / 2 - HEART[0]) * CELL, 0.0, (HEART[1] - row[1] - row[3] / 2) * CELL]


def wall_ring():
    """The closed line of the wall as the bake lays it: whole runs along each side, its middle WALL_OUT outside the line, one bent run a corner."""
    pieces, run = [], vale_parts.RUN
    sides = (("north", 0, math.pi), ("east", 1, math.pi / 2), ("south", 0, 0.0), ("west", 1, -math.pi / 2))
    for side, axis, turn in sides:
        way = 1.0 if side in ("east", "south") else -1.0
        low, high = (LINE["west"], LINE["east"]) if axis == 0 else (LINE["north"], LINE["south"])
        for i in range(round((high - low) / run)):
            along = low + (i + 0.5) * run
            if side == "west" and abs(along) < 0.1:
                continue
            at = (along, LINE[side] + way * WALL_OUT) if axis == 0 else (LINE[side] + way * WALL_OUT, along)
            pieces.append(piece(RUNS[i % 3], at, turn))
    for turn, x, z in ((0.0, "east", "south"), (math.pi / 2, "east", "north"), (math.pi, "west", "north"), (-math.pi / 2, "west", "south")):
        pieces.append(piece("corner", (LINE[x] + math.copysign(WALL_OUT, LINE[x]), LINE[z] + math.copysign(WALL_OUT, LINE[z])), turn))
    return pieces


def at_gate(at):
    """A spot of the gate's own frame, outside to +z, in the village's: the gate looks west."""
    return LINE["west"] - WALL_OUT - at[1], at[0]


def stood(line, middle):
    """Where the game stands an exact line of the hand's readings in the room about `middle` (src/shared/rooms/prop_plan.gd anchored())."""
    turn = 180.0 - line["facing"]
    if line["anchor"] == "floor":
        return prop(line["pieces"][0], (middle[0] + line["at"][0], middle[2] - line["at"][1]), line["height"], turn, tint=line["tint"])
    if line["side"] != "west":
        raise ValueError("vale_view: only a line on a west wall is drawn")
    return prop(line["pieces"][0], (middle[0] - CELL / 2 + line["off"], middle[2] - CELL / 2 + line["along"] * CELL), line["height"], 90.0 - line["facing"], line["up"], line["tint"])


def watch(row):
    """The tree with the platform and the ladder of a lone room up a tree, its planks at the room's floor (RoomTrees.model_placed())."""
    x, _, z = spot(row)
    return {"piece": WATCH_TREE, "watch": True, "at": [x, -SINK, z], "turn": 0.6, "height": round(TREE_HIGH * (row[4] * STOREY_HIGH + DECK_TOP + SINK) / TREE_DECK, 3)}


def things(rooms):
    """What the hand's readings stand in the village's rooms, and the lamps the game has there already."""
    said = json.loads((ROOT / "data" / "overlays" / "readings.json").read_text(encoding="utf-8"))["rooms"]
    laid = [stood(line, spot(rooms[room])) for room, key in KEYS.items() for line in said[key]["hand"]]
    return laid + [prop("rustic_lamp_post", at, 2.9, turn) for at, turn in LAMPS]


def soil_at(x, z, lot):
    away = min(math.hypot(max(0.0, abs(x + 20.0) - 64.0), max(0.0, abs(z) - 2.4)), math.hypot(max(0.0, abs(x) - 1.9), max(0.0, abs(z) - 38.0)))
    yard = math.hypot(max(0.0, abs(x - 32.0) - 4.5), max(0.0, abs(z + 21.0) - 13.0))
    doors = min(math.hypot(max(0.0, abs(x - a) - 0.6), max(0.0, abs(z - b) - 2.0)) for a, b in ((-32.0, 5.0), (-52.0, -5.0), (-36.0, -5.0), (-20.0, -5.0)))
    return round(9 * min(1.0, max(0.0, 1.0 - (away - 0.3) / 1.4, 1.0 - yard / 2.5, 1.0 - doors / 1.2)) * lot.uniform(0.72, 1.0))


def scene():
    rooms, plots = frame()
    pieces = wall_ring()
    west = -math.pi / 2
    pieces += [piece(name, at_gate((way * SHOULDER_AT, 0.0)), west) for name, way in (("gate-shoulder-left", -1), ("gate-shoulder-right", 1))]
    trees = [watch(rooms[WATCH]), *(elm((x, z), turn, high) for x, z, turn, high in ELMS)]
    houses = [{"plan": "res://data/house_kit/plots/%s.json" % row["design"], "at": spot(rooms[row["rooms"][0]])} for row in plots]
    wide, lot = 2 * int(EXTENT / SPACING) + 1, random.Random("vale-ground")
    axis = [-EXTENT, SPACING, wide]
    soil = [soil_at(-EXTENT + i * SPACING, -EXTENT + j * SPACING, lot) for j in range(wide) for i in range(wide)]
    gate = at_gate((0.0, 0.0))
    return {"origin": [0.0, 0.0], "pieces": pieces, "trees": trees, "props": things(rooms), "leaves": [{"gate": "ingrove", "at": [gate[0], 0.0, gate[1]], "turn": west, "ahead": 0.0}],
            "houses": houses, "lamps": [[3.6, 2.6, 25.5], [-7.0, 2.6, 6.9], [-47.0, 2.6, 3.6], [3.4, 2.6, -21.5]], "land": {"x": axis, "z": axis, "height": [0] * wide ** 2, "soil": soil}}


def main():
    parser = argparse.ArgumentParser(description="Writes the scene of Ingrove, its wall, gate, watch, houses and streets, for tools/house_lab/ring_view.gd")
    parser.add_argument("--out", required=True)
    args = parser.parse_args()
    with open(args.out, "w", encoding="utf-8") as handle:
        json.dump(scene(), handle, separators=(",", ":"))
    print(" ".join("--view=" + view for view in VIEWS))


if __name__ == "__main__":
    main()
