from __future__ import annotations

import argparse
import collections
import dataclasses
import gzip
import json
import math
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path[:0] = [str(ROOT), str(ROOT / "tools")]

from bake.shared.grid import CELL_UNITS, LEVEL_HEIGHT  # noqa: E402
from tools.house_lab import block_roof as B  # noqa: E402

LOOKS_PATH = ROOT / "data" / "house_kit" / "elven_looks.json"
OUT_PATH = ROOT / "data" / "house_kit" / "elven_roofs.json"
WORDS_PATH = ROOT / "data" / "vocab" / "room_words.json"
PEOPLE = ("elven", "silvan")
EAVE_SIDES = ("west", "north", "east", "south")
NEAR = 0.01
EDGE = 0.01


def read(path: Path):
    with (gzip.open(path, "rt", encoding="utf-8") if path.suffix == ".gz" else open(path, encoding="utf-8")) as handle:
        return json.load(handle)


def words(name: str) -> re.Pattern:
    def held(node):
        if isinstance(node, dict):
            for key, value in node.items():
                found = value if key == name else held(value)
                if found:
                    return found
        return None

    return re.compile(held(read(WORDS_PATH)))


def roofed_rooms(world, rows: dict) -> dict[str, dict]:
    open_kind = words("map_roof.PAVILION_NAMES")
    out = {}
    for key, cluster in world.clusters.items():
        roof = cluster["roof"]
        if key not in rows or str(roof["culture_around"]) not in PEOPLE or (roof.get("house") or {}).get("model") or roof.get("domes") or roof.get("smial"):
            continue
        if any(open_kind.search(world.words(room)[0]) for room in cluster["rooms"]):
            continue
        many, capped = collections.Counter(cluster["rooms"]), dict(zip(cluster["rooms"], cluster["capped"], strict=True))
        eaves = dict(zip(cluster["rooms"], cluster["eaves"], strict=True))
        for room, count in many.items():
            if count == 1:
                out[str(room)] = {"look": str(roof.get("elven_roof", "")), "house": str(key), "capped": bool(capped.get(room, False)),
                                  "shut": [side for side, free in zip(EAVE_SIDES, eaves[room], strict=True) if not free]}
    return out


def middle(row: list) -> tuple[float, float]:
    return round(row[0] + row[2] / 2.0, 3), round(row[1] + row[3] / 2.0, 3)


def level_of(row: list) -> float:
    return round(float(row[4]) * LEVEL_HEIGHT + float(row[5]), 3)


def touching(one: list, other: list) -> str:
    gap = [b - a for a, b in zip(middle(one), middle(other), strict=True)]
    reach = [(one[2 + i] + other[2 + i]) / 2 for i in (0, 1)]
    share = [abs(gap[i]) / reach[i] for i in (0, 1)]
    i = 0 if share[0] > share[1] else 1
    if share[i] < 0.3 or share[i] > 1.01 or share[1 - i] > 0.98:
        return ""
    more, less = (("east", "west"), ("north", "south"))[i]
    return more if gap[i] > 0 else less


def stops(rows: dict, stands: dict, held: dict[str, dict], cells: list[B.Cell]) -> set[tuple[str, str]]:
    out = {(cell.key, side) for cell in cells for side in held[cell.key]["shut"]}
    for cell in cells:
        for other, row in rows.items():
            side = touching(rows[cell.key], row) if other != cell.key and row[4] == rows[cell.key][4] and float(row[5]) > float(rows[cell.key][5]) - 0.01 else ""
            if side and (other in held or stands.get(other, False)):
                out.add((cell.key, side))
    return out


def risen(rows: dict, under: dict[str, B.Cover], cells: list[B.Cell], profile: B.Profile) -> set[tuple[str, str]]:
    out = set()
    for cell in cells:
        for other, cover in under.items():
            rise = level_of(rows[cell.key]) - level_of(rows[other])
            top = profile.height(0.0, min(cover.cell.reach("east"), cover.cell.reach("north")))
            side = touching(rows[cell.key], rows[other]) if 0.01 < rise < top - profile.wall_top else ""
            if side and B.FACING[side] in cover.ridge + cover.gables:
                out.add((cell.key, side))
    return out


