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
from bake.room_rules.room_facts.look import CANVAS, LEATHER  # noqa: E402
from bake.room_rules.side_records import plot_house  # noqa: E402
from bake.shared import keys, map_seed, meet, paths  # noqa: E402
from bake.shared.grid import LEVEL_HEIGHT  # noqa: E402
from tools.house_lab import block_roof as B  # noqa: E402
from tools.house_lab import elven_dress, elven_homes, havens_lookouts, rivendell_r9  # noqa: E402
from tools.house_lab.past_walls import NEAR, Higher, enters, higher_rooms, in_units_of, level_of, stands_over  # noqa: E402

LOOKS_PATH = ROOT / "data" / "house_kit" / "elven_looks.json"
OUT_PATH = ROOT / "data" / "house_kit" / "elven_roofs.json"
WORDS_PATH = ROOT / "data" / "vocab" / "room_words.json"
BRIDGES_PATH = ROOT / "data" / "props" / "bridges.json"
BOARD_HUT = "bree_board"
PEOPLE = elven_homes.PEOPLE


class NoJoin(ValueError):
    pass


@dataclasses.dataclass(frozen=True)
class Names:
    stable: dict[str, str] = dataclasses.field(default_factory=dict)
    fronts: dict[str, tuple[elven_dress.Front, ...]] = dataclasses.field(default_factory=dict)
    walls: dict[str, frozenset[tuple[str, str]]] = dataclasses.field(default_factory=dict)

    def covering(self, place: dict, room: str, look: str) -> str:
        return place.get("own", {}).get(self.stable.get(room), elven_dress.worn(place, look))

    def wearer(self, block: str, room: str, backed: frozenset[str] = frozenset()) -> elven_dress.Wearer:
        return elven_dress.Wearer(self.stable.get(block, block), self.fronts.get(room, ()), self.walls.get(room, frozenset()), backed)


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


def larger_than_a_cell(row: list | None) -> bool:
    return bool(row) and (row[2] > 1.0 or row[3] > 1.0)


@functools.cache
def bridge_roofed() -> frozenset[str]:
    return frozenset(str(row["map_id"]) for row in _bridges().values() if row.get("kind") == "covered")


def _bridges() -> dict[str, dict]:
    held = read(BRIDGES_PATH)
    return {key: row for key, row in held.get("rooms", held).items() if isinstance(row, dict) and "map_id" in row}


def roofed_otherwise(world, room: str) -> bool:
    return room in bridge_roofed() or str(world.rooms.get(room, {}).get("kit", "")).startswith(BOARD_HUT)


def roofed_rooms(world, rows: dict) -> dict[str, dict]:
    open_kind = words("map_roof.PAVILION_NAMES")
    out = {}
    for key, cluster in world.clusters.items():
        roof = cluster["roof"]
        elven = str(roof["culture_around"]) in PEOPLE
        own = [str(room) for room in dict.fromkeys(cluster["rooms"]) if elven or world.rooms.get(str(room), {}).get("culture") in PEOPLE]
        if key not in rows or not own or (roof.get("house") or {}).get("model") or roof.get("domes") or roof.get("smial"):
            continue
        if any(open_kind.search(world.words(room)[0]) for room in cluster["rooms"]):
            continue
        capped = {room for room, held in zip(cluster["rooms"], cluster["capped"], strict=True) if held}
        for room in own:
            if not roofed_otherwise(world, room) and not larger_than_a_cell(rows.get(room)) and world.rooms.get(room, {}).get("wall_look") not in (CANVAS, LEATHER):
                out[room] = {"look": str(roof.get("elven_roof", "")), "house": str(key), "capped": room in capped}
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


def risen(rows: dict, under: dict[str, tuple[B.Cover, B.Profile]], cells: list[B.Cell]) -> set[tuple[str, str]]:
    out = set()
    for cell in cells:
        for other, (cover, profile) in under.items():
            rise = level_of(rows[cell.key]) - level_of(rows[other])
            top = profile.height(0.0, cover.half)
            side = touching(rows[cell.key], rows[other]) if 0.01 < rise < top - profile.wall_top else ""
            if side and B.FACING[side] in cover.ridge + cover.gables:
                out.add((cell.key, side))
    return out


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


def shape_for(looks: dict, place: dict, look: str, name: str) -> dict:
    own = place.get("shape", "") if "dress" in looks["looks"][look] else ""
    return shape_of(looks, name or own)


