from __future__ import annotations

import argparse
import collections
import dataclasses
import gzip
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path[:0] = [str(ROOT), str(ROOT / "tools")]

from bake.edges import plots, plots_beside  # noqa: E402
from bake.shared import keys, map_seed, paths  # noqa: E402
from bake.shared.grid import LEVEL_HEIGHT  # noqa: E402
from tools.house_lab import block_roof as B  # noqa: E402
from tools.house_lab.past_walls import NEAR, Higher, enters, higher_rooms, level_of  # noqa: E402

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
        for room, count in many.items():
            if count == 1:
                out[str(room)] = {"look": str(roof.get("elven_roof", "")), "house": str(key), "capped": bool(capped.get(room, False))}
    return out


def middle(row: list) -> tuple[float, float]:
    return round(row[0] + row[2] / 2.0, 3), round(row[1] + row[3] / 2.0, 3)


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
    out = set()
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


def past_floors(cover: B.Cover, side: str, profile: B.Profile, higher: tuple[Higher, ...]) -> set[str]:
    cell, gable = cover.cell, side in cover.gables
    span = min(cell.reach("east"), cell.reach("north"))
    lip = profile.height(span + profile.eave, span) - profile.thick
    out: set[str] = set()
    for room in higher:
        close, far = room.along(side)
        near = max(close, cell.reach(side))
        if near >= min(cell.reach(side) + (profile.verge if gable else profile.eave), far) - NEAR:
            continue
        for half in B.ACROSS["z" if side in ("north", "south") else "x"]:
            (low, high), reach = room.along(half), cell.reach(half)
            if low + high < 0.0 or not enters(room, lip, profile.height(max(low, 0.0) if gable else near, span), profile.wall_top):
                continue
            if low < reach - NEAR:
                out.add(side)
            elif not gable and half in cover.over and low < reach + (profile.verge if half in cover.gables else profile.eave) - NEAR:
                out.add(half)
    return out


def clear_of_floors(rows: dict, cover: B.Cover, profile: B.Profile) -> B.Cover:
    higher = higher_rooms(rows, cover.cell.key, [cover.cell.key], profile.wall_top)
    met = {side: past_floors(cover, side, profile, higher) for side in cover.over}
    over = tuple(side for side in cover.over if side not in met[side])
    cut = {(side, half) for side in over for half in met[side]}
    cut |= {(half, side) for side, half in cut if half in over and half not in cover.gables}
    return dataclasses.replace(cover, over=over, short=tuple(sorted(cut)))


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


def roofs_in(world, frame: str, rows: dict, looks: dict, name: str = "") -> dict[str, dict]:
    held = {room: said for room, said in roofed_rooms(world, rows).items() if rows.get(room) and rows[room][8] == "roofed" and float(rows[room][6]) == 1.0}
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


def lies_under(low: list, top: list) -> bool:
    inside = all(top[i] - plots_beside.SEAM <= low[i] and low[i] + low[i + 2] <= top[i] + top[i + 2] + plots_beside.SEAM for i in (0, 1))
    return inside and float(low[6]) == 1.0 and plots_beside.floor_of(top) - plots_beside.floor_of(low) > LEVEL_HEIGHT / 2


def columns_of(clusters: list[list[str]], roofs: dict[str, dict], frames: dict[str, dict]) -> dict[str, str]:
    under = {}
    for rooms in clusters:
        for top in (room for room in rooms if room in roofs):
            rows = frames[roofs[top]["frame"]]["rooms"]
            under.update({room: top for room in rooms if room not in roofs and rows.get(room) and lies_under(rows[room], rows[top])})
    return under


def houses_of(roofs: dict[str, dict], under: dict[str, str], ways: list[dict]) -> list[list[str]]:
    held = {room: {room} for room in [*roofs, *under]}
    frame = {room: roofs[under.get(room, room)]["frame"] for room in held}
    joined = [*((room, roof["block"]) for room, roof in roofs.items()), *under.items()]
    for faces in (list(way["faces"].values()) for way in ways):
        rooms = [str(face["room"]) for face in faces]
        if len(rooms) == 2 and all(room in held for room in rooms) and frame[rooms[0]] == frame[rooms[1]] \
                and any(face.get("exit") for face in faces) and not plots_beside.concealed(faces):
            joined.append((rooms[0], rooms[1]))
    for one, other in joined:
        if held[one] is not held[other]:
            held[one] |= held[other]
            for room in held[other]:
                held[room] = held[one]
    return [sorted(house, key=int) for house in {id(house): house for house in held.values()}.values()]


def painted_on(rows: dict, house: list[str], key: str) -> tuple[str, str] | tuple[()]:
    floors, left = {room: plots_beside.floor_of(row) for room, row in rows.items() if row}, list(house)
    while left:
        lowest = min(floors[room] for room in left)
        storey = [room for room in left if floors[room] - lowest < LEVEL_HEIGHT / 2]
        left = [room for room in left if room not in storey]
        beside = {room: rows[room] for room, floor in floors.items() if room in storey or (room not in house and (rows[room][8] != "open" or abs(floor - lowest) < LEVEL_HEIGHT / 2))}
        wall = plots.painted_wall(key, plots_beside.open_walls(beside, storey))
        if wall:
            return wall
    return ()


def shut_houses(roofs: dict[str, dict], under: dict[str, str], frames: dict[str, dict], ways: list[dict], stable: dict[str, str]) -> dict[str, dict]:
    out = {}
    for house in houses_of(roofs, under, ways):
        roof = roofs[under.get(house[0], house[0])]
        wall = painted_on(frames[roof["frame"]]["rooms"], house, stable[house[0]]) if plots.shut(ways, house) else ()
        if wall:
            out.update({room: {"family": roof["family"], "rooms": house, **({"painted": wall[1]} if room == wall[0] else {})} for room in house})
    return out


def stable_keys() -> dict[str, str]:
    return {str(room.id): keys.room_key(room.id, room.server) for room in map_seed.read_cached(paths.map_path()).rooms}


def build(name: str = "", world=None) -> dict:
    if world is None:
        import house_drawers
        world = house_drawers.Baked()
    looks = read(LOOKS_PATH)
    edges = read(ROOT / "data" / "world" / "edges.json.gz")
    frames, ways = edges["frames"], list(edges["sides"]["rows"].values())
    roofs: dict[str, dict] = {}
    for frame in looks["places"]:
        roofs.update(roofs_in(world, frame, frames[frame]["rooms"], looks, name))
    under = columns_of([list(map(str, cluster["rooms"])) for cluster in world.clusters.values()], roofs, frames)
    return {"schema": "house-kit-roofs-1", "roofs": roofs, "houses": shut_houses(roofs, under, frames, ways, stable_keys())}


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
