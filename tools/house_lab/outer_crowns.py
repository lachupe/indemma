from __future__ import annotations

import gzip
import json
import math
import sys
from dataclasses import replace
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
if not __package__:
    sys.path.insert(0, str(ROOT))

from bake.ways import way_records

from tools.house_lab import parts as P
from tools.house_lab import plan
from tools.house_lab.plan import Face, Look, Opening, Shared, room

OUT_PATH = ROOT / "data" / "house_kit" / "outer_crowns.json"
BREE_CROWNS_PATH = ROOT / "data" / "house_kit" / "bree_crowns.json"
EDGES_PATH = ROOT / "data" / "world" / "edges.json.gz"

MINI_PARTS = frozenset((
    "wall", "wall_half", "gable", "roof_plane", "thatch_eave", "thatch_ridge",
    "dormer_wall", "dormer_roof", "chimney", "chimney_cap", "blind_glass", "plinth",
))

CROWN_PARTS = frozenset((
    "chimney", "chimney_cap", "chimney_pot", "gable_beam", "gable_post",
    "bargeboard", "dormer_wall", "dormer_roof", "thatch_eave",
))
EXTERIOR_ROLES = frozenset(("exterior", "frame", "detail", "solid", "cutaway"))
PLINTH_TOP = 0.25
PLINTH_DEPTH = 5.60

q = P.q


def _khuzur_fixture() -> plan.Fixture:
    rooms = (
        room("k-west", 0, 0, 16, 16, decorative=True),
        room("k-east", 16, 0, 32, 16, decorative=True),
    )
    shared = (Shared("k-west", "k-east", "open", source="the walls torn down: one hall"),)
    openings = (
        Opening("k-west", "north", q(8), "door", q(4), "way:camp"),
        Opening("k-east", "north", q(21), "window", q(4), "win:north-e1"),
        Opening("k-east", "north", q(27), "window", q(4), "win:north-e2"),
        Opening("k-west", "south", q(8), "window", q(4), "win:south-w"),
        Opening("k-east", "south", q(21), "window", q(4), "win:south-e1"),
        Opening("k-east", "south", q(27), "window", q(4), "win:south-e2"),
        Opening("k-east", "east", q(8), "window", q(4), "win:east"),
    )
    return plan.Fixture(
        "khuzur",
        "Khuzur Huge Wooden Building (15120+15121): rough weathered-timber 2-room hall",
        (),
        rooms,
        shared,
        openings,
        (q(32), q(16)),
        "x",
        roof_ends="gable",
        chimney=(q(24), q(8)),
        look=Look(pitch=42.0, covering="shingle"),
        face=Face(pattern="posts", infill="plank", paint="weathered", windows="plain"),
        old=True,
    )


def _compact(p: dict, ox: float, oz: float) -> dict:
    o = p["origin"]
    mat = p.get("material", "")
    if p["part"] == "mid_rail" and mat == "plaster":
        mat = "timber"
    out = {
        "key": p["key"],
        "part": p["part"],
        "shape": p["shape"],
        "role": p["role"],
        "layer": p["layer"],
        "origin": [round(float(o[0]) - ox, 4), round(float(o[1]), 4), round(float(o[2]) - oz, 4)],
        "size": [round(float(v), 4) for v in p["size"]],
        "yaw": round(float(p["yaw"]), 2),
        "pitch": round(float(p["pitch"]), 2),
        "material": mat,
    }
    if p.get("roll"):
        out["roll"] = round(float(p["roll"]), 2)
    if p.get("colour"):
        out["colour"] = p["colour"]
    if p.get("apex") is not None and p.get("apex") != 0.5:
        out["apex"] = round(float(p["apex"]), 4)
    if p.get("shape") == "hull":
        out["points"] = [[round(float(v[0]), 4), round(float(v[1]), 4), round(float(v[2]), 4)] for v in p["points"]]
        out["faces"] = p["faces"]
    return out


def _is_ground_exterior(p: dict, w: float, d: float) -> bool:
    if p["layer"] in ("floor", "ceiling", "roof") or p["role"] not in EXTERIOR_ROLES:
        return False
    if p["part"] == "backing":
        return False
    key = str(p.get("key", ""))
    if "/interior" in key or "partition" in key:
        return False
    ox, oz = float(p["origin"][0]), float(p["origin"][2])
    return ox < 1.2 or ox > w - 1.2 or oz < 1.2 or oz > d - 1.2


