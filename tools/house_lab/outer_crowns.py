from __future__ import annotations

import json
import sys
from dataclasses import replace
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
if not __package__:
    sys.path.insert(0, str(ROOT))

from bake.room_rules.side_records import kit_house
from bake.ways import way_records

from tools.house_lab import bree
from tools.house_lab import parts as P
from tools.house_lab import home_site, homes, plan
from tools.house_lab.plan import Face, Look, Opening, Shared, room

OUT_PATH = ROOT / "data" / "house_kit" / "outer_crowns.json"
EDGES_PATH = ROOT / "data" / "world" / "edges.json.gz"

CROWN_PARTS = frozenset((
    "chimney", "chimney_cap", "chimney_pot", "gable_beam", "gable_post",
    "bargeboard", "dormer_wall", "dormer_roof", "thatch_eave",
))
EXTERIOR_ROLES = frozenset(("exterior", "frame", "detail", "solid", "cutaway", "anchor"))
PLINTH_TOP = 0.25
PLINTH_DEPTH = 5.60
HOMES = (
    "space:house-11404", "space:house-1152", "space:house-2389", "space:an-old-farmhouse",
    "space:house-1390", "space:house-11394", "space:house-11360", "space:inside-the-hut", "space:house-126",
    "space:house-10991", "space:an-abandoned-hut", "space:house-18765", "space:house-14358", "space:house-13880",
)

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
        if p["role"] in ("reserve", "clear", "interior", "furnishing"):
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
        if p["part"] in ("wall", "wall_half") and p["role"] != "anchor" and not is_roof and st == 0:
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


def _entry_of(space: str, members: list[str], rows: dict) -> tuple[str, dict, dict, list[float]]:
    entries = [(key, face) for key, row in rows.items() if row.get("drawer") == "model:" + space
               for face in row["faces"].values() if face["room"] in members and face.get("exit")]
    if len(entries) != 1:
        raise ValueError(f"{space}: expected one exterior way")
    key, face = entries[0]
    window = face["window"]
    row = rows[key]
    size = [window["width"], window["height"]]
    if "closed" not in row["states"] or row["leaf"]["kind"] != "plank" or row["leaf"]["size"] != size:
        raise ValueError(f"{space}: {key} needs a fitted operable plank door")
    for end in row["faces"].values():
        if [end["window"]["width"], end["window"]["height"]] != size:
            raise ValueError(f"{space}: {key} has incompatible door openings")
    return key, face, row, size


def portal_plan(fixture: plan.Fixture, members: list[str], space: str, rows: dict) -> dict:
    key, face, row, size = _entry_of(space, members, rows)
    sockets = [o for o in fixture.openings if o.kind == "door"]
    if len(sockets) != 1:
        raise ValueError(f"{space}: expected one door socket")
    socket = sockets[0]
    if face["room"] != members[[room.key for room in fixture.rooms].index(socket.room)] or face["dir"] != socket.side:
        raise ValueError(f"{space}: {key} misses the entrance wall")
    window = face["window"]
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


YARD_CELL = 16.0
YARD_WALL_HIGH = 3.9
YARD_WALL_THICK = 0.5
YARD_WALL_SINK = 0.4
MANSION_DEEP = 7.5
MANSION_LONG = 13.4
YARD_OPENING = (2.75, 3.4)
YARD_FOUNTAIN = {"model": "res://assets/props/meshy-ks2/Fountain_White_Carved.glb", "across": 3.2, "deep": 3.2, "tall": 2.6}


