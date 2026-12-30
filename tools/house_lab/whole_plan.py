from __future__ import annotations

import functools
import json
import math
from fractions import Fraction
from pathlib import Path
from typing import NamedTuple

from tools.house_lab import bree_crowns, broken_roof, homes, plan
from tools.house_lab import parts as P

ROOT = Path(__file__).resolve().parents[2]
FORMS = ROOT / "data" / "house_kit" / "whole_forms.json"
SCHEMA = "whole-house-1"
CELL = float(P.CELL)
STANDS_OUT = 0.46
WALL, SKIN, PARTY_BACK = 1.0, 0.3, 0.2
SIDES = {"north": ("z", -1.0, 180.0), "south": ("z", 1.0, 0.0), "east": ("x", 1.0, 90.0), "west": ("x", -1.0, 270.0)}
ROOM = "0.0"
STACK_IN = 1.1
HEARTH_IN = 1.3
FOOT_DEEP = 1.5
PLINTH_TOP = 0.25
SILL_TOP = 0.03
DOOR_SPANS = (2.4, 4.0)
NARROW, JAMBS = 1.7, 0.6
POST_WIDE = float(P.COUNTRY_HOUSE.corner)
WINDOW_SPAN, APART = 2, 0.32
INSIDE_WINDOW = (1.2, 1.2, 2.45)
OUTSIDE_WINDOW = (0.9, 1.05, 1.9)
LOG_HIGH, LOG_THICK = 0.5, 0.46
YARD, YARD_TOP = 0.08, 0.05
TIMBER, IRON = "timber", "rust_iron"
FRONTS = {"along the door": lambda side: "x" if side in ("north", "south") else "z", "through the door": lambda side: "z" if side in ("north", "south") else "x"}


class NoPlan(ValueError):
    pass


class Way(NamedTuple):
    side: str
    at: float
    width: float
    height: float
    window: tuple[float, ...] = ()


class Body(NamedTuple):
    west: float
    east: float
    north: float
    south: float

    def line(self, side: str) -> float:
        return getattr(self, side)

    @property
    def middle(self) -> tuple[float, float]:
        return (self.east - self.west) / 2, (self.south - self.north) / 2

    @property
    def size(self) -> tuple[float, float]:
        return self.west + self.east, self.north + self.south

    def reach(self, side: str) -> tuple[float, float]:
        return (-self.west, self.east) if side in ("north", "south") else (-self.north, self.south)


@functools.cache
def forms() -> dict[str, dict]:
    return json.loads(FORMS.read_text(encoding="utf-8"))["houses"]


def choice(form: dict, name: str, otherwise=None):
    return form[name]["is"] if name in form else otherwise


def span_of(way: Way) -> float:
    return next(span for span in DOOR_SPANS if way.width + JAMBS <= span)