def finish_of(looks: dict, shape: dict, look: str) -> dict:
    return {**looks["looks"][look], **{key: value for key, value in shape.items() if key != "profile"}}


def roof_cell(room: str, row: list) -> B.Cell:
    return B.Cell(room, *middle(row), row[2], row[3])


def place_of(looks: dict, frame: str) -> dict:
    return looks["places"].get(frame, {})


def looks_for(looks: dict, place: dict) -> dict:
    own = looks["places"][place["ornament_of"]]["ornament"] if "ornament_of" in place else place.get("ornament")
    said = place.get("dress", {})
    if own:
        source = looks["looks"][own["from"]]
        dress = {**source["dress"], **own["dress"]}
        dress["arcade"] = {**source["dress"]["arcade"], **own["dress"]["arcade"]}
        ornament = {"dress": dress, "made_of": source["made_of"], "patina": own["patina"], "trim": own["trim"]}
        looks = {**looks, "looks": {name: {**look, **ornament} for name, look in looks["looks"].items()}}
    if not said:
        return looks
    return {**looks, "looks": {name: {**look, "dress": {**look["dress"], **said}} if "dress" in look else look for name, look in looks["looks"].items()}}


def buildings_in(world, rows: dict, place: dict, names: Names) -> dict[str, dict]:
    kept = set(place.get("keep", ()))
    rooms = roofed_rooms(world, rows)
    if not kept:
        return rooms
    blocks = {said["house"] for room, said in rooms.items() if names.stable.get(room) in kept}
    return {room: said for room, said in rooms.items() if said["house"] not in blocks}


def held_in(buildings: dict, rows: dict, homes: dict[str, elven_homes.Home], place: dict, names: Names) -> dict[str, dict]:
    held = {room: said for room, said in buildings.items() if room not in homes and rows.get(room) and rows[room][8] == "roofed" and float(rows[room][6]) == 1.0}
    held.update({room: {"look": home.look, "house": room, "capped": False} for room, home in homes.items() if room in rows and not home.open})
    return {room: {**said, "look": names.covering(place, room, said["look"])} for room, said in held.items()}


def small_in(buildings: dict, rows: dict, homes: dict[str, elven_homes.Home]) -> dict[str, dict]:
    return {room: said for room, said in buildings.items()
            if room not in homes and rows.get(room) and rows[room][8] == "roofed" and 0.0 < float(rows[room][6]) < 1.0 and not said["capped"]}


def small_roof(world, frame: str, rows: dict, room: str, held: dict[str, dict], homes: dict[str, elven_homes.Home], profile: B.Profile, finish: dict,
               wearer: elven_dress.Wearer) -> dict:
    seen, tall = in_units_of(rows, room), float(rows[room][6])
    cell = roof_cell(room, seen[room])
    profile = profile_beside(seen, [cell], profile, finish)
    out = {**bare_roof(frame, rows[room], room, profile, finish), "tall": tall}
    if built_over(seen, room, homes, profile.height(0.0, min(seen[room][2:4]) * B.CELL_UNITS / 2.0)):
        return out
    cover = B.covers([cell], stops(seen, stands_in(world, seen), held, [cell]))[0]
    clear = elven_homes.clear_of_corners(seen, clear_of_floors(seen, cover, profile), held.keys(), homes)
    return {**out, "placements": elven_dress.rows_of(clear, profile, finish, wearer=wearer)}


def built_over(rows: dict, room: str, homes: dict[str, elven_homes.Home], top: float) -> bool:
    others = rows if room in homes else [home for home in homes if home in rows]
    return any(rows[other] and 0.01 < level_of(rows[other]) - level_of(rows[room]) < top and stands_over(rows[other], rows[room]) for other in others if other != room)


def stands_in(world, rows: dict) -> dict[str, bool]:
    return {room: bool(world.rooms[room].get("stops_eave")) for room in rows if room in world.rooms}


def groups_of(rows: dict, held: dict[str, dict], homes: dict[str, elven_homes.Home]) -> list[list[B.Cell]]:
    levels = collections.defaultdict(list)
    for room in sorted(held, key=int):
        lone = room if room in homes and homes[room].lone else ""
        levels[(level_of(rows[room]), held[room]["look"], int(lone or 0))].append(roof_cell(room, rows[room]))
    return [cells for _, cells in sorted(levels.items())]