def _mansion_fixture() -> plan.Fixture:
    deep, long = q(MANSION_DEEP), q(MANSION_LONG)
    ground, upper = "mansion-g", "mansion-u"
    rooms = (room(ground, 0, 0, deep, long, 0, decorative=True), room(upper, 0, 0, deep, long, 1, decorative=True))
    middle = MANSION_LONG / 2
    sides = (middle - 3.0, middle + 3.0)
    openings = (
        bree._w(ground, "east", middle, "door", source="way:yard"),
        *(bree._w(upper, side, at, "window", source=f"win:{side}-{at}") for side in ("east", "west") for at in sides),
    )
    return bree._fix(
        "inner_yard", "Tharbad's Inner Yard: the Chief of Thieves' mansion, two storeys of old grey stone under tiles, along the east side of the yard",
        rooms, (), openings, (deep, long), roof="z", roof_ends="gable", chimney=(q(MANSION_DEEP / 2), q(MANSION_LONG - 4)), stone_to=q(20),
        look=Look(pitch=40.0, covering="tile"), face=Face(pattern="plain", infill="stone", paint="warm_grey", windows="shuttered"), old=True)


def _wall_box(key: str, west: float, east: float, north: float, south: float, low: float, high: float) -> dict:
    return {
        "key": "yard/" + key, "part": "yard_wall", "shape": "box", "role": "exterior", "layer": "wall",
        "origin": [round((west + east) / 2, 4), round((low + high) / 2, 4), round((north + south) / 2, 4)],
        "size": [round(east - west, 4), round(high - low, 4), round(south - north, 4)],
        "yaw": 0.0, "pitch": 0.0, "material": "stone",
    }


def _yard_walls(mansion_face: float) -> list[dict]:
    half = YARD_CELL / 2
    inner = half - YARD_WALL_THICK
    low, high = -YARD_WALL_SINK, YARD_WALL_HIGH
    way, lintel = YARD_OPENING[0] / 2, YARD_OPENING[1]
    return [
        _wall_box("west", inner, half, -half, half, low, high),
        _wall_box("far", mansion_face, half, inner, half, low, high),
        _wall_box("near-left", -half, -way, -half, -inner, low, high),
        _wall_box("near-right", way, half, -half, -inner, low, high),
        _wall_box("lintel", -way, way, -half, -inner, lintel, high),
    ]


def stone_house_plan(fixture: plan.Fixture, members: list[str]) -> dict:
    doc = _extract_outer(fixture, members)
    face = -YARD_CELL / 2 + MANSION_DEEP
    shift = (-YARD_CELL / 2 + MANSION_DEEP / 2, YARD_CELL / 2 - MANSION_LONG / 2)
    for piece in doc["placements"]:
        piece["origin"][0] = round(piece["origin"][0] + shift[0], 4)
        piece["origin"][2] = round(piece["origin"][2] + shift[1], 4)
        if "pivot" in piece:
            piece["pivot"][0] = round(piece["pivot"][0] + shift[0], 4)
            piece["pivot"][2] = round(piece["pivot"][2] + shift[1], 4)
    doc["placements"] += _yard_walls(face)
    doc["door_foot"] = [0.0, 0.0, -YARD_CELL / 2]
    doc["door_side"] = "north"
    doc["leaf_kind"] = "none"
    doc["opening"] = {"width": YARD_OPENING[0], "height": YARD_OPENING[1], "shape": "square", "depth": YARD_WALL_THICK}
    doc["props"] = [{**YARD_FOUNTAIN, "at": [round((face + YARD_CELL / 2) / 2, 4), 0.0]}]
    return doc


def home_kind(names: list[str], kind: str) -> str:
    table = homes.table()
    named = next((built for word, built in table["named"].items() if any(word in name for name in names)), "")
    return named or table["kinds"].get(kind, "")


def home_plan(look: homes.Look, seed: str, old: bool, space: str, members: list[str], rows: dict) -> dict:
    key, face, row, size = _entry_of(space, members, rows)
    return homes.laid(look, seed, face["dir"]) | {"old": old, "rooms": members, "way": key, "way_opening": size, "leaf_kind": row["leaf"]["kind"]}


def site_of(space: str, record: dict, members: list[str], rows: dict) -> home_site.Site:
    _, face, row, _ = _entry_of(space, members, rows)
    outside = next(held for held in row["faces"].values() if held["room"] == face["far"])
    fit = record["front_fit"]
    door = tuple(at * home_site.CELL_UNITS + toward + along for at, toward, along in zip(fit["at"], fit["toward"], outside["window"]["at"], strict=True))
    return home_site.Site(space, door, face["dir"], record["land"])