def _extract_outer(fixture: plan.Fixture, member_rooms: list[str]) -> dict:
    doc = plan.build(fixture, 0)
    if doc["diagnostics"]:
        raise RuntimeError(f"fixture {fixture.key} diagnostics: {doc['diagnostics']}")
    w, d = float(fixture.size[0]), float(fixture.size[1])
    ox, oz = w * 0.5, d * 0.5
    doors = [door for door in doc["doors"] if door["exterior"]]
    if len(doors) != 1 or doors[0]["hidden"]:
        raise ValueError(f"{fixture.key}: portal requires a single visible entrance")
    door = doors[0]

    def local(point):
        return [round(point[0] - ox, 4), point[1], round(point[2] - oz, 4)]

    foot = local(door["foot"])
    plinth_h = round(PLINTH_TOP + PLINTH_DEPTH, 4)
    plinth_y = round(PLINTH_TOP - plinth_h * 0.5, 4)
    kept = []
    for p in doc["placements"]:
        if p["role"] in ("reserve", "clear", "interior", "furnishing", "anchor"):
            continue
        is_roof = p["layer"] == "roof" or p["part"] in CROWN_PARTS
        st = int(p.get("storey", 0))
        if p["part"] == "door_leaf":
            if p["source"]["door"] != door["key"]:
                continue
            leaf = _compact(p, ox, oz)
            leaf.update(pivot=local(door["pivot"]), axis=door["axis"], material="oak", colour="3b2a1e")
            kept.append(leaf)
            kept.append({
                "key": door["key"] + "/plinth", "part": "plinth", "shape": "box",
                "role": "exterior", "layer": "wall",
                "origin": [foot[0], round(foot[1] + plinth_y, 4), foot[2]],
                "size": [round(leaf["size"][0] + 0.6, 4), plinth_h, 0.72],
                "yaw": leaf["yaw"], "pitch": 0.0, "material": "rubble",
            })
            continue
        if not (is_roof or st >= 1 or _is_ground_exterior(p, w, d)):
            continue
        cp = _compact(p, ox, oz)
        kept.append(cp)
        if p["part"] in ("wall", "wall_half") and not is_roof and st == 0:
            kept.append({
                "key": cp["key"] + "/plinth",
                "part": "plinth",
                "shape": "box",
                "role": "exterior",
                "layer": "wall",
                "origin": [cp["origin"][0], plinth_y, cp["origin"][2]],
                "size": [cp["size"][0], plinth_h, round(cp["size"][2] + 0.12, 4)],
                "yaw": cp["yaw"],
                "pitch": 0.0,
                "material": "rubble",
            })
    return {
        "key": fixture.key,
        "family": fixture.family,
        "old": bool(fixture.old),
        "rooms": member_rooms,
        "door_foot": foot,
        "placements": kept,
    }


def seat_city(plan, half_width, half_depth, road_half):
    groups = {}
    for part in plan["placements"]:
        if part["shape"] != "anchor":
            groups.setdefault(part["key"].split("/", 1)[0], []).append(part)
    if set(groups) != set(plan["rooms"]):
        raise ValueError("Incomplete miniature houses")
    halves = {-1: [], 1: []}
    for parts in groups.values():
        bounds = []
        for part in parts:
            x, _, z = part["origin"]
            w, _, d = part["size"]
            if part.get("pitch") or part.get("roll"):
                raise ValueError(f"{part['key']} needs a projected footprint")
            yaw = math.radians(part["yaw"])
            c, s = abs(math.cos(yaw)), abs(math.sin(yaw))
            dx, dz = (w * c + d * s) / 2, (w * s + d * c) / 2
            bounds.append((abs(x) + dx, z - dz, z + dz))
        lo, hi = min(b[1] for b in bounds), max(b[2] for b in bounds)
        if max(b[0] for b in bounds) > half_width:
            raise ValueError(f"{parts[0]['key']} reaches the gatehouse")
        halves[1 if lo + hi > 0 else -1].append((lo, hi, parts))
    for sign, bank in halves.items():
        edges = [sign * z for lo, hi, _ in bank for z in (lo, hi)]
        if not edges:
            raise ValueError("Both street fronts must be present")
        shift = max(0, road_half - min(edges))
        if max(edges) + shift > half_depth:
            raise ValueError("The houses reach the hedge")
        for _, _, parts in bank:
            for part in parts:
                part["origin"][2] = round(part["origin"][2] + sign * shift, 4)
    plan["placements"] = [part for parts in groups.values() for part in parts]
    return plan


