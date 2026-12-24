from __future__ import annotations

import json
import sys
from fractions import Fraction
from dataclasses import replace
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
if not __package__:
    sys.path.insert(0, str(ROOT))

from bake.room_rules.side_records import kit_house
from bake.ways import way_records

from tools.house_lab import parts as P
from tools.house_lab import plain_houses, plan
from tools.house_lab.plan import Face, Look, Opening, Shared, room

OUT_PATH = ROOT / "data" / "house_kit" / "outer_crowns.json"
EDGES_PATH = ROOT / "data" / "world" / "edges.json.gz"
HOUSE_TYPES = json.loads((ROOT / "data" / "house_kit" / "house_types.json").read_text(encoding="utf-8"))

CROWN_PARTS = frozenset((
    "chimney", "chimney_cap", "chimney_pot", "gable_beam", "gable_post",
    "bargeboard", "dormer_wall", "dormer_roof", "thatch_eave",
))
EXTERIOR_ROLES = frozenset(("exterior", "frame", "detail", "solid", "cutaway", "anchor"))
PLINTH_TOP = 0.25
PLINTH_DEPTH = 5.60
PLAIN_SPACES = ("space:house-11404", "space:inside-the-hut", "space:house-1152")
FACE_OF = {side: face for face, side in plain_houses.WALL_OF.items()}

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


def plain_kind(kind: str, area: float, names: list[str]) -> str:
    table = kit_house.kinds()["outer"]
    for word, built in table["named"].items():
        if any(kit_house.says(name.lower(), HOUSE_TYPES["types"][word]) for name in names):
            return built
    larger = table["larger"].get(kind)
    return larger["kind"] if larger and area >= larger["from"] else table["kinds"][kind]


def plain_portal_plan(kind: str, wall: str, state: str, footprint: tuple[float, float], space: str, members: list[str], rows: dict) -> dict:
    key, face, row, size = _entry_of(space, members, rows)
    side = face["dir"]
    across, deep = footprint
    plan_size = (across, deep) if side in ("north", "south") else (deep, across)
    body = tuple(plain_houses.snapped(Fraction(min(v, float(P.CELL))).limit_denominator(100)) for v in plan_size)
    cells = {(0, 0): (FACE_OF[side],)}
    design = kit_house.Design(kind, wall, state, cells, frozenset(), frozenset())
    along_x = side in ("north", "south")
    ridge = ("x" if along_x else "z") if kit_house.kinds()["types"][kind]["ridge"] == "across" else ("z" if along_x else "x")
    aperture = P.Opening(q(size[0]), q(0), q(size[1]))
    fixture = plain_houses.fixture_of(design, body, aperture, ridge)
    doc = plain_houses.built_of(design, fixture)
    middle = tuple(float(v) / 2 for v in fixture.size)
    door, = [d for d in plan.build(fixture, 0)["doors"] if d["exterior"]]
    foot = [round(door["foot"][0] - middle[0], 4), door["foot"][1], round(door["foot"][2] - middle[1], 4)]
    return {
        "key": doc["key"],
        "family": fixture.family,
        "old": doc["old"],
        "rooms": members,
        "door_foot": foot,
        "placements": doc["placements"],
        "way": key,
        "door_side": side,
        "leaf_kind": row["leaf"]["kind"],
    }


def plain_candidates(world, spaces: tuple[str, ...]) -> list[dict]:
    import house_census

    found = []
    for space in spaces:
        record = world.spaces[space]
        members = [str(room) for room in record.get("claimed") or record["members"]]
        texts = [world.rooms[room]["text"].partition(" . ") for room in members]
        kind = house_census.kind_of([name for name, _, _ in texts], [])
        kind = kind if kind != "other" else house_census.kind_of([], [text for _, _, text in texts])
        if record.get("display") != "portal" or record.get("icon") not in ("house", "hut") or kind not in kit_house.kinds()["outer"]["kinds"]:
            raise ValueError(f"{space}: not a house the kit builds outside ({record.get('display')}, {record.get('icon')}, {kind})")
        size = record["front_fit"]["size"]
        turned = round(record["front_fit"]["facing"] / 90.0) % 2 == 1
        footprint = tuple(float(v) * float(P.CELL) for v in ((size[1], size[0]) if turned else size))
        names = [name for name, _, _ in texts]
        built = plain_kind(kind, footprint[0] * footprint[1], names)
        read = {room: (world.rooms[room]["look"].get("materials") or {}) for room in members}
        said = " ".join(text for _, _, text in texts)
        wall = kit_house.wall_named(built, said, [r.get("walls") for r in read.values()], "")
        state = kit_house.state_named(built, {room: r.get("state") for room, r in read.items()},
                                      {room: kit_house.old_named(name) for room, (name, _, _) in zip(members, texts, strict=True)},
                                      {room: kit_house.falling_named(name, text) for room, (name, _, text) in zip(members, texts, strict=True)})
        found.append({"space": space, "members": members, "kind": built, "wall": wall, "state": state, "footprint": footprint})
    return found


def build_outer_crowns() -> dict:
    sys.path.insert(0, str(ROOT / "tools"))
    import house_drawers

    rows = way_records.read_sides(way_records.path_in(EDGES_PATH.parent))
    spaces = {
        "space:house-15120": portal_plan(_khuzur_fixture(), ["15120", "15121"], "space:house-15120", rows),
    }
    for held in plain_candidates(house_drawers.Baked(str(ROOT)), PLAIN_SPACES):
        spaces[held["space"]] = plain_portal_plan(held["kind"], held["wall"], held["state"], held["footprint"], held["space"], held["members"], rows)
    return {"schema": "house-kit-outer-1", "spaces": spaces}


def main() -> None:
    doc = build_outer_crowns()
    OUT_PATH.parent.mkdir(parents=True, exist_ok=True)
    OUT_PATH.write_text(json.dumps(doc, separators=(",", ":")), encoding="utf-8")
    total_pieces = sum(len(v["placements"]) for v in doc["spaces"].values())
    print(f"wrote {OUT_PATH}: {len(doc['spaces'])} outer house-kit buildings, {total_pieces} pieces")


if __name__ == "__main__":
    main()
