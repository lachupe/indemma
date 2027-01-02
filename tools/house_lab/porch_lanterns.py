from __future__ import annotations

import argparse
import json
import math
import sys
from functools import cache
from pathlib import Path
from typing import NamedTuple

import numpy as np

ROOT = Path(__file__).resolve().parents[2]
if not __package__:
    sys.path.insert(0, str(ROOT))

from bake.shared import glb

KIT = ROOT / "data" / "house_kit"
OUT = KIT / "porch_lanterns.json"
SCHEMA = "porch-lanterns-1"
MODEL = "assets/props/meshy-bm-halls/Dwarven_Wall_Lantern.glb"
SCALE = 0.55
OUTWARD = {"south": (0.0, 1.0), "north": (0.0, -1.0), "east": (1.0, 0.0), "west": (-1.0, 0.0)}
WALLS = ("board", "plain_end", "wall", "wall_half", "log", "vale_log", "mono_wall", "stud")
GLASS = ("window_pane", "blind_glass", "glass")
OPENINGS = ("window", "door")
WINDOW_ROOM, CASING_ROOM = 0.25, 0.12
LEAF_ROOM, LEAF_WIDE = 0.15, 1.5
HEIGHT, HEIGHTS, REACH, STEP = 1.65, 0.3, 1.7, 0.05
SIDE_ROOM, UNDER_ROOM, OVER_ROOM, FRONT_ROOM = 0.08, 0.05, 0.08, 0.05
PROUD, FLAT, ROUND, SINK, LOG_SINK, OFF_LINE, FROM = 0.03, 0.03, 0.12, 0.005, 0.02, 0.8, 2.5
FACE_OFF, FORT_FACE_OFF = 0.3, 0.45
NO_HOLD = {"jamb", "lintel"}
HINGE_COST, HEIGHT_COST = 0.3, 1.5
BOX_FACES = ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3))


class Lantern(NamedTuple):
    wide: float
    tall: float
    back: float
    front: float
    plate: tuple[float, float, float]


class Solid(NamedTuple):
    part: str
    key: str
    faces: np.ndarray


class Wall(NamedTuple):
    solids: list[Solid]
    leaf: tuple[float, float]
    hinge: int


class Spot(NamedTuple):
    along: float
    up: float
    out: float
    wall: str


def read(path: Path) -> dict:
    return json.loads(path.read_text(encoding="utf-8"))


@cache
def model(path: str) -> np.ndarray:
    return glb.measure_corners(str(ROOT / path), lambda doc: {"primitives": [prim for mesh in doc["meshes"] for prim in mesh["primitives"]]}, np.array)


@cache
def kit() -> dict:
    return read(KIT / "parts.json")


@cache
def taken() -> dict[str, dict]:
    return {part: piece for piece in kit()["pieces"].values() for part in piece.get("takes", ())}


@cache
def lantern() -> Lantern:
    at = model(MODEL).reshape(-1, 3)
    plate = at[at[:, 2] < at[:, 2].min() + 0.01]
    low, high = at.min(0) * SCALE, at.max(0) * SCALE
    return Lantern(max(-low[0], high[0]), high[1], -low[2], high[2], (abs(plate[:, 0]).max() * SCALE, plate[:, 1].min() * SCALE, plate[:, 1].max() * SCALE))


def turn(row: dict) -> np.ndarray:
    p, y, r = (math.radians(row.get(name, 0.0)) for name in ("pitch", "yaw", "roll"))
    about_x = np.array([[1, 0, 0], [0, math.cos(p), -math.sin(p)], [0, math.sin(p), math.cos(p)]])
    about_y = np.array([[math.cos(y), 0, math.sin(y)], [0, 1, 0], [-math.sin(y), 0, math.cos(y)]])
    about_z = np.array([[math.cos(r), -math.sin(r), 0], [math.sin(r), math.cos(r), 0], [0, 0, 1]])
    return about_y @ about_x @ about_z


def box(size) -> np.ndarray:
    at = np.array([[x, y, z] for x in (-0.5, 0.5) for y in (-0.5, 0.5) for z in (-0.5, 0.5)]) * size
    return np.array([[at[a], at[b], at[c]] for face in BOX_FACES for a, b, c in (face[:3], (face[0], face[2], face[3]))])


def fitted(at: np.ndarray, made, hold, size) -> np.ndarray:
    made, hold, size = (np.array(given, float) for given in (made, hold, size))
    size = np.where(size > 0.0, size, made)
    middle = made / 2 - hold
    held = np.sign(at) * (size / 2 - (made / 2 - abs(at)))
    return np.where(abs(at) > middle, held, at * (size / 2 - hold) / np.where(middle > 0.0, middle, 1.0)) if hold.any() else at * size / made