def _build_city_miniature(crowns_path: Path, space_id: str, target_span: float = 14.5, y_boost: float = 1.4) -> dict:
    with open(crowns_path, encoding="utf-8") as handle:
        cdoc = json.load(handle)
    with gzip.open(EDGES_PATH, "rt", encoding="utf-8") as handle:
        ed = json.load(handle)
    frooms = ed["frames"][space_id]["rooms"]
    crowns = cdoc["crowns"]
    anchors = [a for a in crowns if a in frooms]
    xs = [frooms[a][0] * 16.0 for a in anchors]
    zs = [-frooms[a][1] * 16.0 for a in anchors]
    es = [frooms[a][5] for a in anchors]
    cx = (min(xs) + max(xs)) * 0.5
    cz = (min(zs) + max(zs)) * 0.5
    base_e = min(es)
    span = max(max(xs) - min(xs) + 32.0, max(zs) - min(zs) + 32.0, 16.0)
    sc = target_span / span
    sy = sc * y_boost
    kept = []
    for anchor in anchors:
        row = frooms[anchor]
        bx = row[0] * 16.0 - cx
        bz = -row[1] * 16.0 - cz
        by = row[5] - base_e
        source = crowns[anchor]
        for p in source["placements"] + source.get("miniature_ground", []):
            part = p.get("part", "")
            if part not in MINI_PARTS:
                continue
            ox, oy, oz = p["origin"]
            sx_p, sy_p, sz_p = p["size"]
            mx = round((bx + ox) * sc, 4)
            my = round((by + oy) * sy, 4)
            mz = round((bz + oz) * sc, 4)
            if part == "plinth":
                my = round(my - 0.35, 4)
                msy = round(sy_p * sy + 0.70, 4)
            else:
                msy = round(sy_p * sy, 4)
            out = {
                "key": f"{anchor}/{p['key']}",
                "part": part,
                "shape": p["shape"],
                "role": p["role"],
                "layer": p["layer"],
                "origin": [mx, my, mz],
                "size": [round(sx_p * sc, 4), msy, round(sz_p * sc, 4)],
                "yaw": p["yaw"],
                "pitch": p["pitch"],
                "material": p.get("material", ""),
            }
            if p.get("roll"):
                out["roll"] = p["roll"]
            if p.get("colour"):
                out["colour"] = p["colour"]
            if p.get("apex") is not None:
                out["apex"] = p["apex"]
            if p.get("shape") == "hull":
                out["points"] = [
                    [round(pt[0] * sc, 4), round(pt[1] * sy, 4), round(pt[2] * sc, 4)]
                    for pt in p["points"]
                ]
                out["faces"] = p["faces"]
            kept.append(out)
    return {
        "key": f"{space_id}-miniature",
        "family": "timber",
        "old": False,
        "rooms": anchors,
        "placements": kept,
    }


def portal_plan(fixture: plan.Fixture, members: list[str], space: str, rows: dict) -> dict:
    entries = [(key, face) for key, row in rows.items() if row.get("drawer") == "model:" + space
               for face in row["faces"].values() if face["room"] in members and face.get("exit")]
    sockets = [o for o in fixture.openings if o.kind == "door"]
    if len(entries) != 1 or len(sockets) != 1:
        raise ValueError(f"{space}: expected one exterior way and one door socket")
    key, face = entries[0]
    socket = sockets[0]
    if face["room"] != members[[room.key for room in fixture.rooms].index(socket.room)] or face["dir"] != socket.side:
        raise ValueError(f"{space}: {key} misses the entrance wall")
    window = face["window"]
    row = rows[key]
    size = [window["width"], window["height"]]
    if "closed" not in row["states"] or row["leaf"]["kind"] != "plank" or row["leaf"]["size"] != size:
        raise ValueError(f"{space}: {key} needs a fitted operable plank door")
    for end in row["faces"].values():
        if [end["window"]["width"], end["window"]["height"]] != size:
            raise ValueError(f"{space}: {key} has incompatible door openings")
    host = next(room for room in fixture.rooms if room.key == socket.room)
    x, y = map(q, window["at"])
    along = (host.x0 + host.x1) / 2 + x if socket.side in ("north", "south") else (host.z0 + host.z1) / 2 - y
    opening = P.Opening(q(window["width"]), q(0), q(window["height"]))
    fitted = replace(socket, source=key, opening=opening, at=along)
    fixture = replace(fixture, openings=tuple(fitted if o is socket else o for o in fixture.openings))
    doc = _extract_outer(fixture, members)
    doc["way"] = key
    doc["door_side"] = socket.side
    doc["leaf_kind"] = rows[key]["leaf"]["kind"]
    return doc


def build_outer_crowns() -> dict:
    rows = way_records.read_sides(way_records.path_in(EDGES_PATH.parent))
    spaces = {
        "space:house-15120": portal_plan(_khuzur_fixture(), ["15120", "15121"], "space:house-15120", rows),
    }
    if BREE_CROWNS_PATH.exists():
        town = _build_city_miniature(BREE_CROWNS_PATH, "space:bree", target_span=9.6)
        town["socket"] = {"id": "gem.bree", "roads": {"117097": "west", "117063": "east"},
                          "replace": ["urgent_town_house_bree_row", "urgent_town_house_bree_row", "urgent_town_house_bree_row",
                                      "urgent_village_house_thatched_long", "urgent_village_house_timber_mannish"]}
        spaces["space:bree"] = seat_city(town, 3.2, 5.6, 0.75)
    return {"schema": "house-kit-outer-1", "spaces": spaces}


def main() -> None:
    doc = build_outer_crowns()
    OUT_PATH.parent.mkdir(parents=True, exist_ok=True)
    OUT_PATH.write_text(json.dumps(doc, separators=(",", ":")), encoding="utf-8")
    total_pieces = sum(len(v["placements"]) for v in doc["spaces"].values())
    print(f"wrote {OUT_PATH}: {len(doc['spaces'])} outer house-kit buildings, {total_pieces} pieces")


if __name__ == "__main__":
    main()