def bare_roof(frame: str, row: list, room: str, profile: B.Profile, finish: dict) -> dict:
    return {"family": "elven", "block": room, "frame": frame, "size": row[2:4], "beside": {}, "wall_top": profile.wall_top,
            "wall_head": {**finish["gable"], "deep": profile.gable}, "placements": []}


def backed_by(cover: B.Cover, mates: dict[tuple[float, float], B.Cover]) -> frozenset[str]:
    beside = {side: mates.get(B.beside(cover.cell, side)) for side in cover.gables}
    return frozenset(side for side, mate in beside.items() if mate and B.FACING[side] in mate.gables)


def profile_beside(rows: dict, cells: list[B.Cell], profile: B.Profile, look: dict) -> B.Profile:
    return elven_dress.reach_of(rows, cells, profile, look["dress"]["narrow"]) if "dress" in look else profile


def roofs_in(world, frame: str, rows: dict, looks: dict, name: str = "", homes: dict[str, elven_homes.Home] | None = None,
             names: Names | None = None) -> dict[str, dict]:
    names = names or Names()
    place, homes = place_of(looks, frame), homes or {}
    looks = looks_for(looks, place)
    buildings = buildings_in(world, rows, place, names)
    held, stands = held_in(buildings, rows, homes, place, names), stands_in(world, rows)
    coverings = {room: said["look"] for room, said in held.items()}
    coverings.update({room: names.covering(place, room, home.look) for room, home in homes.items() if room in rows and home.open})
    shapes = {look: shape_for(looks, place, look, name) for look in set(coverings.values())}
    profiles_by_look = {look: B.Profile(**shape["profile"]) for look, shape in shapes.items()}
    tops = {look: profile.height(0.0, B.CELL_UNITS / 2.0) for look, profile in profiles_by_look.items()}
    built = {room for room in held if not held[room]["capped"] and built_over(rows, room, homes, tops[coverings[room]])}
    out = {}
    for room in sorted(built | {room for room in homes if room in rows and homes[room].open}, key=int):
        look = coverings[room]
        out[room] = bare_roof(frame, rows[room], room, profiles_by_look[look], finish_of(looks, shapes[look], look))
    houses = {room: said["house"] for room, said in held.items()}
    lines: dict[tuple[float, float], str] = {}
    under: dict[str, tuple[B.Cover, B.Profile]] = {}
    for whole in groups_of(rows, held, homes):
        look = coverings[whole[0].key]
        shape, profile = shapes[look], profiles_by_look[look]
        axes = B.lines_of(whole, {cell.key: lines[(cell.x, cell.y)] for cell in whole if (cell.x, cell.y) in lines})
        lines.update({(cell.x, cell.y): axes[cell.key] for cell in whole if cell.key in axes})
        cells = [cell for cell in whole if not held[cell.key]["capped"] and cell.key not in built]
        met, stopped = risen(rows, under, cells), stops(rows, stands, held, cells)
        first = elven_homes.formed(B.covers(cells, stopped | met, axes, houses, met), homes)
        bare = elven_homes.formed(B.covers(cells, stopped | {(c.cell.key, side) for c in first for side in c.met if side not in c.gables}, axes, houses, met), homes)
        reach = {cell.key: profile_beside(rows, group, profile, looks["looks"][held[cell.key]["look"]]) for group in elven_dress.joined_cells(cells) for cell in group}
        profiles = {cover.cell.key: elven_homes.profile_of(cover, homes, reach[cover.cell.key]) for cover in bare}
        clear = [clear_of_floors(rows, cover, profiles[cover.cell.key]) for cover in bare]
        covers = [elven_homes.clear_of_corners(rows, cover, held.keys() - built, homes) for cover in clear]
        under.update({cover.cell.key: (cover, profiles[cover.cell.key]) for cover in covers})
        inner, blocks = B.inner_corners(covers), blocks_of(covers)
        at = {(cover.cell.x, cover.cell.y): cover.cell.key for cover in covers}
        mates = {(cover.cell.x, cover.cell.y): cover for cover in covers}
        for cover in covers:
            cell, finish = cover.cell, finish_of(looks, shape, held[cover.cell.key]["look"])
            beside = {side: at[B.beside(cell, side)] for side in cover.ridge + cover.gutters}
            out[cell.key] = {**bare_roof(frame, rows[cell.key], blocks[cell.key], profile, finish), "beside": beside,
                             "placements": elven_dress.rows_of(cover, profiles[cell.key], finish, inner[cell.key], names.wearer(blocks[cell.key], cell.key, backed_by(cover, mates)))}
    small = small_in(buildings, rows, homes)
    for room in sorted(small, key=int):
        look = names.covering(place, room, small[room]["look"])
        shape = shape_for(looks, place, look, name)
        profile, finish = B.Profile(**shape["profile"]), finish_of(looks, shape, look)
        out[room] = small_roof(world, frame, rows, room, {**held, **small}, homes, profile, finish, names.wearer(room, room))
    clear = set(place.get("clear_ceilings", ()))
    for room, roof in out.items():
        if names.stable.get(room) == "mume:11934536":
            out[room] = rivendell_r9.bruinen_overhang(roof)
        elif names.stable.get(room) in clear:
            out[room] = havens_lookouts.glass_roof(roof)
    if frame == "space:rivendell-2":
        rivendell_r9.apply_elven_roofs(out)
    return out


