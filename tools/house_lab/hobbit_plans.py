from __future__ import annotations

import argparse
import functools
import json
import math
from pathlib import Path

import numpy as np

from tools import level_error
from tools.house_lab import hobbit_parts, part_mesh

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "data" / "house_kit" / "hobbit"
OUTER = ROOT / "data" / "house_kit" / "outer" / "hobbit.json"
ERRORS = ROOT / "data" / "house_kit" / "level_errors.json"
ROWS = Path(__file__).resolve().with_name("hobbit_rows.json")
PART = "hobbit/"
KINDS = ("walls", "roof")
SPANS = {"great-house": (16.0, 32.0), "stone-hall": (16.0, 8.0), "stone-cottage": (12.0, 9.0), "white-cottage": (12.0, 9.0), "wing-cottage": (12.0, 9.0), "burrow": (16.0, 16.0), "modest-hole-timber": (12.0, 12.0),
         "modest-hole": (12.0, 12.0), "comfortable-smial": (12.0, 7.0), "large-smial": (16.0, 12.0), "demure-home": (12.0, 12.0), "twofoot-house": (12.0, 12.0), "deserted-smial": (12.0, 12.0),
         "baradoc-home": (12.0, 12.0)}
PANE_BACK = 0.21
AJAR = math.radians(76.0)
QUARTERS = {"south": 0, "east": 1, "north": 2, "west": 3}
SURFACES = (("body", "wall"), ("trim", "frame"), ("accent", "timber")), (("body", "roof"), ("trim", "comb"), ("accent", ""))


def rounded(values):
    return [round(float(value), 3) + 0.0 for value in values]


def mesh_box(names):
    low, high = zip(*(part_mesh.bounds(part_mesh.read(hobbit_parts.FOLDER / f"{name}.glb")) for name in names), strict=True)
    return np.min(low, axis=0), np.max(high, axis=0)


@functools.cache
def errors_of(house, kind):
    """How far a part's middle and far level lie from the finer levels, in metres: the size a pixel has to reach before the game draws them."""
    held = {level: {each: part_mesh.read(hobbit_parts.FOLDER / f"{house}-{each}-{level}.glb") for each in KINDS} for level in hobbit_parts.LEVELS}
    whole = {level: [surface for part in parts.values() for surface in part] for level, parts in held.items()}

    def off(fine, coarse):
        return math.ceil(level_error.of_part(held[fine][kind], held[coarse][kind], whole[fine], whole[coarse]) * 1000) / 1000

    near, middle, far = hobbit_parts.LEVELS
    first = off(near, middle)
    return [first, max(off(near, far), off(middle, far), first)]


def error_table():
    still = {f"{PART}{spec['plan']}-leaf": errors_of(spec["plan"], "walls") for spec in fronts().values() if "way" not in spec}
    return {"schema": "house-kit-level-errors-1", "parts": {f"{PART}{house}-{kind}": errors_of(house, kind) for house in SPANS for kind in KINDS} | still}


def fronts():
    """The homes that stand at the front of a space of their own."""
    return {name: spec for name, spec in json.loads(ROWS.read_text(encoding="utf-8"))["houses"].items() if "space" in spec}


def anchor(house, kind, level, look, words):
    file = f"{house}-{kind}-{level}"
    low, high = mesh_box([file])
    colours = {surface: dict(zip(("material", "colour"), look[word], strict=True)) if word else {"material": "tile", "colour": ""} for surface, word in words}
    return {"key": f"{kind}/{level}", "part": PART + file, "shape": "anchor", "role": "exterior", "layer": "roof" if kind == "roof" else "walls", "only": level,
            "origin": [0.0, 0.0, 0.0], "size": rounded(high - low), "yaw": 0.0, "pitch": 0.0, "material": colours["body"]["material"], "surfaces": colours}


def metals_of(house):
    return {each["surface"]: {"material": hobbit_parts.METALS[each["surface"]]} for each in part_mesh.read(hobbit_parts.FOLDER / f"{house}-leaf.glb") if each["surface"] != "body"}


def stood(row, forward, aside=0.0):
    moved = {key: rounded((row[key][0] + aside, row[key][1], row[key][2] + forward)) for key in ("origin", "pivot") if key in row}
    return {**row, **moved}


