from __future__ import annotations

import argparse
import collections
import dataclasses
import functools
import gzip
import itertools
import json
import re
import sys
from collections.abc import Callable
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path[:0] = [str(ROOT), str(ROOT / "tools")]

from bake.edges import plots, plots_beside  # noqa: E402
from bake.room_rules.side_records import plot_house  # noqa: E402
from bake.shared import keys, map_seed, paths  # noqa: E402
from bake.shared.grid import LEVEL_HEIGHT  # noqa: E402
from tools.house_lab import block_roof as B  # noqa: E402
from tools.house_lab.past_walls import NEAR, Higher, enters, higher_rooms, level_of  # noqa: E402

LOOKS_PATH = ROOT / "data" / "house_kit" / "elven_looks.json"
OUT_PATH = ROOT / "data" / "house_kit" / "elven_roofs.json"
WORDS_PATH = ROOT / "data" / "vocab" / "room_words.json"
PEOPLE = ("elven", "silvan")


class NoJoin(ValueError):
    pass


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


def stops(rows: dict, stands: dict, held: dict[str, dict], cells: list[B.Cell]) -> dict[tuple[str, str], list[str]]:
    out = collections.defaultdict(list)
    for cell in cells:
        for other, row in rows.items():
            side = touching(rows[cell.key], row) if other != cell.key and row[4] == rows[cell.key][4] and float(row[5]) > float(rows[cell.key][5]) - 0.01 else ""
            if side and (other in held or stands.get(other, False)):
                out[(cell.key, side)].append(other)
    return dict(out)


def risen(rows: dict, under: dict[str, B.Cover], cells: list[B.Cell], profile: B.Profile) -> dict[tuple[str, str], list[str]]:
    out = collections.defaultdict(list)
    for cell in cells:
        for other, cover in under.items():
            rise = level_of(rows[cell.key]) - level_of(rows[other])
            top = profile.height(0.0, cover.half)
            side = touching(rows[cell.key], rows[other]) if 0.01 < rise < top - profile.wall_top else ""
            if side and B.FACING[side] in cover.ridge + cover.gables:
                out[(cell.key, side)].append(other)
    return dict(out)


def past_floors(cover: B.Cover, side: str, profile: B.Profile, higher: tuple[Higher, ...]) -> set[str]:
    cell, gable = cover.cell, side in cover.gables
    span = cover.half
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


def under_floors(rows: dict, covers: list[B.Cover], profile: B.Profile) -> dict[tuple[str, str], list[str]]:
    out = {}
    for cover, side in itertools.product(covers, B.SIDES):
        room, one = cover.cell.key, cover if side in cover.over else B.apart(cover, (side,))
        out[(room, side)] = [other for other, row in rows.items() if row and side in past_floors(one, side, profile, higher_rooms({room: rows[room], other: row}, room, [room], profile.wall_top))]
    return out


def ways_shown(ways: list[dict]) -> set[tuple[str, str]]:
    out = set()
    for faces in (list(way["faces"].values()) for way in ways):
        if any(face.get("exit") for face in faces) and not plots_beside.concealed(faces):
            out |= {(str(face["room"]), str(face.get("dir", ""))) for face in faces}
    return out


def changed(own: list[dict], other: list[dict]) -> dict:
    was, now = {row["key"]: row for row in own}, {row["key"]: row for row in other}
    return {"gone": [key for key, row in was.items() if now.get(key) != row], "placements": [row for key, row in now.items() if was.get(key) != row]}


def tells_of(room: str, beside: list[dict[tuple[str, str], list[str]]], shown: set[tuple[str, str]], known: tuple[str, ...] = ()) -> dict[str, list[str]]:
    found = {side: sorted({other for told in beside for other in told.get((room, side), [])}, key=int) for side in B.SIDES if side not in known and (room, side) not in shown}
    return {side: rooms for side, rooms in found.items() if rooms}


def untold_of(tells: dict[str, list[str]], own: dict, lay: Callable[[tuple[str, ...], frozenset[str]], dict]) -> dict:
    made = []
    for sides in (sides for count in range(1, len(tells) + 1) for sides in itertools.combinations(tells, count)):
        plan = lay(sides, frozenset(other for side in sides for other in tells[side]))
        made.append({"sides": list(sides), "beside": plan["beside"], **changed(own["placements"], plan["placements"])})
    return {"tells": tells, "untold": made}


