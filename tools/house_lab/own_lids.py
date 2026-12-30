"""Lids of four places the rule of plain_lids.py cannot shape: Maggot's house (an upper floor with a gap over the dining room), the court and
round tower east of the Circular Temple, the L-shaped farmhouse beside its one elf-held room, which keeps its own elven roof, and the L-shaped house on the
farm track whose one open side keeps a plot roof from it. plain_lids.py writes them into its file."""
from __future__ import annotations

import math
from typing import TYPE_CHECKING

from bake.shared.grid import CELL_UNITS, LEVEL_HEIGHT
from tools.house_lab.small_form import small_form

if TYPE_CHECKING:
    from tools.house_lab.plain_lids import World

MAGGOT, MAGGOT_BARE = ("3150", "3151", "3152", "3153", "3154", "3155"), ("3147", "3148", "3149")
COURT, TEMPLE = ("116183", "116184"), "3892"
FARMHOUSE, FARMHOUSE_BARE = ("1385", "1387", "1388", "108320"), ("1361",)
TRACK = ("117828", "117957", "117958")
KITCHEN_RISE = 0.42
SLAB, RIM = 0.4, 0.35
OPENING = (-2.2, 2.6, 5.0)
TOWER, WALL, HEAD, TIP = 3.7, 0.4, 14.0, 18.6
POST = 0.36


def plan_of(world: World, at_rooms: tuple[str, ...], bare: tuple[str, ...], rows: list[dict], head: dict, extra: list[dict]) -> dict:
    from tools.house_lab import plain_lids as L

    base = at_rooms[0]
    x0, y0, x1, y1 = L.rect(world, base)
    at = {}
    for room in at_rooms:
        a, b, c, d = L.rect(world, room)
        at[room] = [round((a + c - x0 - x1) / 2, 4), round((b + d - y0 - y1) / 2, 4), round(c - a, 4), round(d - b, 4)]
    return {"family": "plain_lid", "block": base, "frame": world.frame[base], "size": [1.0, 1.0], "true_size": True, "at": at, "bare": list(bare),
            "wall_top": L.SHAPE["wall_top"], "wall_head": head, "placements": rows, "board": extra, "small": small_form(rows)}


def beam(key: str, part: str, size: tuple, at: tuple, material: str) -> dict:
    return {"key": key, "part": part, "shape": "box", "role": "cutaway", "layer": "roof", "origin": [round(v, 4) for v in at],
            "size": [round(v, 4) for v in size], "yaw": 0.0, "pitch": 0.0, "material": material}


def maggot(world: World) -> dict:
    from tools.house_lab import block_roof as B
    from tools.house_lab import plain_lids as L

    kitchen, upper = L.rect(world, MAGGOT[0]), [L.rect(world, room) for room in MAGGOT[1:]]
    whole = (min(r[0] for r in upper), min(r[1] for r in upper), max(r[2] for r in upper), max(r[3] for r in upper))
    spot = (kitchen[0] + kitchen[2]) / 2, (kitchen[1] + kitchen[3]) / 2
    look = L.look_of("thatch", "plaster")
    rows = [{**row, "key": f"house/{row['key']}"} for row in L.block_rows(world, list(MAGGOT[1:]), whole, set(), look, spot, LEVEL_HEIGHT)]
    cover = B.covers([B.Cell("roof", 0.0, 0.0, kitchen[2] - kitchen[0], kitchen[3] - kitchen[1])], {("roof", "south")}, {"roof": "z"})[0]
    low = B.Rows(cover, B.Profile(rise=KITCHEN_RISE, **L.SHAPE), look, frozenset()).build()
    rows += [{**row, "key": f"kitchen/{row['key']}"} for row in low if row["shape"] != "anchor"]
    rows += [{**row, "key": f"stove/{row['key']}"} for row in L.chimney(world, [MAGGOT[0]], [kitchen], spot)]
    dining = L.rect(world, "3149")
    left, right = L.rect(world, "3154")[2], L.rect(world, "3153")[0]
    near, far = L.rect(world, "3151")[1], dining[1]
    wide, deep = (right - left) * CELL_UNITS, (near - far) * CELL_UNITS
    x, front = ((left + right) / 2 - spot[0]) * CELL_UNITS, (spot[1] - far) * CELL_UNITS
    floor, head = LEVEL_HEIGHT, LEVEL_HEIGHT + L.SHAPE["wall_top"]
    rows.append(beam("loggia/floor", "boarding", (wide, 0.3, deep), (x, floor - 0.15, front - deep / 2), "plank"))
    rows.append(beam("loggia/beam", "boarding", (wide, POST, POST), (x, head - POST / 2, front - POST), "timber"))
    rows.append(beam("loggia/rail", "boarding", (wide, 0.16, 0.16), (x, floor + 1.0, front - POST), "timber"))
    for n, step in enumerate((-wide / 6, wide / 6)):
        rows.append(beam(f"loggia/post-{n}", "boarding", (POST, head - floor - POST, POST), (x + step, (floor + head - POST) / 2, front - POST), "timber"))
    return plan_of(world, MAGGOT, MAGGOT_BARE, rows, {**look["gable"], "deep": L.SHAPE["gable"]}, L.boards(rows))


