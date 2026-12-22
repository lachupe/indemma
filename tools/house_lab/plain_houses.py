from __future__ import annotations

import argparse
import json
import math
import random
import sys
from collections import Counter
from dataclasses import replace
from fractions import Fraction
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
if not __package__:
    sys.path.insert(0, str(ROOT))

from bake.room_rules.side_records import kit_house
from tools.house_lab import bree_crowns, plan, rough, rough_houses
from tools.house_lab import parts as P
from tools.house_lab.plan import Face, Look, Opening, Shared, room

OUT = ROOT / "data" / "house_kit" / "plain"
WALL_OF = {"front": "south", "back": "north", "right": "east", "left": "west"}
OUTWARD = {"south": (0.0, 1.0), "north": (0.0, -1.0), "east": (1.0, 0.0), "west": (-1.0, 0.0)}
GRID = Fraction(1, 5)
WINDOW_GAP = P.q("0.6")
WINDOW_EVERY = P.q("4.2")
LEAF_BACK = 0.3
OVERHANG = ("plinth", "bank", "tuft", "log", "rubble", "chimney")
FRAME_CLEAR = 0.02
PLINTH_DROP = 1.6
PLINTH_TOP = 0.3
PLINTH_PROUD = 0.08
PLINTH_TUCK = 0.3
JAMB = P.q("0.45")
BROKEN_STEP = 0.5
BROKEN_COURSE = 0.28
BROKEN_LOW, BROKEN_HIGH = 0.5, 4.2
RUBBLE, BEAMS = 34, 3
JAMB_KEEP, JAMB_HIGH = 0.9, 3.4
q = P.q


def snapped(value: Fraction) -> Fraction:
    return Fraction(round(value / GRID)) * GRID


def body_rooms(design: kit_house.Design, body: tuple[Fraction, Fraction]) -> dict[tuple[int, int], plan.Room]:
    _, deep = design.spread()
    inset = [(P.CELL - side) / 2 for side in body]
    out = {}
    for cx, cz in design.cells:
        lines = []
        for at, held, step in ((cx, inset[0], (1, 0)), (deep - 1 - cz, inset[1], (0, -1))):
            before = (cx - step[0], cz - step[1]) in design.cells
            after = (cx + step[0], cz + step[1]) in design.cells
            lines.append((at * P.CELL + (0 if before else held), (at + 1) * P.CELL - (0 if after else held)))
        (x0, x1), (z0, z1) = lines
        out[(cx, cz)] = room(f"r{cx}{cz}", x0 - inset[0], z0 - inset[1], x1 - inset[0], z1 - inset[1])
    return out


def door_word(kind: dict) -> P.Part:
    return P.FAMILY_PARTS[P.COUNTRY_FAMILY][kind["door"] + "_country"]


def seats(free: list[tuple[Fraction, Fraction]], length: Fraction) -> list[Fraction]:
    out = []
    for a, b in free:
        a, b = a + WINDOW_GAP, b - WINDOW_GAP
        count = min(int((b - a) / length), max(1, int((b - a) / WINDOW_EVERY)))
        out += [snapped(a + (b - a) * (2 * i + 1) / (2 * count)) for i in range(count)]
    return out


def openings(design: kit_house.Design, kind: dict, rooms: dict) -> tuple[Opening, ...]:
    door, window = door_word(kind), P.FAMILY_PARTS[P.COUNTRY_FAMILY]["window_country"]
    corner = P.COUNTRY_HOUSE.corner
    out = []
    for cell, held in rooms.items():
        for face, side in WALL_OF.items():
            step = {"front": (0, -1), "back": (0, 1), "right": (1, 0), "left": (-1, 0)}[face]
            if (cell[0] + step[0], cell[1] + step[1]) in rooms:
                continue
            lo, hi = (held.x0, held.x1) if side in ("north", "south") else (held.z0, held.z1)
            free = [(lo + corner, hi - corner)]
            if face in design.cells[cell]:
                at = snapped((lo + hi) / 2)
                out.append(Opening(held.key, side, at, "door", door.length, f"way:{face}:{cell[0]}{cell[1]}"))
                free = [(lo + corner, at - door.length / 2), (at + door.length / 2, hi - corner)]
            if kind["windows"] == 0 or (kind["windows"] == 1 and face == "back" and face not in design.cells[cell]):
                continue
            out += [Opening(held.key, side, at, "window", window.length, f"win:{face}:{cell[0]}{cell[1]}:{i}") for i, at in enumerate(seats(free, window.length))]
    return tuple(out)


