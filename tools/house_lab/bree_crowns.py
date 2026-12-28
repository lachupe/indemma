from __future__ import annotations

import hashlib
import json
import math
import sys
from collections.abc import Callable, Iterable
from dataclasses import replace
from fractions import Fraction
from itertools import pairwise
from pathlib import Path
from typing import NamedTuple

if not __package__:
    sys.path.insert(0, str(Path(__file__).resolve().parents[2]))

from bake.edges import plots, plots_beside
from bake.edges.plots_beside import SIDES, standing, surroundings
from bake.inputs import hand_gatehouse, open_air
from bake.shared.grid import CELL_UNITS, LEVEL_HEIGHT
from tools.house_lab import bree, bree_dome, broken_roof, framing, gate_tower, laid_town, sorcerer_tower
from tools.house_lab import parts as P
from tools.house_lab import plan
from tools.house_lab.past_walls import Higher, higher_rooms
from tools.house_lab.small_form import small_form

ROOT = Path(__file__).resolve().parents[2]
OUT_PATH = ROOT / "data" / "house_kit" / "bree_crowns.json"

CROWN_PARTS = frozenset((
    "chimney", "chimney_pot", "gable_beam", "gable_post", "bargeboard",
    "dormer_wall", "dormer_roof", "thatch_eave", "joist_end", "jetty_bracket",
))
q = P.q
EXTERIOR_ROLES = frozenset(("exterior", "frame", "detail", "solid", "cutaway"))
WALL_FACE = P.q(str(plots_beside.WALL_FACE))
LANE_SKY = 0.4
BAY, CORNER_BAY, CORNER_LEAST = q(6), q(5), q("3.5")
WIDEST_RANGE = P.CELL + 2 * (WALL_FACE + P.TIMBER_HOUSE.jetty[0])
ON_THE_LINE = q(0)
BESIDE_NEIGHBOUR = WALL_FACE + P.TIMBER_HOUSE.jetty[0]
BESIDE_DOOR = 4 + P.TIMBER_HOUSE.surround_gap


def _multi_room_fixture(key: str, cells: list[tuple[int, int]], storeys: int, roof: str, covering: str,
                        pitch: float, face: plan.Face, roof_ends: str = "gable", chimney: bool = True) -> tuple[plan.Fixture, tuple[float, float]]:
    min_x = min(c[0] for c in cells)
    max_y = max(c[1] for c in cells)
    w_cells = max(c[0] for c in cells) - min_x + 1
    d_cells = max_y - min(c[1] for c in cells) + 1
    rooms = []
    openings = []
    shared = []
    cell_set = set(cells)
    for st in range(storeys):
        for idx, (cx, cy) in enumerate(cells):
            x0 = (cx - min_x) * 16
            z0 = (max_y - cy) * 16
            rk = f"{key}-s{st}-r{idx}"
            rooms.append(plan.room(rk, x0, z0, x0 + 16, z0 + 16, st, decorative=st > 0))
            if st == 0 and idx == 0:
                openings.append(bree._w(rk, "south", x0 + 8, "door", source=f"way:{key}"))
            else:
                for side, dx, dy, at in (
                    ("south", 0, -1, x0 + 8),
                    ("north", 0, 1, x0 + 8),
                    ("east", 1, 0, z0 + 8),
                    ("west", -1, 0, z0 + 8),
                ):
                    if (cx + dx, cy + dy) not in cell_set:
                        openings.append(bree._w(rk, side, at, source=f"win:{rk}-{side}"))
        for i, (cx, cy) in enumerate(cells):
            for j, (ox, oy) in enumerate(cells):
                if j <= i:
                    continue
                if abs(cx - ox) + abs(cy - oy) == 1:
                    shared.append(plan.Shared(f"{key}-s{st}-r{i}", f"{key}-s{st}-r{j}", "open"))
    ax = (cells[0][0] - min_x) * 16.0 + 8.0
    az = (max_y - cells[0][1]) * 16.0 + 8.0
    chim = (q(ax), q(max(4.0, az - 4.0))) if chimney else None
    fix = bree._fix(
        key, f"Bree multi-room building {key}",
        tuple(rooms), tuple(shared), tuple(openings), (w_cells * 16, d_cells * 16),
        roof=roof, roof_ends=roof_ends, chimney=chim,
        look=plan.Look(pitch=pitch, covering=covering),
        face=face,
    )
    return fix, (ax, az)


def _dainty_full() -> plan.Fixture:
    base = bree._westhill_house("dainty-home", "Dainty Home (117660)", 1, "plaster", "warm_cream", "kopfband", "shuttered")
    return replace(base, roof="x", roof_ends="gable", roof_form="mono", roof_high="north", look=plan.Look(pitch=20.0, covering="shingle"))


NAMED_ANCHORS = {
    sorcerer_tower.BASE: (sorcerer_tower.fixture, (8.0, 8.0)),
    "117079": (bree._prancing_pony, (40.0, 24.0)),
    "117613": (bree._towering_stable, (8.0, 8.0)),
    "117691": (bree._harrys_manor, (7.0, 5.0)),
    "117690": (bree._small_green_house, (8.0, 8.0)),
    "117705": (bree._white_timber_house, (8.0, 8.0)),
    "117658": (bree._bakery, (8.0, 8.0)),
    "117657": (bree._bazaar, (8.0, 8.0)),
    "117655": (bree._rope_carver, (8.0, 8.0)),
    "117654": (bree._fletcher, (8.0, 8.0)),
    "117650": (bree._armour_shop, (8.0, 8.0)),
    "117649": (bree._bill_ferny, (8.0, 8.0)),
    "117660": (_dainty_full, (8.0, 8.0)),
    "117662": (bree._rangers_retreat, (8.0, 8.0)),
    "117681": (bree._shaded_stone, (8.0, 8.0)),
    "117682": (bree._planning_office, (8.0, 8.0)),
    "117684": (bree._clints_house, (8.0, 8.0)),
    "117704": (bree._tanner_workshop, (8.0, 8.0)),
}

MULTI_ANCHORS = {
    "117699": (("117699", "117700", "123191"), 2, "z", "shingle", 52.0, plan.Face("strebe", "plaster", "warm_grey", windows="multipane")),
    "119463": (("119463", "119464"), 2, "z", "shingle", 58.0, plan.Face("wilder_mann", "plaster", "cream", windows="bay")),
    "117652": (("117652", "117653"), 2, "x", "shingle", 50.0, plan.Face("double_rail", "plank", "weathered", windows="shuttered")),
}

GATE_TOWER = ("117641", "117642", "117643", "117644")
GATE_TOWER_SPACE = "space:guard-tower"
GATE_TOWER_AT = (-4.0, -12.0)
GATE_TOWER_WALL = 8.0
SHELL_PATH = ROOT / "data" / "house_kit" / "shells" / "bree-east-gate-tower.json"