def eave_under(rows: dict, cover: B.Cover, fall: str, profile: B.Profile) -> set[str]:
    cell, own = cover.cell, rows[cover.cell.key]
    out: set[str] = set()
    for row in rows.values():
        rise = level_of(row) - level_of(own) if row else 0.0
        if rise <= profile.wall_top:
            continue
        above = roof_cell("", row)
        gap = {side: ((above.x - cell.x) * dx - (above.y - cell.y) * dz) * B.CELL_UNITS for side, (dx, dz) in B.SIDES.items()}
        near = max(gap[fall] - above.reach(fall), cell.reach(fall))
        if near >= min(cell.reach(fall) + profile.eave, gap[fall] + above.reach(fall)) - NEAR:
            continue
        if profile.height(near, min(cell.reach("east"), cell.reach("north"))) <= rise:
            continue
        for half in B.ACROSS["z" if fall in ("north", "south") else "x"]:
            low, reach = gap[half] - above.reach(half), cell.reach(half)
            if gap[half] >= 0.0 and low < reach - NEAR:
                out.add(fall)
            elif gap[half] > 0.0 and half in cover.over and low < reach + (profile.verge if half in cover.gables else profile.eave) - NEAR:
                out |= {half} if half in cover.gables else {fall} & {"north", "south"}
    return out


def clear_of_floors(rows: dict, cover: B.Cover, profile: B.Profile) -> B.Cover:
    met = {fall: eave_under(rows, cover, fall, profile) for fall in cover.over if fall not in cover.gables}
    return dataclasses.replace(cover, over=tuple(side for side in cover.over if side not in met.get(side, ())),
                               short=tuple((fall, half) for fall, found in met.items() if fall not in found for half in sorted(found)))


def blocks_of(covers: list[B.Cover]) -> dict[str, str]:
    at = {(c.cell.x, c.cell.y): c for c in covers if c.cell.whole}
    out: dict[str, str] = {}
    for cover in covers:
        queue = [cover] if cover.cell.key not in out else []
        while queue:
            one = queue.pop()
            if one.cell.key not in out:
                out[one.cell.key] = cover.cell.key
                queue += [at[B.beside(one.cell, side)] for side in one.ridge]
    return out


def shape_of(looks: dict, name: str = "") -> dict:
    return looks["shapes"][name or looks["shape"]]


def finish_of(looks: dict, shape: dict, look: str) -> dict:
    return {**looks["looks"][look], **{key: value for key, value in shape.items() if key != "profile"}}


def roof_cell(room: str, row: list) -> B.Cell:
    return B.Cell(room, *middle(row), row[2], row[3])


def tiles_over(roof: dict, row: list, other: list) -> float:
    (x, y), (ox, oy) = middle(row), middle(other)
    across, down = (ox - x) * CELL_UNITS, (y - oy) * CELL_UNITS
    top = -math.inf
    for piece in roof["placements"]:
        if piece["part"] != "roof_plane":
            continue
        (px, py, pz), (wide, high, deep) = piece["origin"], piece["size"]
        if abs(px - across) < (wide + other[2] * CELL_UNITS) / 2 - EDGE and abs(pz - down) < (deep + other[3] * CELL_UNITS) / 2 - EDGE:
            top = max(top, py + high / 2)
    return top


def through_floors(roofs: dict[str, dict], rows: dict, thick: float) -> dict[str, dict[str, float]]:
    out: dict[str, dict[str, float]] = {}
    for room, roof in roofs.items():
        for other, row in rows.items():
            rise = level_of(row) - level_of(rows[room])
            over = tiles_over(roof, rows[room], row) - rise if other != room and rise > EDGE else 0.0
            if over > thick:
                out.setdefault(room, {})[other] = round(over, 2)
    return out