def lookouts(upper: tuple) -> tuple[Opening, ...]:
    window = P.FAMILY_PARTS[P.COUNTRY_FAMILY]["window_country"]
    return tuple(Opening(r.key, side, snapped((r.x0 + r.x1) / 2 if side in ("north", "south") else (r.z0 + r.z1) / 2), "window", window.length, f"win:{side}:{r.key}")
                 for r in upper for side in OUTWARD)


def fixture_of(design: kit_house.Design) -> plan.Fixture:
    kind, dress = kit_house.kinds()["types"][design.kind], kit_house.kinds()["walls"][design.wall]
    wide, deep = design.spread()
    body = tuple(q(str(v)) for v in (sorted(kind["body"], reverse=wide > deep) if wide != deep else kind["body"]))
    rooms = body_rooms(design, body)
    upper = tuple(replace(r, key=r.key + "u", storey=1) for r in rooms.values() if kind.get("storeys", 1) > 1)
    size = (max(r.x1 for r in rooms.values()), max(r.z1 for r in rooms.values()))
    shared = tuple(Shared(rooms[cell].key, rooms[other].key, "open", source="one house")
                   for cell in rooms for other in ((cell[0] + 1, cell[1]), (cell[0], cell[1] + 1)) if other in rooms)
    ridge = {"across": "x", "deep": "z"}[kind["ridge"]] if wide == deep else ("x" if wide > deep else "z")
    covering, pitch, ends = kind["roof"] or ("shingle", 46.0, "gable")
    along = size[0] if ridge == "x" else size[1]
    chimney = (along - q("2.2"), size[1 if ridge == "x" else 0] / 2 - q("1.6"))
    return plan.Fixture(
        design.name, f"plain {design.kind}", (), (*rooms.values(), *upper), shared, (*openings(design, kind, rooms), *lookouts(upper)), size, ridge,
        chimney=(chimney if ridge == "x" else chimney[::-1]) if kind["chimney"] else None,
        family=P.COUNTRY_FAMILY, roof_ends=ends, look=Look(pitch=pitch, covering=covering),
        face=Face(pattern="" if dress["infill"] == "stone" else kind["pattern"], infill=dress["infill"], paint=dress["paint"],
                  windows=kind["shutters"], accent=kind["accent"]),
        stone_to=q(str(dress.get("stone_to", 0))), old=design.old, furnished=False)


