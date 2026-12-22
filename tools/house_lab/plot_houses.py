from __future__ import annotations

import argparse
import json
import sys
from dataclasses import replace
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
if not __package__:
    sys.path.insert(0, str(ROOT))

from bake.edges import plots
from bake.room_rules.side_records import plot_house
from tools.house_lab import bree, bree_crowns, plan
from tools.house_lab import parts as P

OUT = ROOT / plots.FOLDER


STEP = {"north": (0, 1), "south": (0, -1), "east": (1, 0), "west": (-1, 0)}


def wall_sides(cells: list) -> list[tuple[int, str]]:
    return [(at, side) for at, (x, y) in enumerate(cells) for side, (dx, dy) in STEP.items() if (x + dx, y + dy) not in cells]


def panes(plot: plots.Plot, fixture: plan.Fixture, at: int, side: str, count: int) -> list[plan.Opening]:
    if side in plot.closed.get(list(plot.cells)[at], ()):
        return []
    found = []
    for room in (room for room in fixture.rooms if room.key.endswith(f"-r{at}")):
        low = room.x0 if side in ("north", "south") else room.z0
        found += [bree._w(room.key, side, low + P.CELL * (2 * i + 1) / (2 * count), source=f"win:{room.key}-{side}-{i}") for i in range(count)]
    return found


def fixture_of(plot: plots.Plot) -> tuple[plan.Fixture, tuple[float, float]]:
    table = plot_house.table()
    dress, wall, kind = table["dresses"][plot.people], table["walls"][plot.wall], table["types"][plot.kind]
    roof, paint, accent, pattern, ridge = plot.look
    covering, pitch, ends = dress["roofs"][roof]
    cells = list(plot.cells)
    wide, deep = (max(cell[axis] for cell in cells) + 1 for axis in (0, 1))
    axis = plots.RIDGES[ridge] if wide == deep else "x" if wide > deep else "z"
    face = plan.Face(pattern="" if wall["infill"] in ("stone", "red_brick") else dress["patterns"][pattern], infill=wall["infill"], paint=wall["paints"][paint],
                     windows=kind["windows"] or "plain", accent=dress["accents"][accent])
    fixture, anchor = bree_crowns._multi_room_fixture(plot.name, cells, plot.storeys, axis, covering, pitch, face, ends, kind["chimney"])
    fixture = replace(fixture, openings=tuple(o for side in wall_sides(cells) for o in panes(plot, fixture, *side, kind["panes"])))
    return replace(fixture, old=plot.state != "kept"), anchor


def built(name: str) -> dict:
    plot = plots.Plot.read(name)
    fixture, anchor = fixture_of(plot)
    first = next(iter(plot.cells))
    members = ["%d.%d" % cell for cell in plot.cells]
    offsets = [(x - first[0], y - first[1]) for x, y in plot.cells]
    rows = {member: [x * plot.size[0], y * plot.size[1], *plot.size] for member, (x, y) in zip(members, offsets, strict=True)}
    ways = {member: {side: {"source": f"{member}:{side}", "at": [way.at if side in ("north", "south") else 0.0, 0.0 if side in ("north", "south") else way.at],
                            "width": way.width, "height": way.height} for side, way in found.items()}
            for member, found in zip(members, plot.cells.values(), strict=True)}
    for found in ways.values():
        for side, window in found.items():
            window["at"][side in ("north", "south")] = 8.0 if side in ("north", "east") else -8.0
    crown = bree_crowns._extract_crown(fixture, anchor, members, offsets, ways, rows, plot.around)
    bree_crowns.dressed(crown, offsets)
    crown["finish"]["lining"] = plot_house.table()["walls"][plot.wall]["lining"]
    return {"schema": "plot-house-1", **crown}


def text_of(name: str) -> str:
    return json.dumps(built(name), separators=(",", ":")) + "\n"


def main() -> None:
    ask = argparse.ArgumentParser()
    ask.add_argument("names", nargs="*", help="designs to build; none: every design that stands in the folder")
    ask.add_argument("--check", action="store_true", help="exit 1 where a stored design is not what its name builds")
    given = ask.parse_args()
    OUT.mkdir(parents=True, exist_ok=True)
    stale = []
    for name in given.names or sorted(p.stem for p in OUT.glob("*.json")):
        text, path = text_of(name), OUT / f"{name}.json"
        if given.check:
            stale += [name] if path.read_text(encoding="utf-8") != text else []
            continue
        path.write_text(text, encoding="utf-8")
        print(f"{name}: {len(text) // 1024} KB")
    if stale:
        sys.exit("not what their names build: " + ", ".join(stale))


if __name__ == "__main__":
    main()