def home_plans(world, spaces: tuple[str, ...], rows: dict) -> dict[str, dict]:
    import house_census

    ground = home_site.read(EDGES_PATH.parent, world.spaces)
    found = {}
    for space in spaces:
        record = world.spaces[space]
        members = [str(room) for room in record.get("claimed") or record["members"]]
        texts = {room: world.rooms[room]["text"].partition(" . ") for room in members}
        names = [name for name, _, _ in texts.values()]
        kind = house_census.kind_of(names, [])
        kind = home_kind(names, kind if kind != "other" else house_census.kind_of([], [text for _, _, text in texts.values()]))
        if record.get("display") != "portal" or record.get("icon") not in ("house", "hut") or kind not in homes.table()["types"]:
            raise ValueError(f"{space}: not a home of the open land ({record.get('display')}, {record.get('icon')}, {kind})")
        _, face, _, _ = _entry_of(space, members, rows)
        read = {room: (world.rooms[room]["look"].get("materials") or {}) for room in members}
        state = kit_house.state_named("cottage", {room: r.get("state") for room, r in read.items()},
                                      {room: kit_house.old_named(texts[room][0]) for room in members},
                                      {room: kit_house.falling_named(texts[room][0], texts[room][2]) for room in members})
        text = " ".join(part for _, _, part in texts.values()) + " " + world.rooms[face["far"]]["text"]
        near = replace(ground, homes={key: row for key, row in ground.homes.items() if key != space})
        look = home_site.chosen(site_of(space, record, members, rows), kind, text, near)
        found[space] = home_plan(look, space, state != "kept", space, members, rows)
    return found


def beorn_hall_plan() -> dict:
    rows = [
        {"key": "vale_village/beorn-hall", "part": "vale_beorn_hall", "shape": "anchor", "role": "exterior", "layer": "wall",
         "origin": [0.0, 0.0, 0.0], "size": [0.0, 0.0, 0.0], "yaw": 0.0, "pitch": 0.0, "material": "timber", "colour": "8c7154"},
        {"key": "beorn-hall/plinth", "part": "plinth", "shape": "box", "role": "exterior", "layer": "wall",
         "origin": [0.0, -0.7, 0.8], "size": [14.0, 1.4, 8.2], "yaw": 0.0, "pitch": 0.0, "material": "rubble", "colour": "8d867a"},
    ]
    return {"key": "beorns-hall", "family": "homestead", "old": False, "rooms": ["9705", "9706", "103153"],
            "leaf_kind": "none", "door_side": "south", "placements": rows,
            "low": [-7.55, -1.4, -3.9], "size": [15.1, 7.974, 9.98]}


def build_outer_crowns() -> dict:
    sys.path.insert(0, str(ROOT / "tools"))
    import house_drawers

    rows = way_records.read_sides(way_records.path_in(EDGES_PATH.parent))
    spaces = {
        "space:house-15120": portal_plan(_khuzur_fixture(), ["15120", "15121"], "space:house-15120", rows),
        "space:the-inner-yard": stone_house_plan(_mansion_fixture(), ["11568"]),
        "space:beorns-hall": beorn_hall_plan(),
    }
    spaces |= home_plans(house_drawers.Baked(str(ROOT)), HOMES, rows)
    return {"schema": "house-kit-outer-1", "spaces": spaces}


def main() -> None:
    doc = build_outer_crowns()
    OUT_PATH.parent.mkdir(parents=True, exist_ok=True)
    OUT_PATH.write_text(json.dumps(doc, separators=(",", ":")), encoding="utf-8")
    total_pieces = sum(len(v["placements"]) for v in doc["spaces"].values())
    print(f"wrote {OUT_PATH}: {len(doc['spaces'])} outer house-kit buildings, {total_pieces} pieces")


if __name__ == "__main__":
    main()