def foundation(design: kit_house.Design, fixture: plan.Fixture, middle: tuple[float, float]) -> list[dict]:
    deep = float(P.COUNTRY_HOUSE.wall_depth) + 2 * PLINTH_PROUD
    out = []
    for held in (r for r in fixture.rooms if r.storey == 0):
        for side, (nx, nz) in OUTWARD.items():
            if joined(fixture, held, side):
                continue
            along = side in ("north", "south")
            lo, hi = (held.x0, held.x1) if along else (held.z0, held.z1)
            line = {"north": held.z0, "south": held.z1, "west": held.x0, "east": held.x1}[side]
            doors = sorted((o.at - o.span / 2 + JAMB, o.at + o.span / 2 - JAMB) for o in fixture.openings if (o.room, o.side, o.kind) == (held.key, side, "door"))
            ends = [Fraction(0) if joined(fixture, held, end) else q(str(PLINTH_PROUD if along else -PLINTH_TUCK)) for end in (("west", "east") if along else ("north", "south"))]
            cuts = [(lo - ends[0], PLINTH_TOP)] + [cut for a, b in doors for cut in ((a, 0.0), (b, PLINTH_TOP))]
            for i, (a, top) in enumerate(cuts):
                b = cuts[i + 1][0] if i + 1 < len(cuts) else hi + ends[1]
                t, d = float(a + b) / 2, float(line) + (nx + nz) * (PLINTH_PROUD - deep / 2)
                out.append({"key": f"foot/{held.key}/{side}/{i}", "part": "plinth", "shape": "box", "role": "exterior", "layer": "wall",
                            "origin": [round((t if along else d) - middle[0], 4), round((top - PLINTH_DROP) / 2, 4), round((d if along else t) - middle[1], 4)],
                            "size": [round(float(b - a), 4), round(top + PLINTH_DROP, 4), round(deep, 4)], "yaw": 0.0 if along else 90.0, "pitch": 0.0, "material": "rubble"})
    return out


def joined(fixture: plan.Fixture, held: plan.Room, side: str) -> bool:
    partners = {s.b if s.a == held.key else s.a for s in fixture.shared if held.key in (s.a, s.b)}
    return any({"north": other.z1 == held.z0, "south": other.z0 == held.z1, "west": other.x1 == held.x0, "east": other.x0 == held.x1}[side]
               for other in fixture.rooms if other.key in partners)


def broken(rows: list[dict], doors: list[dict], seed: str) -> list[dict]:
    rng = random.Random(seed)
    swells = [(rng.uniform(0.25, 0.6), rng.uniform(0.25, 0.6), rng.uniform(0, math.tau)) for _ in range(3)]
    walls = [row for row in rows if row["shape"] == "box" and row["layer"] in ("wall", "walls") and row["role"] != "detail"]

    def crest(x: float, z: float) -> float:
        high = 2.3 + sum(0.75 * math.sin(a * x + b * z + c) for a, b, c in swells)
        if any(math.dist((x, z), (door["origin"][0], door["origin"][2])) < JAMB_KEEP + door["size"][0] / 2 for door in doors):
            high = max(high, JAMB_HIGH)
        return min(BROKEN_HIGH, max(BROKEN_LOW, high))

    out = []
    for row in walls:
        turn = math.radians(row["yaw"])
        ux, uz = math.cos(turn), -math.sin(turn)
        length, high, deep = row["size"]
        foot = row["part"] == "plinth"
        count = 1 if foot else max(1, round(length / BROKEN_STEP))
        for i in range(count):
            t = ((i + 0.5) / count - 0.5) * length
            x, z = row["origin"][0] + ux * t, row["origin"][2] + uz * t
            low = row["origin"][1] - high / 2
            ragged = random.Random(f"{seed}/{round(x * 2)}/{round(z * 2)}").uniform(-0.3, 0.25)
            top = min(row["origin"][1] + high / 2, PLINTH_TOP if foot else round((crest(x, z) + ragged) / BROKEN_COURSE) * BROKEN_COURSE)
            if top - low < 0.12:
                continue
            out.append(dict(row, key=f"{row['key']}/{i}", part="plinth" if foot else "wall", material=row["material"] if foot else "stone",
                            origin=[round(x, 4), round((low + top) / 2, 4), round(z, 4)], size=[round(length / count, 4), round(top - low, 4), deep]))
    spots = [row for row in out if row["part"] == "wall" and row["origin"][1] < 1.2]
    for i in range(RUBBLE):
        near = rng.choice(spots)
        edge = [rng.uniform(0.3, 0.9), rng.uniform(0.25, 0.5), rng.uniform(0.3, 0.7)]
        out_by = rng.choice((rng.uniform(0.7, 0.86), rng.uniform(1.08, 1.16)))
        x, z = (near["origin"][k] * out_by + rng.uniform(-0.3, 0.3) for k in (0, 2))
        if any(abs((x - d["origin"][0]) * math.cos(math.radians(d["yaw"])) - (z - d["origin"][2]) * math.sin(math.radians(d["yaw"]))) < 1.5 for d in doors):
            continue
        out.append(loose(f"rubble/{i}", (x, edge[1] * 0.3, z), edge, rng.uniform(0, 180), rng.uniform(-20, 20), "stone"))
    for i in range(BEAMS):
        x, z, turn = rng.uniform(-2.6, 2.6), rng.uniform(-2.2, 2.2), rng.uniform(0, 180)
        out.append(loose(f"beam/{i}", (x, 0.35 + 0.3 * i, z), (0.24, 0.24, rng.uniform(3.0, 4.6)), turn, rng.uniform(4, 12), "timber"))
    return out


