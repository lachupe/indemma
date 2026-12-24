from __future__ import annotations

import gzip
import json
import math
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
if not __package__:
    sys.path.insert(0, str(ROOT))

from bake.shared.grid import CELL_UNITS as CELL
from tools.house_lab import parts as P
from tools.house_lab.small_form import small_form

KIT = ROOT / "data" / "house_kit"
EDGES = ROOT / "data" / "world" / "edges.json.gz"
FORNOST = "space:fornost-erain"
FORNOST_FILE = KIT / "fornost_crowns.json"
BREE_FILE = KIT / "bree_crowns.json"
MASSING_FILE = KIT / "small_massing.json"
MASS_WALL = ("stone", "")
MASS_ROOF = ("slate", "")
PLOTS = KIT / "plots"


def rows_of(crown: dict, lift: float = 0.0) -> list[dict]:
    rows = crown.get("miniature_ground", []) + crown["placements"]
    if not lift:
        return rows
    return [dict(row, origin=[row["origin"][0], round(row["origin"][1] + lift, 4), row["origin"][2]]) for row in rows]


def centre(row: list) -> tuple[float, float]:
    return row[0] + row[2] / 2, row[1] + row[3] / 2


def offsets_of(rooms: list[str], frame_rows: dict[str, list]) -> list[list[float]]:
    here = centre(frame_rows[rooms[0]])
    return [[round(centre(frame_rows[room])[0] - here[0], 4), round(centre(frame_rows[room])[1] - here[1], 4)] for room in rooms]


def rects_of(crown: dict, frame_rows: dict[str, list] | None = None) -> list[list[float]]:
    found = []
    for at, (dx, dy) in enumerate(crown["offsets"]):
        wide, deep = (frame_rows[crown["rooms"][at]][2:4] if frame_rows else crown["size"])
        x, z = dx * (1.0 if frame_rows else wide) * CELL, -dy * (1.0 if frame_rows else deep) * CELL
        found.append([round(x - wide * CELL / 2, 3), round(z - deep * CELL / 2, 3), round(x + wide * CELL / 2, 3), round(z + deep * CELL / 2, 3)])
    return found


def attach(crown: dict, lift: float = 0.0, frame_rows: dict[str, list] | None = None) -> dict:
    crown["small"] = small_form(rows_of(crown, lift), rects_of(crown, frame_rows))
    return crown


def fornost_crowns(frame_rows: dict[str, list]) -> dict:
    doc = json.loads(FORNOST_FILE.read_text(encoding="utf-8"))
    doc = {"schema": doc["schema"], "space": FORNOST, **{key: value for key, value in doc.items() if key not in ("schema", "space")}}
    for crown in doc["crowns"].values():
        crown["offsets"] = offsets_of(crown["rooms"], frame_rows)
        attach(crown, float(P.LEVEL), frame_rows)
    return doc


def quad_facing(corners: list[list[float]], outward: tuple[float, float, float]) -> list[list[float]]:
    a, b, c = corners[0], corners[1], corners[2]
    u, v = [b[i] - a[i] for i in range(3)], [c[i] - a[i] for i in range(3)]
    normal = (u[1] * v[2] - u[2] * v[1], u[2] * v[0] - u[0] * v[2], u[0] * v[1] - u[1] * v[0])
    return corners if sum(n * o for n, o in zip(normal, outward, strict=True)) > 0 else corners[::-1]


EAVE = 0.6
RISE = 0.6
WINDOW = (1.2, 1.9)
WINDOW_PITCH = 6.0