def plan(table, house):
    """A house as the plan a room's `house_model` names: its parts at each level, a pane for each window, the one door in its front."""
    spec, openings = table["houses"][house], table["openings"]
    wide, deep = SPANS[house]
    look, rows, faces = table["looks"][spec["look"]], [], {}
    for level in hobbit_parts.LEVELS:
        rows += [anchor(house, kind, level, look, words) for kind, words in zip(KINDS, SURFACES, strict=True)]
    for number, (name, (x, y, z), turn) in enumerate(hobbit_parts.openings_of(spec)):
        shape = openings[name]
        size = [2 * shape["half"], shape["high"]]
        if name.startswith("door"):
            faces["front"] = {"leaves": ["leaf/front/00"], "opening": {"width": rounded(size)[0], "height": size[1], "depth": 0.1, "sill": y, "shape": "arch"}}
            rows.append({"key": "leaf/front/00", "part": "door_leaf", "shape": "anchor", "role": "leaf", "layer": "walls", "file": f"{PART}{house}-leaf", "origin": rounded((x, y + size[1] / 2, z)),
                         "size": rounded((*size, 0.1)), "yaw": 0.0, "pitch": 0.0, **dict(zip(("material", "colour"), spec.get("leaf", ["hobbit_door"]), strict=False)), "surfaces": metals_of(house), "face": "front", "pivot": rounded((x + size[0] / 2, y, z)), "axis": 1})
        else:
            dx, dz = hobbit_parts.turned(0.0, -PANE_BACK, turn)
            rows.append({"key": f"pane/{number:02d}", "part": "window_pane", "shape": "circle" if shape["kind"] == "circle" else "arch", "role": "glass", "layer": "walls", "origin": rounded((x + dx, y + size[1] / 2, z + dz)),
                         "size": rounded((size[0] - 0.1, size[1] - 0.1, 0.02)), "yaw": round(math.degrees(turn), 1), "pitch": 0.0, "material": "glass"})
    tall = float(mesh_box([f"{house}-{kind}-near" for kind in KINDS])[1][1])
    forward = spec.get("stands_forward", 0.0)
    rows = [stood(row, forward, spec.get("stands_aside", 0.0)) for row in rows]
    return {"schema": "plain-house-1", "key": house, "family": "hobbit", "old": False, "leaf_kind": "round", "low": [-wide / 2, 0.0, -deep / 2], "size": [wide, round(tall, 3), deep],
            "doorways": ["front"], "faces": faces, "placements": rows}


def turned(rows, quarters):
    """The placements turned by quarter rounds about the plan's origin, so a door in the south front comes to stand in the east, the north or the west."""
    cos, sin = ((1, 0), (0, 1), (-1, 0), (0, -1))[quarters]
    made = []
    for row in rows:
        row = dict(row)
        (x, y, z), row["yaw"] = row["origin"], round((row["yaw"] + 90.0 * quarters) % 360.0, 1)
        row["origin"] = rounded((x * cos + z * sin, y, z * cos - x * sin))
        if "pivot" in row:
            x, y, z = row["pivot"]
            row["pivot"] = rounded((x * cos + z * sin, y, z * cos - x * sin))
        made.append(row)
    return made


def left_open(leaf):
    """The leaf of a doorway that no door of the world shuts, as still pieces: open outward on its hinge, and shut where the far wall has no hole."""
    x, y, z = leaf["pivot"]
    low, high = mesh_box([leaf["file"].removeprefix(PART)])
    half, held = leaf["origin"][0] - x, {"material": leaf["material"], "colour": leaf.get("colour", "")}
    made = []
    for level in hobbit_parts.LEVELS:
        turn = 0.0 if level == "far" else AJAR
        made.append({"key": f"leaf/{level}", "part": leaf["file"], "shape": "anchor", "role": "exterior", "layer": "walls", "only": level,
                     "origin": rounded((x + half * math.cos(turn), leaf["origin"][1], z - half * math.sin(turn))), "size": rounded(high - low), "yaw": round(math.degrees(turn), 1), "pitch": 0.0,
                     "material": leaf["material"], "surfaces": {"body": held, **{name: {"colour": "", **metal} for name, metal in leaf["surfaces"].items()}}})
    return made


def outer_row(house, spec):
    """The plan a space's portal draws at its front: `house` with its door on the side its spec names, hung on the way the spec holds, or left open where the spec names no way with a door."""
    side = spec["door"]["side"]
    quarters = QUARTERS[side]
    placements = house["placements"]
    if "way" not in spec:
        placements = [made for row in placements for made in (left_open(row) if row["part"] == "door_leaf" else [row])]
    placements = turned(placements, quarters) if quarters else placements
    low, size = house["low"], house["size"]
    if quarters % 2:
        low, size = [low[2], low[1], low[0]], [size[2], size[1], size[0]]
    door = next(row for row in placements if row["key"] in ("leaf/front/00", "leaf/far"))
    return {"key": house["key"], "family": house["family"], "old": house["old"], "rooms": spec["rooms"], **{name: spec[name] for name in ("way", "way_opening") if name in spec},
            "leaf_kind": spec.get("leaf_kind", "none"), "door_side": side, "door_foot": [door["origin"][0], 0.0, door["origin"][2]], "low": low,
            "size": size, "placements": placements, **({"props": spec["props"]} if "props" in spec else {})}


def main():
    parser = argparse.ArgumentParser(description="Writes the plans of the hobbit houses that rooms can name, and how far the levels of their parts lie apart, from data/house_kit/hobbit_houses.json and the parts")
    parser.add_argument("--out", type=Path, default=OUT)
    parser.add_argument("--outer", type=Path, default=OUTER)
    parser.add_argument("--errors", type=Path, default=ERRORS)
    args = parser.parse_args()
    args.out.mkdir(parents=True, exist_ok=True)
    table = json.loads(hobbit_parts.TABLE.read_text(encoding="utf-8"))
    for house in SPANS:
        (args.out / f"{house}.json").write_text(json.dumps(plan(table, house), separators=(",", ":")) + "\n", encoding="utf-8")
        print(house)
    spaces = {spec["space"]: outer_row(plan(table, spec["plan"]), spec) for spec in fronts().values()}
    args.outer.parent.mkdir(parents=True, exist_ok=True)
    args.outer.write_text(json.dumps({"schema": "house-kit-outer-1", "spaces": spaces}, separators=(",", ":")) + "\n", encoding="utf-8")
    print(*spaces)
    args.errors.parent.mkdir(parents=True, exist_ok=True)
    args.errors.write_text(json.dumps(error_table(), indent=1) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