def loose(key: str, at: tuple, size: tuple | list, yaw: float, pitch: float, material: str) -> dict:
    return {"key": key, "part": "wall", "shape": "box", "role": "detail", "layer": "wall", "origin": [round(v, 4) for v in at],
            "size": [round(v, 4) for v in size], "yaw": round(yaw, 1), "pitch": round(pitch, 1), "material": material}


def leaf_rows(doc: dict, middle: tuple[float, float]) -> list[dict]:
    out = []
    for door in (d for d in doc["doors"] if d["exterior"]):
        face = door["source"].split(":")[1]
        nx, nz = OUTWARD[WALL_OF[face]]
        panel = next(p for p in doc["placements"] if p["part"] == "door_leaf" and p["source"]["door"] == door["key"])
        ahead = float(P.COUNTRY_HOUSE.wall_depth) - LEAF_BACK
        put = lambda at, out=ahead, x=nx, z=nz: [round(at[0] - middle[0] + x * out, 4), round(at[1], 4), round(at[2] - middle[1] + z * out, 4)]
        out.append(bree_crowns._compact_placement(panel, 0.0, 0.0, False)
                   | {"key": f"leaf/{face}/{door['source'].split(':')[2]}", "face": face, "origin": put(panel["origin"]), "pivot": put(door["pivot"], ahead - panel["size"][2]),
                      "axis": door["axis"], "material": "oak", "colour": "6b5138"})
    return out


def corners_of(row: dict) -> list[tuple[float, float, float]]:
    if row["shape"] == "hull":
        return [tuple(a + b for a, b in zip(row["origin"], p, strict=False)) for p in row["points"]]
    p, y, r = (math.radians(row.get(k, 0.0)) for k in ("pitch", "yaw", "roll"))
    out = []
    for sx in (-0.5, 0.5):
        for sy in (-0.5, 0.5):
            for sz in (-0.5, 0.5):
                a, b, c = (s * v for s, v in zip((sx, sy, sz), row["size"], strict=False))
                a, b = a * math.cos(r) - b * math.sin(r), a * math.sin(r) + b * math.cos(r)
                b, c = b * math.cos(p) - c * math.sin(p), b * math.sin(p) + c * math.cos(p)
                a, c = a * math.cos(y) + c * math.sin(y), -a * math.sin(y) + c * math.cos(y)
                out.append((row["origin"][0] + a, row["origin"][1] + b, row["origin"][2] + c))
    return out


def framed(design: kit_house.Design, doc: dict, fixture: plan.Fixture, middle: tuple[float, float], leaves: list[dict]) -> list[dict]:
    rows = [row for row in bree_crowns.outer_rows(doc, middle) if row["part"] != "plinth" and "/stoop-curb-" not in row["key"]]
    rows += foundation(design, fixture, middle)
    for row in rows:
        row.pop("ground", None)
        if row["part"] == "base_course" and row["key"].split("/")[-2].startswith(("jamb-", "reveal-")):
            row["size"][0] = round(row["size"][0] - 2 * FRAME_CLEAR, 4)
    build = rough_houses.Build(design.name, rough_houses.body_of(fixture, middle, leaves, set()))
    build.ground()
    if not kit_house.kinds()["types"][design.kind]["roof"]:
        rows = broken(rows, leaves, design.name)
    return rows + build.site.rows