LININGS = {
    "117079": {"lining": "boards", "inside_colour": "aecbd5", "wainscot": 0.94},
    "117080": {"lining": "plaster", "inside_colour": "f1dfbf", "wainscot": 1.08},
    "117610": {"lining": "plaster", "inside_colour": "e8c399", "wainscot": 1.22},
    "117611": {"lining": "plaster", "inside_colour": "f0d7b4", "wainscot": 1.08},
    "117612": {"lining": "boards", "inside_colour": "aecbd5", "wainscot": 0.94},
    "117613": {"lining": "boards", "faces": {
        "east": {"lining": "boards", "wainscot": 2.44},
        "west": {"lining": "boards", "wainscot": 2.44},
    }},
    "117641": {"lining": "plank"},
    "117643": {"lining": "stone"},
    "117644": {"lining": "rubble", "material": "stone", "colour": "", "framing": []},
    "117649": {"lining": "boards", "inside_colour": "665043"},
    "117653": {"lining": "red_brick"},
    "117655": {"lining": "plaster", "inside_colour": "589aca"},
    "117659": {"lining": "plaster", "faces": {"south": {"lining": "plank"}}},
    "117681": {"lining": "stone"},
    "117682": {"lining": "plank", "inside_colour": "eac45c", "faces": {"north": {"lining": "stone"}}},
    "117684": {"lining": "boards"},
    "117685": {"lining": "plank"},
    "117690": {"lining": "clay", "faces": {
        "south": {"lining": "plank", "inside_colour": "4e8a4e"},
        "east": {"lining": "stone"},
    }},
    "117691": {"lining": "plaster", "inside_colour": "f2df9e"},
    "117697": {"lining": "plaster", "inside_colour": "cc9991", "frame_colour": "4c714e"},
    "117699": {"lining": "rubble"},
    "117718": {"lining": "plank", "inside_colour": "79543f"},
    "117720": {"lining": "boards", "inside_colour": "b98a46", "wainscot": 0.88},
    "119385": {"lining": "plank"},
    "119463": {"lining": "plaster", "inside_colour": "843c4c"},
    "119479": {"lining": "plank"},
    "119753": {"lining": "stone", "inside_colour": "605857"},
    "119754": {"lining": "boards"},
    "123195": {"lining": "stone"},
}

SHARED_PLANS = {
    "117079": ("117079", "117080", "117610", "117611", "117612"),
    **{anchor: spec[0] for anchor, spec in MULTI_ANCHORS.items()},
    GATE_TOWER[0]: GATE_TOWER,
    "119725": ("119725", "119726"),
}

HIGHBLUFF_UNDER_ROCK = frozenset(("119725", "119726", "119727", "119728", "119729", "119730"))

SKIP_ANCHORS = HIGHBLUFF_UNDER_ROCK | frozenset((
    "117645", "117646", "117647",
    sorcerer_tower.BALCONY, "119731", "117687",
    "120172", "117701",
))

LOOKS = json.loads((ROOT / "data" / "house_kit" / "bree_looks.json").read_text(encoding="utf-8"))


def chosen(room: str, choice: str):
    own = LOOKS["own"].get(room, {})
    if choice in own:
        return own[choice]
    options = LOOKS[choice]
    return options[int.from_bytes(hashlib.sha256(f"{choice}/{room}".encode()).digest()[:4], "big") % len(options)]


def with_own_look(fixture: plan.Fixture, room: str) -> plan.Fixture:
    own = LOOKS["own"].get(room, {})
    if "walls" in own:
        infill, paint = own["walls"]
        fixture = replace(fixture, face=replace(fixture.face, infill=infill, paint=paint))
    if "roofs" in own:
        covering, pitch, ends = own["roofs"]
        fixture = replace(fixture, roof_ends=ends, look=replace(fixture.look, covering=covering, pitch=pitch))
    return fixture


def with_set_windows(fixture: plan.Fixture, room: str) -> plan.Fixture:
    home = fixture.rooms[0].key
    windows = tuple(bree._w(home, side, at, source=f"window:{home}-{side}-{at}") for side, at in LOOKS["own"].get(room, {}).get("window_places", ()))
    return replace(fixture, openings=(*(o for o in fixture.openings if o.kind == "door"), *windows)) if windows else fixture


def with_accent(fixture: plan.Fixture, room: str) -> plan.Fixture:
    return replace(fixture, face=replace(fixture.face, accent=chosen(room, "accents")))


def stood_out(fixture: plan.Fixture, anchor_xz: tuple[float, float], around: dict[str, dict], size: tuple[float, float] = (1.0, 1.0)) -> tuple[plan.Fixture, tuple[float, float]]:
    grown = {side: WALL_FACE if around[side]["out"] else q(0) for side in SIDES}
    more_x, more_z = (q((v - 1) * P.CELL / 2) for v in size)
    west, east, north, south = grown["west"] + more_x, grown["east"] + more_x, grown["north"] + more_z, grown["south"] + more_z
    w, d = fixture.size

    def across(v, most, low, high):
        return v if v == 0 else v + low + high if v == most else v + low
    rooms = tuple(replace(r, x0=across(r.x0, w, west, east), x1=across(r.x1, w, west, east),
                          z0=across(r.z0, d, north, south), z1=across(r.z1, d, north, south)) for r in fixture.rooms)
    openings = tuple(replace(o, at=o.at + (west if o.side in ("north", "south") else north)) for o in fixture.openings)
    shared = tuple(replace(s, at=s.at + (west if _level_seam(fixture, s) else north)) if s.at is not None else s for s in fixture.shared)
    upper = max(r.storey for r in rooms)
    step = float(WALL_FACE + P.TIMBER_HOUSE.jetty[0] + P.COVERINGS[fixture.look.covering or P.DEFAULT_COVERING].eave[1])
    fronts = [side for side in SIDES if around[side]["out"] and around[side]["street"] and around[side]["free"] >= 2 * step + LANE_SKY] if upper and P.MEASURES[fixture.family].jetty else []
    roof = fixture.roof
    if fixture.roof_ends in ("half", "hip"):
        deep = {side: P.TIMBER_HOUSE.jetty[0] if side in fronts else q(0) for side in SIDES}
        roof = "x" if w + west + east + deep["west"] + deep["east"] >= d + north + south + deep["north"] + deep["south"] else "z"
    most, first = (d, north) if roof == "x" else (w, west)
    bands = tuple(first + at for at in range(int(fixture.roof_span), int(most), int(fixture.roof_span))) or (2 * (d if roof == "x" else w),)
    whole = (w + west + east, d + north + south)
    party = tuple(stretch for side in SIDES for stretch in party_walls(side, around, whole)) if sum(r.storey == 0 for r in rooms) == 1 else ()
    out = replace(fixture, roof=roof, roof_bands=bands, rooms=rooms, openings=openings, shared=shared, size=whole, party=party,
                  holes=tuple((x0 + west, z0 + north, x1 + west, z1 + north) for x0, z0, x1, z1 in fixture.holes),
                  chimney=(fixture.chimney[0] + west, fixture.chimney[1] + north) if fixture.chimney else None,
                  jetty=("small", *["none"] * (upper - 1)) if fronts else (), reach=tuple((side, q(3)) for side in fronts))
    return (out if size == (1.0, 1.0) else roofed_in_ranges(out, fixture)), (anchor_xz[0] + float(west), anchor_xz[1] + float(north))