def round_wall(rows: list[dict], shift: float, material: str) -> list[dict]:
    out = []
    for row in rows:
        held = {**row, "material": material, "origin": [round(row["origin"][0] + shift, 4), *row["origin"][1:]]}
        held.pop("colour")
        out.append(held)
    return out


def court(world: World) -> dict:
    from tools.house_lab import plain_lids as L
    from tools.house_lab.room_roofs import ringed

    top, half, long = L.SHAPE["wall_top"], CELL_UNITS / 4, CELL_UNITS / 2
    west, east, reach = OPENING
    bed, roof = top + SLAB / 2, top + SLAB
    middle, wide = (west + east) / 2, east - west
    rows = [beam("court/west", "roof_plane", (west + half, SLAB, 2 * long), ((west - half) / 2, bed, 0.0), "stone"),
            beam("court/east", "roof_plane", (half - east, SLAB, 2 * long), ((half + east) / 2, bed, 0.0), "stone")]
    for name, sign in (("north", -1), ("south", 1)):
        rows.append(beam(f"court/{name}", "roof_plane", (wide, SLAB, long - reach), (middle, bed, sign * (long + reach) / 2), "stone"))
        rows.append(beam(f"court/rim-{name}", "roof_plane", (wide + 2 * RIM, 0.5, RIM), (middle, roof + 0.25, sign * (reach + RIM / 2)), "stone"))
    for name, x in (("west", west - RIM / 2), ("east", east + RIM / 2)):
        rows.append(beam(f"court/rim-{name}", "roof_plane", (RIM, 0.5, 2 * reach), (x, roof + 0.25, 0.0), "stone"))
    at = 2 * half
    rows.append(beam("tower/bed", "roof_plane", (2 * half, SLAB, 2 * long), (at, bed, 0.0), "stone"))
    plain = ("", "")
    for name, foot, head, out in (("wall", roof, HEAD, TOWER), ("plinth", roof, roof + 0.7, TOWER + 0.2), ("band", 9.2, 9.6, TOWER + 0.15), ("cornice", HEAD - 0.5, HEAD, TOWER + 0.25)):
        rows += round_wall(ringed(f"tower/{name}", ((TOWER - WALL, foot), (TOWER - WALL, head)), ((out, foot), (out, head)), plain), at, "stone")
    rows += round_wall(ringed("tower/cap", ((0.01, HEAD), (0.01, TIP - 0.2)), ((TOWER + 0.3, HEAD), (0.05, TIP)), plain), at, "slate")
    for n in range(4):
        turn = math.tau * (n + 0.5) / 4
        for storey, y in enumerate((7.2, 11.6)):
            slit = beam(f"tower/slit-{n}-{storey}", "boarding", (0.5, 1.7, 0.12), (at + TOWER * math.sin(turn), y, TOWER * math.cos(turn)), "plank")
            rows.append({**slit, "yaw": round(math.degrees(turn), 3)})
    return plan_of(world, COURT, (TEMPLE,), rows, {"material": "stone", "deep": L.SHAPE["gable"]}, [])


def farmhouse(world: World) -> dict:
    from tools.house_lab import plain_lids as L

    return L.plan_for(world, list(FARMHOUSE), list(FARMHOUSE_BARE), [])


def track(world: World) -> dict:
    from tools.house_lab import plain_lids as L

    return L.plan_for(world, list(TRACK), [], [])


def written(world: World) -> dict[str, dict]:
    return {plan["block"]: plan for plan in (maggot(world), court(world), farmhouse(world), track(world))}
