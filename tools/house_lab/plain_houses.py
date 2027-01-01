from __future__ import annotations

import argparse
import json
import math
import sys
from collections import Counter
from dataclasses import replace
from fractions import Fraction
from pathlib import Path
from typing import NamedTuple

ROOT = Path(__file__).resolve().parents[2]
if not __package__:
    sys.path.insert(0, str(ROOT))

from bake.room_rules.side_records import kit_house
from tools.house_lab import bree_crowns, burnt, door_iron, door_view, elven_fitted, plan, rough, rough_houses, ruins, shut_bays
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
DAUB, RUIN_TONE = "d2c3a2", "c9c1b0"
COTTAGE = "cottage"
FRAME_CLEAR = 0.02
DOOR_ANCHORS = ("portal", "gate_arch", "door", "gate")
PLINTH_DROP = 1.6
PLINTH_TOP = 0.3
PLINTH_PROUD = 0.08
PLINTH_TUCK = 0.3
JAMB = P.q("0.45")
BRACE_NEAR = 0.5
q = P.q


class Eaves(NamedTuple):
    """What the eaves of a house are cut back by, and how much higher its walls stand."""
    cut: float = 0.0
    lift: float = 0.0


AS_MADE = Eaves()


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
            if cell in design.blind or kind["windows"] == 0 or (kind["windows"] == 1 and face == "back" and face not in design.cells[cell]):
                continue
            out += [Opening(held.key, side, at, "window", window.length, f"win:{face}:{cell[0]}{cell[1]}:{i}") for i, at in enumerate(seats(free, window.length))]
    return tuple(out)


def lookouts(upper: tuple, rooms: dict) -> tuple[Opening, ...]:
    held = {r.key + "u": cell for cell, r in rooms.items()}
    window = P.FAMILY_PARTS[P.COUNTRY_FAMILY]["window_country"]
    return tuple(Opening(r.key, side, snapped((r.x0 + r.x1) / 2 if side in ("north", "south") else (r.z0 + r.z1) / 2), "window", window.length, f"win:{side}:{r.key}")
                 for r in upper for side in OUTWARD
                 if (held[r.key][0] + round(OUTWARD[side][0]), held[r.key][1] - round(OUTWARD[side][1])) not in rooms)


def kind_of(design: kit_house.Design) -> dict:
    """The design's type, with what that type says of its wall over it."""
    kind = kit_house.kinds()["types"][design.kind]
    return kind | kind.get(design.wall, {})


def form_of(design: kit_house.Design) -> str:
    return "ramshackle" if design.state == "ramshackle" else kind_of(design).get("form", "")


def reach_of(design: kit_house.Design) -> float:
    """How far the eaves of a design stand out from its walls."""
    form = form_of(design)
    return rough_houses.EAVES.get(form, 0.0) if form else float(P.COVERINGS[kind_of(design)["roof"][0]].eave_default)


def chimney_at_end(rooms, ridge: str) -> tuple[Fraction, Fraction]:
    end = max(rooms, key=lambda r: r.x1 if ridge == "x" else r.z1)
    along = (end.x1 if ridge == "x" else end.z1) - q("2.2")
    across = ((end.z0 + end.z1) if ridge == "x" else (end.x0 + end.x1)) / 2 - q("1.6")
    return (along, across) if ridge == "x" else (across, along)