def roofs_in(world, frame: str, rows: dict, looks: dict, name: str = "") -> dict[str, dict]:
    held = {room: said for room, said in roofed_rooms(world, rows).items() if rows.get(room) and rows[room][8] == "roofed" and float(rows[room][6]) == 1.0}
    thick = shape_of(looks, name)["profile"]["thick"]
    while True:
        roofs = laid_roofs(world, frame, rows, looks, held, name)
        pierced = {held[room]["house"] for room in through_floors(roofs, rows, thick)}
        if not pierced:
            return roofs
        held = {room: said for room, said in held.items() if said["house"] not in pierced}


def laid_roofs(world, frame: str, rows: dict, looks: dict, held: dict[str, dict], name: str = "") -> dict[str, dict]:
    levels = collections.defaultdict(list)
    for room in sorted(held, key=int):
        levels[(level_of(rows[room]), held[room]["look"])].append(roof_cell(room, rows[room]))
    stands = {room: bool(world.rooms[room].get("stops_eave")) for room in rows if room in world.rooms}
    shape, houses = shape_of(looks, name), {room: said["house"] for room, said in held.items()}
    profile = B.Profile(**shape["profile"])
    out: dict[str, dict] = {}
    lines: dict[tuple[float, float], str] = {}
    under: dict[str, B.Cover] = {}
    for (_, look), whole in sorted(levels.items()):
        axes = B.lines_of(whole, {cell.key: lines[(cell.x, cell.y)] for cell in whole if (cell.x, cell.y) in lines})
        lines.update({(cell.x, cell.y): axes[cell.key] for cell in whole if cell.key in axes})
        cells = [cell for cell in whole if not held[cell.key]["capped"]]
        met = risen(rows, under, cells, profile)
        covers = B.covers(cells, stops(rows, stands, held, cells) | met, axes, houses, met)
        covers = B.covers(cells, stops(rows, stands, held, cells) | {(c.cell.key, side) for c in covers for side in c.met if side not in c.gables}, axes, houses, met)
        covers = [clear_of_floors(rows, cover, profile) for cover in covers]
        inner, blocks = B.inner_corners(covers), blocks_of(covers)
        finish = finish_of(looks, shape, look)
        for cover in covers:
            cell = cover.cell
            under[cell.key] = cover
            beside = {side: next(c.key for c in cells if (c.x, c.y) == B.beside(cell, side)) for side in cover.ridge + cover.gutters}
            out[cell.key] = {"family": "elven", "block": blocks[cell.key], "frame": frame, "size": [cell.wide, cell.deep], "beside": beside, "wall_top": profile.wall_top, "wall_head": finish["gable"],
                             "placements": B.rows_of(cover, profile, finish, inner[cell.key])}
    return out


def build(name: str = "", world=None) -> dict:
    if world is None:
        import house_drawers
        world = house_drawers.Baked()
    looks = read(LOOKS_PATH)
    frames = read(ROOT / "data" / "world" / "edges.json.gz")["frames"]
    roofs: dict[str, dict] = {}
    for frame in looks["places"]:
        roofs.update(roofs_in(world, frame, frames[frame]["rooms"], looks, name))
    return {"schema": "house-kit-roofs-1", "roofs": roofs}


def main() -> None:
    parser = argparse.ArgumentParser(description="Plans the elven roofs of the baked map (docs/current/house-parts.md)")
    parser.add_argument("--shape", default="", help="a named shape of elven_looks.json; the one its `shape` names otherwise")
    parser.add_argument("--out", type=Path, default=OUT_PATH)
    args = parser.parse_args()
    doc = build(args.shape)
    args.out.write_text(json.dumps(doc, separators=(",", ":")), encoding="utf-8")
    print(f"wrote {args.out.name}: {len(doc['roofs'])} roofs, {sum(len(r['placements']) for r in doc['roofs'].values())} rows")


if __name__ == "__main__":
    main()