def without(rows: dict, gone: frozenset[str]) -> dict:
    return {room: row for room, row in rows.items() if room not in gone}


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


def held_in(world, rows: dict) -> dict[str, dict]:
    return {room: said for room, said in roofed_rooms(world, rows).items() if rows.get(room) and rows[room][8] == "roofed" and float(rows[room][6]) == 1.0}


def stands_in(world, rows: dict) -> dict[str, bool]:
    return {room: bool(world.rooms[room].get("stops_eave")) for room in rows if room in world.rooms}


@dataclasses.dataclass(frozen=True)
class Level:
    look: str
    bare: dict[str, B.Cover]
    covers: dict[str, B.Cover]
    beside: list[dict[tuple[str, str], list[str]]]
    inner: dict[str, set[tuple[str, str]]]

    def plan(self, room: str, profile: B.Profile, finish: dict) -> dict:
        cover = self.covers[room]
        at = {(one.cell.x, one.cell.y): key for key, one in self.covers.items()}
        return {"beside": {side: at[B.beside(cover.cell, side)] for side in cover.ridge + cover.gutters}, "placements": B.rows_of(cover, profile, finish, self.inner[room])}


def levels_of(rows: dict, held: dict[str, dict], stands: dict[str, bool], profile: B.Profile) -> list[Level]:
    levels = collections.defaultdict(list)
    for room in sorted(held.keys() & rows.keys(), key=int):
        levels[(level_of(rows[room]), held[room]["look"])].append(roof_cell(room, rows[room]))
    houses = {room: said["house"] for room, said in held.items()}
    out: list[Level] = []
    lines: dict[tuple[float, float], str] = {}
    under: dict[str, B.Cover] = {}
    for (_, look), whole in sorted(levels.items()):
        axes = B.lines_of(whole, {cell.key: lines[(cell.x, cell.y)] for cell in whole if (cell.x, cell.y) in lines})
        lines.update({(cell.x, cell.y): axes[cell.key] for cell in whole if cell.key in axes})
        cells = [cell for cell in whole if not held[cell.key]["capped"]]
        met, stopped = risen(rows, under, cells, profile), stops(rows, stands, held, cells)
        first = B.covers(cells, {*stopped, *met}, axes, houses, met)
        bare = B.covers(cells, {*stopped, *((c.cell.key, side) for c in first for side in c.met if side not in c.gables)}, axes, houses, met)
        covers = [clear_of_floors(rows, cover, profile) for cover in bare]
        under.update({cover.cell.key: cover for cover in covers})
        out.append(Level(look, {c.cell.key: c for c in bare}, {c.cell.key: c for c in covers}, [stopped, met], B.inner_corners(covers)))
    return out


def held_with(level: Level, room: str, sides: tuple[str, ...], left: list[Level], rows: dict, profile: B.Profile) -> Level:
    planned, bare = next(one for one in left if room in one.covers), level.bare[room]
    if {*planned.covers[room].ridge} == {*bare.ridge} - {*sides}:
        return planned
    cover = clear_of_floors(rows, B.apart(bare, sides), profile)
    inner = {corner for corner in level.inner[room] if not {*corner} & {*sides}}
    return dataclasses.replace(level, covers={**level.covers, room: cover}, inner={**level.inner, room: inner})


def roofs_in(world, frame: str, rows: dict, looks: dict, name: str = "", shown: set[tuple[str, str]] = frozenset()) -> dict[str, dict]:
    shape = shape_of(looks, name)
    profile, out = B.Profile(**shape["profile"]), {}
    held, stands = held_in(world, rows), stands_in(world, rows)
    left_of = functools.cache(lambda gone: levels_of(without(rows, gone), held, stands, profile))
    for level in left_of(frozenset()):
        finish, blocks = finish_of(looks, shape, level.look), blocks_of(list(level.covers.values()))
        floors = under_floors(rows, list(level.bare.values()), profile)
        for room, cover in level.covers.items():
            def lay(sides: tuple[str, ...], gone: frozenset[str], room: str = room, level: Level = level, finish: dict = finish) -> dict:
                return held_with(level, room, sides, left_of(gone), without(rows, gone), profile).plan(room, profile, finish)

            own, tells = level.plan(room, profile, finish), tells_of(room, [*level.beside, floors], shown)
            out[room] = {"family": "elven", "block": blocks[room], "frame": frame, "size": [cover.cell.wide, cover.cell.deep], "beside": own["beside"], "wall_top": profile.wall_top,
                         "wall_head": finish["gable"], "placements": own["placements"], **(untold_of(tells, own, lay) if tells else {})}
    return out


