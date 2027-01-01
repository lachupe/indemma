from __future__ import annotations

import argparse
import json
import math
from pathlib import Path

from tools.house_lab import gate_tower, part_mesh
from tools.house_lab.rough import Site

ROOT = Path(__file__).resolve().parents[2]
PLACES = ROOT / "data" / "house_kit" / "forts.json"
OUT = ROOT / "data" / "house_kit" / "outer" / "forts.json"
FOLDER = ROOT / "assets" / "house_parts" / "fort"

FOOT = {"material": "ashlar", "colour": "c6c2b4"}
OAK = {"material": "oak", "colour": "b08c66"}
DEEP = 1.4
ROUND = 16
PANE_BACK, PANE_DEEP = 0.27, 0.08
LEAF_BACK, LEAF_DEEP = 0.3, 0.16
TURNS = {"north": 180.0, "east": 90.0, "south": 0.0, "west": 270.0}


def part_of(file: str) -> str:
    return "fort_" + file.replace("-", "_")


def mesh_of(file: str) -> list[dict]:
    return part_mesh.read(FOLDER / f"{file}.glb")


def anchor(file: str) -> dict:
    return {"key": f"fort/{file}", "part": part_of(file), "shape": "anchor", "role": "exterior", "layer": "wall",
            "origin": [0.0, 0.0, 0.0], "size": [0.0, 0.0, 0.0], "yaw": 0.0, "pitch": 0.0, **FOOT}


def isle_ring(middle: list[float], half: list[float]) -> list[tuple[float, float]]:
    ring = []
    for i in range(ROUND):
        c, s = math.cos(math.tau * i / ROUND), math.sin(math.tau * i / ROUND)
        reach = (c ** 4 + s ** 4) ** -0.25
        ring.append((middle[0] + half[0] * c * reach, middle[1] + half[1] * s * reach))
    return ring


def plinth(shape: dict) -> list[dict]:
    site, share = Site(shape["file"], []), shape.get("drawn", 1.0)
    for spec in shape.get("plinth", []):
        if "box" in spec:
            x0, x1, z0, z1 = spec["box"]
            ring = [(x0, z0), (x1, z0), (x1, z1), (x0, z1)]
        elif "half" in spec:
            ring = isle_ring(spec["at"], spec["half"])
        else:
            (x, z), reach, sides = spec["at"], spec["across"] / 2, spec.get("sides", ROUND)
            ring = [(x + reach * math.cos(math.tau * i / sides), z + reach * math.sin(math.tau * i / sides)) for i in range(sides)]
        mat = spec.get("material", FOOT["material"])
        col = spec.get("colour", FOOT["colour"])
        top = spec.get("top", 0.0)
        site.prism("plinth", "plinth", *([(round(x * share, 4), y, round(z * share, 4)) for x, z in ring] for y in (spec.get("low", -DEEP), top)), mat, col)
    return site.rows


def panes(shape: dict) -> list[dict]:
    light = shape.get("light")
    rows = []
    for side, yaw in TURNS.items() if light else ():
        turn = math.radians(yaw)
        for i, along in enumerate(shape["lights"]):
            back = light.get("across", shape["across"]) / 2 - PANE_BACK
            spot = along * math.cos(turn) + back * math.sin(turn), back * math.cos(turn) - along * math.sin(turn)
            rows.append({"key": f"light/{side}-{i}", "part": "window_pane", "shape": "box", "role": "detail", "layer": "wall",
                         "origin": [round(spot[0], 4), round(light["sill"] + light["tall"] / 2, 4), round(spot[1], 4)], "size": [light["wide"], light["tall"], PANE_DEEP],
                         "yaw": yaw, "pitch": 0.0, "material": "glass"})
    return rows


