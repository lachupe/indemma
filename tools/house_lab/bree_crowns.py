from __future__ import annotations

import gzip
import hashlib
import json
import math
import sys
from dataclasses import replace
from pathlib import Path

if not __package__:
    sys.path.insert(0, str(Path(__file__).resolve().parents[2]))

from bake.ways import way_records
from tools.house_lab import bree, framing
from tools.house_lab import parts as P
from tools.house_lab import plan
from tools.house_lab.small_form import small_form

ROOT = Path(__file__).resolve().parents[2]
OUT_PATH = ROOT / "data" / "house_kit" / "bree_crowns.json"
EDGES_PATH = ROOT / "data" / "world" / "edges.json.gz"

CROWN_PARTS = frozenset((
    "chimney", "chimney_pot", "gable_beam", "gable_post", "bargeboard",
    "dormer_wall", "dormer_roof", "thatch_eave", "joist_end", "jetty_bracket",
))
EXTERIOR_ROLES = frozenset(("exterior", "frame", "detail", "solid", "cutaway"))
WALL_FACE = P.q("0.46")
STREETS = frozenset(("CITY", "ROAD"))
LANE_SKY = 0.4

q = P.q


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
    return replace(base, roof="x", roof_ends="gable", look=plan.Look(pitch=52.0, covering="thatch"))


NAMED_ANCHORS = {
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
    "117641": (("117641", "117642", "117643", "117644"), 2, "x", "shingle", 48.0, plan.Face("kopfband", "plaster", "warm_cream", windows="multipane")),
}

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
    "117644": {"lining": "rubble"},
    "117649": {"lining": "boards", "inside_colour": "665043"},
    "117653": {"lining": "red_brick"},
    "117655": {"lining": "plaster", "inside_colour": "589aca"},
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
    "119725": ("119725", "119726"),
}

HIGHBLUFF_UNDER_ROCK = frozenset(("119725", "119726", "119727", "119728", "119729", "119730"))

