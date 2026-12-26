from __future__ import annotations

import json
import math
import random
import sys
from dataclasses import dataclass
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
if not __package__:
    sys.path.insert(0, str(ROOT))

from bake.shared.grid import CELL_UNITS as CELL  # noqa: E402

CROWNS_PATH = ROOT / "data/house_kit/shack_crowns.json"
ROOFS_PATH = ROOT / "data/house_kit/shack_roofs.json"
WALL_PROUD = 0.46
WALL_THICK = 0.34
POST_SIZE = 0.38
ROOF_OVER = 0.72
PITCH_DEG = 32.0
PITCH_RAD = math.radians(PITCH_DEG)
TAN = math.tan(PITCH_RAD)
COS = math.cos(PITCH_RAD)
SIN = math.sin(PITCH_RAD)
SIDES = {"east": (1, True), "west": (-1, True), "south": (1, False), "north": (-1, False)}
BOARD_COLOURS = ("6d6256", "5e5449", "766a5c", "544a40", "665b4f")
TIMBER_DARK = "463b30"
THATCH_COLOURS = ("8f8266", "83775d", "988b6e", "7a6f56")
ROOF_PLANK_COLOURS = ("594e43", "4d4339", "64584c", "453c33")


@dataclass(frozen=True)
class Shack:
    name: str
    room: str
    key: str
    width: float
    depth: float
    wall_top: float
    ridge_axis: str
    roof_style: str
    finish_colour: str
    shut_door_side: str = ""
    frame: str = ""
    tall: float = 1.0


CROWN_SHACKS = (
    Shack("hermit-shack", "2124", "mume:8306002", 16.0, 16.0, 4.15, "x", "weathered_thatch", "4e4236", "west", "space:hermit-s-shack", 1.0),
)

ROOF_SHACKS = (
    Shack("beach-shack", "108324", "mume:14764235", 8.0, 16.0, 4.15, "z", "holed_plank", "5a4e42", "", "", math.sqrt(0.5)),
)


def _r(value: float) -> float:
    return round(float(value), 4)


def _box(key: str, part: str, origin: tuple[float, float, float], size: tuple[float, float, float],
         yaw: float = 0.0, pitch: float = 0.0, material: str = "plank", colour: str = "",
         layer: str = "walls", role: str = "exterior", detail: int | None = None) -> dict:
    row = {
        "key": key,
        "part": part,
        "shape": "box",
        "role": role,
        "layer": layer,
        "origin": [_r(origin[0]), _r(origin[1]), _r(origin[2])],
        "size": [_r(size[0]), _r(size[1]), _r(size[2])],
        "yaw": _r(yaw),
        "pitch": _r(pitch),
        "material": material,
    }
    if colour:
        row["colour"] = colour
    if detail is not None:
        row["detail"] = detail
    return row


