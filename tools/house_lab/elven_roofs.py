from __future__ import annotations

import collections
import gzip
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path[:0] = [str(ROOT), str(ROOT / "tools")]

from tools.house_lab import block_roof as B  # noqa: E402

LOOKS_PATH = ROOT / "data" / "house_kit" / "elven_looks.json"
OUT_PATH = ROOT / "data" / "house_kit" / "elven_roofs.json"
WORDS_PATH = ROOT / "data" / "vocab" / "room_words.json"
PEOPLE = ("elven", "silvan")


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


def roofed_rooms(world, rows: dict) -> dict[str, str]:
    open_kind = words("map_roof.PAVILION_NAMES")
    out = {}
    for key, cluster in world.clusters.items():
        roof = cluster["roof"]
        if key not in rows or str(roof["culture_around"]) not in PEOPLE or (roof.get("house") or {}).get("model") or roof.get("domes") or roof.get("smial"):
            continue
        if any(open_kind.search(world.words(room)[0]) for room in cluster["rooms"]):
            continue
        many = collections.Counter(cluster["rooms"])
        out.update({str(room): str(roof.get("elven_roof", "")) for room, count in many.items() if count == 1})
    return out


def touching(one: list, other: list) -> str:
    gap = [other[i] - one[i] for i in (0, 1)]
    reach = [(one[2 + i] + other[2 + i]) / 2 for i in (0, 1)]
    share = [abs(gap[i]) / reach[i] for i in (0, 1)]
    i = 0 if share[0] > share[1] else 1
    if share[i] < 0.3 or share[i] > 1.01 or share[1 - i] > 0.98:
        return ""
    more, less = (("east", "west"), ("north", "south"))[i]
    return more if gap[i] > 0 else less


def stops(rows: dict, stands: dict, held: set[str], cells: list[B.Cell]) -> set[tuple[str, str]]:
    out = set()
    for cell in cells:
        for other, row in rows.items():
            side = touching(rows[cell.key], row) if other != cell.key and row[4] == rows[cell.key][4] and float(row[5]) > float(rows[cell.key][5]) - 0.01 else ""
            if side and (other in held or stands.get(other, False)):
                out.add((cell.key, side))
    return out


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


def roofs_in(world, rows: dict, looks: dict) -> dict[str, dict]:
    held = roofed_rooms(world, rows)
    levels = collections.defaultdict(list)
    for room in sorted(held, key=int):
        row = rows.get(room)
        if row and row[8] == "roofed" and float(row[6]) == 1.0:
            levels[(row[4], round(float(row[5]), 3), held[room])].append(B.Cell(room, row[0], row[1], row[2], row[3]))
    stands = {room: bool(world.rooms[room].get("stops_eave")) for room in rows if room in world.rooms}
    out: dict[str, dict] = {}
    below: dict[tuple[float, float], str] = {}
    for (_, lift, look), cells in sorted(levels.items()):
        own = {cell.key: below[(cell.x, cell.y)] for cell in cells if lift and (cell.x, cell.y) in below}
        covers = B.covers(cells, stops(rows, stands, {c.key for c in cells}, cells), own)
        inner = B.inner_corners(covers)
        profile, finish = B.Profile(**looks["profile"]), {**looks["looks"][look], **{key: looks[key] for key in ("root", "sizes", "seat")}}
        blocks = blocks_of(covers)
        for cover in covers:
            cell = cover.cell
            if not lift:
                below[(cell.x, cell.y)] = "x" if {"east", "west"} & (set(cover.ridge) | set(cover.gables)) else "z"
            beside = {side: next(c.key for c in cells if (c.x, c.y) == B.beside(cell, side)) for side in cover.ridge}
            out[cell.key] = {"family": "elven", "block": blocks[cell.key], "size": [cell.wide, cell.deep], "beside": beside, "wall_top": profile.wall_top,
                             "placements": B.rows_of(cover, profile, finish, inner[cell.key])}
    return out


def build() -> dict:
    import house_drawers
    looks = read(LOOKS_PATH)
    world = house_drawers.Baked()
    frames = read(ROOT / "data" / "world" / "edges.json.gz")["frames"]
    roofs: dict[str, dict] = {}
    for frame in looks["places"]:
        roofs.update(roofs_in(world, frames[frame]["rooms"], looks))
    return {"schema": "house-kit-roofs-1", "roofs": roofs}


def main() -> None:
    doc = build()
    OUT_PATH.write_text(json.dumps(doc, separators=(",", ":")), encoding="utf-8")
    print(f"wrote {OUT_PATH.name}: {len(doc['roofs'])} roofs, {sum(len(r['placements']) for r in doc['roofs'].values())} rows")


if __name__ == "__main__":
    main()