def shares_in(world, rows: dict, looks: dict, roofs: dict[str, dict], joined: list[list[str]], name: str = "",
              shown: set[tuple[str, str]] = frozenset()) -> dict[str, dict]:
    held, stands, shape = held_in(world, rows), stands_in(world, rows), shape_of(looks, name)
    profile, out = B.Profile(**shape["profile"]), {}
    for tops in joined:
        row, finishes = B.row_of([roof_cell(room, rows[room]) for room in tops]), {held[room]["look"] for room in tops}
        if row is None or len(finishes) != 1:
            raise NoJoin("no ridge along the longer side runs through all of the rooms %s under one covering" % ", ".join(tops))
        finish, order, houses = finish_of(looks, shape, finishes.pop()), [cell.key for cell in row[1]], {room: held[room]["house"] for room in tops}
        stopped = stops(rows, stands, held, row[1])
        covers = B.row_covers(row, set(stopped), houses)
        floors = under_floors(rows, covers, profile)
        for at, cover in enumerate(covers):
            mates = {side: order[at + (1 if side in ("east", "north") else -1)] for side in cover.ridge}

            def lay(_sides: tuple[str, ...], gone: frozenset[str], at: int = at, row: tuple = row, finish: dict = finish, mates: dict = mates, houses: dict = houses) -> dict:
                left = without(rows, gone)
                one = B.row_covers(row, set(stops(left, stands, held, row[1])), houses)[at]
                return {"beside": mates, "placements": B.rows_of(clear_of_floors(left, one, profile), profile, finish)}

            own = lay((), frozenset())
            share = {"block": min(tops, key=int), **own, **untold_of(tells_of(cover.cell.key, [stopped, floors], shown, cover.ridge), own, lay)}
            alone = {"tells": {}, "untold": [], **roofs[cover.cell.key]}
            out[cover.cell.key] = {field: value for field, value in share.items() if alone[field] != value}
    return out


def walls_under(world, rows: dict, rooms: list[str], shown: set[tuple[str, str]]) -> dict[str, dict[str, list[str]]]:
    stopped = stops(rows, stands_in(world, rows), held_in(world, rows), [roof_cell(room, rows[room]) for room in rooms])
    return {room: tells for room in rooms if (tells := tells_of(room, [stopped], shown))}


def joined_houses(said: list[dict], ids: dict[str, str], roofs: dict[str, dict], under: dict[str, str], frames: dict[str, dict], icon_of: Callable[[str], str]) -> list[list[str]]:
    def ground_at(room: str) -> plot_house.Ground:
        frame = roofs[under.get(room, room)]["frame"]
        row = frames[frame]["rooms"][room]
        return plot_house.Ground(room, frame, tuple(row[:4]), float(row[6]), plots_beside.floor_of(row))

    out = []
    for row in said:
        rooms = sorted((ids[key] for key in row["rooms"] if key in ids), key=int)
        ours = [room for room in rooms if under.get(room, room) in roofs]
        if ours and (len(ours) != len(row["rooms"]) or len({roofs[under.get(room, room)]["frame"] for room in ours}) != 1):
            raise NoJoin("the rooms %s are joined, and %s of them lie under a planned roof of one place" % (row["room"], ", ".join(ours)))
        if ours:
            out.append(sorted(plot_house.rooms_of_join(row, ids, ground_at, icon_of), key=int))
    return out


def tops_of(rooms: list[str], under: dict[str, str]) -> list[str]:
    return list(dict.fromkeys(under.get(room, room) for room in rooms))


def ends_of(rect: list, side: str) -> list[tuple[float, float]]:
    (west, south), (east, north) = rect[:2], (rect[0] + rect[2], rect[1] + rect[3])
    return {"north": [(west, north), (east, north)], "south": [(west, south), (east, south)], "east": [(east, south), (east, north)], "west": [(west, south), (west, north)]}[side]


def near(one: tuple[float, float], other: tuple[float, float]) -> bool:
    return all(abs(a - b) < plots_beside.SEAM for a, b in zip(one, other, strict=True))


