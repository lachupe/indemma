from __future__ import annotations

import gzip
import hashlib
import json
import math
import re
import sys
from collections import deque
from dataclasses import replace
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
if not __package__:
    sys.path.insert(0, str(ROOT))

from bake.edges import plots
from bake.inputs import ring_course
from bake.shared.grid import CELL_UNITS, CITY_WALL_HEIGHT
from bake.shared.keys import room_key
from bake.room_rules.side_records import kit_house, plot_house
from tools.house_lab import bree, broken_roof, laid_town, shut_bays
from tools.house_lab import parts as P
from tools.house_lab import plan
from tools.house_lab.bree_crowns import glazed, house_tops, walled_in
from tools.house_lab.burned_back import burned_back
from tools.house_lab.past_walls import higher_rooms

EDGES_PATH = ROOT / "data" / "world" / "edges.json.gz"
ROOMS_PATH = ROOT / "data" / "world" / "rooms.json.gz"
FALLBACK_ROOMS_PATH = ROOT.parent / "mume3d" / "data" / "world" / "rooms.json.gz"
OVERLAYS = ROOT / "data" / "overlays"
FORNOST = "space:fornost-erain"
FORNOST_OUT = ROOT / "data" / "house_kit" / "fornost_crowns.json"
THARBAD_OUT = ROOT / "data" / "house_kit" / "tharbad_crowns.json"

CROWN_PARTS = frozenset((
    "chimney", "chimney_cap", "chimney_pot", "gable_beam", "gable_post",
    "bargeboard", "dormer_wall", "dormer_roof", "thatch_eave", "thatch_ridge",
    "roof_parapet", "roof_plane", "ridge",
))
EXTERIOR_ROLES = frozenset(("exterior", "frame", "detail", "solid", "cutaway", "anchor"))
STONE_PARTS = frozenset(("base_course", "storey_course", "quoin", "gable", "roof_parapet", "window_hood", "window_sill",
                         "ashlar", "ashlar_half", "ashlar_end", "pier_corner", "pier_wall", "pier_inner",
                         "parapet", "merlon", "roof_walk"))
WALL_BODY_PARTS = frozenset(("wall", "wall_half", "base_course", "ashlar", "ashlar_half", "ashlar_end",
                             "pier_corner", "pier_wall", "pier_inner"))
DIR_DELTA = {"north": (0, 1), "south": (0, -1), "east": (1, 0), "west": (-1, 0)}
SECRET_WAY = "secret way:"

q = P.q

LOW_HALLS = {"3914": "3915"}
FORNOST_SKIP = frozenset(("3855", "3874", "3892", "116183", "116184"))
THARBAD_SKIP = frozenset(("11491", "11492", "116238", "11558", "11559"))

FORNOST_STONE_TONES = ("", "b8b4aa", "a8a49c", "c4beb2", "9e9a92", "c8c4ba")
FORNOST_SHUTTER_TONES = ("", "4c5e48", "4a5a68", "5a5248")
FORNOST_WALL_TONE = "c9c6b9"
FORNOST_HOUSE_TONE = "a8a49c"
FORNOST_SHUTTER_TONE = "4a4640"
WALL_WALK_THICKNESS = q("0.25")
WALL_LOW_PARAPET = q("0.6")
WALL_BATTLEMENT_DEPTH = 1.0
BUILDING_STOREYS = 2
HOUSE_DOOR = P.Opening(q("1.1"), q(0), q("2.6"))
BUILDING_ROOF_PITCH = 45.0
THARBAD_STONE_TONES = ("7c7872", "6e6a65", "86827a", "64605b", "76726c")
THARBAD_ROOF_TONES = ("4a4038", "3e3731", "54493f", "443c35")
FORNOST_LOOK_SEEDS = {"tone": (192217, 6), "shutter": (9766, 4), "storeys": (1985, 3), "flat": (289, 2), "pitch": (3020, 4), "old": (167, 2)}


def _fornost_pick(key: str, choice: str) -> int:
    seed, count = FORNOST_LOOK_SEEDS[choice]
    return int.from_bytes(hashlib.sha256(f"{choice}/{seed}/{key}".encode()).digest()[:4], "big") % count


def _fornost_look(key: str) -> dict:
    flat = _fornost_pick(key, "flat") == 0
    return {
        "stone_tone": FORNOST_STONE_TONES[_fornost_pick(key, "tone")],
        "shutter_tone": FORNOST_SHUTTER_TONES[_fornost_pick(key, "shutter")],
        "storeys": 3 if _fornost_pick(key, "storeys") == 1 else 2,
        "roof_axis": "x" if flat else "z",
        "roof_form": "flat" if flat else "gable",
        "covering": "slab" if flat else "thatch",
        "pitch": 1.5 if flat else 52.0 + _fornost_pick(key, "pitch") * 2.0,
        "old": _fornost_pick(key, "old") == 1,
    }


def _load_rooms() -> dict:
    path = ROOMS_PATH if ROOMS_PATH.exists() else FALLBACK_ROOMS_PATH
    with gzip.open(path, "rt", encoding="utf-8") as handle:
        return json.load(handle)["rooms"]


def _room_cell(row: list) -> tuple[int, int]:
    x, y, _w, _h = row[:4]
    return round((x - 0.5) * 2) // 2 + 1, round((y - 0.5) * 2) // 2 + 1


def _open_door(comp: list[str], rooms: dict, frooms: dict, ed: dict) -> tuple[str, tuple[int, int] | None]:
    hidden = set()
    for rid in comp:
        exs = (rooms.get(rid) or {}).get("exits") or {}
        secret = _hidden_outer_sides([rid], ed)
        hidden |= secret
        for side in ("south", "north", "east", "west"):
            target = str((exs.get(side) or {}).get("target", ""))
            if side not in secret and target in frooms and frooms[target][8] == "open":
                return side, _room_cell(frooms[rid])
    return "" if "south" in hidden else "south", None