def faces_of(row: dict) -> np.ndarray:
    origin = np.array(row["origin"], float)
    if row["shape"] == "hull":
        at = np.array(row["points"], float) + origin
        return np.array([[at[face[0]], at[face[k]], at[face[k + 1]]] for face in row["faces"] for k in range(1, len(face) - 1)])
    if row["shape"] != "anchor" and row["part"] not in taken():
        return box(row["size"]) @ turn(row).T + origin
    if row["part"] in taken():
        piece = taken()[row["part"]]
        size = list(row["size"])
        deep = piece.get("deep", {}).get(row["part"], size[2])
        ahead, size[2] = (deep - size[2]) / 2, deep
        upright = piece.get("along", False) and size[1] > size[0]
        if upright:
            size[0], size[1] = size[1], size[0]
        size = [size[0] + 2 * piece.get("grow", 0.0), size[1], size[2] + 2 * piece.get("grow", 0.0)]
        at = fitted(model(kit_path(piece["files"][0])), piece["made"], piece.get("hold", (0.0, 0.0, 0.0)), size)
        if upright:
            at = at @ np.array([[0, 1, 0], [-1, 0, 0], [0, 0, 1]])
        return (at + (0.0, 0.0, ahead)) @ turn(row).T + origin
    if (ROOT / kit_path(row["part"])).exists():
        return model(kit_path(row["part"])) @ turn(row).T + origin
    return np.empty((0, 3, 3))


def kit_path(file: str) -> str:
    return kit()["folder"].removeprefix("res://") + file + ".glb"


def is_wall(part: str) -> bool:
    return part in WALLS or part.startswith("fort_") or (part.startswith("hobbit/") and "-walls-" in part) or (part.startswith("home_") and "_wall" in part)


def holds(solid: Solid, off: float) -> bool:
    if not is_wall(solid.part) or not NO_HOLD.isdisjoint(solid.key.split("/")):
        return False
    return abs(off) <= (FORT_FACE_OFF if solid.part.startswith("fort_") else FACE_OFF)


def is_round(part: str) -> bool:
    return "log" in part.split("_")


def room_about(row: dict) -> float:
    if row["part"] in GLASS:
        return WINDOW_ROOM
    return CASING_ROOM if row["part"] in OPENINGS else 0.0


def grown(faces: np.ndarray, room: float) -> np.ndarray:
    low, high = faces.min((0, 1)), faces.max((0, 1))
    return box(high - low + (2 * room, 2 * room, 0.0)) + (low + high) / 2


def wall_of(plan: dict, placements: list[dict]) -> Wall:
    x, z = OUTWARD[plan["door_side"]]
    frame = np.array([[z, 0.0, -x], [0.0, 1.0, 0.0], [x, 0.0, z]])
    foot = np.array(plan["door_foot"], float)
    solids, leaf, hinge = [], (-LEAF_WIDE / 2, LEAF_WIDE / 2), 0
    for row in placements:
        if row["shape"] == "anchor" and row.get("only", "near") != "near":
            continue
        if row["part"] == "door_leaf":
            at = frame @ (np.array(row["origin"], float) - foot)
            if abs(at[0]) < LEAF_WIDE and abs(at[2]) < OFF_LINE:
                leaf = (at[0] - row["size"][0] / 2, at[0] + row["size"][0] / 2)
                hinge = int(np.sign((frame @ (np.array(row["pivot"], float) - foot))[0] - at[0])) if row.get("pivot") else 0
            continue
        faces = faces_of(row)
        if len(faces) == 0:
            continue
        faces = (faces - foot) @ frame.T
        if faces[:, :, 2].max() < -OFF_LINE or faces[:, :, 0].min() > leaf[1] + 4.0 or faces[:, :, 0].max() < leaf[0] - 4.0:
            continue
        solids.append(Solid(row["part"], row["key"], faces if room_about(row) == 0.0 else grown(faces, room_about(row))))
    return Wall(solids, leaf, hinge)


def first_hit(solids: list[Solid], along: float, up: float) -> tuple[float, Solid] | None:
    best = None
    for solid in solids:
        a, b, c = (solid.faces[:, k, :] for k in range(3))
        one, two, off = (b - a)[:, :2], (c - a)[:, :2], np.array([along, up]) - a[:, :2]
        area = one[:, 0] * two[:, 1] - one[:, 1] * two[:, 0]
        seen = abs(area) > 1e-9
        with np.errstate(divide="ignore", invalid="ignore"):
            u = (off[:, 0] * two[:, 1] - off[:, 1] * two[:, 0]) / area
            v = (one[:, 0] * off[:, 1] - one[:, 1] * off[:, 0]) / area
            deep = a[:, 2] + u * (b - a)[:, 2] + v * (c - a)[:, 2]
            found = deep[seen & (u >= 0) & (v >= 0) & (u + v <= 1) & (deep < FROM)]
        if len(found) and (best is None or found.max() > best[0]):
            best = (float(found.max()), solid)
    return best