def shares_in(world, rows: dict, looks: dict, roofs: dict[str, dict], joined: list[list[str]], name: str = "", homes: dict[str, elven_homes.Home] | None = None,
             names: Names | None = None) -> dict[str, dict]:
    names = names or Names()
    out = {}
    for tops in joined:
        place = place_of(looks, roofs[tops[0]]["frame"])
        local = looks_for(looks, place)
        held, stands = held_in(buildings_in(world, rows, place, names), rows, homes or {}, place, names), stands_in(world, rows)
        row, finishes = B.row_of([roof_cell(room, rows[room]) for room in tops]), {held[room]["look"] for room in tops}
        if row is None or len(finishes) != 1:
            raise NoJoin("no ridge along the longer side runs through all of the rooms %s under one covering" % ", ".join(tops))
        covers = B.row_covers(row, stops(rows, stands, held, row[1]), {room: held[room]["house"] for room in tops})
        look = finishes.pop()
        shape = shape_for(local, place, look, name)
        finish, order = finish_of(local, shape, look), [cell.key for cell in row[1]]
        profile, block = profile_beside(rows, row[1], B.Profile(**shape["profile"]), finish), min(tops, key=int)
        for at, cover in enumerate(covers):
            mates = {side: order[at + (1 if side in ("east", "north") else -1)] for side in cover.ridge}
            share = {"block": block, "beside": mates,
                     "placements": elven_dress.rows_of(clear_of_floors(rows, cover, profile), profile, finish, wearer=names.wearer(block, cover.cell.key))}
            out[cover.cell.key] = {field: value for field, value in share.items() if roofs[cover.cell.key][field] != value}
    return out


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
    return all(meet.on_one_line(a, b) for a, b in zip(one, other, strict=True))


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
    inside = all(top[i] - meet.MEET_WITHIN <= low[i] and low[i] + low[i + 2] <= top[i] + top[i + 2] + meet.MEET_WITHIN for i in (0, 1))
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


def secret_houses(clusters: list[list[str]], ways: list[dict], sky: dict[str, str], climbs: Callable[[str], list[str]]) -> list[list[str]]:
    outer = collections.defaultdict(list)
    for way in ways:
        faces = list(way["faces"].values())
        if any(face.get("exit") for face in faces):
            ends = {str(face[end]) for face in faces for end in ("room", "far") if face.get(end)}
            for face in faces:
                outer[str(face["room"])].append((ends, faces))
    out = []
    for rooms in clusters:
        led = [(ends - set(rooms), faces) for room in rooms for ends, faces in outer[room] if ends - set(rooms)]
        hidden = all(plots_beside.concealed(faces) and all(plots_beside.concealed([face]) for face in faces if str(face["room"]) not in rooms) for _beyond, faces in led)
        if led and hidden and not any(sky.get(room) == "open" for beyond, _faces in led for room in beyond) and all(to in rooms for room in rooms for to in climbs(room)):
            out.append(rooms)
    return out


