from __future__ import annotations

import argparse
import json
import math
import random
from pathlib import Path

import numpy as np

from tools import house_waves
from tools.house_lab import hobbit_parts, hobbit_plans
from tools.house_lab.hobbit_parts import turned

ROOT = Path(__file__).resolve().parents[2]
SCENE = ROOT / "tools" / "house_lab" / "hobbit_ring_view.json"
PARTS = "house_parts/hobbit/"
SEVEN = {"2424": "mume:3476445", "2425": "mume:10825691", "2464": "mume:1456144", "3177": "mume:9010334", "3174": "mume:1690896", "2371": "mume:2606476", "2372": "mume:2839009"}
EXTENT, SPACING, ROAD = 70.0, 0.5, 2.3
PLACES = {"great-house": ((-10.0, -20.4), 0.0), "stone-hall": ((8.0, -9.4), 0.0), "stone-cottage": ((12.5, 9.2), math.pi - 0.12), "white-cottage": ((29.0, 9.2), math.pi), "wing-cottage": ((43.0, 9.2), math.pi + 0.1), "burrow": ((24.5, -6.4), -0.14)}
DOORS = {"great-house": (4.0, 14.6), "stone-hall": (0.0, 3.9), "stone-cottage": (0.0, 3.6), "white-cottage": (0.0, 3.7), "wing-cottage": (0.0, 2.6), "burrow": (0.0, 0.6), "modest-hole": (-1.0, 0.9), "modest-hole-timber": (-1.0, 0.9)}
EVENING, NOON, MORNING = -48, 20, 130
ROW = ("pintsizes-home", "large-smial-home", "comfortable-smial-home", "demure-hobbit-home", "twofoots-house", "deserted-smial-home", "baradocs-home")
HILL_ROW, HILL = -8.0, {"deserted-smial-home": (-8.0, 36.0), "baradocs-home": (40.0, 36.0), "twofoots-house": (-24.0, 52.0)}
VIEWS = (
    "street:-24,1.4,4,2.4,-7,%d,0.2" % EVENING,
    "great-front:-7,6.5,-9,3.2,-11,%d,0.6" % EVENING,
    "great-door:-5.2,-2.4,-6.2,2.0,-7.6,%d,0.2" % EVENING,
    "great-windows:5.5,-16.5,-3,2.4,-14.5,%d,0.4" % 60,
    "great-above:-34,8,-9,2.0,-19,%d,17" % EVENING,
    "hall-front:4.5,2.2,8.2,2.4,-8,%d,0" % EVENING,
    "burrow-front:21.5,4.4,24.4,1.7,-6.5,%d,0" % EVENING,
    "burrow-door:23.6,-1.9,24.3,1.6,-6.4,%d,0" % EVENING,
    "burrow-behind:39,-22,24,1.5,-12,%d,4" % NOON,
    "hedge-near:-3.2,6.9,-6.5,0.8,4.2,%d,0" % MORNING,
    "cottage-near:10.4,1.4,12.6,1.9,6.6,%d,0" % MORNING,
    "white-near:26.4,-0.6,29.0,2.1,6.4,%d,0" % MORNING,
    "wing-near:40.4,-0.6,43.0,2.1,6.4,%d,0" % MORNING,
    "cottages:58,-3,27,2.0,9,%d,1" % MORNING,
    "far:-62,8,0,2.5,-9,%d,3" % EVENING,
    "levels-middle@2:-7,6.5,-9,3.2,-11,%d,0.6" % EVENING,
    "levels-far@3:-7,6.5,-9,3.2,-11,%d,0.6" % EVENING,
)


def look_of(table, spec, words):
    look = table["looks"][spec["look"]]
    return {surface: look[word] if isinstance(word, str) else word for surface, word in words.items()}


def house(table, name):
    """The parts of a house in its own frame, each row with the levels it is drawn at."""
    spec, rows = table["houses"][name], []
    def put(file, look, at=(0.0, 0.0, 0.0), turn=0.0, levels=(1, 2, 3)):
        rows.append({"file": f"{PARTS}{name}-{file}", "at": list(at), "turn": turn, "look": look_of(table, spec, look), "levels": list(levels)})
    for number, level in enumerate(hobbit_parts.LEVELS, 1):
        paint = ["white_plaster", "ffffff"] if level == hobbit_parts.FAR else "timber"
        put("walls-" + level, {"body": "wall", "trim": "frame", "accent": paint}, levels=(number,))
        put("roof-" + level, {"body": "roof", "trim": "comb", "accent": ["tile", ""]}, levels=(number,))
    put("glass", {"body": ["glass", ""]}, levels=(1, 2))
    for opening, (x, y, z), turn in hobbit_parts.openings_of(spec):
        if opening.startswith("door"):
            put("leaf", {"body": ["hobbit_door", ""], **{surface: [metal, ""] for surface, metal in hobbit_parts.METALS.items()}}, (x, y + table["openings"][opening]["high"] / 2, z), turn, (1, 2))
    return rows