def spots(form: dict, body: Body, side: str, ways: list[Way]) -> list[float]:
    count = choice(form, "windows", {}).get(side, 0)
    low, high = (end - sign * (POST_WIDE + 0.05) for end, sign in zip(body.reach(side), (-1, 1), strict=True))
    clear = [(low, high)]
    for way in sorted((way for way in ways if way.side == side), key=lambda way: way.at):
        start, end = clear.pop()
        clear += [(start, way.at - span_of(way) / 2 - APART), (way.at + span_of(way) / 2 + APART, end)]
    clear = [(start, end) for start, end in clear if end - start >= WINDOW_SPAN]
    shares = [count * (at + 1) // len(clear) - count * at // len(clear) for at in range(len(clear))]
    found = []
    for (start, end), many in zip(clear, shares, strict=True):
        many = min(many, int((end - start + APART) / (WINDOW_SPAN + APART)))
        found += [round(start - APART / 2 + (end - start + APART) * (2 * at + 1) / (2 * many), 2) for at in range(many)]
    return found


def exact(value: float) -> Fraction:
    return P.q(round(value, 4))


def ridge_of(form: dict, front: str) -> str:
    word = choice(form, "ridge")
    return FRONTS[word](front) if word in FRONTS else word


def fixture_of(name: str, form: dict, body: Body, front: str, ways: list[Way], kept: list[Way], window: tuple[float, float, float], tall: float, touch: tuple[str, ...], entered: bool) -> plan.Fixture:
    wide, deep = body.size
    wall, roof = choice(form, "wall"), choice(form, "roof")
    openings = [plan.Opening("h", way.side, exact(way.at - body.reach(way.side)[0]), "door", exact(span_of(way)), f"way:{way.side}", opening=P.Opening(exact(way.width), P.q(0), exact(way.height))) for way in ways]
    glass = P.Opening(*(exact(v) for v in window))
    openings += [plan.Opening("h", side, exact(at - body.reach(side)[0]), "window", P.q(WINDOW_SPAN), f"win:{side}-{i}", opening=glass)
                 for side in SIDES for i, at in enumerate(spots(form, body, side, [*ways, *kept]))]
    hearth = choice(form, "hearth", "")
    chimney = None
    if hearth:
        x, z = hearth_at(form, body, STACK_IN)
        chimney = (exact(x + body.west), exact(z + body.north))
    axis = ridge_of(form, front)
    material = "plank" if wall["material"] == "log" else wall["material"]
    return plan.Fixture(name, f"whole {form['kind']}", rooms=(plan.room("h", 0, 0, exact(wide), exact(deep)),), openings=tuple(openings), size=(exact(wide), exact(deep)),
                        roof=axis, roof_form=roof["form"], roof_high=roof.get("high", ""), roof_ends=roof["ends"], roof_bands=(exact(4 * (wide + deep)),),
                        chimney=chimney, look=plan.Look(pitch=roof["pitch"], covering=roof["cover"]), broken=roof.get("broken", ""),
                        dormers=choice(form, "dormers", 0), old=form["state"] != "kept", family=P.COUNTRY_FAMILY, furnished=False, tall=exact(tall), entered=entered, hole_scale=exact(min(1.0, min(wide, deep) / CELL)),
                        touch=tuple((side, P.q(0), exact(deep if side in ("east", "west") else wide)) for side in touch),
                        face=plan.Face(pattern="boards" if wall["pattern"] == "logs" else wall["pattern"], infill=material, paint="", windows="shuttered" if choice(form, "shutters") else "plain",
                                       accent=choice(form, "shutters")))


def hearth_at(form: dict, body: Body, back: float) -> tuple[float, float]:
    side = choice(form, "hearth")
    axis, sign, _ = SIDES[side]
    middle = body.middle
    line = sign * (body.line(side) - back)
    return (middle[0], line) if axis == "z" else (line, middle[1])


def side_of(key: str, body: Body) -> str:
    head = key.split("/")
    if head[0] in SIDES:
        return head[0]
    if head[0] == "post":
        x, z = (float(v) for v in head[2].split(","))
        if x == 0.0 or abs(x - body.size[0]) < 1e-3:
            if z == 0.0:
                return "north"
            if abs(z - body.size[1]) < 1e-3:
                return "south"
    raise NoPlan(f"{key} stands on no side of its house")


def on_side(side: str, along: float, up: float, out: float) -> list[float]:
    axis, sign, _ = SIDES[side]
    return [round(v, 4) for v in ((along, up, sign * out) if axis == "z" else (sign * out, up, along))]


def box(side: str, key: str, part: str, along: float, up: float, out: float, size: tuple[float, float, float], material: str, colour: str = "", roll: float = 0.0, role: str = "detail") -> dict:
    row = {"key": f"{side}/{key}", "part": part, "shape": "box", "role": role, "layer": "walls", "origin": on_side(side, along, up, out), "size": [round(v, 4) for v in size],
           "yaw": SIDES[side][2], "pitch": 0.0, "material": material, "ground": True}
    if colour:
        row["colour"] = colour
    if roll:
        row["roll"] = round(roll, 2)
    return row


def braced(side: str, key: str, along: float, foot: float, out: float, wide: float, high: float, colour: str) -> list[dict]:
    lean = math.degrees(math.atan2(high - 0.4, wide - 0.24))
    long = math.hypot(high - 0.4, wide - 0.24)
    rows = [box(side, f"{key}/boards", "plain_end", along, foot + high / 2, out, (wide, high, 0.08), "oak", colour)]
    rows += [box(side, f"{key}/ledge-{i}", "mid_rail", along, at, out + 0.07, (wide, 0.18, 0.07), TIMBER) for i, at in enumerate((foot + 0.14, foot + high - 0.14))]
    rows += [box(side, f"{key}/stile-{i}", "stud", along + hand * (wide / 2 - 0.08), foot + high / 2, out + 0.075, (0.16, high, 0.07), TIMBER) for i, hand in enumerate((-1, 1))]
    rows.append(box(side, f"{key}/brace", "brace", along, foot + high / 2, out + 0.065, (long, 0.14, 0.06), TIMBER, roll=lean))
    return rows


def door_rows(form: dict, side: str, way: Way, face: float) -> list[dict]:
    kind, half = choice(form, "door"), way.width / 2
    rows = [box(side, "threshold", "sill_beam", way.at, (SILL_TOP - FOOT_DEEP) / 2, face - WALL / 2, (way.width + JAMBS, SILL_TOP + FOOT_DEEP, WALL + 0.02), "stone")]
    if kind == "barn":
        leaf = half
        for hand, word in ((-1, "left"), (1, "right")):
            rows += braced(side, f"barn-door/{word}", way.at + hand * (half + 0.34 + leaf / 2), 0.1, face + 0.1, leaf, way.height, "7a6244")
        rows.append(box(side, "barn-door/rail", "mid_rail", way.at, way.height + 0.42, face + 0.16, (way.width * 2 + 1.2, 0.16, 0.14), TIMBER))
        rows.append(box(side, "barn-door/beam", "mid_rail", way.at, way.height + 0.2, face + 0.12, (way.width + 0.8, 0.26, 0.24), TIMBER))
    elif kind == "stable":
        for hand, word in ((-1, "left"), (1, "right")):
            rows += braced(side, f"stable-door/{word}", way.at + hand * (half + 0.95), 0.1, face + 0.06, 1.1, 1.25, "7d6a50")
        rows.append(box(side, "stable-door/beam", "mid_rail", way.at, way.height + 0.22, face + 0.12, (way.width + 2.4, 0.28, 0.24), TIMBER))
    elif kind == "empty":
        rows += [box(side, f"hinge/{i}", "strap", way.at - half + 0.1, up, face - 0.12, (0.2, 0.08, 0.05), IRON, roll=lean, role="detail") for i, (up, lean) in enumerate(((0.5, -14.0), (way.height - 0.45, 21.0)))]
    return rows


def logged(row: dict) -> list[dict]:
    foot, high = row["origin"][1] - row["size"][1] / 2, row["size"][1]
    count = max(1, round(high / LOG_HIGH))
    step = high / count
    if row["size"][0] < 0.25:
        return [row]
    return [row] + [{**row, "key": f"{row['key']}/log-{i}", "part": "vale_log", "shape": "anchor", "origin": [row["origin"][0], round(foot + (i + 0.5) * step, 4), row["origin"][2]],
                     "size": [row["size"][0], round(max(step, 0.45), 4), LOG_THICK], "material": "home_log", "colour": "c8b08c"} for i in range(count)]


def thinned(row: dict, side: str, line: float) -> dict | None:
    axis, sign, _ = SIDES[side]
    at = 0 if axis == "x" else 2
    if row["shape"] == "anchor":
        return row
    along = round(row["yaw"]) % 180 == round(SIDES[side][2]) % 180
    deep = 2 if along else 0
    out, half = row["origin"][at] * sign, row["size"][deep] / 2
    near, far = out - half, min(out + half, line)
    inner = line - SKIN
    if not row["key"].startswith("post/") and near < inner - 0.05:
        near, far = inner - PARTY_BACK, min(far, inner)
    if far - near < 0.02:
        return None
    moved = {**row, "origin": list(row["origin"]), "size": list(row["size"])}
    moved["origin"][at], moved["size"][deep] = round(sign * (near + far) / 2, 4), round(far - near, 4)
    return moved


class Laid(NamedTuple):
    doc: dict
    roof: list[dict]
    ground: dict[str, list[dict]]


def laid(name: str, form: dict, body: Body, front: str, ways: list[Way], kept: list[Way], tall: float, window: tuple[float, float, float], touch: tuple[str, ...] = (), entered: bool = True) -> Laid:
    fixture = fixture_of(name, form, body, front, ways, kept, window, tall, touch, entered)
    doc = plan.build(fixture, 0)
    if doc["diagnostics"]:
        raise NoPlan(f"{name}: {doc['diagnostics'][:4]}")
    doc["placements"] = [{**p, "part": p["part"].replace("_country", "")} for p in doc["placements"]]
    shift = (body.west, body.north)
    outer = bree_crowns.outer_rows(doc, shift)
    held = {row["key"] for row in outer}
    wall, lining = choice(form, "wall"), choice(form, "lining")
    ground: dict[str, list[dict]] = {side: [] for side in SIDES}
    inner = [bree_crowns._compact_placement(p, *shift, True) for p in doc["placements"] if p["key"] not in held and p["layer"] == "walls" and int(p.get("storey", 0)) == 0
             and p["role"] in ("interior", "frame", "solid", "exterior", "detail") and p["shape"] == "box"]
    for row in inner:
        if row["role"] == "interior" or "/fill-" in row["key"] or "/reveal-" in row["key"]:
            row.update(material=lining["material"], colour=lining["colour"])
    for row in [r for r in outer if r.get("ground")] + inner:
        if "/reveal-" in row["key"]:
            row.update(material=lining["material"], colour=lining["colour"])
        elif row["part"] in ("wall", "wall_half", "plain_end") and row["role"] != "interior" and "/fill-" not in row["key"]:
            row["colour"] = wall["colour"]
        if row["part"] == "plinth":
            row["origin"][1], row["size"][1] = round((PLINTH_TOP - FOOT_DEEP) / 2, 4), PLINTH_TOP + FOOT_DEEP
        side = side_of(row["key"], body)
        if side in touch or (row["key"].startswith("post/") and touch and abs(row["origin"][0]) > body.line(touch[0]) - 1.0 and row["origin"][0] * SIDES[touch[0]][1] > 0):
            row = thinned(row, side if side in touch else touch[0], body.line(side if side in touch else touch[0]))
            if row is None:
                continue
        skinned = wall["material"] == "log" and side not in touch and row["part"] in ("wall", "wall_half", "plain_end") and row["role"] != "interior" and "/fill-" not in row["key"]
        ground[side] += logged(row) if skinned else [row]
    for way in ways:
        if way.side not in touch:
            ground[way.side] += door_rows(form, way.side, way, body.line(way.side))
    roof = [row for row in outer if not row.get("ground")]
    for row in roof:
        if row["part"] in ("gable", "mono_wall", "dormer_wall"):
            row["colour"] = wall["colour"]
    return Laid(doc, roof, ground)


def body_of(form: dict, size: tuple[float, float], touch: tuple[str, ...]) -> Body:
    said = choice(form, "body")
    half = {"west": size[0] * CELL / 2, "east": size[0] * CELL / 2, "north": size[1] * CELL / 2, "south": size[1] * CELL / 2}
    if said:
        if choice(form, "windows"):
            raise NoPlan("a house smaller than its room has no windows yet")
        return Body(**said)
    return Body(**{side: line + (0.0 if side in touch else STANDS_OUT) for side, line in half.items()})


def beams(form: dict, body: Body, tall: float) -> list[dict]:
    count = choice(form, "beams", 0)
    low, high = body.reach("north")
    return [{"key": f"roof/beam-{i}", "part": "gable_beam", "shape": "box", "role": "detail", "layer": "roof", "origin": [round(low + (high - low) * (i + 1) / (count + 1), 4), round(tall + 0.16, 4), body.middle[1]],
             "size": [round(body.size[1] - 2 * WALL, 4), 0.32, 0.32], "yaw": 90.0, "pitch": 0.0, "material": TIMBER} for i in range(count)]


def yard(body: Body, size: tuple[float, float]) -> list[dict]:
    west, east, north, south = (size[0] * CELL / 2,) * 2 + (size[1] * CELL / 2,) * 2
    strips = {"west": (-west, -body.west, -north, south), "east": (body.east, east, -north, south), "north": (-body.west, body.east, -north, -body.north), "south": (-body.west, body.east, body.south, south)}
    return [{"key": f"yard/{side}", "part": "yard", "shape": "box", "role": "detail", "layer": "floor", "origin": [round((x0 + x1) / 2, 4), round(YARD_TOP - YARD / 2, 4), round((z0 + z1) / 2, 4)],
             "size": [round(x1 - x0, 4), YARD, round(z1 - z0, 4)], "yaw": 0.0, "pitch": 0.0, "material": "earth", "ground": True}
            for side, (x0, x1, z0, z1) in strips.items() if x1 - x0 > 0.05 and z1 - z0 > 0.05]


def seated(ground: dict[str, list[dict]], ways: list[Way]) -> tuple[list[dict], dict[str, dict]]:
    rows, sides = [], {}
    for side, held in ground.items():
        way = next((way for way in ways if way.side == side), None)
        sides[side] = {"way": list(way.window) if way else [], "out": 0.0, "rows": list(range(len(rows), len(rows) + len(held)))}
        rows += held
    return rows, sides


def inside(room: str, size: tuple[float, float], ways: list[Way], kept: list[Way], touch: tuple[str, ...] = ()) -> dict:
    form = forms()[room]
    body, tall = body_of(form, size, touch), float(choice(form, "tall"))
    front = (ways or kept)[0].side
    whole = "body" not in form
    made = laid(room, form, body, front, ways, kept, tall, INSIDE_WINDOW, touch, whole)
    ground, sides = seated(made.ground, ways)
    lining, wall = choice(form, "lining"), choice(form, "wall")
    crown = broken_roof.shut({"placements": made.roof + beams(form, body, tall)})
    found = {"schema": SCHEMA, "key": f"whole-{room}", "family": P.DEFAULT_FAMILY, "whole": True, "old": form["state"] != "kept", "rooms": [ROOM], "size": list(size), "offsets": [[0, 0]],
             "wall_top": tall, "body": [round(v, 4) for v in body], "finish": {"lining": lining["material"], "inside_colour": lining["colour"], "material": "plank" if wall["material"] == "log" else wall["material"],
                                                                                "colour": wall["colour"], "framing": []},
             **crown, "frames": {ROOM: sides}, "miniature_ground": ground}
    if "hearth" in form:
        found["hearth"] = {"side": form["hearth"]["is"], "at": [round(v, 2) for v in hearth_at(form, body, HEARTH_IN + WALL - STANDS_OUT)]}
    if "shelves" in form:
        found["shelves"] = form["shelves"]["is"]
    if not whole:
        found["yard"] = yard(body, size)
    if kept:
        found["doors"] = []
        for way in kept:
            opened = laid(room, form, body, front, [*ways, way], [other for other in kept if other != way], tall, INSIDE_WINDOW, touch, whole)
            rows = opened.ground[way.side]
            found["doors"].append({"side": way.side, "out": 0.0, "ground": rows, "frames": {ROOM: {"way": list(way.window), "out": 0.0, "rows": list(range(len(rows)))}}, "ways": [ROOM], "front": "", "hung": []})
    return found


class Seen(NamedTuple):
    room: str
    size: tuple[float, float]


def share(members: list[Seen], along: str, whole: float) -> list[tuple[Seen, float]]:
    def reach(seen: Seen) -> float:
        body = body_of(forms()[seen.room], seen.size, ())
        return body.size[0 if along == "x" else 1]
    total = sum(reach(seen) for seen in members)
    return [(seen, whole * reach(seen) / total) for seen in members]


def outside(home: dict, members: list[Seen]) -> dict:
    """The house as the land shows it: the forms of its rooms, laid at the size of its site, with the door where its way is."""
    look, front = homes.Look.from_saved(home["look"]), home["door_side"]
    long = look.length if (look.front == "long") == (front in ("north", "south")) else look.depth
    deep = look.depth if long == look.length else look.length
    own = homes.laid(look, home["look"]["seed"], front)["placements"]
    doors = seen_doors(look, front)
    leaves = [row for row in home["placements"] if row["part"] == "door_leaf"]
    rows, left = [], -long / 2
    for seen, wide in share(members, "x", long):
        form = forms()[seen.room]
        inner = body_of(form, seen.size, ())
        shown = deep if len(members) == 1 else deep * min(1.0, inner.size[1] / max(body_of(forms()[other.room], other.size, ()).size[1] for other in members))
        shift = left + wide / 2
        left += wide
        ways = [way._replace(at=way.at - (shift if way.side in ("north", "south") else 0.0)) for way in doors]
        body, ways = around(Body(wide / 2, wide / 2, shown / 2, shown / 2), ways)
        tall = max(look.high * float(choice(form, "tall")) / max(float(choice(forms()[other.room], "tall")) for other in members), look_high(ways) + 0.45, 2.45)
        touch = tuple(side for side, shared in (("west", seen != members[0]), ("east", seen != members[-1])) if shared)
        made = laid(seen.room, form, body, front, ways, [], tall, OUTSIDE_WINDOW, touch, False)
        for row in broken_roof.shut({"placements": made.roof})["placements"] + [row for side in made.ground.values() for row in side if row["role"] != "interior"] + dark(made, form):
            row = {name: value for name, value in row.items() if name != "ground"}
            rows.append({**row, "key": f"{seen.room}/{row['key']}", "origin": [round(row["origin"][0] + shift, 4), *row["origin"][1:]]})
    rows += [row for row in own if "/hall/" in row["key"]] + leaves
    return {**{name: value for name, value in home.items() if name != "placements"}, "key": "whole-" + "-".join(seen.room for seen in members), "placements": rows}


def around(body: Body, ways: list[Way]) -> tuple[Body, list[Way]]:
    """A stand-in is small: a doorway too wide for its wall narrows, and the wall reaches past the corner of the site by what is left."""
    fitted = []
    for way in ways:
        if way.width + JAMBS > DOOR_SPANS[0] and min(abs(end - way.at) for end in body.reach(way.side)) < DOOR_SPANS[1] / 2 + POST_WIDE:
            way = way._replace(width=NARROW)
        low, high = ("west", "east") if way.side in ("north", "south") else ("north", "south")
        need = span_of(way) / 2 + POST_WIDE
        body = body._replace(**{low: max(body.line(low), need - way.at), high: max(body.line(high), need + way.at)})
        fitted.append(way)
    return body, fitted


def dark(made: Laid, form: dict) -> list[dict]:
    return [row for row in broken_roof.shut({"placements": made.roof}).get("board", [])] if "broken" in choice(form, "roof") else []


def look_high(ways: list[Way]) -> float:
    return max((way.height for way in ways), default=0.0)


def seen_doors(look: homes.Look, front: str) -> list[Way]:
    wide, high = homes.table()["doors"][look.door]
    turn = homes.FACING[front] - homes.SIDES[homes.front_of(look)]
    found = [] if look.blind else [("front", look.shift)]
    ways = []
    for word, at in [*found, *look.doorways]:
        local = homes.wall_of(look, word)
        x, _, z = homes.turned(homes.turned((at, 0.0, homes.halves(look)[local]), homes.SIDES[local]), turn)
        side = homes.COMPASS[(homes.LOCAL_SIDES.index(word) + homes.COMPASS.index(front)) % 4]
        ways.append(Way(side, round(x if side in ("north", "south") else z, 4), wide, high))
    return ways