def _prism(key: str, part: str, section: list[tuple[float, float]], axis: str, lo: float, hi: float,
           material: str, colour: str, layer: str = "roof", role: str = "cutaway") -> dict:
    pts = ([[lo, y, z] for z, y in section] + [[hi, y, z] for z, y in section]
           if axis == "x" else [[x, y, lo] for x, y in section] + [[x, y, hi] for x, y in section])
    xs = [p[0] for p in pts]
    ys = [p[1] for p in pts]
    zs = [p[2] for p in pts]
    cx, cy, cz = (min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2, (min(zs) + max(zs)) / 2
    sx, sy, sz = max(xs) - min(xs), max(ys) - min(ys), max(zs) - min(zs)
    n = len(section)
    local = [[_r(p[0] - cx), _r(p[1] - cy), _r(p[2] - cz)] for p in pts]
    faces = [list(range(n)), list(range(n, 2 * n))]
    for i in range(n):
        j = (i + 1) % n
        faces.append([i, j, n + j, n + i])
    return {
        "key": key,
        "part": part,
        "shape": "hull",
        "role": role,
        "layer": layer,
        "origin": [_r(cx), _r(cy), _r(cz)],
        "size": [_r(sx), _r(sy), _r(sz)],
        "yaw": 0.0,
        "pitch": 0.0,
        "material": material,
        "colour": colour,
        "points": local,
        "faces": faces,
    }


def _spot(shack: Shack, side: str, along: float, y: float, proud: float = WALL_PROUD) -> tuple[float, float, float]:
    sign, along_z = SIDES[side]
    fixed = sign * ((shack.width if along_z else shack.depth) / 2 + proud)
    return (fixed, y, along) if along_z else (along, y, fixed)


def _wall(shack: Shack, side: str, rng: random.Random) -> tuple[list[dict], dict]:
    _sign, along_z = SIDES[side]
    half = (shack.depth if along_z else shack.width) / 2 + WALL_PROUD
    yaw = 90.0 if along_z else 0.0
    rows: list[dict] = []

    rows.append(_box(f"{side}/sill", "wall_plate", _spot(shack, side, 0.0, 0.14), (2 * half, 0.28, WALL_THICK + 0.04), yaw, material="timber", colour=TIMBER_DARK))
    rows.append(_box(f"{side}/plate", "wall_plate", _spot(shack, side, 0.0, shack.wall_top - 0.14), (2 * half, 0.28, WALL_THICK + 0.04), yaw, material="timber", colour=TIMBER_DARK))
    for end in (-1, 1):
        rows.append(_box(f"{side}/post/{end}", "post_outside", _spot(shack, side, end * (half - POST_SIZE / 2), shack.wall_top / 2),
                         (POST_SIZE, shack.wall_top, POST_SIZE), yaw, material="timber", colour=TIMBER_DARK))

    a, b = -half + POST_SIZE, half - POST_SIZE
    count = max(1, round((b - a) / 0.55))
    step = (b - a) / count
    for i in range(count):
        pos = a + (i + 0.5) * step
        h = shack.wall_top - 0.28
        rows.append(_box(f"{side}/board/0/{i}", "wall", _spot(shack, side, pos, 0.14 + h / 2),
                         (step * 0.96, h, WALL_THICK), yaw, material="plank", colour=rng.choice(BOARD_COLOURS)))
        if i % 3 == 1:
            rows.append(_box(f"{side}/batten/0/{i}", "wall_batten", _spot(shack, side, pos + step * 0.48, shack.wall_top / 2, WALL_PROUD + WALL_THICK / 2 + 0.03),
                             (0.09, h, 0.07), yaw, material="timber", colour=TIMBER_DARK, detail=1))

    if side == shack.shut_door_side:
        out_p = WALL_PROUD + WALL_THICK / 2 + 0.08
        for end in (-1, 1):
            rows.append(_box(f"{side}/shut_jamb/{end}", "door", _spot(shack, side, end * 0.72, 1.15, out_p),
                             (0.2, 2.3, 0.16), yaw, material="timber", colour=TIMBER_DARK))
        rows.append(_box(f"{side}/shut_lintel", "door_head", _spot(shack, side, 0.0, 2.38, out_p),
                         (1.64, 0.22, 0.18), yaw, material="timber", colour=TIMBER_DARK))
        rows.append(_box(f"{side}/shut_leaf", "door_leaf", _spot(shack, side, 0.0, 1.15, out_p - 0.02),
                         (1.24, 2.26, 0.1), yaw, material="plank", colour="5a4a3a"))

    if side == "south" and shack.shut_door_side:
        out_p = WALL_PROUD + WALL_THICK / 2 + 0.06
        rows.append(_box(f"{side}/win_frame", "window", _spot(shack, side, 0.0, 2.15, out_p),
                         (1.3, 1.2, 0.12), yaw, material="timber", colour=TIMBER_DARK))
        rows.append(_box(f"{side}/win_shutter", "shutter", _spot(shack, side, 0.0, 2.15, out_p + 0.02),
                         (1.06, 0.96, 0.08), yaw, material="plank", colour="4d4238"))

    return rows, {"way": [], "out": WALL_PROUD}


def _gable(shack: Shack, end: int, run_half: float, reach: float, proud: float, thick: float, rng: random.Random) -> list[dict]:
    rows: list[dict] = []
    along_x = shack.ridge_axis == "x"
    fixed = end * (run_half + proud)
    yaw = 90.0 if along_x else 0.0
    rise = reach * TAN
    step = 0.45 / shack.tall
    levels = max(2, int(rise / step))
    for i in range(levels):
        y = shack.wall_top + (i + 0.5) * (rise / levels)
        frac = max(0.08, 1.0 - (i + 0.5) / levels)
        span = 2.0 * reach * frac
        origin = (fixed, y, 0.0) if along_x else (0.0, y, fixed)
        rows.append(_box(f"gable/{end}/{i}", "gable", origin, (span, rise / levels + 0.02, thick),
                         yaw, material="plank", colour=rng.choice(BOARD_COLOURS), layer="walls", role="exterior"))
    return rows


def _roof(shack: Shack, rng: random.Random, roof_only: bool = False) -> list[dict]:
    rows: list[dict] = []
    scale = shack.tall
    along_x = shack.ridge_axis == "x"
    span_half = ((shack.depth if along_x else shack.width) / 2) / scale
    run_half = ((shack.width if along_x else shack.depth) / 2) / scale
    proud = 0.0 if roof_only else WALL_PROUD / scale
    over_add = ROOF_OVER / scale
    thick = WALL_THICK / scale
    reach = span_half + proud
    over = span_half + over_add
    length_half = run_half + over_add
    eave = shack.wall_top - (over_add - proud) * TAN
    ridge = shack.wall_top + reach * TAN

    for end in (-1, 1):
        rows.extend(_gable(shack, end, run_half, reach, proud, thick, rng))

    ridge_origin = (0.0, ridge + 0.06 / scale, 0.0)
    ridge_size = (2 * length_half, 0.24 / scale, 0.22 / scale) if along_x else (0.22 / scale, 0.24 / scale, 2 * length_half)
    rows.append(_box("roof/ridge", "bare_ridge", ridge_origin, ridge_size, material="timber", colour=TIMBER_DARK, layer="roof", role="cutaway"))

    slope_len = math.hypot(over, ridge - eave)
    rafter_count = max(4, round(2 * length_half * scale / 1.45))
    for side_sign in (-1, 1):
        for i in range(rafter_count):
            u = -length_half + (0.35 / scale) + (2 * length_half - 0.7 / scale) * i / max(1, rafter_count - 1)
            mid_s = side_sign * (over / 2)
            mid_y = (eave + ridge) / 2 - 0.06 / scale
            if along_x:
                origin = (u, mid_y, mid_s)
                yaw, pitch = 0.0, side_sign * PITCH_DEG
            else:
                origin = (mid_s, mid_y, u)
                yaw, pitch = 90.0, side_sign * PITCH_DEG
            rows.append(_box(f"roof/rafter/{side_sign}/{i}", "rafter", origin, (0.16 / scale, 0.2 / scale, slope_len),
                             yaw, pitch, material="timber", colour=TIMBER_DARK, layer="roof", role="cutaway"))

    if shack.roof_style == "holed_plank":
        holes = {(-1, 3), (-1, 4), (-1, 11), (1, 6), (1, 7), (1, 14), (1, 15)}
        plank_count = max(10, round(2 * length_half * scale / 0.88))
        step = (2 * length_half) / plank_count
        for side_sign in (-1, 1):
            for i in range(plank_count):
                u = -length_half + (i + 0.5) * step
                for seg, (f0, f1) in enumerate(((0.0, 0.52), (0.50, 1.0))):
                    if (side_sign, i) in holes and seg == (i % 2):
                        continue
                    s_mid = side_sign * (over * (1.0 - (f0 + f1) / 2))
                    y_mid = eave + (ridge - eave) * ((f0 + f1) / 2) + 0.08 / scale
                    seg_len = slope_len * (f1 - f0)
                    if along_x:
                        origin = (u, y_mid, s_mid)
                        yaw, pitch = 0.0, side_sign * PITCH_DEG
                    else:
                        origin = (s_mid, y_mid, u)
                        yaw, pitch = 90.0, side_sign * PITCH_DEG
                    rows.append(_box(f"roof/board/{side_sign}/{i}/{seg}", "roof_board", origin,
                                     (step * 0.94, 0.09 / scale, seg_len), yaw, pitch, material="plank",
                                     colour=rng.choice(ROOF_PLANK_COLOURS), layer="roof", role="cutaway"))
    else:
        thickness = 0.34 / scale
        for side_sign in (-1, 1):
            base = (side_sign * over, eave)
            head = (0.0, ridge)
            section = [base, head, (side_sign * thickness * SIN, ridge + thickness * COS),
                       (base[0] + side_sign * thickness * SIN, eave + thickness * COS)]
            rows.append(_prism(f"roof/{side_sign}", "roof_plane", section, shack.ridge_axis,
                               -length_half, length_half, "home_thatch", rng.choice(THATCH_COLOURS)))
            tufts = max(6, round(2 * length_half * scale / 1.25))
            t_step = (2 * length_half) / tufts
            for k in range(tufts):
                u = -length_half + (k + 0.5) * t_step
                origin = (u, eave + 0.1 / scale, side_sign * (over + 0.05 / scale)) if along_x else (side_sign * (over + 0.05 / scale), eave + 0.1 / scale, u)
                yaw = 0.0 if along_x else 90.0
                rows.append(_box(f"roof/{side_sign}/straw/{k}", "thatch_eave", origin,
                                 (t_step * 0.98, 0.26 / scale, 0.22 / scale), yaw, material="home_thatch",
                                 colour=rng.choice(THATCH_COLOURS), layer="roof", role="cutaway", detail=1))
    return rows


def crown(shack: Shack) -> dict:
    rng = random.Random(f"havens-shack:{shack.room}")
    ground: list[dict] = []
    sides: dict[str, dict] = {}
    for side in SIDES:
        rows, frame = _wall(shack, side, rng)
        frame["rows"] = list(range(len(ground), len(ground) + len(rows)))
        ground.extend(rows)
        sides[side] = frame
    return {
        "key": f"havens-{shack.name}",
        "family": "timber_house",
        "old": True,
        "rooms": [shack.room],
        "size": [_r(shack.width / CELL), _r(shack.depth / CELL)],
        "offsets": [[0, 0]],
        "wall_top": shack.wall_top,
        "finish": {"lining": "plank", "material": "plank", "colour": shack.finish_colour, "framing": []},
        "placements": _roof(shack, rng, roof_only=False),
        "miniature_ground": ground,
        "frames": {shack.room: sides},
    }


def roof_plan(shack: Shack) -> dict:
    rng = random.Random(f"havens-shack:{shack.room}")
    return {
        "family": "timber_house",
        "old": True,
        "block": shack.room,
        "frame": shack.frame,
        "size": [_r(shack.width / CELL), _r(shack.depth / CELL)],
        "beside": {},
        "wall_top": shack.wall_top,
        "wall_head": {"material": "plank", "colour": shack.finish_colour, "deep": 0.34},
        "tall": round(shack.tall, 8),
        "placements": _roof(shack, rng, roof_only=True),
    }


def crowns_table() -> dict:
    return {"schema": "room-crowns-1", "crowns": {shack.room: crown(shack) for shack in CROWN_SHACKS}}


def roofs_table() -> dict:
    return {"schema": "shack-roofs-1", "roofs": {shack.room: roof_plan(shack) for shack in ROOF_SHACKS}}


def main() -> None:
    crowns = crowns_table()
    roofs = roofs_table()
    CROWNS_PATH.parent.mkdir(parents=True, exist_ok=True)
    CROWNS_PATH.write_text(json.dumps(crowns, separators=(",", ":")), encoding="utf-8")
    ROOFS_PATH.write_text(json.dumps(roofs, separators=(",", ":")), encoding="utf-8")
    c_pieces = sum(len(c["placements"]) + len(c["miniature_ground"]) for c in crowns["crowns"].values())
    r_pieces = sum(len(r["placements"]) for r in roofs["roofs"].values())
    print(f"wrote {CROWNS_PATH} ({len(crowns['crowns'])} crown, {c_pieces} pieces) and {ROOFS_PATH} ({len(roofs['roofs'])} roof, {r_pieces} pieces)")


if __name__ == "__main__":
    main()