def ramshackle(design: kit_house.Design, kind: dict, fixture: plan.Fixture, middle: tuple[float, float], leaves: list[dict]) -> list[dict]:
    dress = kit_house.kinds()["walls"][design.wall]
    body = rough_houses.body_of(fixture, middle, leaves, set())
    infill, colour = dress["infill"], P.PAINTS.get(dress["paint"], "")
    wall = design.wall if design.wall in ("sod", "plank") else "daub"
    return rough_houses.ramshackle(design.name, body, wall, rough.SOD if wall == "sod" else colour, infill,
                                   {"sod": "sod", "plank": "boards"}.get(wall, "thatch"), kind["chimney"])


def built(name: str) -> dict:
    design = kit_house.Design.read(name)
    kind = kit_house.kinds()["types"][design.kind]
    fixture = fixture_of(design)
    middle = tuple(float(v) / 2 for v in fixture.size)
    doc = plan.build(fixture, 0)
    if doc["diagnostics"]:
        raise ValueError(f"{name}: {doc['diagnostics']}")
    doc["placements"] = [dict(p, part=p["part"].replace("_country", "")) for p in doc["placements"]]
    leaves = leaf_rows(doc, middle)
    rows = ramshackle(design, kind, fixture, middle, leaves) if design.state == "ramshackle" else framed(design, doc, fixture, middle, leaves)
    solid = [row for row in rows + leaves if row["shape"] != "anchor"]
    held = [at for row in solid if row["part"] not in OVERHANG for at in corners_of(row)]
    crest = max(at[1] for row in solid for at in corners_of(row))
    rows += leaves
    yard = (kit_house.kinds()["yard"], 0.0, kit_house.kinds()["yard"])
    low = [round(min(at[k] for at in held) - yard[k], 3) if yard[k] else 0.0 for k in range(3)]
    size = [round((max(at[k] for at in held) if yard[k] else crest) + yard[k] - low[k], 3) for k in range(3)]
    openings_by = {}
    for leaf in leaves:
        found = openings_by.setdefault(leaf["face"], {"leaves": [], "opening": {"width": leaf["size"][0], "height": leaf["size"][1], "depth": leaf["size"][2], "sill": 0.0, "shape": "square"}})
        found["leaves"].append(leaf["key"])
    return {"schema": "plain-house-1", "key": name, "family": P.COUNTRY_FAMILY, "old": design.old, "leaf_kind": "plank", "low": low, "size": size,
            "doorways": sorted({face for faces in design.cells.values() for face in faces}), "faces": openings_by, "placements": rows}


def main() -> None:
    ask = argparse.ArgumentParser()
    ask.add_argument("names", nargs="*", help="designs to build; none: every design that stands in the folder")
    ask.add_argument("--check", action="store_true", help="exit 1 where a stored design is not what its name builds")
    given = ask.parse_args()
    names = given.names or sorted(p.stem for p in OUT.glob("*.json"))
    OUT.mkdir(parents=True, exist_ok=True)
    stale = []
    for name in names:
        text = json.dumps(built(name), separators=(",", ":")) + "\n"
        path = OUT / f"{name}.json"
        if given.check:
            stale += [name] if path.read_text(encoding="utf-8") != text else []
            continue
        path.write_text(text, encoding="utf-8")
        doc = json.loads(text)
        print(f"{name}: {doc['size']} {len(text) // 1024} KB {dict(Counter(r['part'] for r in doc['placements']).most_common(6))}")
    if stale:
        sys.exit("not what their names build: " + ", ".join(stale))


if __name__ == "__main__":
    main()
