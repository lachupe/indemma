from __future__ import annotations

import argparse
import math
from dataclasses import replace
from pathlib import Path

import numpy as np

from tools.house_lab import beorn_hall as hall
from tools.house_lab.beorn_farm import CELL, FOLDER, SPECS, SUFFIX, Yard, linear
from tools.house_lab.beorn_paint import painted_levels

ROOM = "mume:15896248"
ROOM_DEPTH = hall.HALL_SOUTH - hall.HALL_NORTH
NAMES = ("hearth", "pillar", "sleeping-platform")
PIECES = {name: "beorn_" + name.replace("-", "_") for name in NAMES}
KINDS = {"hearth": "hall_hearth", "pillar": "torch_pillar", "sleeping-platform": "sleeping_platform"}
PLATFORM_MID = hall.WING_IN - 0.35 - hall.PLATFORM_DEEP / 2


def selected_rows(name: str) -> tuple[list[dict], tuple[float, float, float]]:
    rows = hall.interior()
    if name == "hearth":
        x, z = hall.HEARTH["centre"]
        return [r for r in rows if r["key"].startswith("hearth/")], (x, 0.0, z)
    if name == "pillar":
        return [r for r in rows if r["key"] == "pillar/0/0" or r["key"].startswith("pillar/0/0/")], (hall.PILLARS_X[0], 0.0, hall.PILLARS_Z[0])
    return [r for r in rows if r["key"] == "platform/west" or r["key"].startswith("platform/west/")], (-PLATFORM_MID, 0.0, hall.HALL_MIDDLE)


def box(made: Yard, row: dict, origin: np.ndarray) -> None:
    middle = np.array(row["origin"]) - origin
    half = np.abs(np.array(row["size"])) / 2
    tone = row["colour"]
    key = row["key"]
    if not row["yaw"] and not row["pitch"] and not row.get("roll"):
        lo, hi = middle - half, middle + half
        if row["part"] == "hearth_stone":
            axis = 0 if row["size"][0] > row["size"][2] else 2
            count = max(1, round(2 * half[axis] / (0.50 if made.level == 0 else 0.82)))
            for i in range(count):
                a, b = lo.copy(), hi.copy()
                a[axis] = lo[axis] + (hi[axis] - lo[axis]) * i / count
                b[axis] = lo[axis] + (hi[axis] - lo[axis]) * (i + 1) / count
                made.slab(a, b, linear(tone, (0.84, 0.98, 0.91, 0.77)[i % 4]))
            return
        if key == "platform/west" and made.level < 2:
            count = 20 if made.level == 0 else 8
            for i in range(count):
                a, b = lo.copy(), hi.copy()
                a[2] = lo[2] + (hi[2] - lo[2]) * i / count
                b[2] = lo[2] + (hi[2] - lo[2]) * (i + 1) / count
                made.slab(a, b, linear(tone, (0.90, 1.0, 0.79, 0.95)[i % 4]))
            return
        made.slab(lo, hi, linear(tone))
        return
    bottom = [middle + hall.turned((x * half[0], -half[1], z * half[2]), row["pitch"], row["yaw"], row.get("roll", 0.0)) for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    top = [middle + hall.turned((x * half[0], half[1], z * half[2]), row["pitch"], row["yaw"], row.get("roll", 0.0)) for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    made.prism(bottom, top, linear(tone))


def crest_of(made: Yard, key: str) -> float:
    if made.level != 1 or not key.startswith("hearth/log/"):
        return 1.0
    return max(math.sin(math.tau * k / made.look.sides) for k in range(made.look.sides))


def build(name: str, level: int) -> Yard:
    made = Yard(replace(SPECS["shed"], name="beorn-" + name), level)
    rows, at = selected_rows(name)
    origin = np.array(at)
    for row in rows:
        if row["key"].endswith("/stub") and level > 0:
            continue
        if row["shape"] == "anchor":
            middle = np.array(row["origin"]) - origin
            along = np.array(hall.turned((row["size"][0] / 2, 0.0, 0.0), row["pitch"], row["yaw"], row.get("roll", 0.0)))
            thick = row["size"][1] / crest_of(made, row["key"])
            made.trunk(middle - along, middle + along, thick, row["key"], row["colour"])
        else:
            box(made, row, origin)
    return made


def flame_of(name: str) -> dict:
    rows, origin = selected_rows(name)
    if name == "pillar":
        torch = next(row for row in rows if row["part"] == "torch")
        x, y, z = np.array(torch["origin"]) - np.array(origin)
        point = (x, y + torch["size"][1] / 2, z)
        return {"kind": "torch", "point": [round(float(v), 4) for v in point], "size": [0.20, 0.42]}
    if name == "hearth":
        return {"kind": "hearth", "point": [0.0, round(max(r["origin"][1] + r["size"][1] / 2 for r in rows if r["shape"] == "anchor"), 4), 0.0], "size": [1.40, 0.95]}
    return {}


def hand_rows() -> list[dict]:
    def line(name: str, at: tuple[float, float], facing: float, words: str) -> dict:
        low, high = build(name, 0).bounds()
        return {"prop": KINDS[name], "pieces": [PIECES[name]], "anchor": "floor",
                "at": [round(at[0], 4), round((hall.HALL_MIDDLE - at[1]) * CELL / ROOM_DEPTH, 4)],
                "facing": facing, "height": round(float(high[1] - low[1]), 4), "tint": "none",
                "evidence": 'by hand: FEAT.633 (Beorn\u2019s hall study, 2026-12-25); the words: "' + words + '"'}
    rows = [line("hearth", hall.HEARTH["centre"], 180.0, "it remains lit throughout the whole year")]
    rows.extend(line("pillar", (x, z), 180.0 if z < hall.HALL_MIDDLE else 0.0, "Two rows of thick pillars, with what appear to be brackets for torches") for z in hall.PILLARS_Z for x in hall.PILLARS_X)
    rows.extend(line("sleeping-platform", (x, hall.HALL_MIDDLE), bearing, "Slightly raised platforms run along both side walls") for x, bearing in ((-PLATFORM_MID, 180.0), (PLATFORM_MID, 0.0)))
    return rows


def main() -> None:
    parser = argparse.ArgumentParser(description="Model the furniture in Beorn's hall from its interior plan")
    parser.add_argument("--out", default=str(FOLDER))
    out = Path(parser.parse_args().out)
    out.mkdir(parents=True, exist_ok=True)
    for name in NAMES:
        for level, data in enumerate(painted_levels([build(name, level).shape for level in range(3)])):
            (out / f"beorn-{name}{SUFFIX[level]}.glb").write_bytes(data)


if __name__ == "__main__":
    main()