def fixture_of(design: kit_house.Design, eaves: Eaves = AS_MADE) -> plan.Fixture:
    kind, dress = kind_of(design), kit_house.kinds()["walls"][design.wall]
    wide, deep = design.spread()
    body = tuple(q(str(v)) for v in (sorted(kind["body"], reverse=wide > deep) if wide != deep else kind["body"]))
    rooms = body_rooms(design, body)
    upper = tuple(replace(r, key=r.key + "u", storey=1) for r in rooms.values() if kind.get("storeys", 1) > 1)
    blind = {rooms[cell].key + "u" for cell in design.blind}
    size = (max(r.x1 for r in rooms.values()), max(r.z1 for r in rooms.values()))
    shared = tuple(Shared(rooms[cell].key, rooms[other].key, "open", source="one house")
                   for cell in rooms for other in ((cell[0] + 1, cell[1]), (cell[0], cell[1] + 1)) if other in rooms)
    ridge = design.ridge()
    covering, pitch, ends = kind["roof"] or ("shingle", 46.0, "gable")
    along = size[0] if ridge == "x" else size[1]
    chimney = (along - q("2.2"), size[1 if ridge == "x" else 0] / 2 - q("1.6"))
    spot = chimney if ridge == "x" else chimney[::-1]
    if not any(r.x0 <= spot[0] <= r.x1 and r.z0 <= spot[1] <= r.z1 for r in rooms.values()):
        spot = chimney_at_end(rooms.values(), ridge)
    bays = openings(design, kind, rooms)
    only = dress.get("elven", {}).get("window_side")
    if only:
        bays = tuple(bay for bay in bays if bay.kind != "window" or bay.side == only)
    return plan.Fixture(
        design.name, f"plain {design.kind}", (), (*rooms.values(), *upper), shared,
        (*bays, *lookouts(tuple(r for r in upper if r.key not in blind), rooms)), size, ridge,
        chimney=spot if kind["chimney"] or design.hearth else None,
        family=P.COUNTRY_FAMILY, roof_ends=ends, look=Look(pitch=pitch, covering=covering, eave=q(f"{reach_of(design) - eaves.cut:.2f}") if eaves.cut else None), tall=P.STOREY + q(f"{eaves.lift:.2f}"),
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


def leaf_rows(doc: dict, middle: tuple[float, float], role: str = "") -> list[dict]:
    out = []
    for door in (d for d in doc["doors"] if d["exterior"]):
        face = door["source"].split(":")[1]
        nx, nz = OUTWARD[WALL_OF[face]]
        panel = next(p for p in doc["placements"] if p["part"] == "door_leaf" and p["source"]["door"] == door["key"])
        ahead = float(P.COUNTRY_HOUSE.wall_depth) - LEAF_BACK
        put = lambda at, out=ahead, x=nx, z=nz: [round(at[0] - middle[0] + x * out, 4), round(at[1], 4), round(at[2] - middle[1] + z * out, 4)]
        out.append(bree_crowns._compact_placement(panel, 0.0, 0.0, False)
                   | ({"role": role} if role else {}) | {"key": f"leaf/{face}/{door['source'].split(':')[2]}", "face": face, "origin": put(panel["origin"]), "pivot": put(door["pivot"], ahead - panel["size"][2]),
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


def leaf_cell(leaf: dict) -> tuple[int, int]:
    x, z = leaf["key"].rsplit("/", 1)[1]
    return int(x), int(z)


def framed(design: kit_house.Design, doc: dict, fixture: plan.Fixture, middle: tuple[float, float], leaves: list[dict]) -> list[dict]:
    rows = [row for row in bree_crowns.outer_rows(doc, middle) if row["part"] != "plinth" and "/stoop-curb-" not in row["key"]]
    rows += foundation(design, fixture, middle)
    courses = {round(row["origin"][1] - row["size"][1] / 2, 3): row["size"][1] for row in rows if row["part"] == "storey_course"}
    for row in rows:
        between = courses.get(round(row["origin"][1] + row["size"][1] / 2, 3), 0.0) if row["part"] == "post_outside" else 0.0
        row["size"][1], row["origin"][1] = round(row["size"][1] + between, 4), round(row["origin"][1] + between / 2, 4)
        if row["part"] == "storey_course":
            row["size"][0] = round(row["size"][0] - 2 * FRAME_CLEAR, 4)
        row.pop("ground", None)
        if row["part"] == "base_course" and row["key"].split("/")[-2].startswith(("jamb-", "reveal-")):
            row["size"][0] = round(row["size"][0] - 2 * FRAME_CLEAR, 4)
    build = rough_houses.Build(design.name, rough_houses.body_of(fixture, middle, leaves, set()))
    build.ground()
    return rows + build.site.rows


def fallen_of(design: kit_house.Design, body: rough_houses.Body, fixture: plan.Fixture, middle: tuple[float, float]) -> tuple[tuple[int, float, float], ...]:
    axis = 1 if body.turned else 0
    ends = {(int(r.key[1]), int(r.key[2])): tuple(float(v) - middle[axis] for v in ((r.z0, r.z1) if body.turned else (r.x0, r.x1)))
            for r in fixture.rooms if r.storey == 0}
    first, last = min(low for low, _ in ends.values()), max(high for _, high in ends.values())
    out = []
    for cell, face in sorted(design.fallen):
        low, high = ends[cell]
        out.append((body.wall(kit_house.FACE_SIDES[face])[1], -rough_houses.BEYOND if low == first else low, rough_houses.BEYOND if high == last else high))
    return tuple(out)


def hand_built(design: kit_house.Design, kind: dict, fixture: plan.Fixture, middle: tuple[float, float], leaves: list[dict], eaves: Eaves) -> list[dict]:
    dress = kit_house.kinds()["walls"][design.wall]
    form = form_of(design)
    if not form:
        return []
    body = rough_houses.body_of(fixture, middle, leaves, {f"{face}/{x}{z}" for (x, z), face in design.gaps})
    infill, colour = dress["infill"], P.PAINTS.get(dress["paint"], "")
    if form == "ramshackle":
        wall = design.wall if design.wall in ("sod", "plank") else "daub"
        return rough_houses.ramshackle(design.name, body, wall, rough.SOD if wall == "sod" else colour, infill,
                                       {"sod": "sod", "plank": "boards"}.get(wall, "thatch"), kind["chimney"], *eaves)
    if form == "ruin" and design.wall == "plank":
        return burnt.house(design.name, body)
    if form == "ruin":
        return ruins.ruin(design.name, body, infill, RUIN_TONE, design.state == "roofed", design.state == COTTAGE, fallen_of(design, body, fixture, middle))
    if form == "hall":
        return rough_houses.hall(design.name, body, design.wall, colour or DAUB, infill, design.kind == "hall", *eaves)
    if form == "roundhouse":
        return rough_houses.roundhouse(design.name, body, colour or DAUB, infill, *eaves)
    spans = []
    for held in fixture.rooms:
        if (int(held.key[1]), int(held.key[2])) in design.airy:
            ends = (held.z0, held.z1) if body.turned else (held.x0, held.x1)
            spans.append(tuple(float(v) - middle[1 if body.turned else 0] for v in ends))
    return rough_houses.shed(design.name, body, spans, float(fixture.look.pitch), *eaves)


def on_front(key: str) -> bool:
    head = key.partition("/")[0]
    return head == WALL_OF["front"] or head.startswith(WALL_OF["front"] + "-")


def bay_anchors(rows: list[dict], leaves: list[dict]) -> list[dict]:
    fronts = [leaf for leaf in leaves if leaf["face"] == "front"]
    made = []
    for home in sorted({shut_bays.home_of(p) for p in rows if on_front(p["key"]) and p["part"] in DOOR_ANCHORS}):
        here = [p for p in rows if shut_bays.home_of(p) == home]
        fields = [p for p in here if p["key"].rpartition("/")[2] in shut_bays.FIELDS]
        if fields and fronts and not any(p["shape"] == "anchor" for p in here):
            ends = [p["origin"][0] + side * p["size"][0] / 2 for p in fields for side in (-1, 1)]
            made.append({"key": home + "/anchor", "part": "gate", "shape": "anchor", "layer": "walls", "yaw": fields[0]["yaw"],
                         "origin": [round((min(ends) + max(ends)) / 2, 4), 0.0, fields[0]["origin"][2]], "size": [round(max(ends) - min(ends), 4), 0.0, 0.0]})
    return made


def shape_of(row: dict) -> str:
    return json.dumps([row["origin"], row.get("points")])


def ground_across(name: str, fixture: plan.Fixture, middle: tuple[float, float], leaves: list[dict], rows: list[dict]) -> tuple[list[str], list[dict]]:
    body = rough_houses.body_of(fixture, middle, leaves, set())
    body.holes[WALL_OF["front"]] = [hole for hole in body.holes[WALL_OF["front"]] if not hole.door]
    build = rough_houses.Build(name, body)
    build.ground()
    stood = [row for row in rows if row["part"] == "bank"]
    stands = [row for row in build.site.rows if row["part"] == "bank"]
    before, after = {shape_of(row) for row in stood}, {shape_of(row) for row in stands}
    notches = [row for row in rows if row["part"] == "plinth" and row["key"].split("/")[2:3] == [WALL_OF["front"]]
               and row["origin"][1] + row["size"][1] / 2 < PLINTH_TOP / 2]
    level = [row | {"origin": [row["origin"][0], round((PLINTH_TOP - PLINTH_DROP) / 2, 4), row["origin"][2]],
                    "size": [row["size"][0], round(PLINTH_TOP + PLINTH_DROP, 4), row["size"][2]]} for row in notches]
    drops = [row["key"] for row in notches] + [row["key"] for row in stood if shape_of(row) not in after]
    return drops, level + [row for row in stands if shape_of(row) not in before]


def outside_rows(design: kit_house.Design, fixture: plan.Fixture, doc: dict, middle: tuple[float, float], leaves: list[dict], eaves: Eaves) -> list[dict]:
    kind = kind_of(design)
    rows = hand_built(design, kind, fixture, middle, leaves, eaves) or framed(design, doc, fixture, middle, leaves)
    elven = kit_house.kinds()["walls"][design.wall].get("elven")
    return elven_fitted.dress(design.name, fixture.size, elven, rows) if elven else rows


def planned(design: kit_house.Design, fixture: plan.Fixture) -> dict:
    doc = plan.build(fixture, 0)
    if doc["diagnostics"]:
        raise ValueError(f"{design.name}: {doc['diagnostics']}")
    doc["placements"] = [dict(p, part=p["part"].replace("_country", "")) for p in doc["placements"]]
    return doc


def front_frame(rows: list[dict]) -> list[dict]:
    return [row for row in rows if on_front(row["key"]) and row["key"].split("/")[1].startswith("frame-")]


def standing(row: dict) -> str:
    return json.dumps([row["part"], row["origin"], row.get("size"), row.get("yaw"), row.get("roll")])


def braced_near(row: dict, stood: list[dict]) -> bool:
    return any(held["part"] == "brace" and abs(held["origin"][0] - row["origin"][0]) < BRACE_NEAR for held in stood)


def at_the_rail(row: dict, stood: list[dict]) -> dict:
    heights = [held["origin"][1] for held in stood if "/rail-" in held["key"]]
    if "/rail-" not in row["key"] or not heights:
        return row
    return row | {"origin": [row["origin"][0], min(heights, key=lambda y: abs(y - row["origin"][1])), row["origin"][2]]}


def frame_across(design: kit_house.Design, fixture: plan.Fixture, middle: tuple[float, float], leaves: list[dict], rows: list[dict], eaves: Eaves) -> tuple[list[str], list[dict]]:
    stood = front_frame(rows)
    if not stood:
        return [], []
    walled = replace(fixture, openings=tuple(o for o in fixture.openings if (o.side, o.kind) != (WALL_OF["front"], "door")))
    stands = front_frame(outside_rows(design, walled, planned(design, walled), middle, leaves, eaves))
    before = {standing(row) for row in stood}
    stands = [at_the_rail(row, stood) for row in stands if standing(row) in before or row["part"] != "brace" or braced_near(row, stood)]
    after = {standing(row) for row in stands}
    return [row["key"] for row in stood if standing(row) not in after], [row for row in stands if standing(row) not in before]


def shut_front(rows: list[dict], leaves: list[dict], changes: dict[str, tuple[list[str], list[dict]]]) -> list[dict]:
    held = rows + bay_anchors(rows, leaves)
    homes = sorted({shut_bays.home_of(p) for p in held if p["shape"] == "anchor" and p["part"] in DOOR_ANCHORS and on_front(p["key"])})
    drops = [leaf["key"] for leaf in leaves if leaf["face"] == "front"] + [key for gone, _ in changes.values() for key in gone]
    made = []
    for home in homes:
        for piece in shut_bays.twin(home, ["front"], held):
            if piece.pop("way", None):
                piece |= {"face": "front", "drops": drops}
            made.append(piece)
    if made:
        made += [row | {"key": f"{homes[0]}/shut/{word}/{n}"} for word, (_, added) in changes.items() for n, row in enumerate(added)]
    return made


class Shell(NamedTuple):
    fixture: plan.Fixture
    doc: dict
    leaves: list[dict]
    rows: list[dict]


def built_from(design: kit_house.Design, middle: tuple[float, float], eaves: Eaves) -> Shell:
    fixture = fixture_of(design, AS_MADE if form_of(design) else eaves)
    doc = planned(design, fixture)
    leaves = leaf_rows(doc, middle, "ruined" if design.state == COTTAGE else "")
    return Shell(fixture, doc, leaves, outside_rows(design, fixture, doc, middle, leaves, eaves))


def doorways(rows: list[dict], leaves: list[dict]) -> list[door_view.Doorway]:
    """Every way into the house with the frame round it, whether a leaf hangs there or not."""
    found = []
    for leaf in leaves:
        side = WALL_OF[leaf["face"]]
        along = 0 if side in ("north", "south") else 2
        wide, high, thick = leaf["size"]
        face = leaf["origin"][2 - along] + sum(OUTWARD[side]) * (LEAF_BACK + thick / 2)
        found.append(door_view.cased(rows, side, leaf["origin"][along], wide, high, face))
    return found


def ground_bounds(rows: list[dict]) -> list[tuple[float, float]]:
    held = [at for row in rows if row["shape"] != "anchor" and row["part"] not in OVERHANG for at in corners_of(row)]
    return [(min(at[k] for at in held), max(at[k] for at in held)) for k in range(3)]


def built(name: str) -> dict:
    design = kit_house.Design.read(name)
    kind = kind_of(design)
    middle = tuple(float(v) / 2 for v in fixture_of(design).size)
    plot = built_from(design, middle, AS_MADE)
    shell, *settled = door_view.cleared(lambda cut, lift: built_from(design, middle, Eaves(cut, lift)), lambda made: door_view.lacking(made.rows, doorways(made.rows, made.leaves)), reach_of(design))
    fixture, doc, leaves, rows = shell
    eaves = Eaves(*settled)
    changes = {"ground": ground_across(name, fixture, middle, leaves, rows), "frame": frame_across(design, fixture, middle, leaves, rows, eaves)}
    style = door_iron.style_of(design.wall, design.state == "ramshackle")
    leaves = [door_iron.mounted(leaf, style, kicked=leaf["face"] != "front") for leaf in leaves if (leaf_cell(leaf), leaf["face"]) not in design.gaps]
    solid = [row for row in rows + leaves if row["shape"] != "anchor"]
    bounds = ground_bounds([*plot.rows, *leaves])
    crest = max(at[1] for row in solid for at in corners_of(row))
    rows += leaves
    yard = (kit_house.kinds()["yard"], 0.0, kit_house.kinds()["yard"])
    low = [round(bounds[k][0] - yard[k], 3) if yard[k] else 0.0 for k in range(3)]
    size = [round((bounds[k][1] if yard[k] else crest) + yard[k] - low[k], 3) for k in range(3)]
    if "plot" in kind:
        for axis, side in zip((0, 2), kind["plot"], strict=True):
            if low[axis] + yard[axis] < -side / 2 or low[axis] + size[axis] - yard[axis] > side / 2:
                raise ValueError(f"{name}: its walls do not fit its plot")
            low[axis], size[axis] = -side / 2, side
    openings_by = {}
    for leaf in leaf_rows(doc, middle):
        found = openings_by.setdefault(leaf["face"], {"leaves": [], "opening": {"width": leaf["size"][0], "height": leaf["size"][1], "depth": leaf["size"][2], "sill": 0.0, "shape": "square"}})
        if (leaf_cell(leaf), leaf["face"]) not in design.gaps:
            found["leaves"].append(leaf["key"])
    shut = shut_front(rows, leaves, changes)
    return {**({"shut": shut} if shut else {}), "schema": "plain-house-1", "key": name, "family": P.COUNTRY_FAMILY, "old": design.old, "leaf_kind": "plank", "low": low, "size": size,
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
