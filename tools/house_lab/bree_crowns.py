from __future__ import annotations

import gzip
import hashlib
import json
import math
from dataclasses import replace
from pathlib import Path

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
    "dormer_wall", "dormer_roof", "thatch_eave",
))
EXTERIOR_ROLES = frozenset(("exterior", "frame", "detail", "solid", "cutaway"))
GROUND_EXPAND = 0.06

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
    options = LOOKS[choice]
    return options[int.from_bytes(hashlib.sha256(f"{choice}/{room}".encode()).digest()[:4], "big") % len(options)]


def with_own_look(fixture: plan.Fixture, room: str) -> plan.Fixture:
    own = LOOKS["own"].get(room, {})
    if "wall" in own:
        infill, paint = own["wall"]
        fixture = replace(fixture, face=replace(fixture.face, infill=infill, paint=paint))
    if "roof" in own:
        covering, pitch, ends = own["roof"]
        fixture = replace(fixture, roof_ends=ends, look=replace(fixture.look, covering=covering, pitch=pitch))
    return fixture


def with_accent(fixture: plan.Fixture, room: str) -> plan.Fixture:
    return replace(fixture, face=replace(fixture.face, accent=chosen(room, "accents")))


def _nudge_ground_outward(o: list[float], w: float, d: float) -> tuple[float, float]:
    x, z = o[0], o[2]
    if abs(x) < 1.0:
        x -= GROUND_EXPAND
    elif abs(x - w) < 1.0:
        x += GROUND_EXPAND
    if abs(z) < 1.0:
        z -= GROUND_EXPAND
    elif abs(z - d) < 1.0:
        z += GROUND_EXPAND
    return x, z


def _compact_placement(p: dict, ox: float, oz: float, is_ground: bool, w: float, d: float) -> dict:
    o = p["origin"]
    gx, gz = _nudge_ground_outward(o, w, d) if is_ground else (o[0], o[2])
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
    for rid, offset in zip(members, offsets):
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
    for rid, offset in zip(members, offsets):
        x, z = _centre_of(anchor_xz, offset)
        for run in runs:
            yaw = math.radians(run["local"]["yaw"])
            side = {(0, 1): "south", (0, -1): "north", (1, 0): "east", (-1, 0): "west"}[(round(math.sin(yaw)), round(math.cos(yaw)))]
            sx, sz = run["local"]["start"]
            nx, nz = math.sin(yaw), math.cos(yaw)
            along = (x - sx) * nz - (z - sz) * nx
            if abs((x - sx) * nx + (z - sz) * nz + 8.0) > 0.01 or not 0 < along < run["length"]:
                continue
            window = ways.get(rid, {}).get(side)
            if window and (window["width"] > WIDEST_DOOR or window["height"] > HIGHEST_DOOR):
                continue
            corners = tuple(f"post/{v}/" for v in run["vertices"])
            keys = []
            for p in doc["placements"]:
                key, tail = p["key"], p["key"].rpartition("/")[2]
                t = (p["local"]["origin"][0] - sx) * nz - (p["local"]["origin"][2] - sz) * nx
                corner = f"{key}/".startswith(corners)
                if not (corner or key.startswith(run["key"] + "/")) or abs(t - along) > 8.0 + (0.5 if corner else 0.0):
                    continue
                opening = p["part"] in OPENINGS and (p["shape"] == "anchor" or tail in GROUND_BAY or tail.startswith("mullion"))
                if opening or p["material"] == "timber" and p["part"] in GROUND_FRAME:
                    keys.append(key)
            out.setdefault(rid, {})[side] = {"way": [*window["at"], window["width"], window["height"]] if window else [], "rows": keys}
    return out


def _extract_crown(fixture: plan.Fixture, anchor_xz: tuple[float, float], member_rooms: list[str], offsets: list | None = None,
                   ways: dict | None = None) -> dict:
    if len(member_rooms) == 1 and fixture.size != (P.CELL, P.CELL):
        rooms = tuple(replace(room, x1=P.CELL, z1=P.CELL) for room in fixture.rooms)
        fixture = replace(fixture, rooms=rooms, size=(P.CELL, P.CELL))
        anchor_xz = (float(P.CELL / 2), float(P.CELL / 2))
    if ways is not None:
        fixture = with_ways(fixture, anchor_xz, offsets, member_rooms, ways)
    doc = plan.build(fixture, 0)
    if doc["diagnostics"]:
        raise ValueError(f"{fixture.key}: {doc['diagnostics']}")
    outer = _outer_keys(doc)
    ox, oz = anchor_xz
    w, d = float(fixture.size[0]), float(fixture.size[1])
    kept = []
    win_lintels: dict[str, dict] = {}
    win_sills: dict[str, dict] = {}
    for p in doc["placements"]:
        if p["role"] in ("reserve", "clear", "interior", "furnishing"):
            continue
        is_roof = p["layer"] == "roof" or p["part"] in CROWN_PARTS
        st = int(p.get("storey", 0))
        if is_roof or st >= 1:
            kept.append(_compact_placement(p, ox, oz, False, w, d))
        elif _is_ground_exterior(p, outer):
            cp = _compact_placement(p, ox, oz, True, w, d)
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
                if row[4] == 0 and row[8] == "roofed" and row[2:4] == [1, 1]}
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
        dx, dy = x - first[0], y - first[1]
        cell = (int(dx), int(dy))
        if cell != (dx, dy) or cell in cells or rows[rid][5] != first[5]:
            raise ValueError(f"{members[0]}: incompatible floor or plot at {rid}")
        cells.append(cell)
    return cells


def plan_plots(frames: dict) -> dict:
    plots = dict(frames["space:bree"]["rooms"])
    for frame in ("space:bree-taphouse",):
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
            crowns[anchor] = _extract_crown(fixture, axz, comp, cells, ways)
        elif anchor in MULTI_ANCHORS:
            _, st, roof, cov, pitch, face = MULTI_ANCHORS[anchor]
            fix, axz = _multi_room_fixture(f"bree-multi-{anchor}", cells, st, roof, cov, pitch, face)
            fix = with_own_look(with_accent(fix, anchor), anchor)
            crowns[anchor] = _extract_crown(fix, axz, comp, cells, ways)
        elif len(comp) == 1:
            fix = with_own_look(with_accent(_auto_single_fixture(anchor), anchor), anchor)
            crowns[anchor] = _extract_crown(fix, (8.0, 8.0), comp, cells, ways)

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
        crown["small"] = small_form(crown["placements"])
        crown["placements"] = [p for p in crown["placements"] if not p.get("ground")]
        upper = [round(p["origin"][1] - p["size"][1] / 2, 4)
                 for p in crown["placements"] if p["part"] in ("wall", "wall_half")]
        crown["wall_top"] = min(upper) if upper else max(
            round(p["origin"][1] + p["size"][1] / 2, 4)
            for p in ground if p["part"] in ("wall", "wall_half")
        )
    east_gate = "120214:west|120219:east"
    if ed["sides"]["rows"][east_gate]["leaf"]["kind"] != "iron_gate":
        raise ValueError(f"{east_gate}: expected the paired iron gate")
    return {"schema": "house-kit-crowns-1", "crowns": crowns,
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
