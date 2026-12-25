from __future__ import annotations

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
if not __package__:
    sys.path.insert(0, str(ROOT))

from bake.shared.grid import CELL_UNITS as CELL
from tools.house_lab.small_form import small_form

KIT = ROOT / "data" / "house_kit"
PLOTS = KIT / "plots"
SMALL_PLOTS = KIT / "small_plots.json"
SMALL_DESIGNS = KIT / "small_designs.json"


def rows_of(crown: dict) -> list[dict]:
    return crown.get("miniature_ground", []) + crown["placements"]


def rects_of(crown: dict) -> list[list[float]]:
    found = []
    wide, deep = crown["size"]
    for dx, dy in crown["offsets"]:
        x, z = dx * wide * CELL, -dy * deep * CELL
        found.append([round(x - wide * CELL / 2, 3), round(z - deep * CELL / 2, 3), round(x + wide * CELL / 2, 3), round(z + deep * CELL / 2, 3)])
    return found


def attach(crown: dict) -> dict:
    crown["small"] = small_form(rows_of(crown), rects_of(crown))
    return crown


def plot_designs() -> dict[str, dict]:
    return {path.stem: json.loads(path.read_text(encoding="utf-8")) for path in sorted(PLOTS.glob("*.json"))}


def small_plots() -> dict[str, dict]:
    return {name: small_form(rows_of(design), rects_of(design)) for name, design in plot_designs().items()}


def text_of(doc: dict) -> str:
    return json.dumps(doc, separators=(",", ":"))


def main() -> None:
    forms = small_plots()
    SMALL_PLOTS.write_text(text_of({"schema": "small-plots-1", "designs": forms}) + "\n", encoding="utf-8")
    SMALL_DESIGNS.write_text(text_of({"schema": "small-designs-1", "designs": sorted(name for name, form in forms.items() if form["faces"])}) + "\n", encoding="utf-8")
    print(f"small forms: {len(forms)} plot designs")


if __name__ == "__main__":
    main()