def joined(spans: list[tuple[Fraction, Fraction]]) -> list[tuple[Fraction, Fraction]]:
    out: list[tuple[Fraction, Fraction]] = []
    for low, high in sorted(spans):
        if out and low - out[-1][1] < CORNER_LEAST:
            out[-1] = (out[-1][0], max(high, out[-1][1]))
        else:
            out.append((low, high))
    return out


def party_walls(side: str, around: dict[str, dict], size: tuple[Fraction, Fraction], beside: Fraction = ON_THE_LINE,
                corners: tuple[bool, bool] = (False, False)) -> list[tuple[str, Fraction, Fraction]]:
    level = side in ("north", "south")
    long = size[0] if level else size[1]
    ends = [WALL_FACE if around[end]["out"] else q(0) for end in (("west", "east") if level else ("north", "south"))]
    held = [(q(round(low, 2)) + ends[0], q(round(high, 2)) + ends[0]) for low, high in around[side]["held"]]
    if not held:
        return []
    spans = joined([(q(0), P.TIMBER_HOUSE.corner * corners[0]), *((max(q(0), low - beside), min(long, high + beside)) for low, high in held), (long - P.TIMBER_HOUSE.corner * corners[1], long)])
    return [(side, low, high) for low, high in spans if low < high and (low, high) != (0, long)]


class Foot(NamedTuple):
    fixture: plan.Fixture
    anchor_xz: tuple[float, float]
    held: tuple[tuple[str, Fraction, Fraction], ...]
    cut: tuple[tuple[str, Fraction, Fraction], ...]


def grounded(fixture: plan.Fixture, anchor_xz: tuple[float, float], around: dict[str, dict]) -> Foot | None:
    stepped = {side for side, _, _ in fixture.party if not around[side]["out"]}
    while stepped:
        wide, spot = stood_out(fixture, anchor_xz, {side: {"free": math.inf, "out": side in stepped, "street": False, "held": []} for side in SIDES})
        both = {side: dict(around[side], out=around[side]["out"] or side in stepped) for side in SIDES}
        held, cut, party = [], [], []
        for side in SIDES:
            if side not in stepped:
                party += party_walls(side, both, wide.size)
                continue
            level = side in ("north", "south")
            long, deep = wide.size if level else wide.size[::-1]
            ends = ("west", "east") if level else ("north", "south")
            corners = tuple(not both[end]["out"] or any((at > 1.0) == bool(far) for at in around[side]["corners"]) for far, end in enumerate(ends))
            spans = party_walls(side, both, wide.size, BESIDE_NEIGHBOUR, corners)
            if not spans:
                break
            held += spans
            stretch = (q(0), P.TIMBER_HOUSE.corner) if side in ("north", "west") else (deep - P.TIMBER_HOUSE.corner, deep)
            cut += [(end, *stretch) for end, met in zip(ends, (spans[0][1] == 0, spans[-1][2] == long), strict=True) if met]
        else:
            party = tuple(sorted({*party, *held, *cut}))
            return Foot(replace(wide, roof_ends="gable", jetty=fixture.jetty, reach=fixture.reach, party=party), spot, tuple(held), tuple(cut))
        stepped.remove(side)
    return None