def standing(table, places):
    rows = []
    for name, ((x, z), turn) in places:
        for row in house(table, name):
            dx, dz = turned(row["at"][0], row["at"][2], turn)
            rows.append({**row, "at": [round(x + dx, 3), round(row["at"][1], 3), round(z + dz, 3)], "turn": round(row["turn"] + turn, 4), "about": [x, 2.0, z]})
    return rows


def soil_at(x, z, lot, places):
    away = abs(z - 0.5 * math.sin(x / 11.0)) - ROAD
    paths = [math.inf]
    for name, ((px, pz), turn) in places:
        door, front = DOORS[name]
        dx, dz = turned(door, front, turn)
        ax, az, bx, bz = px + dx, pz + dz, px + dx * 1.3, 0.0
        t = min(1.0, max(0.0, ((x - ax) * (bx - ax) + (z - az) * (bz - az)) / max((bx - ax) ** 2 + (bz - az) ** 2, 1e-6)))
        paths.append(math.hypot(x - ax - (bx - ax) * t, z - az - (bz - az) * t) - 0.75)
    return round(9 * min(1.0, max(0.0, 1.0 - away / 0.9, 1.0 - min(paths) / 0.7)) * lot.uniform(0.75, 1.0))


def garden():
    """The tended beds the words tell of, from pieces the project has."""
    lot, rows = random.Random("michel-delving"), []
    def thing(piece, x, z, high, turn=None):
        rows.append({"piece": piece, "at": [round(x, 2), 0.0, round(z, 2)], "height": high, "turn": round(lot.uniform(0, math.tau) if turn is None else turn, 3), "tint": "none"})
    flowers = ("towers_primrose_red", "towers_primrose_purple", "towers_wildflower_yellow_orange", "towers_wildflower_red", "forest_flowers_white_leafy")
    beds = {"great-house": ((-6.4, -2.4, 14.95), (-0.3, 2.1, 13.4)), "stone-hall": ((-6.2, -1.7, 3.85), (1.7, 6.2, 3.85)), "stone-cottage": ((-4.4, -1.5, 3.95), (1.5, 4.4, 3.95)), "white-cottage": ((-4.1, -1.5, 4.05), (1.5, 4.1, 4.05)), "wing-cottage": ((-3.5, -1.5, 2.95), (2.2, 5.1, 4.55)), "burrow": ((-4.4, -1.5, 0.95), (1.5, 4.4, 0.95))}
    for name, runs in beds.items():
        (px, pz), turn = PLACES[name]
        for low, high, front in runs:
            along = low
            while along < high:
                x, z = turned(along, front + lot.uniform(-0.2, 0.25), turn)
                thing(lot.choice(flowers), px + x, pz + z, lot.uniform(0.32, 0.55))
                along += lot.uniform(0.2, 0.32)
    for model, x, high in (("Hobbit_Stone_Cottage", -17.0, 7.0), ("Hobbit_Thatched_Cottage", -5.0, 6.0), ("Hobbit_Hole", 6.0, 4.0)):
        thing("props/meshy-houses/" + model, x, 50.0, high, math.pi)
    return rows


def hedges():
    lot = random.Random("hedges")
    return [{"file": "house_parts/bree_line/low-hedge-" + lot.choice("ab"), "at": [round(float(x), 2), 0.0, 4.3], "turn": lot.choice((0.0, round(math.pi, 4))), "scale": [1.0, 1.0, 1.0], "mid": [0.0, 0.0, 0.0]}
            for x in (*np.arange(-23.0, 9.5, 2.0), 16.6, 18.6, 20.6, 22.6)]


def land(places):
    wide, lot = 2 * round(EXTENT / SPACING) + 1, random.Random("gravel")
    axis = [-EXTENT, SPACING, wide]
    spots = [(-EXTENT + i * SPACING, -EXTENT + j * SPACING) for j in range(wide) for i in range(wide)]
    return {"x": axis, "z": axis, "height": [0] * len(spots), "soil": [soil_at(x, z, lot, places) for x, z in spots]}