def level_with(one: list, other: list) -> bool:
    return abs(plots_beside.floor_of(one) - plots_beside.floor_of(other)) < LEVEL_HEIGHT / 2


def walls_at(rows: dict, edges: list[dict], point: tuple[float, float], house: list[str]) -> bool:
    for edge in edges:
        faces = [(edge.get(face), edge.get("dir_" + face), edge.get("kit_" + face)) for face in ("a", "b") if edge.get(face)]
        if not any(kit for _room, _side, kit in faces) or any(room in house for room, _side, _kit in faces):
            continue
        spans = [ends_of(rows[room], side) for room, side, _kit in faces if rows.get(room) and side in plots_beside.SIDES and level_with(rows[room], rows[house[0]])]
        if spans and any(near(point, end) for end in (max(span[0] for span in spans), min(span[1] for span in spans))):
            return True
    return False


def runs_on(rows: dict, edges: list[dict], house: list[str]) -> list[list[str]]:
    out = []
    for one, other in itertools.combinations(house, 2):
        for side in plots_beside.SIDES:
            if not level_with(rows[one], rows[other]) or touching(rows[one], rows[other]) != side:
                continue
            for wall in B.ACROSS["x" if side in ("east", "west") else "z"]:
                corner = ends_of(rows[one], wall)[1 if side in ("east", "north") else 0]
                if any(near(corner, end) for end in ends_of(rows[other], wall)) and not walls_at(rows, edges, corner, [one, *house]):
                    out.append([one, wall, side])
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


def houses_of(roofs: dict[str, dict], under: dict[str, str], ways: list[dict], by_hand: list[list[str]] = ()) -> list[list[str]]:
    held = {room: {room} for room in [*roofs, *under]}
    frame = {room: roofs[under.get(room, room)]["frame"] for room in held}
    joined = [*((room, roof["block"]) for room, roof in roofs.items()), *under.items(), *((rooms[0], room) for rooms in by_hand for room in rooms[1:])]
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


def names_own_door(ways: list[dict], house: list[str]) -> bool:
    return any(face.get("secret") and not face.get("covered", True) and str(face["room"]) in house for way in ways for face in way["faces"].values())


def house_table(roofs: dict[str, dict], under: dict[str, str], frames: dict[str, dict], ways: list[dict], stable: dict[str, str],
                joined: list[list[str]] = (), edges: list[dict] = ()) -> dict[str, dict]:
    out, by_hand = {}, {room: rooms for rooms in joined for room in rooms}
    for house in houses_of(roofs, under, ways, joined):
        roof = roofs[under.get(house[0], house[0])]
        rows = frames[roof["frame"]]["rooms"]
        wall = painted_on(rows, house, stable[house[0]]) if plots.shut(ways, house) and not names_own_door(ways, house) else ()
        for room in house if wall or any(room in by_hand for room in house) else ():
            rooms = by_hand.get(room, [])
            out[room] = {"family": roof["family"], "rooms": house, **({"painted": wall[1]} if wall and room == wall[0] else {}),
                         **({"joined": rooms, "runs_on": runs_on(rows, edges, rooms)} if rooms else {})}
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
    shown = ways_shown(ways)
    for frame in looks["places"]:
        roofs.update(roofs_in(world, frame, frames[frame]["rooms"], looks, name, shown))
    under = columns_of([list(map(str, cluster["rooms"])) for cluster in world.clusters.values()], roofs, frames)
    stable = stable_keys()
    joined = joined_houses(plot_house.table()["joined"]["houses"], {key: room for room, key in stable.items()}, roofs, under, frames, lambda frame: world.spaces[frame].get("icon", ""))
    for frame in looks["places"]:
        tops = [tops for tops in (tops_of(rooms, under) for rooms in joined) if len(tops) > 1 and roofs[tops[0]]["frame"] == frame]
        for room, share in shares_in(world, frames[frame]["rooms"], looks, roofs, tops, name, shown).items() if tops else ():
            roofs[room].update({"joined": share} if share else {})
    walls: dict[str, dict] = {}
    for frame in looks["places"]:
        walls.update(walls_under(world, frames[frame]["rooms"], [room for room, top in under.items() if roofs[top]["frame"] == frame], shown))
    return {"schema": "house-kit-roofs-1", "roofs": roofs, "walls": walls, "houses": house_table(roofs, under, frames, ways, stable, joined, edges["edges"])}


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
