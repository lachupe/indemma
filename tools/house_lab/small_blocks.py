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
FORNOST = "space:fornost-erain"
FORNOST_FILE = KIT / "fornost_crowns.json"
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


def attach(crown: dict, lift: float = 0.0) -> dict:
    crown["small"] = small_form(rows_of(crown, lift))
    return crown


def fornost_crowns(frame_rows: dict[str, list]) -> dict:
    doc = json.loads(FORNOST_FILE.read_text(encoding="utf-8"))
    doc = {"schema": doc["schema"], "space": FORNOST, **{key: value for key, value in doc.items() if key not in ("schema", "space")}}
    for crown in doc["crowns"].values():
        crown["offsets"] = offsets_of(crown["rooms"], frame_rows)
        attach(crown, float(P.LEVEL))
    return doc


def plot_designs() -> dict[Path, dict]:
    return {path: json.loads(path.read_text(encoding="utf-8")) for path in sorted(PLOTS.glob("*.json"))}


def text_of(doc: dict) -> str:
    return json.dumps(doc, separators=(",", ":"))


def main() -> None:
    with gzip.open(EDGES, "rt", encoding="utf-8") as handle:
        frame_rows = json.load(handle)["frames"][FORNOST]["rooms"]
    FORNOST_FILE.write_text(text_of(fornost_crowns(frame_rows)), encoding="utf-8")
    kept = 0
    for path, design in plot_designs().items():
        attach(design)
        path.write_text(text_of(design) + "\n", encoding="utf-8")
        kept += 1
    print(f"small forms: {len(json.loads(FORNOST_FILE.read_text(encoding='utf-8'))['crowns'])} Fornost crowns, {kept} plot designs")


if __name__ == "__main__":
    main()
