from __future__ import annotations

import gzip
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
if not __package__:
    sys.path.insert(0, str(ROOT))

from tools.house_lab import parts as P
from tools.house_lab.small_form import small_form

KIT = ROOT / "data" / "house_kit"
EDGES = ROOT / "data" / "world" / "edges.json.gz"
CELL = 16.0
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


def block_form(wide: float, deep: float, high: float) -> dict:
    x, z = wide / 2, deep / 2
    sides = (((x, 0, -z), (-x, 0, -z), (-x, high, -z), (x, high, -z), (0, 0, -1)), ((-x, 0, z), (x, 0, z), (x, high, z), (-x, high, z), (0, 0, 1)),
             ((x, 0, z), (x, 0, -z), (x, high, -z), (x, high, z), (1, 0, 0)), ((-x, 0, -z), (-x, 0, z), (-x, high, z), (-x, high, -z), (-1, 0, 0)))
    paints = sorted([list(MASS_WALL), list(MASS_ROOF)])
    wall, roof = paints.index(list(MASS_WALL)), paints.index(list(MASS_ROOF))
    faces = [[wall, *(round(v, 2) for corner in quad_facing([list(c) for c in side[:4]], side[4]) for v in corner)] for side in sides]
    top = quad_facing([[-x, high, -z], [x, high, -z], [x, high, z], [-x, high, z]], (0, 1, 0))
    faces.append([roof, *(round(v, 2) for corner in top for v in corner)])
    return {"paints": paints, "faces": faces, "panes": []}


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