def meets(faces: np.ndarray, low: np.ndarray, high: np.ndarray) -> bool:
    near = faces[((faces.max(1) > low) & (faces.min(1) < high)).all(1)]
    if len(near) == 0:
        return False
    half, at = (high - low) / 2, near - (low + high) / 2
    edges = np.stack([at[:, 1] - at[:, 0], at[:, 2] - at[:, 1], at[:, 0] - at[:, 2]], 1)
    axes = np.concatenate([np.cross(edges[:, 0], edges[:, 1])[:, None]] + [np.cross(edges, side) for side in np.eye(3)], 1)
    seen = np.einsum("nak,nck->nac", axes, at)
    reach = abs(axes) @ half
    return bool(((seen.min(2) <= reach + 1e-9) & (seen.max(2) >= -reach - 1e-9)).all(1).any())


def plate_at(wall: Wall, along: float, foot: float) -> Spot | None:
    half, low, high = lantern().plate
    middle = first_hit(wall.solids, along, foot + (low + high) / 2)
    if middle is None or not holds(middle[1], middle[0]):
        return None
    rounded = is_round(middle[1].part)
    for side in (-half, 0.0, half):
        for up in (low, (low + high) / 2, high):
            hit = first_hit(wall.solids, along + side, foot + up)
            give = ROUND if rounded and up != (low + high) / 2 else FLAT
            if hit is None or not is_wall(hit[1].part) or not middle[0] - give <= hit[0] <= middle[0] + (0.01 if rounded else FLAT):
                return None
    return Spot(along, foot, middle[0] - (LOG_SINK if rounded else SINK), middle[1].key)


def envelope(spot: Spot) -> tuple[np.ndarray, np.ndarray]:
    fitting = lantern()
    return (np.array([spot.along - fitting.wide - SIDE_ROOM, spot.up - UNDER_ROOM, spot.out + PROUD + LOG_SINK]),
            np.array([spot.along + fitting.wide + SIDE_ROOM, spot.up + fitting.tall + OVER_ROOM, spot.out + fitting.back + fitting.front + FRONT_ROOM]))


def is_clear(wall: Wall, spot: Spot) -> bool:
    low, high = envelope(spot)
    if low[0] < wall.leaf[1] and high[0] > wall.leaf[0]:
        return False
    return not any(meets(solid.faces, low, high) for solid in wall.solids)


def spot_on(wall: Wall) -> Spot | None:
    tries = []
    for side in (-1, 1):
        edge = wall.leaf[0] if side < 0 else wall.leaf[1]
        for step in range(round(REACH / STEP)):
            away = LEAF_ROOM + lantern().wide + SIDE_ROOM + step * STEP
            for lift in range(-round(HEIGHTS / STEP), round(HEIGHTS / STEP) + 1):
                cost = away + (HINGE_COST if side == wall.hinge else 0.0) + abs(lift * STEP) * HEIGHT_COST
                tries.append((round(cost, 4), side, lift, edge + side * away, HEIGHT + lift * STEP))
    for _cost, _side, _lift, along, foot in sorted(tries):
        spot = plate_at(wall, along, foot)
        if spot is not None and is_clear(wall, spot):
            return spot
    return None


def placements_of(space: str, plan: dict) -> list[dict]:
    drawn = read(KIT / "whole_houses.json")["outsides"].get(space)
    return read(KIT / "whole_outside" / f"{drawn}.json")["placements"] if drawn else plan["placements"]


def plans() -> dict[str, dict]:
    found = {}
    for path in sorted((KIT / "outer").glob("*.json")):
        for space, plan in read(path)["spaces"].items():
            if "door_foot" in plan and not plan.get("gem") and plan.get("lamp", True):
                found[space] = plan
    return found


def hung(plan: dict, spot: Spot) -> dict:
    x, z = OUTWARD[plan["door_side"]]
    out = spot.out + lantern().back
    foot = plan["door_foot"]
    return {"at": [round(foot[0] + z * spot.along + x * out, 3), round(foot[1] + spot.up, 3), round(foot[2] - x * spot.along + z * out, 3)], "side": plan["door_side"]}


def built() -> dict:
    spaces = {}
    for space, plan in sorted(plans().items()):
        spot = spot_on(wall_of(plan, placements_of(space, plan)))
        if spot is not None:
            spaces[space] = hung(plan, spot)
    return {"schema": SCHEMA, "model": "res://" + MODEL, "scale": SCALE, "spaces": spaces}


def main() -> None:
    ask = argparse.ArgumentParser()
    ask.add_argument("--check", action="store_true", help="exit 1 where the stored spots are not what the houses give")
    given = ask.parse_args()
    doc = built()
    text = json.dumps(doc, indent=1) + "\n"
    if given.check:
        if OUT.read_text(encoding="utf-8") != text:
            sys.exit("the stored porch lanterns are not what the houses give")
        return
    OUT.write_text(text, encoding="utf-8")
    bare = sorted(set(plans()) - set(doc["spaces"]))
    print(f"{len(doc['spaces'])} houses hold a lantern; light only: {', '.join(bare)}")


if __name__ == "__main__":
    main()