def alone_in(rows: dict, roofs: dict[str, dict], secrets: list[list[str]], plan: Callable[[dict], dict[str, dict]]) -> dict[str, list[dict]]:
    @functools.cache
    def without(gone: tuple[int, ...]) -> dict[str, dict]:
        away = {room for at in gone for room in secrets[at]}
        made = plan({room: row for room, row in rows.items() if room not in away})
        fields = {room: sorted(roof.keys() | roofs[room].keys()) for room, roof in made.items()}
        return {room: {field: roof.get(field, {}) for field in fields[room] if roof.get(field) != roofs[room].get(field)} for room, roof in made.items()}

    out = {}
    near = [at for at, house in enumerate(secrets) if any(room in roofs for room in house)]
    for room in roofs:
        matter = [at for at in near if without((at,)).get(room)]
        gone = [some for count in range(len(matter), 0, -1) for some in itertools.combinations(matter, count)]
        if gone:
            out[room] = [{"without": sorted((one for at in some for one in secrets[at]), key=int), **without(some)[room]} for some in gone]
    return out


def build(name: str = "", world=None) -> dict:
    if world is None:
        import house_drawers
        world = house_drawers.Baked()
    looks = read(LOOKS_PATH)
    edges = read(ROOT / "data" / "world" / "edges.json.gz")
    frames, ways, stable = edges["frames"], list(edges["sides"]["rows"].values()), stable_keys()
    homes = {frame: elven_homes.homes_in(world, frames, frame, ways, stable, looks["homes"]) for frame in looks["places"]}
    names = Names(stable, elven_dress.fronts_of(ways), elven_dress.walls_of(edges["edges"]))
    rows_in = {frame: {**frames[frame]["rooms"], **{room: home.row for room, home in homes[frame].items()}} for frame in looks["places"]}
    every: dict[str, dict] = {}
    for frame in looks["places"]:
        every.update(roofs_in(world, frame, rows_in[frame], looks, name, homes[frame], names))
    legends = {room for held in homes.values() for room in held}
    roofs = {room: roof for room, roof in every.items() if room not in legends}
    full = {room: roof for room, roof in roofs.items() if "tall" not in roof}
    under = columns_of([list(map(str, cluster["rooms"])) for cluster in world.clusters.values()], full, frames)
    joined = joined_houses(plot_house.table()["joined"]["houses"], {key: room for room, key in stable.items()}, full, under, frames, lambda frame: world.spaces[frame].get("icon", ""))
    shared = [tops for tops in (tops_of(rooms, under) for rooms in joined) if len(tops) > 1]

    def with_shares(frame: str, rows: dict, made: dict[str, dict]) -> dict[str, dict]:
        tops = [tops for tops in shared if all(room in made for room in tops)]
        for room, share in shares_in(world, rows, looks, made, tops, name, homes[frame], names).items() if tops else ():
            made[room].update({"joined": share} if share else {})
        return made

    sky = {room: row[8] for frame in frames.values() for room, row in frame["rooms"].items() if row}
    clusters = [list(dict.fromkeys(map(str, cluster["rooms"]))) for cluster in world.clusters.values()]
    secrets = secret_houses(clusters, ways, sky, lambda room: [to for side in ("up", "down") for to in world.rooms[room].get("exits", {}).get(side, {}).get("targets", ())])
    secrets = [house for house in secrets if not legends.intersection(house)]
    for frame in looks["places"]:
        rows = rows_in[frame]
        own = with_shares(frame, rows, {room: roof for room, roof in every.items() if roof["frame"] == frame})
        apart = [*secrets, *([room] for room, home in homes[frame].items() if home.lone)]
        alone = alone_in(rows, own, apart, lambda left, frame=frame: with_shares(frame, left, roofs_in(world, frame, left, looks, name, homes[frame], names)))
        for room, variants in alone.items():
            every[room]["alone"] = variants
    return {"schema": "house-kit-roofs-2", "roofs": roofs, "homes": {room: every[room] for room in sorted(legends, key=int)},
            "houses": house_table(full, under, frames, ways, stable, joined, edges["edges"])}


def main() -> None:
    parser = argparse.ArgumentParser(description="Plans the elven roofs of the baked map (docs/current/house-parts.md)")
    parser.add_argument("--shape", default="", help="a named shape of elven_looks.json; the one its `shape` names otherwise")
    parser.add_argument("--out", type=Path, default=OUT_PATH)
    args = parser.parse_args()
    doc = build(args.shape)
    args.out.write_text(json.dumps(doc, separators=(",", ":")), encoding="utf-8")
    print(f"wrote {args.out.name}: {len(doc['roofs'])} roofs, {len(doc['homes'])} homes, {sum(len(r['placements']) for r in (*doc['roofs'].values(), *doc['homes'].values()))} rows")


if __name__ == "__main__":
    main()