def block_form(wide: float, deep: float, high: float) -> dict:
    along_z = deep >= wide
    short, long = (wide, deep) if along_z else (deep, wide)
    u, v = short / 2, long / 2
    top = high + u * RISE

    def at(a: float, y: float, b: float) -> list[float]:
        return [a, y, b] if along_z else [b, y, a]

    sides = ((((u, 0, -v), (-u, 0, -v), (-u, high, -v), (u, high, -v)), (0, 0, -1)), (((-u, 0, v), (u, 0, v), (u, high, v), (-u, high, v)), (0, 0, 1)),
             (((u, 0, v), (u, 0, -v), (u, high, -v), (u, high, v)), (1, 0, 0)), (((-u, 0, -v), (-u, 0, v), (-u, high, v), (-u, high, -v)), (-1, 0, 0)))
    paints = sorted([list(MASS_WALL), list(MASS_ROOF)])
    wall, roof = paints.index(list(MASS_WALL)), paints.index(list(MASS_ROOF))
    faces = []
    for corners, out in sides:
        cs = [at(a, y, b) for a, y, b in corners]
        faces.append([wall, *(round(c, 2) for corner in quad_facing(cs, way_out(out, along_z)) for c in corner)])
    for end in (-v, v):
        tri = [at(-u, high, end), at(u, high, end), at(0, top, end)]
        faces.append([wall, *(round(c, 2) for corner in quad_facing(tri, way_out((0, 0, 1 if end > 0 else -1), along_z)) for c in corner)])
    for side in (-1, 1):
        plane = [at(side * (u + EAVE), high - EAVE * RISE, -v - EAVE), at(side * (u + EAVE), high - EAVE * RISE, v + EAVE), at(0, top, v + EAVE), at(0, top, -v - EAVE)]
        faces.append([roof, *(round(c, 2) for corner in quad_facing(plane, way_out((side * RISE, 1, 0), along_z)) for c in corner)])
    panes = []
    for side in (-1, 1):
        count = max(1, round(long / WINDOW_PITCH / 2))
        for n in range(count):
            along = -v + long * (n + 0.5) / count
            yaw = (90.0 if side > 0 else 270.0) if along_z else (0.0 if side > 0 else 180.0)
            panes.append(window(at(side * u, 0.0, along), yaw, high))
    return {"paints": paints, "faces": faces, "panes": panes}


def way_out(vector: tuple[float, float, float], along_z: bool) -> tuple[float, float, float]:
    return vector if along_z else (vector[2], vector[1], vector[0])


def window(base: list[float], yaw: float, high: float) -> list[float]:
    a = math.radians(yaw)
    ax, n = (math.cos(a), -math.sin(a)), (math.sin(a), math.cos(a))
    return [round(base[0] - ax[0] * WINDOW[0] / 2 + n[0] * 0.05, 2), round(high * 0.45, 2), round(base[2] - ax[1] * WINDOW[0] / 2 + n[1] * 0.05, 2),
            WINDOW[0], WINDOW[1], yaw]


def massing(frame_rows: dict[str, list], owned: set[str]) -> dict[str, dict]:
    found = {}
    for room, row in frame_rows.items():
        if room in owned or row[8] != "roofed" or row[4] != 0 or min(row[2:4]) >= 1.0:
            continue
        above = [other[4] for other in frame_rows.values() if other[4] > 0 and other[0] < row[0] + row[2] and other[0] + other[2] > row[0]
                 and other[1] < row[1] + row[3] and other[1] + other[3] > row[1]]
        storeys = 1 + (max(above) if above else 0)
        found[room] = {"rooms": [room], "offsets": [[0.0, 0.0]], "small": block_form(row[2] * CELL - 0.6, row[3] * CELL - 0.6, storeys * float(P.STOREY))}
    return found


def plot_designs() -> dict[Path, dict]:
    return {path: json.loads(path.read_text(encoding="utf-8")) for path in sorted(PLOTS.glob("*.json"))}


def text_of(doc: dict) -> str:
    return json.dumps(doc, separators=(",", ":"))


def main() -> None:
    with gzip.open(EDGES, "rt", encoding="utf-8") as handle:
        table = json.load(handle)
    frame_rows = table["frames"][FORNOST]["rooms"]
    FORNOST_FILE.write_text(text_of(fornost_crowns(frame_rows)), encoding="utf-8")
    bree = json.loads(BREE_FILE.read_text(encoding="utf-8"))
    for crown in bree["crowns"].values():
        attach(crown)
    BREE_FILE.write_text(text_of(bree), encoding="utf-8")
    plotted = {room for plot in table["plots"] for room in plot["rooms"]}
    owned = {room for crown in json.loads(FORNOST_FILE.read_text(encoding="utf-8"))["crowns"].values() for room in crown["rooms"]} | plotted
    MASSING_FILE.write_text(text_of({"schema": "small-massing-1", "spaces": {FORNOST: massing(frame_rows, owned)}}) + "\n", encoding="utf-8")
    kept = 0
    for path, design in plot_designs().items():
        attach(design)
        path.write_text(text_of(design) + "\n", encoding="utf-8")
        kept += 1
    print(f"small forms: {len(json.loads(FORNOST_FILE.read_text(encoding='utf-8'))['crowns'])} Fornost crowns, {kept} plot designs")


if __name__ == "__main__":
    main()