def leaf(shape: dict) -> dict:
    door = shape["door"]
    wide, tall, y0, front = door["wide"], door["tall"], door.get("y", 0.0), round(shape.get("front", -shape["across"] / 2) + LEAF_BACK, 4)
    mid_y = round(y0 + tall / 2, 4)
    row = {"key": f"door/{shape['file']}", "part": "door_leaf", "shape": "box", "role": door.get("role", "detail"), "layer": "wall", "origin": [0.0, mid_y, front],
           "size": [wide, tall, LEAF_DEEP], "yaw": 180.0, "pitch": 0.0, **door.get("finish", OAK), "pivot": [round(-wide / 2, 4), mid_y, front], "axis": -1.0}
    if "way" in door:
        row["way"] = door["way"]
    return row


def build(space: str, spec: dict) -> dict:
    rows = []
    leaf_kind = "none"
    for shape in spec["shapes"]:
        rows += [anchor(shape["file"]), *plinth(shape), *panes(shape)]
        if shape.get("door", {}).get("leaf"):
            leaf_kind = shape["door"].get("kind", "plank")
            rows.append(leaf(shape))
    out = {"key": space.removeprefix("space:"), "family": "castle", "old": spec.get("old", False), "rooms": spec["rooms"],
           "leaf_kind": leaf_kind, "door_side": "north", "placements": rows}
    props = [prop for shape in spec["shapes"] for prop in shape.get("props", [])]
    if props:
        out["props"] = props
    low, high = box_of(rows, props)
    out["low"], out["size"] = low, [round(b - a, 3) for a, b in zip(low, high, strict=True)]
    if spec.get("gem"):
        out["gem"] = True
    if spec.get("door_foot"):
        out["door_foot"] = spec["door_foot"]
    if spec.get("lamp") is False:
        out["lamp"] = False
    return out


def box_of(rows: list[dict], props: list[dict] = ()) -> tuple[list[float], list[float]]:
    boxes = [tuple(side.tolist() for side in part_mesh.bounds(mesh_of(Path(row["key"]).name))) for row in rows if row["shape"] == "anchor"]
    plain = [row for row in rows if row["shape"] != "anchor"]
    if plain:
        boxes.append(gate_tower.box_of(plain))
    for prop in props:
        x, z = prop["at"]
        boxes.append(([x - prop["across"] / 2, 0.0, z - prop["deep"] / 2], [x + prop["across"] / 2, prop["tall"], z + prop["deep"] / 2]))
    return [round(min(low[axis] for low, _ in boxes), 3) for axis in range(3)], [round(max(high[axis] for _, high in boxes), 3) for axis in range(3)]


def triangles(rows: list[dict]) -> tuple[int, int, int]:
    counts = [0, 0, 0]
    for row in rows:
        if row["shape"] == "anchor" or row.get("file"):
            mesh = mesh_of(Path(row.get("file", row["key"])).name)
            here = part_mesh.triangles(mesh), part_mesh.bold(mesh), part_mesh.bold(mesh, part_mesh.CORE)
        else:
            here = (12 if row["shape"] == "box" else sum(len(face) - 2 for face in row["faces"]),) * 3
        counts = [a + b for a, b in zip(counts, here, strict=True)]
    return tuple(counts)


def made() -> dict:
    places = json.loads(PLACES.read_text(encoding="utf-8"))["places"]
    return {"schema": "house-kit-outer-1", "spaces": {space: build(space, spec) for space, spec in places.items()}}


def main() -> None:
    parser = argparse.ArgumentParser(description="Places the forts and towers of the open land from data/house_kit/forts.json (docs/current/house-parts.md)")
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    doc = made()
    text = json.dumps(doc, separators=(",", ":")) + "\n"
    for space, plan in doc["spaces"].items():
        print(space, "rows", len(plan["placements"]), "near/middle/far", *triangles(plan["placements"]), "low", plan["low"], "size", plan["size"])
    if args.check:
        raise SystemExit(0 if OUT.read_text(encoding="utf-8") == text else "data/house_kit/outer/forts.json is older than forts.json: python3 -m tools.house_lab.forts")
    OUT.write_text(text, encoding="utf-8")


if __name__ == "__main__":
    main()