def at_the_foot(p: dict, foot: Foot, posts: dict[str, list]) -> dict | None:
    corner, facing = posts.get("/".join(p["key"].split("/")[:3])), plan.FACING[round(p["yaw"]) % 360]
    if p["part"] == "joist_head" and any(side == facing for side, _, _ in foot.held):
        return None
    stands, place = corner or p["origin"], list(p["origin"])
    for side, low, high in foot.held + foot.cut:
        along, across = (0, 2) if side in ("north", "south") else (2, 0)
        line, inward = (0.0, 1) if side in ("north", "west") else (float(foot.fixture.size[across // 2]), -1)
        if abs(stands[across] - line) > 1.0 or not low - 0.01 < stands[along] < high + 0.01 or not (corner or facing == side):
            continue
        if (side, low, high) in foot.held:
            place[across] += inward * float(WALL_FACE)
        elif not corner:
            return None
    return dict(p, origin=place)


def roofed_in_ranges(fixture: plan.Fixture, model: plan.Fixture) -> plan.Fixture:
    top = [r for r in plan.jettied(fixture) if r.storey == max(room.storey for room in fixture.rooms)]
    along_x = fixture.roof == "x"
    low = min(r.z0 if along_x else r.x0 for r in top)
    span = max(r.z1 if along_x else r.x1 for r in top) - low
    count = math.ceil(span / WIDEST_RANGE)
    out = replace(fixture, roof_bands=tuple(low + span * at / count for at in range(1, count)) or (2 * span,))
    if fixture.chimney is None:
        return out
    across, along = (1, 0) if along_x else (0, 1)
    spot = [fixture.chimney[0], fixture.chimney[1]]
    beside = model.chimney[across] - model.size[across] / 2
    ridges = [low + span * (2 * at + 1) / (2 * count) for at in range(count)]
    spot[across] = min(ridges, key=lambda ridge: abs(ridge + beside - spot[across])) + beside
    spot[along] = model.chimney[along] / model.size[along] * fixture.size[along]
    return replace(out, chimney=(spot[0], spot[1]))


def bays_in(room: Fraction) -> int:
    return max(1, min(math.ceil(room / BAY), int(room / BESIDE_DOOR)))


def bay_axes(low: Fraction, high: Fraction, doors: list[Fraction]) -> list[Fraction]:
    if not doors:
        room = high - low - 2 * CORNER_BAY
        if room < BESIDE_DOOR:
            return [(low + high) / 2] if high - low >= 2 * CORNER_LEAST else []
        count = bays_in(room)
        return [low + CORNER_BAY + room * at / count for at in range(count + 1)]
    found = list(doors)
    for corner, door in ((low, doors[0]), (high, doors[-1])):
        hand = 1 if corner < door else -1
        room = next((space for inset in (CORNER_BAY, CORNER_LEAST) if (space := hand * (door - corner) - inset) >= BESIDE_DOOR), None)
        if room is not None:
            count = bays_in(room)
            found += [door - hand * room * at / count for at in range(1, count + 1)]
    for a, b in pairwise(doors):
        count = bays_in(b - a)
        found += [a + (b - a) * at / count for at in range(1, count)]
    return sorted(found)


def side_length(size: tuple[float, float], side: str) -> float:
    return float(P.CELL) * size[0 if side in ("north", "south") else 1]


def with_bays(fixture: plan.Fixture, around: dict[str, dict], size: tuple[float, float]) -> plan.Fixture:
    doors = [o for o in fixture.openings if o.kind == "door"]
    beside_doors = max(room.storey for room in fixture.rooms) == 0 and all(around[side]["held"] or any(door.side == side for door in doors) for side in SIDES)
    return replace(fixture, openings=(*doors, *bays(fixture, around, doors, beside_doors)))


def bays(fixture: plan.Fixture, around: dict[str, dict], doors: list[plan.Opening], beside_doors: bool) -> list[plan.Opening]:
    windows = []
    for side in SIDES:
        if around[side]["held"] and not any(word == side for word, _, _ in fixture.party):
            continue
        long = fixture.size[0] if side in ("north", "south") else fixture.size[1]
        at = q(0)
        for low, high in [*[(low, high) for word, low, high in fixture.party if word == side], (long, long)]:
            ways = sorted(o.at for o in doors if o.side == side and at < o.at < low)
            axes = bay_axes(at, low, ways)
            if not around[side]["street"] and not beside_doors:
                axes = [axis for axis in axes if axis in ways] or axes[1::2] or axes
            windows += [plan.Opening(r.key, side, axis, "window", q(4), f"window:{r.key}-{side}-{float(axis):g}")
                        for axis in axes for r in fixture.rooms if r.storey or axis not in ways]
            at = max(at, high)
    return windows


def _level_seam(fixture: plan.Fixture, shared: plan.Shared) -> bool:
    rooms = {r.key: r for r in fixture.rooms}
    a, b = rooms[shared.a], rooms[shared.b]
    return a.z1 == b.z0 or b.z1 == a.z0


def _compact_placement(p: dict, ox: float, oz: float, is_ground: bool) -> dict:
    o = p["origin"]
    gx, gz = o[0], o[2]
    mat = p.get("material", "")
    yaw_deg = round(float(p["yaw"]), 2)
    if p["part"] == "blind_glass" and not is_ground:
        rad = math.radians(yaw_deg)
        gx += math.sin(rad) * 0.28
        gz += math.cos(rad) * 0.28
    out = {
        "key": p["key"],
        "part": p["part"],
        "shape": p["shape"],
        "role": p["role"],
        "layer": p["layer"],
        "origin": [round(gx - ox, 4), round(o[1], 4), round(gz - oz, 4)],
        "size": [round(v, 4) for v in p["size"]],
        "yaw": yaw_deg,
        "pitch": round(float(p["pitch"]), 2),
        "material": mat,
    }
    if is_ground:
        out["ground"] = True
    if p.get("roll"):
        out["roll"] = round(float(p["roll"]), 2)
    if p.get("colour"):
        out["colour"] = p["colour"]
    if p.get("apex") is not None and p.get("apex") != 0.5:
        out["apex"] = round(float(p["apex"]), 4)
    if p.get("shape") == "hull":
        out["points"] = [[round(v[0], 4), round(v[1], 4), round(v[2], 4)] for v in p["points"]]
        out["faces"] = p["faces"]
    return out


def _outer_keys(doc: dict) -> tuple[str, ...]:
    return tuple([run["key"] + "/" for run in doc["runs"] if run["kind"] == "exterior" and run["storey"] == 0]
                 + [f"post/{v['key']}/" for v in doc["vertices"] if v["outer"] and v["storey"] == 0])


def _is_ground_exterior(p: dict, outer: tuple[str, ...]) -> bool:
    if p["role"] == "anchor" and p["part"] in ("window", "door"):
        return True
    if p["layer"] in ("floor", "ceiling", "roof") or p["role"] not in EXTERIOR_ROLES:
        return False
    if p["part"] in ("backing", "door_leaf", "threshold") or "/interior" in p["key"]:
        return False
    return f"{p['key']}/".startswith(outer)


WIDEST_DOOR, HIGHEST_DOOR = 3.4, 3.7
GROUND_BAY = ("lintel", "sill", "jamb-left", "jamb-right", "sill-ledge", "hood", "shutter-l", "shutter-r")
GROUND_FRAME = (*framing.TIMBERS, "joist_head", "sill_beam", *P.POST_PARTS)
OPENINGS = ("window", "door", "window_sill", "window_hood", "shutter", "mullion")


def ways_in(sides: dict, members: list[str], drawers: tuple[str, ...] = ("way_object",)) -> dict[str, dict[str, dict]]:
    found: dict[str, dict[str, dict]] = {}
    for key, row in sides.items():
        faces = list(row["faces"].values())
        if row["drawer"] not in drawers or all(face["room"] in members for face in faces) or plots_beside.concealed(faces):
            continue
        for face in faces:
            if face["room"] in members and face.get("exit") and face["dir"] in SIDES:
                found.setdefault(face["room"], {})[face["dir"]] = {"source": key, **face["window"]}
    return found


class Ground(NamedTuple):
    east: float | Fraction
    north: float | Fraction
    wide: float | Fraction
    deep: float | Fraction

    def centre(self, anchor_xz: tuple[float, float]) -> tuple[float, float]:
        return anchor_xz[0] + self.east, anchor_xz[1] - self.north

    def half(self, side: str) -> float:
        return P.CELL / 2 * (self.wide if side in ("north", "south") else self.deep)


class Body(NamedTuple):
    size: tuple[float, float]
    rooms: tuple[Ground, ...]
    blind: tuple[tuple[str, float, float], ...] = ()

    @property
    def middle(self) -> tuple[Fraction, Fraction]:
        west, south = min(room.east - room.half("north") for room in self.rooms), min(room.north - room.half("east") for room in self.rooms)
        return west + P.CELL / 2 * q(self.size[0]), south + P.CELL / 2 * q(self.size[1])


def grounds(offsets: list, size: tuple[float, float]) -> tuple[Ground, ...]:
    return tuple(Ground(16.0 * x, 16.0 * y, *size) for x, y in offsets)


def unglazed(fixture: plan.Fixture, body: Body, middle_xz: tuple[float, float]) -> plan.Fixture:
    def dark(opening: plan.Opening) -> bool:
        level = opening.side in ("north", "south")
        share = (float(opening.at) - middle_xz[0 if level else 1]) / (float(P.CELL) * body.size[0 if level else 1]) + 0.5
        return opening.kind == "window" and any(side == opening.side and low <= share <= high for side, low, high in body.blind)
    return replace(fixture, openings=tuple(opening for opening in fixture.openings if not dark(opening)))


def glazed(fixture: plan.Fixture, anchor_xz: tuple[float, float], rows: dict, members: list[str], shut: Callable[[str, str, int, float], bool],
           middle: tuple[float, float] | None = None) -> plan.Fixture:
    storeys = {room.key: room for room in fixture.rooms}
    first = rows[members[0]]
    middle = middle or [(first[axis] + first[axis + 2] / 2) * CELL_UNITS for axis in (0, 1)]

    def dark(opening: plan.Opening) -> bool:
        host, across = storeys[opening.room], opening.side in ("north", "south")
        wall = float({"north": host.z0, "south": host.z1, "west": host.x0, "east": host.x1}[opening.side])
        x, z = (float(opening.at), wall) if across else (wall, float(opening.at))
        at = (middle[0] + x - float(anchor_xz[0]), middle[1] - z + float(anchor_xz[1]))
        axis = 0 if across else 1
        beside = [room for room in members if rows[room][axis] * CELL_UNITS <= at[axis] <= (rows[room][axis] + rows[room][axis + 2]) * CELL_UNITS]
        home = min(beside, key=lambda room: abs(plots_beside.edge_of(rows[room], opening.side) * CELL_UNITS - at[1 - axis]), default="")
        return bool(home) and shut(home, opening.side, host.storey, at[axis])
    return replace(fixture, openings=tuple(opening for opening in fixture.openings if opening.kind != "window" or not dark(opening)))


def clear_tall_ways(rows: list[dict], rooms: tuple[Ground, ...], members: list[str], ways: dict) -> list[dict]:
    for rid, own in zip(members, rooms, strict=False):
        for side, window in ways.get(rid, {}).items():
            if window["height"] <= float(P.LEVEL):
                continue
            axis = 0 if side in ("north", "south") else 2
            across = 2 - axis
            centre = (float(own.east), 0.0, -float(own.north))
            along = centre[axis] + (window["at"][0] * float(own.wide) if axis == 0 else -window["at"][1] * float(own.deep))
            face = centre[across] + (1.0 if side in ("east", "south") else -1.0) * float(own.half("east" if across == 0 else "north"))
            half = float(window["width"]) / 2.0
            low, high, head = along - half, along + half, float(window["height"])
            result, jambs = [], {}
            for row in rows:
                origin, size = row["origin"], row["size"]
                turn = math.radians(row.get("yaw", 0.0))
                horizontal = [abs(math.cos(turn)) * size[0] + abs(math.sin(turn)) * size[2], 0.0,
                              abs(math.sin(turn)) * size[0] + abs(math.cos(turn)) * size[2]]
                start, end = origin[axis] - horizontal[axis] / 2.0, origin[axis] + horizontal[axis] / 2.0
                bottom, top = origin[1] - size[1] / 2.0, origin[1] + size[1] / 2.0
                if abs(origin[across] - face) > horizontal[across] / 2.0 + 1.0 or end <= low or start >= high or bottom >= head or top < 0.0:
                    result.append(row)
                    continue
                if row["shape"] == "anchor":
                    continue
                if row["shape"] != "box" or row.get("pitch", 0.0) or row.get("roll", 0.0) or row.get("yaw", 0.0) % 90.0:
                    raise ValueError(f"tall way {rid}:{side} crosses non-rectangular crown piece {row['key']}")
                local_axis = 2 - axis if row.get("yaw", 0.0) % 180.0 else axis
                for suffix, a, b, y0, y1 in (("left", start, min(low, end), bottom, top),
                                                ("right", max(start, high), end, bottom, top),
                                                ("head", max(start, low), min(end, high), max(bottom, head), top)):
                    if suffix == "head" and row["part"] == "stud" and bottom < head:
                        y0 = max(y0, head + .2)
                    if b - a <= .001 or y1 - y0 <= .001:
                        continue
                    at, span = list(origin), list(size)
                    at[axis], at[1] = round((a + b) / 2.0, 4), round((y0 + y1) / 2.0, 4)
                    span[local_axis], span[1] = round(b - a, 4), round(y1 - y0, 4)
                    result.append({**row, "key": row["key"] + "/tall-" + suffix, "origin": at, "size": span})
                    if suffix in ("left", "right") and row["part"] in framing.TIMBERS and row["material"] == "timber":
                        level = math.floor(origin[1] / float(P.LEVEL)) * float(P.LEVEL)
                        jambs[(level, round(origin[across], 4), bool(row.get("ground")), row.get("yaw", 0.0), suffix)] = row
            for (level, front, ground, turn, suffix), rail in jambs.items():
                hand = -1 if suffix == "left" else 1
                at = [0.0, (level + min(level + float(P.LEVEL), head)) / 2.0, 0.0]
                at[axis], at[across] = (low if hand < 0 else high) + hand * .1, front
                size = [.2, min(float(P.LEVEL), head - level), .14]
                result.append({"key": f"tall-way/{rid}/{side}/{level}/{front}/jamb-{suffix}", "part": "door", "shape": "box",
                               "role": "detail", "layer": "walls", "origin": [round(v, 4) for v in at], "size": [round(v, 4) for v in size],
                               "yaw": turn, "pitch": 0.0, "material": "timber", **({"colour": rail["colour"]} if rail.get("colour") else {}),
                               **({"ground": True} if ground else {})})
            lintels = {(level, front, ground, turn): rail for (level, front, ground, turn, _), rail in jambs.items() if level < head <= level + float(P.LEVEL)}
            for (level, front, ground, turn), rail in lintels.items():
                at = [0.0, head + .1, 0.0]
                at[axis], at[across] = along, front
                result.append({"key": f"tall-way/{rid}/{side}/{level}/{front}/lintel", "part": "door", "shape": "box",
                               "role": "detail", "layer": "walls", "origin": [round(v, 4) for v in at], "size": [round(high - low + .4, 4), .2, .14],
                               "yaw": turn, "pitch": 0.0, "material": "timber", **({"colour": rail["colour"]} if rail.get("colour") else {}),
                               **({"ground": True} if ground else {})})
            rows = result
    return rows


def with_ways(fixture: plan.Fixture, anchor_xz: tuple[float, float], rooms: tuple[Ground, ...], members: list[str], ways: dict) -> plan.Fixture:
    kept = [o for o in fixture.openings if o.kind != "door"]
    ground = [room for room in fixture.rooms if room.storey == 0]
    for rid, own in zip(members, rooms, strict=False):
        x, z = own.centre(anchor_xz)
        host = next(room for room in ground if room.x0 < x < room.x1 and room.z0 < z < room.z1)
        for side, window in ways.get(rid, {}).items():
            along = q(x + round(window["at"][0] * own.wide, 2)) if side in ("north", "south") else q(z - round(window["at"][1] * own.deep, 2))
            wide, tall = q(min(window["width"], WIDEST_DOOR)), q(min(window["height"], HIGHEST_DOOR))
            door = plan.Opening(host.key, side, along, "door", q(4), "way:" + window["source"], opening=P.Opening(wide, q(0), tall))
            level = {room.key: room for room in fixture.rooms}
            wall = {"north": host.z0, "south": host.z1, "west": host.x0, "east": host.x1}[side]
            moved = []
            for o in kept:
                room = level[o.room]
                same = o.side == side and {"north": room.z0, "south": room.z1, "west": room.x0, "east": room.x1}[side] == wall
                if same and abs(o.at - along) < BESIDE_DOOR:
                    if o.at == along:
                        if room.storey == 0:
                            continue
                    else:
                        o = replace(o, at=along + (BESIDE_DOOR if o.at > along else -BESIDE_DOOR))
                moved.append(o)
            kept = moved + [door]
    return replace(fixture, openings=tuple(kept), furnished=False)


def ground_frames(doc: dict, anchor_xz: tuple[float, float], rooms: tuple[Ground, ...], members: list[str], ways: dict, party: tuple = ()) -> dict:
    out: dict[str, dict] = {}
    if not any(p["part"] == "top_rail" for p in doc["placements"]):
        return out
    runs = [r for r in doc["runs"] if r["kind"] == "exterior" and r["storey"] == 0]

    def side_of(run: dict) -> str:
        yaw = math.radians(run["local"]["yaw"])
        return {(0, 1): "south", (0, -1): "north", (1, 0): "east", (-1, 0): "west"}[(round(math.sin(yaw)), round(math.cos(yaw)))]

    def in_party(run: dict, spot: list) -> bool:
        side = side_of(run)
        at, start = (spot[0], run["local"]["start"][0]) if side in ("north", "south") else (spot[2], run["local"]["start"][1])
        low, high = sorted((start, start + run["length"] * (1 if side in ("south", "west") else -1)))
        at = min(max(at, low + 0.01), high - 0.01)
        return any(word == side and first < at < last for word, first, last in party)

    corner_run = {run["vertices"][1]: run["key"] for run in runs}
    for run in runs:
        ending = next((r for r in runs if r["vertices"][1] == run["vertices"][0]), None)
        spot = [run["local"]["start"][0], 0.0, run["local"]["start"][1]]
        if ending and in_party(ending, spot) and not in_party(run, spot):
            corner_run[run["vertices"][0]] = run["key"]
    for rid, own in zip(members, rooms, strict=False):
        x, z = own.centre(anchor_xz)
        for run in runs:
            yaw = math.radians(run["local"]["yaw"])
            side = side_of(run)
            sx, sz = run["local"]["start"]
            nx, nz = math.sin(yaw), math.cos(yaw)
            across = "east" if side in ("north", "south") else "north"
            deep = own.half(across)
            along = (x - sx) * nz - (z - sz) * nx
            out_by = -((x - sx) * nx + (z - sz) * nz) - deep
            if not -0.01 < out_by < 1.0 or not 0 < along < run["length"]:
                continue
            window = ways.get(rid, {}).get(side)
            if window and (window["width"] > WIDEST_DOOR or window["height"] > HIGHEST_DOOR):
                continue
            beside = [((mx - sx) * nz - (mz - sz) * nx, room.half(side)) for room in rooms for mx, mz in [room.centre(anchor_xz)]
                      if -0.01 < -((mx - sx) * nx + (mz - sz) * nz) - room.half(across) < 1.0]
            corners = (*(f"post/{key}/" for key, owner in corner_run.items() if owner == run["key"]), *(f"post/{v['key']}/" for v in doc["vertices"] if v["storey"] == 0 and v["key"] not in run["vertices"]))
            keys = []
            for p in doc["placements"]:
                key, tail = p["key"], p["key"].rpartition("/")[2]
                t = (p["local"]["origin"][0] - sx) * nz - (p["local"]["origin"][2] - sz) * nx
                corner = f"{key}/".startswith(corners) and abs((p["local"]["origin"][0] - sx) * nx + (p["local"]["origin"][2] - sz) * nz) < 1.0 and -0.1 < t < run["length"] + 0.1
                nearest = min(beside, key=lambda room: (max(0.0, abs(t - room[0]) - room[1]), abs(t - room[0]), room[0]))[0]
                if not (corner or key.startswith(run["key"] + "/")) or nearest != along or in_party(run, p["local"]["origin"]):
                    continue
                opening = p["part"] in OPENINGS and (p["shape"] == "anchor" or tail in GROUND_BAY or tail.startswith("mullion"))
                if opening or (p["material"] == "timber" and p["part"] in GROUND_FRAME):
                    keys.append(key)
            out.setdefault(rid, {})[side] = {"way": [*window["at"], window["width"], window["height"]] if window else [], "out": round(out_by, 4), "rows": keys}
    return out


SIGN_BESIDE, SIGN_HIGH, SIGN_REACH = 1.1, 4.0, 1.1


def inn_sign(crown: dict, room: str, side: str, picture: str) -> dict:
    frame = crown["frames"][room][side]
    doors = [p for p in (crown["placements"][at] for at in frame["rows"]) if p["part"] == "door" and p["key"].endswith("/lintel")]
    if len(doors) != 1:
        raise ValueError(f"{room}: a sign hangs beside the one door of its side")
    door = doors[0]
    yaw = math.radians(door["yaw"])
    along, away = (math.cos(yaw), -math.sin(yaw)), (math.sin(yaw), math.cos(yaw))
    x, z = crown["offsets"][crown["rooms"].index(room)]
    aside = door["size"][0] / 2 + SIGN_BESIDE
    middle = (P.CELL * x, -P.CELL * z)
    reach = sum((o - m) * a for o, m, a in zip((door["origin"][0], door["origin"][2]), middle, along, strict=False)) + aside + SIGN_REACH
    half = [float(P.CELL) / 2 * v for v in crown["size"]]
    level = side in ("north", "south")
    if reach > half[not level]:
        raise ValueError(f"{room}: no wall beside the door for a sign")
    face = half[level] + frame["out"]
    at = [m + a * (face) + s * (reach - SIGN_REACH) for m, a, s in zip(middle, away, along, strict=False)]
    return {"key": f"sign/{side}", "part": "inn_sign", "shape": "anchor", "role": "detail", "layer": "wall",
            "origin": [round(at[0], 4), SIGN_HIGH, round(at[1], 4)], "size": [0.0, 0.0, 0.0], "yaw": door["yaw"], "pitch": 0.0, "material": picture}


def outer_rows(doc: dict, anchor_xz: tuple[float, float], foot: Foot | None = None, foot_doc: dict | None = None) -> list[dict]:
    ox, oz = anchor_xz
    foot_xz = foot.anchor_xz if foot else anchor_xz
    foot_doc = foot_doc or doc
    outer = _outer_keys(foot_doc)
    kept = []
    win_lintels: dict[str, dict] = {}
    win_sills: dict[str, dict] = {}

    def of_the_ground(p: dict) -> bool:
        return not (p["layer"] == "roof" or p["part"] in CROWN_PARTS or int(p.get("storey", 0)) >= 1)

    posts = {p["key"]: p["origin"] for p in foot_doc["placements"] if p["part"].startswith("post_")}
    planned = [p for p in doc["placements"] if not of_the_ground(p)] + [moved for p in foot_doc["placements"] if of_the_ground(p) and (moved := at_the_foot(p, foot, posts))] if foot else doc["placements"]
    for p in planned:
        if p["role"] in ("reserve", "clear", "interior", "furnishing"):
            continue
        if not of_the_ground(p):
            kept.append(_compact_placement(p, ox, oz, False))
        elif _is_ground_exterior(p, outer):
            cp = _compact_placement(p, *foot_xz, True)
            kept.append(cp)
            if p["part"] in ("window", "base_course"):
                key = str(p.get("key", ""))
                if key.endswith("/lintel"):
                    win_lintels[key[:-7]] = cp
                elif key.endswith("/sill"):
                    win_sills[key[:-5]] = cp
            if p["part"] in ("wall", "wall_half"):
                kept.append({
                    "key": cp["key"] + "/plinth",
                    "part": "plinth",
                    "shape": "box",
                    "role": "exterior",
                    "layer": "wall",
                    "ground": True,
                    "origin": [cp["origin"][0], -0.30, cp["origin"][2]],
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
    return kept


def _extract_crown(fixture: plan.Fixture, anchor_xz: tuple[float, float], member_rooms: list[str], offsets: list | None = None,
                   ways: dict | None = None, rows: dict | None = None, around: dict[str, dict] | None = None, body: Body | None = None,
                   higher: Callable[[plan.Fixture], tuple[Higher, ...]] | None = None, shut: Callable[[str, str, int, float], bool] | None = None) -> dict:
    if len(member_rooms) == 1 and fixture.size != (P.CELL, P.CELL):
        rooms = tuple(replace(room, x1=P.CELL, z1=P.CELL) for room in fixture.rooms)
        fixture = replace(fixture, rooms=rooms, size=(P.CELL, P.CELL))
        anchor_xz = (float(P.CELL / 2), float(P.CELL / 2))
    size = body.size if body else tuple(rows[member_rooms[0]][2:4]) if rows and len(member_rooms) == 1 else (1.0, 1.0)
    rooms = body.rooms if body else grounds(offsets or [], size)
    if rows is not None:
        around = around or surroundings(rows, member_rooms)
        fixture, anchor_xz = stood_out(with_set_windows(fixture, member_rooms[0]), anchor_xz, around, size)
        if body:
            anchor_xz = (q(round(anchor_xz[0], 4)) - body.middle[0], q(round(anchor_xz[1], 4)) + body.middle[1])
        fixture = replace(fixture, higher=higher(fixture) if higher else higher_rooms(rows, member_rooms[0], member_rooms, float(P.STOREY), anchor_xz))
    if ways is not None:
        fixture = with_ways(fixture, anchor_xz, rooms, member_rooms, ways)
    if size != (1.0, 1.0) and not LOOKS["own"].get(member_rooms[0], {}).get("fixed_windows"):
        fixture = with_bays(fixture, around, size)
    if body:
        fixture = unglazed(fixture, body, (anchor_xz[0] + body.middle[0], anchor_xz[1] - body.middle[1]))
    if shut:
        fixture = glazed(fixture, anchor_xz, rows, member_rooms, shut)
    doc = plan.build(fixture, 0)
    foot = grounded(fixture, anchor_xz, around) if fixture.party else None
    foot_doc = plan.build(foot.fixture, 0) if foot else doc
    if doc["diagnostics"] or foot_doc["diagnostics"]:
        raise ValueError(f"{fixture.key}: {doc['diagnostics'] or foot_doc['diagnostics']}")
    kept = clear_tall_ways(outer_rows(doc, anchor_xz, foot, foot_doc), rooms, member_rooms, ways or {})
    linings = {p["material"] for p in doc["placements"]
               if p["role"] == "interior" and p["storey"] == 0 and p["part"] in ("wall", "wall_half")}
    if len(linings) != 1:
        raise ValueError(f"{fixture.key} needs per-room ground linings: {sorted(linings)}")
    return broken_roof.shut({
        "lining": linings.pop(),
        "key": fixture.key,
        "family": fixture.family,
        "old": bool(fixture.old),
        "rooms": member_rooms,
        "size": list(size),
        "placements": kept,
        "frames": ground_frames(foot_doc, foot.anchor_xz if foot else anchor_xz, rooms, member_rooms, ways,
                                (foot.fixture if foot else fixture).party) if ways is not None else {},
    })


def _auto_single_fixture(room: str) -> plan.Fixture:
    covering, pitch, ends = chosen(room, "roofs")
    infill, paint = chosen(room, "walls")
    base = bree._westhill_house(f"bree-{room}", f"Bree house {room}", chosen(room, "storeys"), infill, paint, chosen(room, "patterns"),
                                chosen(room, "windows"))
    return replace(base, roof=chosen(room, "ridges"), roof_ends=ends, look=plan.Look(pitch=pitch, covering=covering))


def building_plots(rows: dict, groups: dict) -> list[list[str]]:
    eligible = {rid for rid, row in rows.items()
                if row[4] == 0 and row[8] == "roofed" and min(row[2:4]) >= 1}
    owners = {}
    for anchor, members in groups.items():
        if not members or members[0] != anchor:
            raise ValueError(f"{anchor}: missing plan anchor")
        for rid in members:
            if rid not in eligible or rid in owners:
                raise ValueError(f"{anchor}: missing, partial or duplicate plot {rid}")
            owners[rid] = anchor
    return [list(groups.get(rid, (rid,))) for rid in sorted(eligible, key=int)
            if owners.get(rid, rid) == rid]


def plot_cells(rows: dict, members: list[str]) -> list[tuple[int, int]]:
    first = rows[members[0]]
    cells = []
    for rid in members:
        x, y = rows[rid][:2]
        if len(members) > 1 and rows[rid][2:4] != [1, 1]:
            raise ValueError(f"{members[0]}: {rid} is not one cell in a plan of several")
        dx, dy = x - first[0], y - first[1]
        cell = (int(dx), int(dy))
        if cell != (dx, dy) or cell in cells or rows[rid][5] != first[5]:
            raise ValueError(f"{members[0]}: incompatible floor or plot at {rid}")
        cells.append(cell)
    return cells


TOWN_FRAMES = ("space:bree", "space:bree-taphouse")


def plan_plots(frames: dict) -> dict:
    plots = dict(frames[TOWN_FRAMES[0]]["rooms"])
    for frame in TOWN_FRAMES[1:]:
        nested = frames.get(frame, {}).get("rooms", {})
        repeated = plots.keys() & nested.keys()
        if repeated:
            raise ValueError(f"{frame}: rooms in two frames: {sorted(repeated)}")
        plots.update(nested)
    return plots


def dressed(crown: dict, offsets: list) -> dict:
    ground = [p for p in crown["placements"] if p.get("ground")]
    wall = next(p for p in ground if p["part"] in ("wall", "wall_half"))
    finish = {"lining": crown.pop("lining"), "material": wall["material"], "colour": wall.get("colour", "")}
    finish["framing"] = sorted({p["part"] for p in ground} & {"stud", "mid_rail", "brace"})
    paints = {p["colour"] for p in ground if p["part"] in finish["framing"] and p.get("colour")}
    if len(paints) == 1:
        finish["frame_colour"] = paints.pop()
    crown["finish"] = finish
    crown["offsets"] = offsets
    at = {p["key"]: i for i, p in enumerate(ground)}
    for sides_of in crown["frames"].values():
        for frame in sides_of.values():
            frame["rows"] = [at[key] for key in frame["rows"] if key in at]
    if not crown["frames"]:
        crown.pop("frames")
    crown["miniature_ground"] = ground
    crown["placements"] = [p for p in crown["placements"] if not p.get("ground")]
    upper = [round(p["origin"][1] - p["size"][1] / 2, 4) for p in crown["placements"] if p["part"] in ("wall", "wall_half")]
    crown["wall_top"] = min(upper) if upper else max(round(p["origin"][1] + p["size"][1] / 2, 4) for p in ground if p["part"] in ("wall", "wall_half"))
    return crown


def guardhouse(cells: list[tuple[int, int]]) -> tuple[plan.Fixture, tuple[float, float]]:
    fixture, anchor_xz = _multi_room_fixture("bree-gate-tower", cells, 1, "x", "shingle", 20.0, plan.Face("posts", "plank", "weathered", windows="shuttered"))
    gate, mess, north = fixture.rooms
    hidden = {(gate.key, "north"), (north.key, "east"), (mess.key, "west")}
    openings = tuple(o for o in fixture.openings if (o.room, o.side) not in hidden)
    openings += (bree._w(gate.key, "east", (gate.z0 + gate.z1) / 2, source=f"win:{gate.key}-east"),)
    chimney = ((mess.x0 + mess.x1) / 2, mess.z0 + 4)
    return replace(fixture, roof_form="low", roof_ends="hip", stone_to=q("1.4"), openings=openings, chimney=chimney), anchor_xz


def gate_tower_crown(cells: list[tuple[int, int]], ways: dict, rows: dict, around: dict[str, dict]) -> dict:
    house = list(GATE_TOWER[:3])
    crown = _extract_crown(*guardhouse(cells[:3]), house, cells[:3], {room: ways[room] for room in house if room in ways}, rows, around)
    crown["rooms"] = list(GATE_TOWER)
    crown["placements"] = [row for row in crown["placements"] if "/stoop-curb-" not in row["key"]]
    crown["placements"] += gate_tower.Tower("bree-east-gate-tower", GATE_TOWER_AT).build(GATE_TOWER_WALL)
    return crown


def gate_tower_shell(crown: dict) -> dict:
    rows = crown["miniature_ground"] + crown["placements"]
    lintels = [row for row in rows if row["part"] == "door" and row["key"].endswith("/lintel")]
    if len(lintels) != 1 or lintels[0]["yaw"] != 0.0:
        raise ValueError("the guardhouse has one doorway, in its south wall")
    rows += gate_tower.dark_hall(lintels[0])
    middle = [sum(pick(P.CELL * offset[axis] for offset in crown["offsets"]) for pick in (min, max)) / 2 for axis in (0, 1)]
    moved = [{key: value for key, value in row.items() if key != "ground"}
             | {"origin": [round(float(row["origin"][0] - middle[0]), 4), row["origin"][1], round(float(row["origin"][2] + middle[1]), 4)]} for row in rows]
    low, high = gate_tower.box_of([row for row in moved if row["shape"] != "anchor"])
    return {"schema": "house-shell-1", "key": crown["key"], "family": crown["family"], "old": crown["old"], "rooms": crown["rooms"], "low": low,
            "size": [round(b - a, 3) for a, b in zip(low, high, strict=True)], "faces": {}, "doorways": ["front"],
            "door_foot": [round(float(lintels[0]["origin"][0] - middle[0]), 4), 0.0, round(float(lintels[0]["origin"][2] + middle[1]), 4)], "placements": moved}


def walled_in(rows: dict, members: list[str], sight: plots.Sight) -> Callable[[str, str, int, float], bool]:
    def shut(room: str, side: str, storey: int, at: float) -> bool:
        stands = open_air.before(rows, room, side, sight.facts, sight.walls, members, sight.tops)
        return open_air.shut(stands, at, open_air.floor_of(rows[room]) + storey * LEVEL_HEIGHT + open_air.WINDOW_UP)
    return shut


def house_tops(houses: Iterable[tuple[plan.Fixture, list[str]]]) -> dict[str, float]:
    return {room: open_air.house_top(1 + max(one.storey for one in fixture.rooms)) for fixture, members in houses for room in members}


def house_fixture(anchor: str, comp: list[str], cells: list[tuple[int, int]]) -> tuple[plan.Fixture, tuple[float, float]] | None:
    if anchor in NAMED_ANCHORS:
        fn, axz = NAMED_ANCHORS[anchor]
        fixture = with_own_look(fn(), anchor)
        if len(comp) > 1:
            planned = {((room.x0 + room.x1 - 2 * axz[0]) / (2 * P.CELL), (2 * axz[1] - room.z0 - room.z1) / (2 * P.CELL)) for room in fixture.rooms if room.storey == 0}
            if planned != set(cells):
                raise ValueError(f"{anchor}: ground rooms do not match the authored plan")
        return fixture, axz
    if anchor in MULTI_ANCHORS:
        _, st, roof, cov, pitch, face = MULTI_ANCHORS[anchor]
        fix, axz = _multi_room_fixture(f"bree-multi-{anchor}", cells, st, roof, cov, pitch, face)
        return with_own_look(with_accent(fix, anchor), anchor), axz
    return (with_own_look(with_accent(_auto_single_fixture(anchor), anchor), anchor), (8.0, 8.0)) if len(comp) == 1 else None


def build_crowns() -> dict:
    towns, sides = laid_town.laid_out(TOWN_FRAMES)
    bree_rows = plan_plots(towns)
    components = building_plots(bree_rows, SHARED_PLANS)
    around = standing(bree_rows, [comp for comp in components if comp[0] not in SKIP_ANCHORS])
    crowns = {}
    comps = [comp for comp in components if comp[0] not in SKIP_ANCHORS]
    fixtures = {comp[0]: house_fixture(comp[0], comp, plot_cells(bree_rows, comp)) for comp in comps if comp[0] != GATE_TOWER[0]}
    sight = laid_town.sight(towns)
    sight = replace(sight, tops={**sight.tops, **house_tops((fixtures[comp[0]][0], comp) for comp in comps if fixtures.get(comp[0]))})
    for comp in comps:
        anchor = comp[0]
        cells = plot_cells(bree_rows, comp)
        if anchor == GATE_TOWER[0]:
            crowns[anchor] = gate_tower_crown(cells, ways_in(sides, comp, ("way_object", "model:" + GATE_TOWER_SPACE)), bree_rows, around[anchor])
        elif fixtures[anchor]:
            crowns[anchor] = _extract_crown(*fixtures[anchor], comp, cells, ways_in(sides, comp), bree_rows, around[anchor], shut=walled_in(bree_rows, comp, sight))

    for crown in crowns.values():
        dressed(crown, plot_cells(bree_rows, crown["rooms"]))
        if crown["rooms"][0] == sorcerer_tower.BASE:
            sorcerer_tower.finish(crown, bree_rows)
        linings = {room: LININGS[room] for room in crown["rooms"] if room in LININGS}
        if linings:
            crown["linings"] = linings
        own = LOOKS["own"].get(crown["rooms"][0], {})
        if "dome" in own:
            bree_dome.replace_roof(crown, own["dome"])
        sign = own.get("sign")
        if sign:
            crown["placements"].append(inn_sign(dict(crown, placements=crown["miniature_ground"]), *sign))
        crown["small"] = small_form(crown["miniature_ground"] + crown["placements"])
    return {"schema": "house-kit-crowns-1", "space": TOWN_FRAMES[0], "crowns": crowns,
            "gate_models": {"11507:south|11602:north": {"gatehouse": "south-gatehouse", "leaves": {"left": "south-gate-leaf-left", "right": "south-gate-leaf-right", "half": hand_gatehouse.read()["11507:south|11602:north"]["passage_half"], "at": 1.4, "high": 5.4}},
                            "3373:north|3855:south": {"lift_frame": "space:fornost-erain", "bars": 7,
                                                      "outer_pair": "opening_door_leaf_studded_gate"}}}


def main() -> None:
    doc = build_crowns()
    OUT_PATH.parent.mkdir(parents=True, exist_ok=True)
    OUT_PATH.write_text(json.dumps(doc, separators=(",", ":")), encoding="utf-8")
    SHELL_PATH.parent.mkdir(parents=True, exist_ok=True)
    SHELL_PATH.write_text(json.dumps(gate_tower_shell(doc["crowns"][GATE_TOWER[0]]), separators=(",", ":")) + "\n", encoding="utf-8")
    total_pieces = sum(len(v["placements"]) for v in doc["crowns"].values())
    print(f"wrote {OUT_PATH}: {len(doc['crowns'])} Bree full exteriors, {total_pieces} pieces")


if __name__ == "__main__":
    main()