SKIP_ANCHORS = HIGHBLUFF_UNDER_ROCK | frozenset((
    "117644", "117645", "117646", "117647",
    "117694", "117695", "119731", "117687",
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


def with_accent(fixture: plan.Fixture, room: str) -> plan.Fixture:
    return replace(fixture, face=replace(fixture.face, accent=chosen(room, "accents")))


def _beside(rect: list, other: list, side: str) -> float | None:
    axis = 0 if side in ("east", "west") else 1
    along = 1 - axis
    low, high = (max(r[along] - r[along + 2] / 2 for r in (rect, other)), min(r[along] + r[along + 2] / 2 for r in (rect, other)))
    if high - low < 1e-6:
        return None
    hand = 1 if side in ("east", "north") else -1
    ahead = hand * (other[axis] - rect[axis])
    return max(0.0, ahead - (rect[axis + 2] + other[axis + 2]) / 2) * P.CELL if ahead > 1e-6 else None


def _edge(row: list, side: str) -> float:
    axis = 0 if side in ("east", "west") else 1
    return row[axis] + (1 if side in ("east", "north") else -1) * row[axis + 2] / 2


def _fronts(rows: dict, members: list[str], side: str) -> list[str]:
    edges = {room: _edge(rows[room], side) for room in members}
    outer = (max if side in ("east", "north") else min)(edges.values())
    return [room for room, edge in edges.items() if abs(edge - outer) < 1e-6]


def surroundings(rows: dict, members: list[str]) -> dict[str, dict]:
    others = [row for room, row in rows.items() if room not in members and row[4] == rows[members[0]][4]]
    found = {}
    for side in SIDES:
        near = [(gap, row) for room in _fronts(rows, members, side) for row in others if (gap := _beside(rows[room], row, side)) is not None]
        roofed = min((gap for gap, row in near if row[8] != "open"), default=math.inf)
        found[side] = {"free": roofed, "out": roofed > 1e-3, "street": any(gap < 1e-3 and row[8] == "open" and row[9] in STREETS for gap, row in near)}
    return found


def _spread(rows: dict, members: list[str], room: str, around: dict[str, dict]) -> dict[str, float]:
    step = float(WALL_FACE + P.TIMBER_HOUSE.jetty[0]) / P.CELL
    return {side: _edge(rows[room], side) + (step if side in ("east", "north") else -step) * (around[side]["out"] and room in _fronts(rows, members, side))
            for side in SIDES}


def _met(a: dict, b: dict) -> bool:
    return all(min(a[high], b[high]) - max(a[low], b[low]) > 1e-6 for low, high in (("west", "east"), ("south", "north")))


def standing(rows: dict, houses: list[list[str]]) -> dict[str, dict[str, dict]]:
    found = {house[0]: surroundings(rows, house) for house in houses}
    held = {room for house in houses for room in house}
    fixed = [[room] for room, row in rows.items() if row[8] != "open" and room not in held]
    kept = {side: {"out": False, "street": False} for side in SIDES}
    groups = [(house, found[house[0]]) for house in houses] + [(house, kept) for house in fixed]
    while True:
        choices = []
        for at, (mine, here) in enumerate(groups[:len(houses)]):
            for theirs, there in groups[at + 1:]:
                for a, b in ((a, b) for a in mine for b in theirs if rows[a][4] == rows[b][4]):
                    if not _met(_spread(rows, mine, a, here), _spread(rows, theirs, b, there)):
                        continue
                    for low, high in (("west", "east"), ("south", "north")):
                        for first, second in ((low, high), (high, low)):
                            sign = 1 if first == high else -1
                            if sign * (_edge(rows[b], second) - _edge(rows[a], first)) < -1e-6:
                                continue
                            drops = [around[side] for around, side in ((here, first), (there, second)) if around[side]["out"]]
                            choices.append(((sum(side["street"] for side in drops), len(drops), a, b, first), drops))
        if not choices:
            return found
        for side in min(choices, key=lambda choice: choice[0])[1]:
            side["out"] = False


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
    out = replace(fixture, roof=roof, roof_bands=bands, rooms=rooms, openings=openings, shared=shared, size=(w + west + east, d + north + south),
                  holes=tuple((x0 + west, z0 + north, x1 + west, z1 + north) for x0, z0, x1, z1 in fixture.holes),
                  chimney=(fixture.chimney[0] + west, fixture.chimney[1] + north) if fixture.chimney else None,
                  jetty=("small", *["none"] * (upper - 1)) if fronts else (), reach=tuple((side, q(3)) for side in fronts))
    return out, (anchor_xz[0] + float(west), anchor_xz[1] + float(north))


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


SIDES = ("north", "east", "south", "west")
WIDEST_DOOR, HIGHEST_DOOR = 3.4, 3.7
GROUND_BAY = ("lintel", "sill", "jamb-left", "jamb-right", "sill-ledge", "hood", "shutter-l", "shutter-r")
GROUND_FRAME = (*framing.TIMBERS, "joist_head", "sill_beam", *P.POST_PARTS)
OPENINGS = ("window", "door", "window_sill", "window_hood", "shutter", "mullion")
BESIDE_DOOR = 4 + P.TIMBER_HOUSE.surround_gap


def ways_in(sides: dict, members: list[str]) -> dict[str, dict[str, dict]]:
    found: dict[str, dict[str, dict]] = {}
    for key, row in sides.items():
        faces = list(row["faces"].values())
        if row["drawer"] != "way_object" or all(face["room"] in members for face in faces):
            continue
        for face in faces:
            if face["room"] in members and face.get("exit") and not face.get("secret") and face["dir"] in SIDES:
                found.setdefault(face["room"], {})[face["dir"]] = {"source": key, **face["window"]}
    return found


def _centre_of(anchor_xz: tuple[float, float], offset: tuple[int, int]) -> tuple[float, float]:
    return anchor_xz[0] + 16.0 * offset[0], anchor_xz[1] - 16.0 * offset[1]


def with_ways(fixture: plan.Fixture, anchor_xz: tuple[float, float], offsets: list, members: list[str], ways: dict) -> plan.Fixture:
    kept = [o for o in fixture.openings if o.kind != "door"]
    ground = [room for room in fixture.rooms if room.storey == 0]
    for rid, offset in zip(members, offsets, strict=False):
        x, z = _centre_of(anchor_xz, offset)
        host = next(room for room in ground if room.x0 < x < room.x1 and room.z0 < z < room.z1)
        for side, window in ways.get(rid, {}).items():
            along = q(x + window["at"][0]) if side in ("north", "south") else q(z - window["at"][1])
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


def ground_frames(doc: dict, anchor_xz: tuple[float, float], offsets: list, members: list[str], ways: dict) -> dict:
    out: dict[str, dict] = {}
    if not any(p["part"] == "top_rail" for p in doc["placements"]):
        return out
    runs = [r for r in doc["runs"] if r["kind"] == "exterior" and r["storey"] == 0]
    centres = [_centre_of(anchor_xz, offset) for offset in offsets]
    for rid, offset in zip(members, offsets, strict=False):
        x, z = _centre_of(anchor_xz, offset)
        for run in runs:
            yaw = math.radians(run["local"]["yaw"])
            side = {(0, 1): "south", (0, -1): "north", (1, 0): "east", (-1, 0): "west"}[(round(math.sin(yaw)), round(math.cos(yaw)))]
            sx, sz = run["local"]["start"]
            nx, nz = math.sin(yaw), math.cos(yaw)
            along = (x - sx) * nz - (z - sz) * nx
            out_by = -((x - sx) * nx + (z - sz) * nz) - P.CELL / 2
            if not -0.01 < out_by < 1.0 or not 0 < along < run["length"]:
                continue
            window = ways.get(rid, {}).get(side)
            if window and (window["width"] > WIDEST_DOOR or window["height"] > HIGHEST_DOOR):
                continue
            beside = [(mx - sx) * nz - (mz - sz) * nx for mx, mz in centres if -0.01 < -((mx - sx) * nx + (mz - sz) * nz) - P.CELL / 2 < 1.0]
            corners = (f"post/{run['vertices'][1]}/", *(f"post/{v['key']}/" for v in doc["vertices"] if v["storey"] == 0 and v["key"] not in run["vertices"]))
            keys = []
            for p in doc["placements"]:
                key, tail = p["key"], p["key"].rpartition("/")[2]
                t = (p["local"]["origin"][0] - sx) * nz - (p["local"]["origin"][2] - sz) * nx
                corner = f"{key}/".startswith(corners) and abs((p["local"]["origin"][0] - sx) * nx + (p["local"]["origin"][2] - sz) * nz) < 1.0 and -0.1 < t < run["length"] + 0.1
                if not (corner or key.startswith(run["key"] + "/")) or min(beside, key=lambda at: (abs(t - at), at)) != along:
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
    if reach > P.CELL / 2:
        raise ValueError(f"{room}: no wall beside the door for a sign")
    face = P.CELL / 2 + frame["out"]
    at = [m + a * (face) + s * (reach - SIGN_REACH) for m, a, s in zip(middle, away, along, strict=False)]
    return {"key": f"sign/{side}", "part": "inn_sign", "shape": "anchor", "role": "detail", "layer": "wall",
            "origin": [round(at[0], 4), SIGN_HIGH, round(at[1], 4)], "size": [0.0, 0.0, 0.0], "yaw": door["yaw"], "pitch": 0.0, "material": picture}


def outer_rows(doc: dict, anchor_xz: tuple[float, float]) -> list[dict]:
    outer = _outer_keys(doc)
    ox, oz = anchor_xz
    kept = []
    win_lintels: dict[str, dict] = {}
    win_sills: dict[str, dict] = {}
    for p in doc["placements"]:
        if p["role"] in ("reserve", "clear", "interior", "furnishing"):
            continue
        is_roof = p["layer"] == "roof" or p["part"] in CROWN_PARTS
        st = int(p.get("storey", 0))
        if is_roof or st >= 1:
            kept.append(_compact_placement(p, ox, oz, False))
        elif _is_ground_exterior(p, outer):
            cp = _compact_placement(p, ox, oz, True)
            kept.append(cp)
            if p["part"] == "window":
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
                   ways: dict | None = None, rows: dict | None = None, around: dict[str, dict] | None = None) -> dict:
    if len(member_rooms) == 1 and fixture.size != (P.CELL, P.CELL):
        rooms = tuple(replace(room, x1=P.CELL, z1=P.CELL) for room in fixture.rooms)
        fixture = replace(fixture, rooms=rooms, size=(P.CELL, P.CELL))
        anchor_xz = (float(P.CELL / 2), float(P.CELL / 2))
    size = tuple(rows[member_rooms[0]][2:4]) if rows and len(member_rooms) == 1 else (1.0, 1.0)
    if rows is not None:
        fixture, anchor_xz = stood_out(fixture, anchor_xz, around or surroundings(rows, member_rooms), size)
    if ways is not None:
        fixture = with_ways(fixture, anchor_xz, offsets, member_rooms, ways)
    doc = plan.build(fixture, 0)
    if doc["diagnostics"]:
        raise ValueError(f"{fixture.key}: {doc['diagnostics']}")
    kept = outer_rows(doc, anchor_xz)
    linings = {p["material"] for p in doc["placements"]
               if p["role"] == "interior" and p["storey"] == 0 and p["part"] in ("wall", "wall_half")}
    if len(linings) != 1:
        raise ValueError(f"{fixture.key} needs per-room ground linings: {sorted(linings)}")
    return {
        "lining": linings.pop(),
        "key": fixture.key,
        "family": fixture.family,
        "old": bool(fixture.old),
        "rooms": member_rooms,
        "size": list(size),
        "placements": kept,
        "frames": ground_frames(doc, anchor_xz, offsets, member_rooms, ways) if ways is not None else {},
    }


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


def build_crowns() -> dict:
    with gzip.open(EDGES_PATH, "rt", encoding="utf-8") as handle:
        ed = json.load(handle)
    bree_rows = plan_plots(ed["frames"])
    components = building_plots(bree_rows, SHARED_PLANS)
    around = standing(bree_rows, [comp for comp in components if comp[0] not in SKIP_ANCHORS])
    sides = way_records.read_sides(way_records.path_in(EDGES_PATH.parent))
    crowns = {}
    for comp in components:
        anchor = comp[0]
        if anchor in SKIP_ANCHORS:
            continue
        cells = plot_cells(bree_rows, comp)
        ways = ways_in(sides, comp)
        if anchor in NAMED_ANCHORS:
            fn, axz = NAMED_ANCHORS[anchor]
            fixture = with_own_look(fn(), anchor)
            if len(comp) > 1:
                actual = set(cells)
                planned = {((room.x0 + room.x1 - 2 * axz[0]) / (2 * P.CELL),
                            (2 * axz[1] - room.z0 - room.z1) / (2 * P.CELL))
                           for room in fixture.rooms if room.storey == 0}
                if planned != actual:
                    raise ValueError(f"{anchor}: ground rooms do not match the authored plan")
            crowns[anchor] = _extract_crown(fixture, axz, comp, cells, ways, bree_rows, around[anchor])
        elif anchor in MULTI_ANCHORS:
            _, st, roof, cov, pitch, face = MULTI_ANCHORS[anchor]
            fix, axz = _multi_room_fixture(f"bree-multi-{anchor}", cells, st, roof, cov, pitch, face)
            fix = with_own_look(with_accent(fix, anchor), anchor)
            crowns[anchor] = _extract_crown(fix, axz, comp, cells, ways, bree_rows, around[anchor])
        elif len(comp) == 1:
            fix = with_own_look(with_accent(_auto_single_fixture(anchor), anchor), anchor)
            crowns[anchor] = _extract_crown(fix, (8.0, 8.0), comp, cells, ways, bree_rows, around[anchor])

    for crown in crowns.values():
        ground = [p for p in crown["placements"] if p.get("ground")]
        wall = next(p for p in ground if p["part"] in ("wall", "wall_half"))
        finish = {"lining": crown.pop("lining"), "material": wall["material"], "colour": wall.get("colour", "")}
        finish["framing"] = sorted({p["part"] for p in ground} & {"stud", "mid_rail", "brace"})
        paints = {p["colour"] for p in ground if p["part"] in finish["framing"] and p.get("colour")}
        if len(paints) == 1:
            finish["frame_colour"] = paints.pop()
        crown["finish"] = finish
        linings = {room: LININGS[room] for room in crown["rooms"] if room in LININGS}
        if linings:
            crown["linings"] = linings
        crown["offsets"] = plot_cells(bree_rows, crown["rooms"])
        at = {p["key"]: i for i, p in enumerate(ground)}
        for sides_of in crown["frames"].values():
            for frame in sides_of.values():
                frame["rows"] = [at[key] for key in frame["rows"] if key in at]
        if not crown["frames"]:
            crown.pop("frames")
        crown["miniature_ground"] = ground
        sign = LOOKS["own"].get(crown["rooms"][0], {}).get("sign")
        crown["placements"] = [p for p in crown["placements"] if not p.get("ground")]
        if sign:
            crown["placements"].append(inn_sign(dict(crown, placements=ground), *sign))
        crown["small"] = small_form(ground + crown["placements"])
        upper = [round(p["origin"][1] - p["size"][1] / 2, 4)
                 for p in crown["placements"] if p["part"] in ("wall", "wall_half")]
        crown["wall_top"] = min(upper) if upper else max(
            round(p["origin"][1] + p["size"][1] / 2, 4)
            for p in ground if p["part"] in ("wall", "wall_half")
        )
    east_gate = "120214:west|120219:east"
    if ed["sides"]["rows"][east_gate]["leaf"]["kind"] != "iron_gate":
        raise ValueError(f"{east_gate}: expected the paired iron gate")
    return {"schema": "house-kit-crowns-1", "space": TOWN_FRAMES[0], "crowns": crowns,
            "gate_models": {east_gate: {"bars": 5}, "11507:south|11602:north": {"arch_radius": 1.35},
                            "3373:north|3855:south": {"lift_frame": "space:fornost-erain", "bars": 7,
                                                      "outer_pair": "opening_door_leaf_studded_gate"}}}


def main() -> None:
    doc = build_crowns()
    OUT_PATH.parent.mkdir(parents=True, exist_ok=True)
    OUT_PATH.write_text(json.dumps(doc, separators=(",", ":")), encoding="utf-8")
    total_pieces = sum(len(v["placements"]) for v in doc["crowns"].values())
    print(f"wrote {OUT_PATH}: {len(doc['crowns'])} Bree full exteriors, {total_pieces} pieces")


if __name__ == "__main__":
    main()