def scene():
    table = json.loads(hobbit_parts.TABLE.read_text(encoding="utf-8"))
    places = list(PLACES.items())
    return {"origin": [0.0, 0.0], "parts": standing(table, places), "pieces": hedges(), "props": garden(), "land": land(places)}


def village_of_seven():
    """The seven cottages of the census side by side on one lab street, with two views of each front and two of the row."""
    table = json.loads(hobbit_parts.TABLE.read_text(encoding="utf-8"))
    named = house_waves.read_census()["rooms"]
    places, views = [], []
    for number, (room, key) in enumerate(SEVEN.items()):
        name, x = Path(named[key]["house_model"]).stem, -45.0 + 15.0 * number
        places.append((name, ((x, 9.2), math.pi)))
        views += ["%s-%s-%s:%.1f,-0.6,%.1f,2.1,6.4,%d,0" % (room, name, side, x + away, x, MORNING) for side, away in (("left", -2.6), ("right", 3.4))]
    views += ["row-from-west:-60,-3,-22,2,9,%d,1" % MORNING, "row-from-above:0,-48,0,1.5,9,%d,14" % MORNING]
    return {"origin": [0.0, 0.0], "parts": standing(table, places), "land": land(places)}, views


def hill_fronts():
    """The hill home's three fronts in one light: the older model, the first front of ours and the timber one, then ours again with their doors open."""
    table, row = json.loads(hobbit_parts.TABLE.read_text(encoding="utf-8")), -6.0
    spots = (("modest-hole", 0.0, 0.0), ("modest-hole-timber", 13.0, 0.0), ("modest-hole", 26.0, 80.0), ("modest-hole-timber", 39.0, 80.0))
    places, stood_parts = [(name, ((x, row), 0.0)) for name, x, _ in spots], []
    for name, x, swing in spots:
        at, shape = next(at for name, at, _ in hobbit_parts.openings_of(table["houses"][name]) if name.startswith("door")), table["openings"]["door-round"]
        for part in standing(table, [(name, ((x, row), 0.0))]):
            if part["file"].endswith("-leaf"):
                turn, paint = math.radians(swing), table["houses"][name].get("leaf", ["hobbit_door", ""])
                hinge = (x + at[0] + shape["half"], row)
                part = {**part, "levels": [1, 2, 3], "turn": round(turn, 4), "look": {**part["look"], "body": paint},
                        "at": [round(hinge[0] - shape["half"] * math.cos(turn), 3), part["at"][1], round(hinge[1] + shape["half"] * math.sin(turn), 3)]}
            stood_parts.append(part)
    model = {"piece": "props/meshy-houses/Hobbit_Hole", "at": [-13.0, 0.0, round(row - 2.3, 2)], "height": 3.425, "turn": 0.0, "tint": "none"}
    views = []
    for name, x in (("model", -13.0), ("first", 0.0), ("timber", 13.0), ("first-open", 26.0), ("timber-open", 39.0)):
        views += ["%s-player:%.1f,4.0,%.1f,1.4,-6.5,%d,0" % (name, x - 2.5, x, EVENING), "%s-door:%.1f,-1.6,%.1f,1.3,-6.2,%d,0" % (name, x - 1.6, x - 0.7, EVENING)]
    views += ["three-player:0,17,0,1.6,-7,%d,0" % EVENING, "three-map:-6,42,0,1,-8,%d,20" % EVENING, "three-far:-10,84,0,1,-8,%d,34" % EVENING,
              "three-above:0,10,0,0,-8,%d,26" % EVENING, "three-behind:4,-34,0,1,-8,%d,7" % MORNING, "timber-side:4,-3,12,1.2,-8,%d,1" % EVENING,
              "timber-middle@2:10.5,4.0,13,1.4,-6.5,%d,0" % EVENING, "timber-far@3:10.5,4.0,13,1.4,-6.5,%d,0" % EVENING]
    return {"origin": [0.0, 0.0], "parts": stood_parts, "props": [model], "land": land(places)}, views