def _whole_cells(comp: list[str], frooms: dict) -> list[tuple[int, int]] | None:
    units: set[tuple[int, int]] = set()
    for rid in comp:
        x, y, w, h = frooms[rid][:4]
        edges = [(x - 0.5) * 2, (x + w - 0.5) * 2, (y - 0.5) * 2, (y + h - 0.5) * 2]
        snapped = [round(edge) for edge in edges]
        if any(abs(edge - value) > 1e-6 for edge, value in zip(edges, snapped, strict=True)):
            return None
        a0, a1, b0, b1 = snapped
        if a1 <= a0 or b1 <= b0:
            return None
        for a in range(a0, a1):
            for b in range(b0, b1):
                if (a, b) in units:
                    return None
                units.add((a, b))
    cells: dict[tuple[int, int], set[tuple[int, int]]] = {}
    for a, b in units:
        cells.setdefault((a // 2, b // 2), set()).add((a % 2, b % 2))
    if not cells or any(len(half) != 4 for half in cells.values()):
        return None
    return [(cell[0] + 1, cell[1] + 1) for cell in sorted(cells)]


def _has_room_above(cell: tuple[int, int], frooms: dict) -> bool:
    x, y = cell[0] - 0.5, cell[1] - 0.5
    for row in frooms.values():
        if row[4] <= 0:
            continue
        ox, oy, w, h = row[:4]
        if min(x + 1.0, ox + w) - max(x, ox) > 0.01 and min(y + 1.0, oy + h) - max(y, oy) > 0.01:
            return True
    return False


def _roof_cells(comp: list[str], frooms: dict) -> list[tuple[int, int]]:
    cells = _whole_cells(comp, frooms) or []
    return [cell for cell in cells if not _has_room_above(cell, frooms)]


def _split_bodies(comp: list[str], frooms: dict) -> list[tuple[str, list[str], list[tuple[int, int]]]]:
    cells = _whole_cells(comp, frooms)
    if cells is None:
        return [("house", comp, [])]
    capped_rows = {cell[1] for cell in cells if _has_room_above(cell, frooms)}
    if not capped_rows:
        return [("house", comp, cells)]
    wall = sorted((rid for rid in comp if _room_cell(frooms[rid])[1] in capped_rows), key=int)
    building = sorted((rid for rid in comp if _room_cell(frooms[rid])[1] not in capped_rows), key=int)
    if not wall or not building:
        return [("house", comp, cells)]
    return [("wall", wall, sorted({_room_cell(frooms[rid]) for rid in wall})),
            ("building", building, sorted({_room_cell(frooms[rid]) for rid in building}))]


def _touch_span(building_cells: list[tuple[int, int]], wall_cells: list[tuple[int, int]]) -> tuple[tuple[str, object, object], ...]:
    b_x0 = min(cell[0] for cell in building_cells)
    b_x1 = max(cell[0] for cell in building_cells) + 1
    b_y = min(cell[1] for cell in building_cells)
    w_x0 = min(cell[0] for cell in wall_cells)
    w_x1 = max(cell[0] for cell in wall_cells) + 1
    w_y = min(cell[1] for cell in wall_cells)
    lo = (max(b_x0, w_x0) - b_x0) * 16
    hi = (min(b_x1, w_x1) - b_x0) * 16
    if hi <= lo:
        return ()
    side = "south" if w_y < b_y else "north" if w_y > b_y else ""
    return ((side, q(lo), q(hi)),) if side else ()


def _way_doors(
    key: str, body: list[str], cells: list[tuple[int, int]], frooms: dict, rooms: dict, ed: dict, opening: P.Opening | None = None,
) -> tuple[plan.Opening, ...]:
    cell_set, west, north = set(cells), min(cell[0] for cell in cells) - 0.5, max(cell[1] for cell in cells) + 0.5
    found = {}
    for rid in body:
        x, y, wide, deep, level = frooms[rid][:5]
        cell, secret = _room_cell(frooms[rid]), _hidden_outer_sides([rid], ed)
        for side, (dx, dy) in DIR_DELTA.items():
            target = str((((rooms.get(rid) or {}).get("exits") or {}).get(side) or {}).get("target", ""))
            if target not in frooms or target in body or (cell[0] + dx, cell[1] + dy) in cell_set:
                continue
            at = q(((x + wide / 2 - west) if side in ("north", "south") else (north - y - deep / 2)) * 16)
            source = SECRET_WAY if side in secret else "way:"
            found.setdefault((level, side, at), plan.Opening(key.format(level=level, cell=cells.index(cell) if cell in cells else 0),
                                                             side, at, "door", q(4), f"{source}{rid}-{side}", opening=opening))
    return tuple(found.values())


def _upper_gaps(cells: list[tuple[int, int]], frooms: dict, rooms: dict, ed: dict) -> list[tuple[str, float, float, float, float]]:
    over = sorted((rid for rid, row in frooms.items() if 0 < row[4] * float(P.LEVEL) < float(CITY_WALL_HEIGHT) and _room_cell(row) in cells), key=int)
    width = (max(cell[0] for cell in cells) - min(cell[0] for cell in cells) + 1) * 16
    depth = (max(cell[1] for cell in cells) - min(cell[1] for cell in cells) + 1) * 16
    gaps = []
    for way in _way_doors("wall-row", over, cells, frooms, rooms, ed):
        rid, side = way.source.rpartition(":")[2].split("-")
        at = float(way.at)
        if not 0 < at < (width if side in ("north", "south") else depth):
            continue
        if way.source.startswith(SECRET_WAY):
            raise ValueError(f"{rid} {side}: a hidden way over the wall row needs a shut bay of its own")
        drawn = _drawn_opening(rid, side, ed)
        foot = frooms[rid][4] * float(P.LEVEL)
        gaps.append((side, at - drawn[0] / 2, at + drawn[0] / 2, foot, foot + drawn[1]))
    return gaps


def _drawn_opening(rid: str, side: str, ed: dict) -> tuple[float, float]:
    for edge in ed.get("edges") or ():
        opening = (edge.get("doorway") or {}).get("opening")
        if opening and (rid, side) in ((str(edge.get("a")), edge.get("dir_a")), (str(edge.get("b")), edge.get("dir_b"))):
            return float(opening["width"]), float(opening["height"])
    stock = P.PARTS["portal"].opening
    return float(stock.clear), float(stock.head)


def _cut_faces(placements: list[dict], gaps: list[tuple[str, float, float, float, float]]) -> list[dict]:
    for side, lo, hi, foot, head in gaps:
        placements = [piece for p in placements for piece in
                      (_cut_face(p, side, lo, hi, foot, head) if p["key"].startswith(side + "/") and shut_bays.is_face(p) else [p])]
    return placements


def _cut_face(piece: dict, side: str, lo: float, hi: float, foot: float, head: float) -> list[dict]:
    axis = 0 if side in ("north", "south") else 2
    (x, y, z), (long, tall, thick) = piece["origin"], piece["size"]
    mid = (x, y, z)[axis]
    left, right, low, high = mid - long / 2, mid + long / 2, y - tall / 2, y + tall / 2
    a, b, c, d = max(left, lo), min(right, hi), max(low, foot), min(high, head)
    if b - a < 1e-6 or d - c < 1e-6:
        return [piece]
    out = []
    for name, x0, x1, y0, y1 in (("before", left, a, low, high), ("after", b, right, low, high), ("under", a, b, low, c), ("over", a, b, d, high)):
        if x1 - x0 > 1e-6 and y1 - y0 > 1e-6:
            origin = [x, (y0 + y1) / 2, z]
            origin[axis] = (x0 + x1) / 2
            out.append(dict(piece, key=f"{piece['key']}/{name}", origin=origin, size=[x1 - x0, y1 - y0, thick], raised=y0 > 1e-6))
    return out


def _wall_fixture(cells: list[tuple[int, int]], openings: tuple[plan.Opening, ...] = ()) -> plan.Fixture:
    min_x = min(cell[0] for cell in cells)
    max_x = max(cell[0] for cell in cells)
    min_y = min(cell[1] for cell in cells)
    max_y = max(cell[1] for cell in cells)
    width, depth = (max_x - min_x + 1) * 16, (max_y - min_y + 1) * 16
    rooms = (plan.room("wall-row", 0, 0, width, depth, levels=2),)
    return plan.Fixture(
        "fornost-wall-row", "Fornost city wall walk over the garrison's southern rooms",
        (), rooms, (), openings, (q(width), q(depth)), plan.BATTLEMENTS,
        family="castle", face=plan.Face(pattern="plain", infill="stone", windows=""),
    )


def _wall_placements(
    cells: list[tuple[int, int]], placements: list[dict], joined: dict[str, tuple[tuple[float, float], ...]] | None = None,
    gaps: list[tuple[str, float, float, float, float]] | tuple = (),
) -> list[dict]:
    width = (max(cell[0] for cell in cells) - min(cell[0] for cell in cells) + 1) * 16
    depth = (max(cell[1] for cell in cells) - min(cell[1] for cell in cells) + 1) * 16
    old_top = (2 - 1) * float(P.LEVEL) + float(P.STOREY)
    height = float(CITY_WALL_HEIGHT)
    out = []
    for p in placements:
        key, part = p["key"], p["part"]
        if key.startswith("battlement/"):
            continue
        if part == "roof_walk":
            thick = float(WALL_WALK_THICKNESS)
            p = dict(p, layer="roof", material="stone", origin=[p["origin"][0], height - thick / 2, p["origin"][2]],
                     size=[p["size"][0], thick, p["size"][2]])
        elif p.get("layer") != "roof":
            bottom = float(p["origin"][1]) - float(p["size"][1]) / 2
            if abs(bottom + float(p["size"][1]) - old_top) < 1e-4:
                p = dict(p, origin=[p["origin"][0], (bottom + height) / 2, p["origin"][2]],
                         size=[p["size"][0], height - bottom, p["size"][2]])
        out.append(p)
    out = _cut_faces(out, list(gaps))
    joined = joined or {}
    out += _walk_edges(width, depth, height, joined)
    for side in ("north", "south"):
        out += _battlement(side, _free_runs(width, joined.get(side, ())), depth, height)
    return out


def _ring_runs(cells: list[tuple[int, int]], courses: list[dict]) -> dict[str, tuple[tuple[float, float], ...]]:
    west, east = min(cell[0] for cell in cells) - 0.5, max(cell[0] for cell in cells) + 0.5
    south, north = min(cell[1] for cell in cells) - 0.5, max(cell[1] for cell in cells) + 0.5
    found: dict[str, list[tuple[float, float]]] = {}
    for segment in (s for course in courses for s in ring_course.wall_segments(course)):
        a, b = segment["a"], segment["b"]
        if segment["kind"] != "stone" or abs(a[1] - b[1]) > ring_course.AXIS_EPS:
            continue
        out = ring_course.outward(a, b)
        for side, line in (("north", north), ("south", south)):
            lo, hi = max(west, min(a[0], b[0])), min(east, max(a[0], b[0]))
            if abs(a[1] - line) <= ring_course.AXIS_EPS and out[1] * DIR_DELTA[side][1] > 0 and hi - lo > ring_course.AXIS_EPS:
                found.setdefault(side, []).append(((lo - west) * 16, (hi - west) * 16))
    return {side: tuple(sorted(runs)) for side, runs in found.items()}


def _free_runs(width: float, joined: tuple[tuple[float, float], ...]) -> list[tuple[float, float]]:
    free, at = [], 0.0
    for lo, hi in (*joined, (float(width), float(width))):
        if lo - at > 1e-6:
            free.append((at, lo))
        at = max(at, hi)
    return free


def _walk_edges(width: float, depth: float, height: float, joined: dict[str, tuple[tuple[float, float], ...]]) -> list[dict]:
    skin, thick, reach = float(P.SKIN), float(WALL_WALK_THICKNESS), WALL_BATTLEMENT_DEPTH - float(P.SKIN)
    boxes = [("west", (skin + reach / 2, depth / 2), (reach, depth - 2 * WALL_BATTLEMENT_DEPTH)),
             ("east", (width - skin - reach / 2, depth / 2), (reach, depth - 2 * WALL_BATTLEMENT_DEPTH))]
    for side, runs in joined.items():
        z = skin + reach / 2 if side == "north" else depth - skin - reach / 2
        for lo, hi in runs:
            a, b = max(lo, WALL_BATTLEMENT_DEPTH), min(hi, width - WALL_BATTLEMENT_DEPTH)
            if b > a:
                boxes.append((f"{side}-{lo:g}", ((a + b) / 2, z), (b - a, reach)))
    return [{"key": f"walk/{name}", "part": "roof_walk", "shape": "box", "role": "solid", "layer": "roof",
             "origin": [at[0], height - thick / 2, at[1]], "size": [size[0], thick, size[1]],
             "yaw": 0.0, "pitch": 0.0, "material": "stone"} for name, at, size in boxes]


def _battlement(side: str, runs: list[tuple[float, float]], depth: float, height: float) -> list[dict]:
    half = WALL_BATTLEMENT_DEPTH / 2
    z, low = (half, float(WALL_LOW_PARAPET)) if side == "north" else (depth - half, float(P.BREAST))
    out = []
    for n, (lo, hi) in enumerate(runs):
        key = f"battlement/{side}/" + (f"{n}/" if n else "")
        out.append(_edge_box(key + "parapet", "parapet", (lo + hi) / 2, hi - lo, height, low, z))
        if side == "south":
            span = hi - lo
            merlon, crenel = min(float(P.MERLON), span), float(P.CRENEL)
            count = max(1, int((span + crenel) // (merlon + crenel)))
            gap = (span - count * merlon) / (count + 1)
            out += [_edge_box(f"{key}merlon-{i}", "merlon", lo + gap + i * (merlon + gap) + merlon / 2, merlon, height + low, float(P.MERLON_HIGH), z)
                    for i in range(count)]
    return out


def _edge_box(key: str, part: str, x: float, long: float, foot: float, tall: float, z: float) -> dict:
    return {"key": key, "part": part, "shape": "box", "role": "solid", "layer": "roof", "origin": [x, foot + tall / 2, z],
            "size": [long, tall, WALL_BATTLEMENT_DEPTH], "yaw": 0.0, "pitch": 0.0, "material": "stone"}


def _window_sides(text: str) -> set[str]:
    sides = set()
    for sentence in re.split(r"(?<=[.!?])\s+", text.lower()):
        if not re.search(r"\bwindows?\b", sentence):
            continue
        for word in re.findall(r"\b(north|south|east|west)(?:ern)?\b", sentence):
            sides.add(word)
    return sides


def _cell_window_sides(body: list[str], frooms: dict, rooms: dict) -> dict[tuple[int, int], set[str]]:
    found: dict[tuple[int, int], set[str]] = {}
    for rid in body:
        text = (rooms.get(rid) or {}).get("text") or ""
        sides = _window_sides(text)
        if sides:
            found.setdefault(_room_cell(frooms[rid]), set()).update(sides)
    return found


def _building_openings(
    key: str, cells: list[tuple[int, int]], storeys: int, hidden_sides: set[str], touch: tuple,
    window_sides: dict[tuple[int, int], set[str]] | None = None,
) -> list:
    cell_set = set(cells)
    min_x = min(cell[0] for cell in cells)
    max_y = max(cell[1] for cell in cells)
    openings = []
    for idx, (cx, cy) in enumerate(cells):
        sides = (window_sides or {}).get((cx, cy), set())
        if not sides:
            continue
        x0, z0 = (cx - min_x) * 16, (max_y - cy) * 16
        for side, dx, dy, at in (
            ("south", 0, -1, x0 + 8), ("north", 0, 1, x0 + 8),
            ("east", 1, 0, z0 + 8), ("west", -1, 0, z0 + 8),
        ):
            if side not in sides or (cx + dx, cy + dy) in cell_set or side in hidden_sides:
                continue
            if any(word == side and float(lo) - 1e-6 <= at <= float(hi) + 1e-6 for word, lo, hi in touch):
                continue
            for st in range(1, storeys):
                rk = f"{key}-s{st}-r{idx}"
                openings.append(plan.Opening(rk, side, q(at), "window", q(4), f"window:{rk}-{side}-{at:g}",
                                             opening=P.PARTS["arrow_slit"].opening))
    return openings


def _building_fixture(
    key: str, about: str, cells: list[tuple[int, int]], hidden_sides: set[str] = frozenset(),
    touch: tuple = (), window_sides: dict[tuple[int, int], set[str]] | None = None, doors: tuple[plan.Opening, ...] = (),
) -> plan.Fixture:
    min_x = min(cell[0] for cell in cells)
    max_x = max(cell[0] for cell in cells)
    min_y = min(cell[1] for cell in cells)
    max_y = max(cell[1] for cell in cells)
    wide, deep = max_x - min_x + 1, max_y - min_y + 1
    rooms = []
    shared = []
    for st in range(BUILDING_STOREYS):
        for idx, (cx, cy) in enumerate(cells):
            x0, z0 = (cx - min_x) * 16, (max_y - cy) * 16
            rooms.append(plan.room(f"{key}-s{st}-r{idx}", x0, z0, x0 + 16, z0 + 16, st, decorative=st > 0))
        for i, (cx, cy) in enumerate(cells):
            for j, (ox, oy) in enumerate(cells):
                if j > i and abs(cx - ox) + abs(cy - oy) == 1:
                    shared.append(plan.Shared(f"{key}-s{st}-r{i}", f"{key}-s{st}-r{j}", "open"))
    openings = _building_openings(key, cells, BUILDING_STOREYS, set(hidden_sides), touch, window_sides)
    face = plan.Face(pattern="plain", infill="stone", paint="warm_grey", windows="plain")
    axis = "x" if wide >= deep else "z"
    return plan.Fixture(
        key, about, (), tuple(rooms), tuple(shared), (*openings, *doors), (q(wide * 16), q(deep * 16)), axis,
        roof_form="gable", look=plan.Look(pitch=BUILDING_ROOF_PITCH, covering="slate"),
        chimney=None, old=False, family="castle", face=face, touch=touch,
    )


def _building_placements(placements: list[dict]) -> list[dict]:
    return [dict(p, material="stone") if p["part"] == "gable" else p for p in placements]


def _hidden_outer_sides(comp: list[str], ed: dict) -> set[str]:
    members = set(comp)
    sides: set[str] = set()
    for edge in ed.get("edges") or ():
        disc = edge.get("discovery") or {}
        if not (disc.get("hidden") or disc.get("secret") or disc.get("secret_a") or disc.get("secret_b")):
            continue
        a, b = str(edge.get("a") or ""), str(edge.get("b") or "")
        if (a in members) != (b in members):
            room, side = (a, edge.get("dir_a")) if a in members else (b, edge.get("dir_b"))
            if room in members and side:
                sides.add(str(side))
    return sides


def _anchor_at(cells: list[tuple[int, int]], anchor_cell: tuple[int, int]) -> tuple[float, float]:
    min_x = min(cell[0] for cell in cells)
    max_y = max(cell[1] for cell in cells)
    return (anchor_cell[0] - min_x) * 16.0 + 8.0, (max_y - anchor_cell[1]) * 16.0 + 8.0


def _stable_key(rid: str, rooms: dict) -> str:
    server = str((((rooms.get(rid) or {}).get("look") or {}).get("server_id")) or "")
    return room_key(rid, server or None)


def _blocked_keys() -> set[str]:
    table = plot_house.table()
    blocked = {key for plan in (table.get("own_plans") or {}).values() for key in (plan.get("leaves") or {})}
    for row in (table.get("joined") or {}).get("houses", ()):
        blocked.update(row.get("rooms", ()))
    return blocked


def _component_cells(comp: list[str], rooms: dict) -> list[tuple[int, int]]:
    comp_set = set(comp)
    coords: dict[str, tuple[int, int]] = {comp[0]: (0, 0)}
    q_bfs = deque([comp[0]])
    while q_bfs:
        cur = q_bfs.popleft()
        cx, cy = coords[cur]
        exs = (rooms.get(cur) or {}).get("exits") or {}
        for side, (dx, dy) in DIR_DELTA.items():
            target = str((exs.get(side) or {}).get("target", ""))
            if target in comp_set and target not in coords:
                coords[target] = (cx + dx, cy + dy)
                q_bfs.append(target)
    ordered = []
    seen_xy: set[tuple[int, int]] = set()
    for rid in comp:
        xy = coords.get(rid, (0, 0))
        if xy not in seen_xy:
            seen_xy.add(xy)
            ordered.append(xy)
    return ordered


def _build_fixture(
    key: str,
    about: str,
    cells: list[tuple[int, int]],
    storeys: int,
    roof: str,
    roof_form: str,
    covering: str,
    pitch: float,
    door_side: str = "south",
    stone_to: int = 20,
    face: plan.Face | None = None,
    chimney: bool = True,
    old: bool = False,
    door_cell: tuple[int, int] | None = None,
) -> tuple[plan.Fixture, tuple[float, float]]:
    min_x = min(c[0] for c in cells)
    max_y = max(c[1] for c in cells)
    w_cells = max(c[0] for c in cells) - min_x + 1
    d_cells = max_y - min(c[1] for c in cells) + 1
    rooms_list = []
    openings = []
    shared = []
    cell_set = set(cells)
    door_placed = False
    for st in range(storeys):
        for idx, (cx, cy) in enumerate(cells):
            x0 = (cx - min_x) * 16
            z0 = (max_y - cy) * 16
            rk = f"{key}-s{st}-r{idx}"
            rooms_list.append(plan.room(rk, x0, z0, x0 + 16, z0 + 16, st, decorative=st > 0))
            for side, dx, dy, at in (
                ("south", 0, -1, x0 + 8),
                ("north", 0, 1, x0 + 8),
                ("east", 1, 0, z0 + 8),
                ("west", -1, 0, z0 + 8),
            ):
                if (cx + dx, cy + dy) not in cell_set:
                    if st == 0 and not door_placed and side == door_side and (door_cell is None or (cx, cy) == door_cell):
                        openings.append(bree._w(rk, side, at, "door", source=f"way:{key}"))
                        door_placed = True
                    else:
                        openings.append(bree._w(rk, side, at, "window", source=f"win:{rk}-{side}"))
        for i, (cx, cy) in enumerate(cells):
            for j, (ox, oy) in enumerate(cells):
                if j > i and abs(cx - ox) + abs(cy - oy) == 1:
                    shared.append(plan.Shared(f"{key}-s{st}-r{i}", f"{key}-s{st}-r{j}", "open"))
    ax = (cells[0][0] - min_x) * 16.0 + 8.0
    az = (max_y - cells[0][1]) * 16.0 + 8.0
    chim = (q(ax), q(max(4.0, az - 4.0))) if chimney else None
    used_face = face or plan.Face(pattern="plain", infill="stone", paint="warm_grey", windows="shuttered")
    fix = bree._fix(
        key, about, tuple(rooms_list), tuple(shared), tuple(openings), (w_cells * 16, d_cells * 16),
        roof=roof, roof_form=roof_form, roof_ends="gable", chimney=chim,
        stone_to=q(stone_to),
        look=plan.Look(pitch=pitch, covering=covering),
        face=used_face,
        old=old,
    )
    return fix, (ax, az)


def _compact_placement(
    p: dict,
    ox: float,
    oy: float,
    oz: float,
    is_ground: bool,
    stone_colour: str = "",
    roof_colour: str = "",
    shutter_colour: str = "",
) -> dict:
    o = p["origin"]
    gx, gz = o[0], o[2]
    mat = p.get("material", "")
    part = p["part"]
    yaw_deg = round(float(p["yaw"]), 2)
    if part == "blind_glass" and not is_ground:
        rad = math.radians(yaw_deg)
        gx += math.sin(rad) * 0.28
        gz += math.cos(rad) * 0.28
    out = {
        "key": p["key"],
        "part": part,
        "shape": p["shape"],
        "role": p["role"],
        "layer": p["layer"],
        "origin": [round(gx - ox, 4), round(o[1] - oy, 4), round(gz - oz, 4)],
        "size": [round(v, 4) for v in p["size"]],
        "yaw": yaw_deg,
        "pitch": round(float(p["pitch"]), 2),
        "material": mat,
    }
    if is_ground:
        out["ground"] = True
    if p.get("roll"):
        out["roll"] = round(float(p["roll"]), 2)
    colour = p.get("colour", "")
    if stone_colour and part in STONE_PARTS and mat == "stone":
        colour = stone_colour
    elif roof_colour and part in ("roof_plane", "ridge") and mat in ("shingle", "ridge"):
        colour = roof_colour
    elif shutter_colour and part == "shutter":
        colour = shutter_colour
    if colour:
        out["colour"] = colour
    if p.get("apex") is not None and p.get("apex") != 0.5:
        out["apex"] = round(float(p["apex"]), 4)
    if p.get("shape") == "hull":
        out["points"] = [[round(v[0], 4), round(v[1], 4), round(v[2], 4)] for v in p["points"]]
        out["faces"] = p["faces"]
    return out


def _outer_edges(fixture: plan.Fixture) -> list[tuple[int, float, float, float]]:
    rooms = [room for room in fixture.rooms if room.storey == 0]
    edges = []
    for room in rooms:
        x0, z0, x1, z1 = float(room.x0), float(room.z0), float(room.x1), float(room.z1)
        west = any(other is not room and abs(float(other.x1) - x0) < 1e-6 and min(z1, float(other.z1)) - max(z0, float(other.z0)) > 1e-6 for other in rooms)
        east = any(other is not room and abs(float(other.x0) - x1) < 1e-6 and min(z1, float(other.z1)) - max(z0, float(other.z0)) > 1e-6 for other in rooms)
        north = any(other is not room and abs(float(other.z1) - z0) < 1e-6 and min(x1, float(other.x1)) - max(x0, float(other.x0)) > 1e-6 for other in rooms)
        south = any(other is not room and abs(float(other.z0) - z1) < 1e-6 and min(x1, float(other.x1)) - max(x0, float(other.x0)) > 1e-6 for other in rooms)
        if not west:
            edges.append((0, x0, z0, z1))
        if not east:
            edges.append((0, x1, z0, z1))
        if not north:
            edges.append((2, z0, x0, x1))
        if not south:
            edges.append((2, z1, x0, x1))
    return edges


def _is_ground_exterior(p: dict, w: float, d: float, outer: list[tuple[int, float, float, float]] | None = None) -> bool:
    if p["layer"] in ("floor", "ceiling", "roof") or p["role"] not in EXTERIOR_ROLES:
        return False
    if p["part"] in ("backing", "door_leaf", "threshold"):
        return False
    key = str(p.get("key", ""))
    if "/interior" in key or "partition" in key:
        return False
    ox, oz = float(p["origin"][0]), float(p["origin"][2])
    if outer is None:
        return ox < 1.2 or ox > w - 1.2 or oz < 1.2 or oz > d - 1.2
    for axis, at, low, high in outer:
        if axis == 0:
            if abs(ox - at) <= 1.2 and low - 1.2 <= oz <= high + 1.2:
                return True
        elif abs(oz - at) <= 1.2 and low - 1.2 <= ox <= high + 1.2:
            return True
    return False


def _extract_crown(
    fixture: plan.Fixture,
    anchor_xz: tuple[float, float],
    member_rooms: list[str],
    stone_colour: str = "",
    roof_colour: str = "",
    shutter_colour: str = "",
    placements_of: object = None,
) -> dict:
    doc = plan.build(fixture, 0)
    placements = placements_of(doc["placements"]) if placements_of is not None else doc["placements"]
    ox, oz = anchor_xz
    oy = float(P.LEVEL)
    w, d = float(fixture.size[0]), float(fixture.size[1])
    outer = _outer_edges(fixture)
    kept = []
    win_lintels: dict[str, dict] = {}
    win_sills: dict[str, dict] = {}
    win_hoods: dict[str, tuple[dict, bool]] = {}
    win_ledges: dict[str, dict] = {}
    has_built_glass: set[str] = set()
    for p in placements:
        if p["role"] in ("reserve", "clear", "interior", "furnishing"):
            continue
        is_roof = p["layer"] == "roof" or p["part"] in CROWN_PARTS
        st = int(p.get("storey", 0))
        sealed_floor = not member_rooms and p["part"] == "ceiling"
        if is_roof or st >= 1 or sealed_floor:
            cp = _compact_placement(p, ox, oy, oz, False, stone_colour, roof_colour, shutter_colour)
            kept.append(cp)
            key = str(p.get("key", ""))
            if p["part"] == "blind_glass" and key.endswith("/glass"):
                has_built_glass.add(key[:-6])
            elif p["part"] == "window_hood" and key.endswith("/hood"):
                win_hoods[key[:-5]] = (cp, False)
            elif p["part"] == "window_sill" and key.endswith("/sill-ledge"):
                win_ledges[key[:-11]] = cp
        elif _is_ground_exterior(p, w, d, outer):
            cp = _compact_placement(p, ox, oy, oz, True, stone_colour, roof_colour, shutter_colour)
            kept.append(cp)
            key = str(p.get("key", ""))
            if p["part"] == "window" and p["role"] != "anchor":
                if key.endswith("/lintel"):
                    win_lintels[key[:-7]] = cp
                elif key.endswith("/sill"):
                    win_sills[key[:-5]] = cp
            elif p["part"] == "window_hood" and key.endswith("/hood"):
                win_hoods[key[:-5]] = (cp, True)
            elif p["part"] == "window_sill" and key.endswith("/sill-ledge"):
                win_ledges[key[:-11]] = cp
            if p["part"] in WALL_BODY_PARTS and p["role"] != "anchor" and not p.get("raised"):
                kept.append({
                    "key": cp["key"] + "/plinth",
                    "part": "plinth",
                    "shape": "box",
                    "role": "exterior",
                    "layer": "wall",
                    "ground": True,
                    "origin": [cp["origin"][0], round(-0.30 - oy, 4), cp["origin"][2]],
                    "size": [cp["size"][0], 1.10, round(cp["size"][2] + 0.08, 4)],
                    "yaw": cp["yaw"],
                    "pitch": 0.0,
                    "material": "rubble",
                })
    for prefix, lintel in win_lintels.items():
        sill = win_sills.get(prefix)
        if sill is None:
            continue
        gh = round(lintel["origin"][1] - sill["origin"][1] - 0.28, 4)
        if gh <= 0.2:
            continue
        rad = math.radians(float(lintel["yaw"]))
        has_built_glass.add(prefix)
        kept.append({
            "key": prefix + "/glass",
            "part": "blind_glass",
            "shape": "box",
            "role": "detail",
            "layer": "window",
            "ground": True,
            "origin": [
                round((lintel["origin"][0] + sill["origin"][0]) * 0.5 + math.sin(rad) * 0.12, 4),
                round((lintel["origin"][1] + sill["origin"][1]) * 0.5, 4),
                round((lintel["origin"][2] + sill["origin"][2]) * 0.5 + math.cos(rad) * 0.12, 4),
            ],
            "size": [round(max(0.4, lintel["size"][0] - 0.04), 4), round(gh + 0.04, 4), 0.10],
            "yaw": lintel["yaw"],
            "pitch": 0.0,
            "material": "glass",
        })
    for prefix, (hood, is_g) in win_hoods.items():
        if prefix in has_built_glass:
            continue
        ledge = win_ledges.get(prefix)
        if ledge is None:
            continue
        gh = round(hood["origin"][1] - ledge["origin"][1] - 0.13, 4)
        if gh <= 0.2:
            continue
        rad = math.radians(float(hood["yaw"]))
        pane = {
            "key": prefix + "/glass",
            "part": "blind_glass",
            "shape": "box",
            "role": "detail",
            "layer": "window",
            "origin": [
                round((hood["origin"][0] + ledge["origin"][0]) * 0.5 - math.sin(rad) * 0.02, 4),
                round((hood["origin"][1] + ledge["origin"][1]) * 0.5, 4),
                round((hood["origin"][2] + ledge["origin"][2]) * 0.5 - math.cos(rad) * 0.02, 4),
            ],
            "size": [round(max(0.4, hood["size"][0] - 0.24), 4), round(gh, 4), 0.08],
            "yaw": hood["yaw"],
            "pitch": 0.0,
            "material": "glass",
        }
        if is_g:
            pane["ground"] = True
        kept.append(pane)
    crown = broken_roof.shut({
        "key": fixture.key,
        "family": fixture.family,
        "old": bool(fixture.old),
        "rooms": member_rooms,
        "placements": kept,
    })
    return shut_bays.with_twins(crown, _secret_bays(placements))


def _secret_bays(placements: list[dict]) -> dict[str, list[str]]:
    laid = {shut_bays.home_of(p): str(p["source"].get("from", "")) for p in placements if "source" in p}
    return {home: source.removeprefix(SECRET_WAY).split("-") for home, source in laid.items() if source.startswith(SECRET_WAY)}


def _collect_components(ed: dict, rooms: dict, space_id: str, whole_cells: bool = False) -> tuple[dict, list[list[str]]]:
    frooms = ed["frames"][space_id]["rooms"]
    roofed = {rid: row for rid, row in frooms.items() if row[4] == 0 and row[8] == "roofed"}
    seen: set[str] = set()
    components: list[list[str]] = []
    extra: list[list[str]] = []
    blocked = _blocked_keys() if whole_cells else set()
    for rid in sorted(roofed, key=int):
        if rid in seen:
            continue
        comp = []
        q_bfs = deque([rid])
        seen.add(rid)
        while q_bfs:
            cur = q_bfs.popleft()
            comp.append(cur)
            exs = (rooms.get(cur) or {}).get("exits") or {}
            for d in ("north", "south", "east", "west"):
                t = str((exs.get(d) or {}).get("target", ""))
                if t in roofed and t not in seen:
                    seen.add(t)
                    q_bfs.append(t)
        comp.sort(key=int)
        if _whole_cells(comp, frooms) is None or any((rooms.get(m) or {}).get("under_rock") for m in comp):
            continue
        if all(frooms[m][2] >= 0.99 and frooms[m][3] >= 0.99 for m in comp):
            components.append(comp)
            continue
        if whole_cells and not any(_stable_key(m, rooms) in blocked for m in comp):
            extra.append(comp)
    components.extend(extra)
    return frooms, components


RED_BARN = {
    "3859": ("fornost-gordun-barn", "Gordun's red-painted barn (3859)", "x"),
    "3858": ("fornost-stables-barn", "The stables in the eastern end of the red-painted barn (3858)", "z"),
}


def _fornost_spec(anchor: str, key: str, cells: list[tuple[int, int]], door_side: str, door_cell: tuple[int, int] | None = None) -> tuple[plan.Fixture, tuple[float, float], str, str]:
    look = _fornost_look(key)
    stone_tone = look["stone_tone"]
    shutter_tone = look["shutter_tone"]
    if anchor in RED_BARN:
        key, about, ridge = RED_BARN[anchor]
        fix, axz = _build_fixture(
            key, about, cells, 2, ridge, "gable", "shingle", 48.0,
            door_side=door_side, stone_to=0,
            face=plan.Face(pattern="boards", infill="plank", paint="ox_red", windows="plain"),
            chimney=False, old=True,
        )
        return fix, axz, "", ""
    if anchor == "3903":
        fix, axz = _build_fixture(
            "fornost-guardhouse", "Fornost palisade guardhouse (3903)", cells, 1, "x", "gable", "thatch", 52.0,
            door_side=door_side, stone_to=0,
            face=plan.Face(pattern="boards", infill="plank", paint="weathered", windows="shuttered"),
            chimney=True, old=True,
        )
        return fix, axz, "", ""
    if anchor == "3863":
        fix, axz = _build_fixture(
            "fornost-garrison", "Fornost Garrison (3863)", cells, 2, "x", "flat", "slab", 1.5,
            door_side=door_side, chimney=False, old=False, door_cell=door_cell,
        )
        return fix, axz, "a8a49c", "4a4640"
    if anchor == "3916":
        fix, axz = _build_fixture(
            "fornost-library", "Great Library of Fornost (3916)", cells, 2, "x", "flat", "slab", 1.5,
            door_side=door_side, chimney=False, old=False,
        )
        return fix, axz, "d6d0c4", "4a5a68"
    if anchor == "3914":
        fix, axz = _build_fixture(
            "fornost-baths", "Fornost Thermal Baths (3914)", cells, 2, "x", "flat", "slab", 1.5,
            door_side=door_side, chimney=True, old=False,
        )
        return fix, axz, "cec8bc", "4a5a68"
    if anchor == "3926":
        fix, axz = _build_fixture(
            "fornost-crown-inn", "Crown of Arnor Inn (3926)", cells, 2, "x", "gable", "thatch", 54.0,
            door_side=door_side, chimney=True, old=False,
        )
        return fix, axz, "c6c0b4", "4c5e48"
    if anchor == "3888":
        fix, axz = _build_fixture(
            "fornost-smithy", "Mighty Hammer Smithy (3888)", cells, 3, "z", "gable", "thatch", 54.0,
            door_side=door_side, chimney=True, old=True,
        )
        return fix, axz, "9e9a92", "5a5248"
    if anchor == "3887":
        fix, axz = _build_fixture(
            "fornost-armoury", "King's Armoury (3887)", cells, 2, "x", "flat", "slab", 1.5,
            door_side=door_side, chimney=True, old=False,
        )
        return fix, axz, "b8b4aa", "4a5a68"
    if anchor == "3898":
        fix, axz = _build_fixture(
            "fornost-warriors-guild", "Guild of Warriors (3898)", cells, 2, "x", "flat", "slab", 1.5,
            door_side=door_side, chimney=True, old=False,
        )
        return fix, axz, "c4beb2", "4a5a68"
    if anchor == "3906":
        fix, axz = _build_fixture(
            "fornost-ollys-tavern", "Olly's Tavern (3906)", cells, 2, "x", "gable", "thatch", 52.0,
            door_side=door_side, chimney=True, old=True,
        )
        return fix, axz, "9e9a92", "5a5248"
    if anchor == "102587":
        fix, axz = _build_fixture(
            "fornost-marble-palace", "Marble Palace (102587)", cells, 2, "z", "flat", "slab", 1.5,
            door_side=door_side, chimney=False, old=False,
        )
        return fix, axz, "dcd8ce", "4a5a68"
    fix, axz = _build_fixture(
        f"fornost-{anchor}", f"Fornost stone house {anchor}", cells, look["storeys"], look["roof_axis"], look["roof_form"],
        look["covering"], look["pitch"], door_side=door_side, chimney=True, old=look["old"],
    )
    return fix, axz, stone_tone, shutter_tone


def _tharbad_spec(anchor: str, idx: int, cells: list[tuple[int, int]], door_side: str) -> tuple[plan.Fixture, tuple[float, float], str, str, str]:
    stone_tone = THARBAD_STONE_TONES[idx % len(THARBAD_STONE_TONES)]
    roof_tone = THARBAD_ROOF_TONES[idx % len(THARBAD_ROOF_TONES)]
    shutter_tone = "3c3630"
    if anchor == "11560":
        fix, axz = _build_fixture(
            "tharbad-golden-knife", "The Golden Knife Bar (11560)", cells, 2, "z", "gable", "shingle", 52.0,
            door_side=door_side, chimney=True, old=True,
        )
        return fix, axz, "726e68", "3e3731", shutter_tone
    if anchor == "11532":
        fix, axz = _build_fixture(
            "tharbad-thirsty-ranger", "The Thirsty Ranger's Inn (11532)", cells, 2, "x", "gable", "shingle", 50.0,
            door_side=door_side, chimney=True, old=True,
        )
        return fix, axz, "6e6a65", "443c35", shutter_tone
    if anchor == "11537":
        fix, axz = _build_fixture(
            "tharbad-grocery", "Tharbad Grocery (11537)", cells, 3, "x", "gable", "shingle", 56.0,
            door_side=door_side, chimney=True, old=True,
        )
        return fix, axz, "64605b", "3e3731", shutter_tone
    if anchor == "11493":
        fix, axz = _build_fixture(
            "tharbad-illusionist", "The Illusionist's House (11493)", cells, 2, "x", "gable", "shingle", 50.0,
            door_side=door_side, chimney=True, old=False,
        )
        return fix, axz, "9a968e", "4a4038", "46423c"
    if anchor == "11534":
        fix, axz = _build_fixture(
            "tharbad-stable", "Tharbad Stable (11534)", cells, 2, "x", "gable", "shingle", 46.0,
            door_side=door_side, chimney=False, old=True,
        )
        return fix, axz, "6e6a65", "4a4038", shutter_tone
    if anchor == "11557":
        fix, axz = _build_fixture(
            "tharbad-thieves-guild", "Thieves Guild (11557)", cells, 2, "z", "gable", "shingle", 48.0,
            door_side=door_side, chimney=True, old=True,
        )
        return fix, axz, "5c5954", "3a342e", shutter_tone
    storeys = 3 if idx % 3 == 0 else 2
    roof_axis = "z" if idx % 2 == 0 else "x"
    pitch = 48.0 + (idx % 5) * 2.5
    if anchor == "11501":
        stone_tone = "d4d0c6"
    fix, axz = _build_fixture(
        f"tharbad-{anchor}", f"Tharbad stone house {anchor}", cells, storeys, roof_axis, "gable", "shingle", pitch,
        door_side=door_side, chimney=True, old=True,
    )
    return fix, axz, stone_tone, roof_tone, shutter_tone


def _wall_top(crown: dict) -> float:
    ground = [p for p in crown["placements"]
              if p["part"] in WALL_BODY_PARTS]
    return max(round(p["origin"][1] + p["size"][1] / 2 + float(P.LEVEL), 4) for p in ground)


ROOF_UNDER_FLOOR = 0.05


def _low_hall(front: str, hall: str, frooms: dict, roof: list[dict]) -> list[dict]:
    fx, fy, fw, fd = frooms[front][:4]
    x, y, wide, deep = frooms[hall][:4]
    west, east = ((at - fx - fw / 2) * CELL_UNITS for at in (x, x + wide))
    north, south = ((fy + fd / 2 - at) * CELL_UNITS for at in (y + deep, y))
    slab = next(p for p in roof if p["part"] == "roof_plane")
    rim = next(p for p in roof if p["part"] == "roof_parapet")
    drop, thick, high = float(P.LEVEL), rim["size"][0], 0.3
    boxes = [("slab", slab, -ROOF_UNDER_FLOOR - high / 2, high, west, east, north, south)]
    for side, edge, x0, x1, z0, z1 in (("west", (x, y, x, y + deep), west, west + thick, north, south),
                                       ("east", (x + wide, y, x + wide, y + deep), east - thick, east, north, south),
                                       ("north", (x, y + deep, x + wide, y + deep), west, east, north, north + thick),
                                       ("south", (x, y, x + wide, y), west, east, south - thick, south)):
        if not _walled_along(edge, hall, frooms):
            boxes.append((f"parapet-{side}", rim, rim["origin"][1] - drop, rim["size"][1], x0, x1, z0, z1))
    out = []
    for name, like, at, tall, x0, x1, z0, z1 in boxes:
        row = {key: value for key, value in like.items() if key not in ("points", "faces", "fall")}
        out.append({**row, "key": f"roof/low-hall/{name}", "shape": "box",
                    "origin": [round((x0 + x1) / 2, 4), round(at, 4), round((z0 + z1) / 2, 4)],
                    "size": [round(x1 - x0, 4), tall, round(z1 - z0, 4)]})
    return out


def _walled_along(edge: tuple[float, float, float, float], hall: str, frooms: dict) -> bool:
    x0, y0, x1, y1 = edge
    upright = x0 == x1
    met = 0.0
    for key, row in frooms.items():
        if key == hall or row[4] != 0 or row[8] != "roofed":
            continue
        left, low, right, high = row[0], row[1], row[0] + row[2], row[1] + row[3]
        if upright and min(abs(left - x0), abs(right - x0)) < 0.01:
            met += max(0.0, min(high, y1) - max(low, y0))
        elif not upright and min(abs(low - y0), abs(high - y0)) < 0.01:
            met += max(0.0, min(right, x1) - max(left, x0))
    return met > (y1 - y0 if upright else x1 - x0) - 0.01


def build_fornost_crowns() -> dict:
    with gzip.open(EDGES_PATH, "rt", encoding="utf-8") as handle:
        ed = json.load(handle)
    rooms = _load_rooms()
    _made, world = laid_town.laid()
    frooms, components = _collect_components(ed, rooms, FORNOST, whole_cells=True)
    courses = ring_course.read(OVERLAYS).get(FORNOST, [])
    crowns, houses = {}, []
    low = frozenset(LOW_HALLS.values())
    for whole in components:
        comp = [room for room in whole if room not in low]
        if not comp:
            continue
        bodies = _split_bodies(comp, frooms)
        if len(bodies) == 1:
            anchor = comp[0]
            if anchor in FORNOST_SKIP:
                continue
            cells = _roof_cells(comp, frooms)
            if not cells:
                continue
            anchor_cell = _room_cell(frooms[anchor])
            door_side, door_cell = _open_door(comp, rooms, frooms, ed)
            fix, _axz, stone_tone, shutter_tone = _fornost_spec(anchor, _stable_key(anchor, rooms), cells, door_side, door_cell=door_cell)
            axz = _anchor_at(cells, anchor_cell)
            fix = replace(fix, higher=higher_rooms(frooms, anchor, comp, float(P.STOREY), axz),
                          broken=plots.roof_mark(kit_house.roof_over(world, comp), world.catalogue.keys[anchor]))
            houses.append((anchor, fix, axz, comp, {"stone_colour": stone_tone, "shutter_colour": shutter_tone}))
            continue
        wall_cells = next((body_cells for kind, _body, body_cells in bodies if kind == "wall"), [])
        for kind, body, body_cells in bodies:
            anchor = body[0]
            if anchor in FORNOST_SKIP:
                continue
            cells = body_cells if kind == "wall" else [cell for cell in body_cells if not _has_room_above(cell, frooms)]
            if not cells:
                continue
            axz = _anchor_at(cells, _room_cell(frooms[anchor]))
            if kind == "wall":
                fix = _wall_fixture(cells, _way_doors("wall-row", body, cells, frooms, rooms, ed))
                stone_tone, shutter_tone = FORNOST_WALL_TONE, ""
                upper_gaps = _upper_gaps(cells, frooms, rooms, ed)
                extra = {"placements_of": lambda placements, cells=cells, gaps=upper_gaps:
                         _wall_placements(cells, placements, _ring_runs(cells, courses), gaps)}
            else:
                touch = _touch_span(cells, wall_cells)
                hidden = _hidden_outer_sides(body, ed)
                window_sides = _cell_window_sides(body, frooms, rooms)
                key = f"fornost-house-{anchor}"
                fix = _building_fixture(key, f"Fornost stone house ({anchor})", cells, hidden, touch, window_sides,
                                        _way_doors(key + "-s{level}-r{cell}", body, cells, frooms, rooms, ed, HOUSE_DOOR))
                stone_tone, shutter_tone = FORNOST_HOUSE_TONE, FORNOST_SHUTTER_TONE
                extra = {"placements_of": _building_placements}
            fix = replace(fix, higher=higher_rooms(frooms, anchor, body, float(P.STOREY), axz),
                          broken=plots.roof_mark(kit_house.roof_over(world, body), world.catalogue.keys[anchor]))
            houses.append((anchor, fix, axz, body, {"stone_colour": stone_tone, "shutter_colour": shutter_tone, **extra}))
    sight = laid_town.sight_over(world, {FORNOST: ed["frames"][FORNOST]}, ed)
    sight = replace(sight, tops={**sight.tops, **house_tops((fix, members) for _, fix, _, members, _ in houses)})
    for anchor, fix, axz, members, look in houses:
        middle = tuple(CELL_UNITS * float(at) for at in _room_cell(frooms[anchor]))
        crowns[anchor] = _extract_crown(glazed(fix, axz, frooms, members, walled_in(frooms, members, sight), middle), axz, members, **look)
    for crown in crowns.values():
        crown["wall_top"] = _wall_top(crown)
    for front, hall in LOW_HALLS.items():
        crowns[front]["rooms"] = [*crowns[front]["rooms"], hall]
        crowns[front]["placements"] += _low_hall(front, hall, frooms, crowns[front]["placements"])
    room_groups = {}
    for crown in crowns.values():
        group = crown["rooms"]
        for rid in group:
            room_groups[rid] = group
    return {"schema": "house-kit-crowns-1", "crowns": crowns, "room_groups": room_groups}


def build_tharbad_crowns() -> dict:
    with gzip.open(EDGES_PATH, "rt", encoding="utf-8") as handle:
        ed = json.load(handle)
    rooms = _load_rooms()
    frooms, components = _collect_components(ed, rooms, "space:tharbad")
    crowns = {}
    for idx, comp in enumerate(components):
        anchor = comp[0]
        if anchor in THARBAD_SKIP:
            continue
        cells = _component_cells(comp, rooms)
        door_side = _open_door(comp, rooms, frooms, ed)[0]
        fix, axz, stone_tone, roof_tone, shutter_tone = _tharbad_spec(anchor, idx, cells, door_side)
        fix = replace(fix, higher=higher_rooms(frooms, anchor, comp, float(P.STOREY), axz))
        crowns[anchor] = _extract_crown(
            fix, axz, comp, stone_colour=stone_tone, roof_colour=roof_tone, shutter_colour=shutter_tone,
        )
    for crown in crowns.values():
        crown["wall_top"] = _wall_top(crown)
    room_groups = {}
    for crown in crowns.values():
        group = crown["rooms"]
        for rid in group:
            room_groups[rid] = group
    return {"schema": "house-kit-crowns-1", "crowns": crowns, "room_groups": room_groups}


PLASTERED = {"white_house": "f0ece3", "shuttered_house": "eae5d9"}


def ring_houses() -> dict:
    designs = {}
    for key, name, floors, axis, pitch, old, stone, roof, shutter in (
        ("quay_house", "Old Tower Street quay house", 1, "x", 38, True, "86827a", "443c35", "45554d"),
        ("market_house", "Main Street near the southern gate", 2, "x", 39, True, "958772", "504239", "644435"),
        ("alley_house", "Sharp Knife Alley", 1, "z", 38, True, "716b62", "423e39", "484335"),
        ("painted_house", "Main Street at the bend", 2, "z", 44, False, "c1b399", "60463c", "3d5652"),
        ("white_house", "Main Street, the large white building", 2, "z", 42, False, "aaa498", "4a4644", "3f4a52"),
        ("shuttered_house", "Main Street, white walls and fresh shutters", 2, "x", 39, False, "a0988a", "504239", "3f6e5c"),
    ):
        fixture, origin = _build_fixture(key, name, [(0, 0)], floors, axis, "gable", "shingle", pitch,
                                         door_side="", old=old)
        house = _extract_crown(fixture, origin, [], stone_colour=stone, roof_colour=roof, shutter_colour=shutter)
        house["placements"] = [p for p in house["placements"] if p["part"] != "plinth"]
        for p in house["placements"]:
            p["origin"][1] = round(p["origin"][1] + float(P.LEVEL), 4)
            if key in PLASTERED and p["part"] in ("base_course", "gable") and p["material"] == "stone":
                p["material"], p["colour"] = "plaster", PLASTERED[key]
        designs[key] = house
    designs["painted_house_burned_back"] = burned_back(designs["painted_house"], "painted_house_burned_back")
    return designs


def write_ring_houses() -> None:
    path = ROOT / "data" / "house_kit" / "ring_houses.json"
    path.write_text(json.dumps(ring_houses(), separators=(",", ":")), encoding="utf-8")


def main() -> None:
    write_ring_houses()
    fornost = build_fornost_crowns()
    FORNOST_OUT.parent.mkdir(parents=True, exist_ok=True)
    FORNOST_OUT.write_text(json.dumps(fornost, separators=(",", ":")), encoding="utf-8")
    f_pieces = sum(len(v["placements"]) for v in fornost["crowns"].values())
    print(f"wrote {FORNOST_OUT}: {len(fornost['crowns'])} Fornost buildings ({len(fornost['room_groups'])} rooms), {f_pieces} pieces")

    tharbad = build_tharbad_crowns()
    THARBAD_OUT.parent.mkdir(parents=True, exist_ok=True)
    THARBAD_OUT.write_text(json.dumps(tharbad, separators=(",", ":")), encoding="utf-8")
    t_pieces = sum(len(v["placements"]) for v in tharbad["crowns"].values())
    print(f"wrote {THARBAD_OUT}: {len(tharbad['crowns'])} Tharbad buildings ({len(tharbad['room_groups'])} rooms), {t_pieces} pieces")


if __name__ == "__main__":
    main()