def home_at(spec, table, x, z, side=""):
    """A hill home as its plan draws it, its cell's middle at a place, its door on its own side or on the one asked."""
    own = spec["door"]["side"]
    side = side or own
    quarters = hobbit_plans.QUARTERS[side] - hobbit_plans.QUARTERS[own]
    numbers, parts = {level: number for number, level in enumerate(hobbit_parts.LEVELS, 1)}, []
    for row in hobbit_plans.outer_row(hobbit_plans.plan(table, spec["plan"]), {**spec, "door": {**spec["door"], "side": side}})["placements"]:
        if row["part"] == "window_pane":
            continue
        body = {"material": row["material"], "colour": row.get("colour", "")}
        look = {surface: [held["material"], held.get("colour", "")] for surface, held in {"body": body, **row["surfaces"]}.items()}
        at = [round(x + row["origin"][0], 3), row["origin"][1], round(z + row["origin"][2], 3)]
        made = {"at": at, "turn": round(math.radians(row["yaw"]), 4), "about": [x, 2.0, z]}
        parts.append({"file": "house_parts/" + row.get("file", row["part"]), **made, "look": look, "levels": [numbers[row["only"]]] if "only" in row else [1, 2, 3]})
        if row["key"] == "roof/near":
            parts.append({"file": f"{PARTS}{spec['plan']}-glass", **made, "look": {"body": ["glass", ""]}, "levels": [1, 2]})
    props = []
    for prop in spec.get("props", ()):
        dx, dz = turned(*prop["at"], quarters * math.pi / 2)
        props.append({"piece": prop["model"].removeprefix("res://assets/").removesuffix(".glb"), "at": [round(x + dx, 2), 0.0, round(z + dz, 2)], "height": prop["tall"], "turn": 0.0, "tint": "none"})
    return parts, props


def hill_homes():
    """Every hill home's front side by side, then the three homes of one hill on the cells they have to each other."""
    table, homes = json.loads(hobbit_parts.TABLE.read_text(encoding="utf-8")), hobbit_plans.fronts()
    parts, props, views = [], [], []
    def stand(name, x, z, side=""):
        for made, held in zip(home_at(homes[name], table, x, z, side), (parts, props), strict=True):
            held += made
    for number, name in enumerate(ROW):
        house, x = table["houses"][homes[name]["plan"]], -51.0 + 17.0 * number
        stand(name, x, HILL_ROW, "south")
        aside, front = house.get("stands_aside", 0.0), HILL_ROW + house["stands_forward"]
        door = x + aside + next(at for bay, at, _ in house["bank"]["front"] if bay.startswith("door"))
        views += ["%s-ten:%.1f,%.1f,%.1f,1.5,%.1f,%d,0" % (name, x + aside - 2.5, front + 9.7, x + aside, front, EVENING), "%s-door:%.1f,%.1f,%.1f,1.3,%.1f,%d,0" % (name, door - 1.4, front + 3.9, door + 0.2, front, EVENING)]
    for name, (x, z) in HILL.items():
        stand(name, x, z)
    views += ["row-left:-34,16,-34,1.5,-6,%d,2" % EVENING, "row-right:30,16,30,1.5,-6,%d,2" % EVENING, "row-above:0,30,0,0,-8,%d,30" % EVENING, "row-behind:0,-44,0,1,-8,%d,16" % MORNING,
              "row-middle@2:-34,16,-34,1.5,-6,%d,2" % EVENING, "row-far@3:-34,16,-34,1.5,-6,%d,2" % EVENING,
              "hill-from-south:8,68,8,1,40,%d,9" % EVENING, "hill-way-west:20,36,-2,1.5,36,%d,0" % MORNING, "hill-way-east:14,36,34,1.5,36,%d,0" % EVENING, "hill-above:8,64,6,0,40,%d,34" % EVENING]
    return {"origin": [0.0, 0.0], "parts": parts, "props": props, "land": land([])}, views


def main():
    parser = argparse.ArgumentParser(description="Writes the scene of the hobbit houses for tools/house_lab/ring_view.gd")
    parser.add_argument("--out", type=Path, default=SCENE)
    parser.add_argument("--fronts", type=Path, help="write the three fronts of the hill home to this file instead, and print their views")
    parser.add_argument("--homes", type=Path, help="write every hill home side by side and the homes of one hill to this file instead, and print their views")
    args = parser.parse_args()
    if args.fronts or args.homes:
        held, views = hill_fronts() if args.fronts else hill_homes()
        (args.fronts or args.homes).write_text(json.dumps(held, separators=(",", ":")) + "\n", encoding="utf-8")
        print(" ".join("--view=" + view for view in views))
        return
    args.out.write_text(json.dumps(scene(), separators=(",", ":")) + "\n", encoding="utf-8")
    print(" ".join("--view=" + view for view in VIEWS))


if __name__ == "__main__":
    main()
