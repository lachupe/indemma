from __future__ import annotations

import functools
import itertools
import json
from dataclasses import replace
from fractions import Fraction
from itertools import pairwise
from pathlib import Path
from typing import NamedTuple

from tools.house_lab import (
    bree_crowns,
    broken_roof,
    door_iron,
    door_view,
    floor_water,
    homes,
    living_wood,
    open_roof,
    pasture,
    pasture_dress,
    pasture_roof,
    plan,
    roof_flashing,
    split_boards,
    water_trough,
    whole_openings,
    whole_record,
    whole_sign,
)
from tools.house_lab import parts as P
from tools.house_lab.whole_openings import SIDES, WALL, box, on_side
from tools.house_lab.whole_record import NoPlan

ROOT = Path(__file__).resolve().parents[2]
FORMS = ROOT / "data" / "house_kit" / "whole_forms.json"
SCHEMA = "whole-house-2"
CELL = float(P.CELL)
STANDS_OUT = 0.46
SKIN, PARTY_BACK = 0.3, 0.2
ROOM = "0.0"
STACK_IN = 1.1
HEARTH_IN = 1.3
FOOT_DEEP = 1.5
PLINTH_TOP = 0.25
PLINTH_OUT, PLINTH_THICK = 0.04, 0.38
SILL_TOP, SILL_DEEP = 0.03, 0.2
DOOR_SPANS = (2.4, 4.0)
JAMBS = 0.6
LINTEL = 0.3
POST_WIDE = float(P.COUNTRY_HOUSE.corner)
APART = 0.32
LOG_HIGH, LOG_THICK, LOG_LAP = 0.5, 0.56, 1.0
LOG_BACK, LOG_BACK_INSIDE = 0.27, 0.33
LOG_COLOUR = "c8b08c"
UPRIGHT_FROM, LOG_LEAST = 0.3, 0.45
LOG_SHORT, LOG_LONG, LOG_SLIVER, FLUSH = 0.2, 9.5, 0.05, 0.02
TIMBER, IRON = "timber", "rust_iron"
FITTED: dict[str, dict[str, float]] = {}
FRONTS = {"along the door": lambda side: "x" if side in ("north", "south") else "z", "through the door": lambda side: "z" if side in ("north", "south") else "x"}


class Glass(NamedTuple):
    wide: float
    foot: float
    head: float
    span: float


INSIDE_WINDOW = Glass(1.2, 1.2, 2.45, 2.0)
OUTSIDE_WINDOW = Glass(0.8, 1.05, 1.9, 1.2)
RESIZED = {"narrow": (2 / 3, 0), "broad": (5 / 3, 1), "tiny": (3 / 5, -1)}
BAYS = (0.9, 1.2, 2.0, 2.8)
BREAST_WIDE, STACK_WIDE, CHIMNEY_OUT, CHIMNEY_BACK = 1.2, 0.8, 0.7, 0.05
OVER_RIDGE, UNDER_EAVE, SHOULDER_LEAST, CAP_LAP, CAP_HIGH = 1.2, 0.05, 1.0, 0.1, 0.2
STACKS = ("chimney", "cold_stack")
BESIDE_MIDDLE = 2


class Way(NamedTuple):
    side: str
    at: float
    width: float
    height: float
    window: tuple[float, ...] = ()
    leaf: bool = False
    compact: bool = False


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
def words() -> dict:
    return json.loads(FORMS.read_text(encoding="utf-8"))


def forms() -> dict[str, dict]:
    return words()["houses"]


def shared() -> list[dict]:
    """The houses inside a place they share with others, one row a building."""
    return words().get("shared", [])


def rule(name: str) -> dict:
    return words()["rules"][name]["is"]


def choice(form: dict, name: str, otherwise=None):
    return form[name]["is"] if name in form else otherwise


def group(form: dict, name: str) -> dict:
    return {word.removeprefix(f"{name}_"): made["is"] for word, made in form.items() if word.startswith(f"{name}_")}


def span_of(way: Way) -> float:
    if way.compact:
        return way.width + JAMBS
    found = next((span for span in DOOR_SPANS if way.width + JAMBS <= span), 0.0)
    if not found:
        raise NoPlan(f"the {way.side} way is {way.width:.2f} m wide: the widest doorway a wall of a whole house holds is {DOOR_SPANS[-1] - JAMBS:.2f} m, this one is an open passage")
    return found


def small(form: dict) -> bool:
    """A house that is not the whole of its cell: it states its own body, or its words take a small size."""
    return "body" in form or choice(form, "size") in rule("small sizes")


def windows_on(form: dict, side: str, front: str, touch: tuple[str, ...]) -> int:
    """How many windows a wall has, by the one rule for every house: neither a doorway nor a way kept back has a say in it."""
    asked, held = rule("windows"), taken(form, side, touch)
    if "windows" in form:
        said = whole_record.windows_asked(form).get(side)
        if said and said.count and held:
            raise NoPlan(f"windows.{side} is {said.count}: {held}")
        return said.count if said else 0
    if held or choice(form, "chimney") == side:
        return 0
    if choice(form, "kind") not in asked["kinds"]:
        return 0
    count = asked["under the eaves" if SIDES[side][0] != ridge_of(form, front) else "gable end"]
    return min(count, choice(form, "window_limits", {}).get(side, count))


def taken(form: dict, side: str, touch: tuple[str, ...]) -> str:
    """What keeps windows off a wall."""
    if side in touch:
        return "the next room stands against this wall"
    return next((f"the {field} take{'' if field == 'shelves' else 's'} this wall" for field in ("hearth", "shelves") if choice(form, field) == side), "")


def asked_for(room: str, form: dict, touch: tuple[str, ...]) -> None:
    """Refuses the windows and the chimney a form states where no size of the house could hold them."""
    if choice(form, "chimney") in touch:
        raise whole_record.refused(room, "chimney", choice(form, "chimney"), "the next room stands against this wall")
    if "windows" not in form:
        return
    for side, said in whole_record.windows_asked(form).items():
        why = taken(form, side, touch) if said.count else ""
        if small(form) and said.count > BESIDE_MIDDLE:
            why = f"a wall of a small house has at most {BESIDE_MIDDLE}, one on each side of its middle"
        if why:
            raise whole_record.refused(room, f"windows.{side}", said.count, why)


def shape_of(form: dict, side: str) -> str:
    said = whole_record.windows_asked(form).get(side) if "windows" in form else None
    return said.shape if said else choice(form, "window_shape", whole_record.SHAPES[0])


def shaped(glass: Glass, shape: str) -> Glass:
    """A window of this shape on the foot and in the bay of the plain one. A broad one takes the next wider bay, a tiny one the next narrower."""
    if shape in RESIZED:
        size, step = RESIZED[shape]
        glass = glass._replace(wide=round(glass.wide * size, 2), span=BAYS[BAYS.index(glass.span) + step] if step else glass.span)
    return glass._replace(head=round(glass.foot + glass.wide, 2)) if shape in ("square", "tiny") else glass


def beside_middle(count: int, side: str, low: float, high: float, glass: Glass, plain: float) -> list[float]:
    """The places of a small house's windows: clear of the middle of the wall, a single one to the right hand of who looks from outside."""
    off = round(min((DOOR_SPANS[1] + plain) / 2 + APART, min(-low, high) - glass.span / 2), 2)
    axis, sign, _ = SIDES[side]
    return [-off, off] if count == 2 else [off * (sign if axis == "z" else -sign)]


def spots(count: int, body: Body, side: str, ways: list[Way], kept: list[Way], glass: Glass, small: bool = False, plain: float = 0.0) -> list[float]:
    """In a small house beside the middle, in another evenly along the wall, as if it had no doorway; beside the doorway a player sees where the two would meet, never beside one kept back."""
    inset = POST_WIDE if any(way.compact and way.side == side for way in ways) else POST_WIDE + 0.05
    low, high = (end - sign * inset for end, sign in zip(body.reach(side), (-1, 1), strict=True))
    found = beside_middle(count, side, low, high, glass, plain or glass.span) if small else [round(low + (high - low) * (at + 0.5) / count, 2) for at in range(count)]
    if clear_of([way for way in ways if way.side == side], found, glass):
        if not clear_of([way for way in kept if way.side == side], found, glass):
            raise NoPlan(f"a window of the {side} wall stands where a doorway of the world is: this wall needs another ridge")
        if min(found, default=0.0) - glass.span / 2 < low - 1e-6 or any(b - a < glass.span - 1e-6 for a, b in pairwise(sorted(found))):
            raise NoPlan(f"the {side} wall, {high - low:.2f} m between its corner posts, has no room for {count} windows of {glass.span:.2f} m each")
        return found
    clear = beside(low, high, side, ways)
    room = [holds(end - start, glass) for start, end in clear]
    if sum(room) < count:
        runs = " and ".join(f"{max(0.0, end - start):.2f}" for start, end in clear)
        raise NoPlan(f"the {side} wall, {high - low:.1f} m long, has no room for {count} windows beside its doorway: a window takes {glass.span:.2f} m, the wall is clear for {runs} m and holds {sum(room)}")
    shares = [0] * len(clear)
    for _ in range(count):
        at = max(range(len(clear)), key=lambda at: (room[at] > shares[at], (clear[at][1] - clear[at][0]) / (shares[at] + 1)))
        shares[at] += 1
    return [round(start - APART / 2 + (end - start + APART) * (2 * at + 1) / (2 * many), 2) for (start, end), many in zip(clear, shares, strict=True) for at in range(many)]


def beside(low: float, high: float, side: str, ways: list[Way]) -> list[tuple[float, float]]:
    clear = [(low, high)]
    for way in sorted((way for way in ways if way.side == side), key=lambda way: way.at):
        start, end = clear.pop()
        clear += [(start, way.at - span_of(way) / 2 - APART), (way.at + span_of(way) / 2 + APART, end)]
    return clear


def holds(long: float, glass: Glass) -> int:
    return max(0, int((long + APART + 1e-6) / (glass.span + APART)))


def clear_of(ways: list[Way], found: list[float], glass: Glass) -> bool:
    return all(abs(at - way.at) >= (span_of(way) + glass.span) / 2 + APART for way in ways for at in found)


def exact(value: float) -> Fraction:
    return P.q(round(value, 4))


def ridge_of(form: dict, front: str) -> str:
    word = choice(form, "ridge")
    return FRONTS[word](front) if word in FRONTS else word


def stated_eave(form: dict) -> float | None:
    """The eave a record states. The pasture front has none here: its roof is cut anew to its own."""
    return None if choice(form, "wall_pattern") in ("patched", "squared") else choice(form, "roof_overhang")


def reach_of(form: dict) -> float:
    """How far the eaves hang out."""
    return stated_eave(form) or float(P.COVERINGS[whole_record.cover_asked(form)[0]].eave_default)


def trimmable(form: dict) -> float:
    """How much of its eaves a house may be asked to give way with: none where its own record states the overhang."""
    return 0.0 if "roof_overhang" in form else reach_of(form)


def fixture_of(name: str, form: dict, body: Body, front: str, ways: list[Way], kept: list[Way], window: Glass, tall: float, touch: tuple[str, ...], entered: bool, cut: float = 0.0, shut: str = "") -> plan.Fixture:
    wide, deep = body.size
    wall, roof = group(form, "wall"), group(form, "roof")
    cover, mended = whole_record.cover_asked(form)
    openings = [plan.Opening("h", way.side, exact(way.at - body.reach(way.side)[0]), "door", exact(span_of(way)), f"way:{way.side}", opening=P.Opening(exact(way.width), P.q(0), exact(way.height))) for way in ways if not way.compact]
    lights = {side: shaped(window, shape_of(form, side)) for side in SIDES}
    glass = {side: P.Opening(*(exact(v) for v in light[:3])) for side, light in lights.items()}
    openings += [plan.Opening("h", side, exact(at - body.reach(side)[0]), "window", exact(lights[side].span), f"win:{side}-{i}", opening=glass[side])
                 for side in SIDES if (count := windows_on(form, side, front, touch)) for i, at in enumerate(spots(count, body, side, ways, kept, lights[side], small(form) and (side != shut or count > 1), window.span))]
    hearth = choice(form, "hearth", "")
    chimney = None
    if hearth:
        x, z = hearth_at(form, body, STACK_IN)
        chimney = (exact(x + body.west), exact(z + body.north))
    axis = ridge_of(form, front)
    material = board_of(wall["material"])
    return plan.Fixture(name, f"whole {choice(form, 'kind')}", rooms=(plan.room("h", 0, 0, exact(wide), exact(deep)),), openings=tuple(openings), size=(exact(wide), exact(deep)),
                        roof=axis, roof_form=roof["form"], roof_high=roof.get("high", ""), roof_ends=roof["ends"], roof_bands=(exact(4 * (wide + deep)),),
                        chimney=chimney, look=plan.Look(pitch=roof["pitch"], covering=cover, eave=exact(reach_of(form) - cut) if cut or stated_eave(form) else None,
                                                   verge=exact(form["roof_verge"]["is"]) if "roof_verge" in form and window == OUTSIDE_WINDOW else None), broken=roof.get("broken", ""), mended=mended, mended_on=whole_record.mended_side(form),
                        dormers=choice(form, "dormers", 0), old=choice(form, "state") != "kept", family=P.COUNTRY_FAMILY, furnished=False, tall=exact(tall), entered=entered, gable_glass=False, hole_scale=exact(min(1.0, min(wide, deep) / CELL)),
                        touch=tuple((side, P.q(0), exact(deep if side in ("east", "west") else wide)) for side in touch),
                        face=plan.Face(pattern="boards" if wall["pattern"] in ("logs", "patched", "squared") else wall["pattern"], infill=material, paint="", windows="shuttered" if choice(form, "shutters") else "plain",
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


def door_rows(form: dict, side: str, way: Way, face: float) -> list[dict]:
    """What stands round a doorway. The leaf is the way's own, hung and turned by the game, so nothing here is a leaf."""
    kind, half = choice(form, "door"), way.width / 2
    if kind == "empty" and way.leaf:
        raise NoPlan(f"the words say that nothing hangs in the {side} doorway, but the way of the world has a leaf")
    rows = [box(side, "threshold", "sill_beam", way.at, (SILL_TOP - SILL_DEEP) / 2, face - WALL / 2, (way.width + JAMBS, SILL_TOP + SILL_DEEP, WALL + 0.02), "stone")]
    if kind in ("barn", "stable"):
        rows.append(box(side, f"{kind}-door/beam", "mid_rail", way.at, way.height + 0.22, face + 0.12, (way.width + (JAMBS if way.compact else 1.4), 0.3, 0.24), TIMBER))
    elif kind == "empty":
        rows += [box(side, f"hinge/{i}", "strap", way.at - half + 0.1, up, face - 0.12, (0.2, 0.08, 0.05), IRON, roll=lean, role="detail") for i, (up, lean) in enumerate(((0.5, -14.0), (way.height - 0.45, 21.0)))]
    return rows


def foot_rows(side: str, body: Body, ways: list[Way], touch: tuple[str, ...], sample: dict) -> list[dict]:
    """The stone foot of a wall runs from corner to corner, lower under a doorway: on a slope it is all that closes the house below."""
    along_x = side in ("north", "south")
    low, high = body.reach(side)
    lap = PLINTH_OUT if along_x else PLINTH_OUT - PLINTH_THICK
    ends = ("west", "east") if along_x else ("north", "south")
    low, high = low - (0.0 if ends[0] in touch else lap), high + (0.0 if ends[1] in touch else lap)
    runs, at = [], low
    for way in sorted((way for way in ways if way.side == side), key=lambda way: way.at):
        start, end = max(low, way.at - (way.width + JAMBS) / 2), min(high, way.at + (way.width + JAMBS) / 2)
        runs += [(at, start, PLINTH_TOP), (start, end, 0.0)]
        at = end
    runs.append((at, high, PLINTH_TOP))
    out = body.line(side) + PLINTH_OUT - PLINTH_THICK / 2
    return [{**sample, "key": f"{side}/foot-{i}/plinth", "origin": on_side(side, (start + end) / 2, (top - FOOT_DEEP) / 2, out),
             "size": [round(end - start, 4), top + FOOT_DEEP, PLINTH_THICK], "yaw": SIDES[side][2]} for i, (start, end, top) in enumerate(runs) if end - start > 0.02]


def board_of(material: str) -> str:
    return "plank" if material == "log" else material


def logged(row: dict, side: str, within: bool, small: bool, colour: str) -> list[dict]:
    """The logs of a stretch of wall lie with their backs in the board, their fronts where the board's face was."""
    foot, high = row["origin"][1] - row["size"][1] / 2, row["size"][1]
    count = max(1, round(high / LOG_HIGH))
    step = high / count
    wide = row["size"][0]
    short = wide < 1.2 * step
    if short and not (small and (row["part"] == "plain_end" or "/reveal-" in row["key"]) and wide >= UPRIGHT_FROM):
        return [row]
    axis, sign, _ = SIDES[side]
    back = LOG_BACK_INSIDE if within else LOG_BACK
    at, into = (0 if axis == "x" else 2), sign * (1.0 if within else -1.0)
    face = row["origin"][at] - into * row["size"][2] / 2
    board = {**row, "origin": list(row["origin"]), "size": [*row["size"][:2], round(row["size"][2] - back, 4)]}
    board["origin"][at] = round(row["origin"][at] + into * back / 2, 4)
    made = [board]
    logs = [(row["origin"][1], max(wide, LOG_LEAST), high)] if short else [(foot + (i + 0.5) * step, wide, max(step * LOG_LAP, LOG_LEAST)) for i in range(count)]
    for i, (up, long, tall) in enumerate(logs):
        origin = [row["origin"][0], round(up, 4), row["origin"][2]]
        origin[at] = round(face + into * LOG_THICK / 2, 4)
        made.append({**row, "key": f"{row['key']}/log-{i}", "part": "vale_log", "shape": "anchor", "origin": origin,
                     "size": [round(long, 4), round(tall, 4), LOG_THICK], "material": "home_log", "colour": colour})
    return made


class Front(NamedTuple):
    low: float
    high: float
    foot: float
    top: float


def front_of(row: dict, side: str, line: float) -> Front | None:
    """What a box covers of the front of a wall, if it stands in that front."""
    axis, sign, turn = SIDES[side]
    at, along = (0, 2) if axis == "x" else (2, 0)
    wide, deep = (row["size"][0], row["size"][2]) if round(row["yaw"] - turn) % 180 == 0 else (row["size"][2], row["size"][0])
    if row["shape"] != "box" or sign * row["origin"][at] + deep / 2 < line - FLUSH or sign * row["origin"][at] - deep / 2 > line:
        return None
    middle, up = row["origin"][along], row["origin"][1]
    return Front(middle - wide / 2, middle + wide / 2, up - row["size"][1] / 2, up + row["size"][1] / 2)


def set_back(row: dict, side: str) -> None:
    axis, sign, turn = SIDES[side]
    at = 0 if axis == "x" else 2
    deep = 2 if round(row["yaw"] - turn) % 180 == 0 else 0
    row["size"] = list(row["size"])
    row["origin"] = list(row["origin"])
    row["size"][deep] = round(row["size"][deep] - LOG_BACK, 4)
    row["origin"][at] = round(row["origin"][at] - sign * LOG_BACK / 2, 4)


def log_bands(boards: list[Front], frames: list[Front], course: tuple[float, float]) -> list[tuple[float, float]]:
    """Where the log of a course lies in one upright strip: behind a casing it may run on, into an opening it may not."""
    low, high = course
    found = []
    spans: list[list[float]] = []
    for front in sorted([*boards, *frames], key=lambda front: front.foot):
        if spans and front.foot <= spans[-1][1] + FLUSH:
            spans[-1][1] = max(spans[-1][1], front.top)
        else:
            spans.append([front.foot, front.top])
    for foot, top in spans:
        shown = max((min(high, board.top) - max(low, board.foot) for board in boards if foot <= board.foot < top), default=0.0)
        tall = max(min(high - low, top - foot), LOG_LEAST)
        if shown > LOG_SLIVER and top - foot >= tall - 1e-6:
            middle = min(max((low + high) / 2, foot + tall / 2), top - tall / 2)
            found.append((round(middle, 4), round(tall, 4)))
    return found


def log_front(ground: dict[str, list[dict]], side: str, line: float, tall: float) -> None:
    """A wall of logs is logs from corner post to corner post: whole courses, parted only by its openings."""
    boards, frames = [], []
    for row in [row for rows in ground.values() for row in rows]:
        front = front_of(row, side, line)
        if front is None or row["role"] == "interior" or "/reveal-" in row["key"]:
            continue
        if row["part"] in ("wall", "wall_half", "plain_end") and row["material"] == board_of("log"):
            boards.append(front)
            set_back(row, side)
        elif row["part"] in ("window", "door"):
            frames.append(front)
    edges = sorted({round(edge, 4) for front in (*boards, *frames) for edge in (front.low, front.high)})
    count = max(1, round(tall / LOG_HIGH))
    runs: list[dict] = []
    for course in range(count):
        reach = (course * tall / count, (course + 1) * tall / count)
        still: dict[tuple[float, float], dict] = {}
        for low, high in itertools.pairwise(edges):
            if high - low < 1e-3:
                continue
            over = [[front for front in fronts if front.low < high - 1e-3 and front.high > low + 1e-3] for fronts in (boards, frames)]
            open_runs = {}
            for band in log_bands(over[0], over[1], reach):
                run = still.get(band)
                if run is None or high - run["low"] > LOG_LONG:
                    run = {"course": course, "band": band, "low": low}
                    runs.append(run)
                run["high"] = high
                open_runs[band] = run
            still = open_runs
    for i, run in enumerate(runs):
        up, high = run["band"]
        log = box(side, f"log-{run['course']}-{i}", "vale_log", (run["low"] + run["high"]) / 2, up, line - LOG_THICK / 2,
                  (max(run["high"] - run["low"], LOG_SHORT), high, LOG_THICK), "home_log", LOG_COLOUR, role="exterior")
        ground[side].append({**log, "shape": "anchor"})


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


def trimmed(row: dict, side: str, body: Body, touch: tuple[str, ...]) -> dict | None:
    for shared in touch:
        axis, sign, _ = SIDES[shared]
        corner = row["key"].startswith("post/") and row["origin"][0 if axis == "x" else 2] * sign > body.line(shared) - 1.0
        if shared == side or corner:
            row = thinned(row, shared, body.line(shared))
            if row is None:
                return None
    return row


def cold_chimney(form: dict, body: Body, doc: dict, roof: list[dict], fixture: plan.Fixture, ways: list[Way]) -> tuple[list[dict], list[dict]]:
    """A chimney that stands outside only: its breast against the middle of the wall up to the eaves, its stack on past the roof with lead round it. No part of it is a flue the game lights or lets smoke from."""
    side = choice(form, "chimney")
    if any(way.side == side for way in ways):
        raise NoPlan(f"chimney is {side!r}: a doorway stands in this wall")
    low, high = body.reach(side)
    if high - low < BREAST_WIDE + 2 * POST_WIDE:
        raise NoPlan(f"chimney is {side!r}: the wall is {high - low:.2f} m long, the breast and two corner posts take {BREAST_WIDE + 2 * POST_WIDE:.2f} m")
    middle = (low + high) / 2
    for window in (opening for opening in fixture.openings if opening.kind == "window" and opening.side == side):
        apart, wanted = abs(float(window.at) + low - middle), (BREAST_WIDE + float(window.span)) / 2
        if apart < wanted:
            raise NoPlan(f"chimney is {side!r}: a stated window of this wall stands {apart:.2f} m from its middle, the breast and the window need {wanted:.2f} m")
    shoulder = round(min(row["origin"][1] - row["size"][1] / 2 for row in roof if row["part"] in ("roof_plane", "thatch_eave")) - UNDER_EAVE, 4)
    if shoulder < SHOULDER_LEAST:
        raise NoPlan(f"chimney is {side!r}: the eaves hang {shoulder:.2f} m over the ground, no breast fits below them")
    top = max(field["ridge_y"] for field in doc["roof"]["fields"]) + OVER_RIDGE
    out, deep = body.line(side) + (CHIMNEY_OUT - CHIMNEY_BACK) / 2, CHIMNEY_OUT + CHIMNEY_BACK
    breast = box(side, "chimney/breast", "chimney_breast", middle, (shoulder - FOOT_DEEP) / 2, out, (BREAST_WIDE, shoulder + FOOT_DEEP, deep), "stone", role="exterior")
    stack = [dict(box(side, name, part, middle, up, out, size, "stone", role="cutaway"), key=f"roof/{name}", layer="roof") for name, part, up, size in (
        ("cold-stack", "cold_stack", (shoulder + top) / 2, (STACK_WIDE, top - shoulder, deep)),
        ("cold-stack/cap", "cold_stack_cap", top + CAP_HIGH / 2, (STACK_WIDE + 2 * CAP_LAP, CAP_HIGH, deep + 2 * CAP_LAP)))]
    stack = [{name: value for name, value in row.items() if name != "ground"} for row in stack]
    return [breast], stack + roof_flashing.flashed(stack[0], roof)


class Laid(NamedTuple):
    doc: dict
    roof: list[dict]
    ground: dict[str, list[dict]]


def laid(name: str, form: dict, body: Body, front: str, ways: list[Way], kept: list[Way], tall: float, window: Glass, touch: tuple[str, ...] = (), entered: bool = True, cut: float = 0.0, shut: str = "", land: bool = False) -> Laid:
    pattern = choice(form, "wall_pattern")
    if pattern in ("patched", "squared"):
        window = OUTSIDE_WINDOW._replace(span=window.span)
    fixture = fixture_of(name, form, body, front, ways, kept, window, tall, touch, entered, cut, shut)
    doc = plan.build(fixture, 0)
    if doc["diagnostics"]:
        raise NoPlan(f"{name}: {doc['diagnostics'][:4]}")
    fronted = land and group(form, "wall")["material"] == "log"
    doc["placements"] = [{**p, "part": p["part"].split("_country")[0] if p["part"].startswith("window_") else p["part"].replace("_country_slim", "").replace("_country", "")} for p in doc["placements"]]
    shift = (body.west, body.north)
    outer = bree_crowns.outer_rows(doc, shift)
    held = {row["key"] for row in outer}
    wall, lining = group(form, "wall"), group(form, "lining")
    ground: dict[str, list[dict]] = {side: [] for side in SIDES}
    sample: dict = {}
    inner = [bree_crowns._compact_placement(p, *shift, True) for p in doc["placements"] if p["key"] not in held and p["layer"] == "walls" and int(p.get("storey", 0)) == 0
             and p["role"] in ("interior", "frame", "solid", "exterior", "detail") and p["shape"] == "box"]
    for row in inner:
        if row["role"] == "interior" or "/fill-" in row["key"] or "/reveal-" in row["key"]:
            row.update(material=board_of(lining["material"]), colour=lining["colour"])
    for row in [r for r in outer if r.get("ground")] + inner:
        if "/reveal-" in row["key"]:
            row.update(material=board_of(lining["material"]), colour=lining["colour"])
        elif row["part"] in ("wall", "wall_half", "plain_end") and row["role"] != "interior" and "/fill-" not in row["key"]:
            row["colour"] = wall["colour"]
        side = side_of(row["key"], body)
        if row["part"] == "plinth":
            row["origin"][1], row["size"][1] = round((PLINTH_TOP - FOOT_DEEP) / 2, 4), PLINTH_TOP + FOOT_DEEP
            sample = sample or row
            if side not in touch:
                continue
        if "corners" in wall and "/fill-" in row["key"] and row["part"] in ("wall", "wall_half", "plain_end"):
            row.update(material=board_of(wall["material"]), colour=wall["colour"])
        row = trimmed(row, side, body, touch)
        if row is None:
            continue
        within = row["role"] == "interior" or "/reveal-" in row["key"]
        skin = lining if within else wall
        skinned = skin["material"] == "log" and (within or not fronted) and side not in touch and (row["part"] in ("wall", "wall_half", "plain_end") or "/reveal-" in row["key"]) and not row["key"].startswith("post/")
        if skinned and "trunks" in form:
            ground[side] += living_wood.upright(row, side, within, choice(form, "trunks"))
        else:
            ground[side] += logged(row, side, within, small(form), skin.get("logs", LOG_COLOUR)) if skinned else [row]
    for way in ways:
        if way.compact:
            frame_door(ground, body, way, tall)
    for side in SIDES:
        if sample and side not in touch:
            ground[side] += foot_rows(side, body, ways, touch, sample)
    for way in ways:
        if way.side not in touch:
            ground[way.side] += door_rows(form, way.side, way, body.line(way.side))
    ground = {side: whole_openings.round_lights(rows, side, body.line(side), window.wide, window.head - window.foot) if shape_of(form, side) == "round" else rows for side, rows in ground.items()}
    if bay := choice(form, "work_bay"):
        if bay != choice(form, "hearth") or bay in touch or any(way.side == bay for way in (*ways, *kept)):
            raise NoPlan("a workshop bay needs a stove on an outside wall without a way")
        low, high = body.reach(bay)
        face = body.line(bay)
        span = high - low - 2 * POST_WIDE
        half = min(0.74, span * 0.18)
        if half < 0.4 or tall < 2.4:
            raise NoPlan("the bay needs room for a through-wall stove and a hanging hide")
        middle = (low + high) / 2
        long = span / 2 - half
        rows = [row for row in ground[bay] if row["key"].startswith("post/") or row["part"] == "plinth"]
        for within, skin, thick, at in ((False, wall, SKIN, face - SKIN / 2), (True, lining, WALL - SKIN, face - (WALL + SKIN) / 2)):
            row = box(bay, "bay/lining" if within else "bay/wall", "wall", middle - half - long / 2, tall / 2, at,
                      (long, tall, thick), board_of(skin["material"]), skin["colour"], role="interior" if within else "exterior")
            rows.extend(logged(row, bay, within, True, skin.get("logs", LOG_COLOUR)) if skin["material"] == "log" and (within or not fronted) else [row])
        over = box(bay, "bay/over-stove", "wall", middle, (whole_openings.HOB + tall) / 2, face - (WALL + SKIN) / 2, (2 * half, tall - whole_openings.HOB, WALL - SKIN),
                   board_of(lining["material"]), lining["colour"], role="interior")
        rows.extend(logged(over, bay, True, True, lining.get("logs", LOG_COLOUR)) if lining["material"] == "log" else [over])
        ground[bay] = rows + whole_openings.workshop(bay, face, middle, tall, half, long, outside=window == OUTSIDE_WINDOW)
    if "splits" in form:
        ground = split_boards.split(form["key"], ground, body, tall, ways, touch, choice(form, "splits"), span_of)
    if fronted:
        for side in SIDES:
            if side not in touch:
                log_front(ground, side, body.line(side), tall)
    roof = [row for row in outer if not row.get("ground")]
    for row in roof:
        if row["part"] in ("gable", "mono_wall", "dormer_wall"):
            row["colour"] = wall["colour"]
    if pattern in ("patched", "squared"):
        if touch or len(ways) != 1 or kept or ridge_of(form, front) != "x":
            raise NoPlan("the pasture front needs one north doorway and a free-standing east-west ridge")
        braced = pattern == "squared"
        pasture.walls(ground, body, PLINTH_TOP, tall, braced)
        roof = pasture_roof.pitched(roof, ways[0], -body.north, choice(form, "roof_overhang"))
    if "sign" in form:
        ground[choice(form, "sign")["side"]] += whole_sign.hung(choice(form, "sign"), body, ways, ground[choice(form, "sign")["side"]], roof)
    if "chimney" in form:
        breast, stack = cold_chimney(form, body, doc, roof, fixture, [*ways, *kept])
        ground[choice(form, "chimney")] += breast
        roof = roof + stack
    if "gable_light" in form:
        if choice(form, "gable_light") in touch:
            raise NoPlan(f"gable_light is {choice(form, 'gable_light')!r}: the next room stands against this wall")
        roof = open_roof.lit(roof, body, choice(form, "gable_light"), tall, choice(form, "roof_pitch"))
    if "ceiling" in form:
        roof = open_roof.opened(form, body, tall, ridge_of(form, front), roof)
    return Laid(doc, roof, ground)


def body_of(form: dict, size: tuple[float, float], touch: tuple[str, ...]) -> Body:
    said = choice(form, "body") or FITTED.get(form["key"])
    half = {"west": size[0] * CELL / 2, "east": size[0] * CELL / 2, "north": size[1] * CELL / 2, "south": size[1] * CELL / 2}
    if said:
        return Body(**said)
    return Body(**{side: line + (0.0 if side in touch else STANDS_OUT) for side, line in half.items()})


def inner_line(side: str, body: Body, touch: tuple[str, ...], thin: bool = False) -> float:
    return round(body.line(side) - (SKIN + PARTY_BACK if side in touch else SKIN if thin else WALL), 4)


def beams(form: dict, body: Body, tall: float) -> list[dict]:
    count = choice(form, "beams", 0)
    low, high = body.reach("north")
    return [{"key": f"roof/beam-{i}", "part": "gable_beam", "shape": "box", "role": "detail", "layer": "roof", "origin": [round(low + (high - low) * (i + 1) / (count + 1), 4), round(tall + 0.16, 4), body.middle[1]],
             "size": [round(body.size[1] - 2 * WALL, 4), 0.32, 0.32], "yaw": 90.0, "pitch": 0.0, "material": TIMBER} for i in range(count)]


def seated(ground: dict[str, list[dict]], ways: list[Way]) -> tuple[list[dict], dict[str, dict]]:
    rows, sides = [], {}
    for side, held in ground.items():
        way = next((way for way in ways if way.side == side), None)
        sides[side] = {"way": list(way.window) if way else [], "out": 0.0, "rows": list(range(len(rows), len(rows) + len(held)))}
        rows += held
    return rows, sides


def inside(room: str, size: tuple[float, float], ways: list[Way], kept: list[Way], touch: tuple[str, ...] = ()) -> dict:
    form = forms()[room]
    whole_record.checked(room, form)
    asked_for(room, form, touch)
    body, tall = body_of(form, size, touch), float(choice(form, "tall"))
    front = (ways or kept)[0].side
    whole = not small(form)
    made = laid(room, form, body, front, ways, kept, tall, INSIDE_WINDOW, touch, whole)
    if "provisions" in form or "meat_rail" in form:
        pasture_dress.install(made.ground, body, tall, choice(form, "hearth"), choice(form, "provisions"), choice(form, "meat_rail"))
    within = [inner_line(side, body, touch, "splits" in form) for side in Body._fields]
    if "trough" in form:
        made.ground["south"] += water_trough.standing(choice(form, "trough"), within, [*ways, *kept])
    if "puddle" in form:
        made.ground["south"] += floor_water.lying(choice(form, "puddle"), within, [*ways, *kept])
    if "trunk_tables" in form:
        for side, rows in living_wood.tables(choice(form, "trunk_tables"), within, [*ways, *kept], tall, choice(form, "trunks")).items():
            made.ground[side] += rows
    if "mirror" in form:
        made.ground[choice(form, "mirror")] += living_wood.mirror(choice(form, "mirror"), within, [*ways, *kept], touch)
    ground, sides = seated(made.ground, ways)
    lining, wall = group(form, "lining"), group(form, "wall")
    crown = broken_roof.shut({"placements": made.roof + beams(form, body, tall)})
    found = {"schema": SCHEMA, "key": f"whole-{room}", "family": P.DEFAULT_FAMILY, "whole": True, "old": choice(form, "state") != "kept", "rooms": [ROOM], "size": list(size), "offsets": [[0, 0]],
             "wall_top": tall, "body": [round(v, 4) for v in body], "inside": within, "finish": {"lining": board_of(lining["material"]), "inside_colour": lining["colour"], "material": board_of(wall["material"]),
                                                                                "colour": wall["colour"], "framing": []},
             **crown, "frames": {ROOM: sides}, "miniature_ground": ground}
    if view := choice(form, "view"):
        for row in ground:
            if row["part"] in ("blind_glass", "bay_light"):
                row["view"] = view
                row["plains"] = choice(form, "plains", False)
    if "hearth" in form:
        found["hearth"] = {"side": form["hearth"]["is"], "at": [round(v, 2) for v in hearth_at(form, body, HEARTH_IN + WALL - STANDS_OUT)]}
    if "shelves" in form:
        found["shelves"] = form["shelves"]["is"]
    if "bare_earth" in form:
        soil = choice(form, "bare_earth")
        depth = soil["door_depth"]
        if whole or depth <= 0 or not ways or any(radius <= 0 for radius in soil["around"].values()):
            raise NoPlan(f"{room}: bare earth needs a fitted floor, a doorway and positive patch sizes")
        thresholds = []
        for way in ways:
            axis, sign, _ = SIDES[way.side]
            along = way.at - way.width / 2
            edge = sign * inner_line(way.side, body, touch) - (depth if sign > 0 else 0)
            thresholds.append([edge, along, depth, way.width] if axis == "x" else [along, edge, way.width, depth])
        found["bare_earth"] = {"thresholds": thresholds, "around": soil["around"]}
    if "ceiling" in form:
        found["clear_ceiling"] = True
    if "trunk_tables" in form:
        found["stands"] = living_wood.footprints(ground)
    if not whole:
        found["small"] = True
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


def land_rows(room: str, form: dict, made: Laid, shift: float) -> list[dict]:
    rows = []
    for row in broken_roof.shut({"placements": made.roof})["placements"] + [row for side in made.ground.values() for row in side if row["role"] != "interior"] + dark(made, form):
        row = {name: value for name, value in row.items() if name != "ground"}
        if "/fill-" in row["key"]:
            row.update(material=board_of(group(form, "wall")["material"]), colour=group(form, "wall")["colour"])
        rows.append({**row, "key": f"{room}/{row['key']}", "origin": [round(row["origin"][0] + shift, 4), *row["origin"][1:]]})
    return rows


def shut_side(room: str, side: str, opened: list[dict], plain: list[dict], hung: list[dict]) -> list[dict]:
    head = f"{room}/{side}/"
    if [row for row in opened if not row["key"].startswith(head)] != [row for row in plain if not row["key"].startswith(head)]:
        raise NoPlan(f"{room}: more than the {side} side changes with its doorway")
    wall = [row for row in plain if row["key"].startswith(head)]
    foot = next(row for row in wall if row["part"] == "plinth")
    drops = [row["key"] for row in hung if row["yaw"] == SIDES[side][2]]
    return [{**foot, "key": f"{head}shut", "way": [room, side], "drops": drops}, *(row for row in wall if row is not foot)]


def doorways_held(doors: list[Way], spans: list[tuple[Seen, float]], long: float) -> dict[str, list[Way]]:
    """The doorways of the home by the room whose own wall holds them."""
    held: dict[str, list[Way]] = {seen.room: [] for seen, _ in spans}
    for way in doors:
        if way.side in ("north", "south"):
            left, found = -long / 2, []
            for seen, wide in spans:
                if left - 0.001 <= way.at - way.width / 2 and way.at + way.width / 2 <= left + wide + 0.001:
                    found.append(seen.room)
                left += wide
        else:
            found = [spans[0 if way.side == "west" else -1][0].room]
        if len(found) != 1:
            raise NoPlan(f"the doorway {way.side} of the home stands in the wall of no one room of {', '.join(held)}")
        held[found[0]].append(way)
    return held


def spans_settled(doors: list[Way], spans: list[tuple[Seen, float]], long: float, front: str) -> list[tuple[Seen, float]]:
    """The line between two rooms of a home moves by what the wall with the doorway lacks for its windows. The plot and the doorway stay."""
    settled = list(spans)
    for i, (seen, _) in enumerate(spans):
        for way in doorways_held(doors, settled, long)[seen.room]:
            if way.side not in ("north", "south"):
                continue
            form = forms()[seen.room]
            count = windows_on(form, way.side, front, ())
            low = -long / 2 + sum(wide for _, wide in settled[:i])
            inset = POST_WIDE + 0.05
            runs = beside(low + inset, low + settled[i][1] - inset, way.side, [way._replace(compact=True)])
            glass = shaped(OUTSIDE_WINDOW, shape_of(form, way.side))
            held = [holds(end - start, glass) for start, end in runs]
            if sum(held) >= count:
                continue
            lack = {at: (held[end] + 1) * (glass.span + APART) - APART - (runs[end][1] - runs[end][0])
                    for at, end in ((i - 1, 0), (i + 1, -1)) if 0 <= at < len(spans)}
            if not lack:
                continue
            beside_it = min(lack, key=lack.get)
            more = round(lack[beside_it] + 0.01, 2)
            settled[i] = (seen, settled[i][1] + more)
            settled[beside_it] = (settled[beside_it][0], settled[beside_it][1] - more)
    return settled


def on_the_land(members: list[Seen], kept: dict[str, list[str]], look: homes.Look, front: str, spans: list[tuple[Seen, float]], held: dict[str, list[Way]], deep: float, hung: list[dict], cut: float, lift: float) -> tuple[list[dict], list[dict]]:
    rows, shut, left = [], [], -sum(wide for _, wide in spans) / 2
    for seen, wide in spans:
        form = forms()[seen.room]
        inner = body_of(form, seen.size, ())
        shown = deep if len(members) == 1 else deep * min(1.0, inner.size[1] / max(body_of(forms()[other.room], other.size, ()).size[1] for other in members))
        shift = left + wide / 2
        left += wide
        ways = [way._replace(at=way.at - (shift if way.side in ("north", "south") else 0.0)) for way in held[seen.room]]
        body = Body(wide / 2, wide / 2, shown / 2, shown / 2)
        touch = tuple(side for side, shared in (("west", seen != members[0]), ("east", seen != members[-1])) if shared)
        ways = [fit_door(body, way, windows_on(form, way.side, front, touch), shaped(OUTSIDE_WINDOW, shape_of(form, way.side))) for way in ways]
        tall = max(look.high * float(choice(form, "tall")) / max(float(choice(forms()[other.room], "tall")) for other in members), look_high(ways) + 0.45, 2.45) + lift
        made = laid(seen.room, form, body, front, ways, [], tall, OUTSIDE_WINDOW, touch, False, cut, land=True)
        opened = land_rows(seen.room, form, made, shift)
        rows += opened
        for side in kept.get(seen.room, []):
            others = [way for way in ways if way.side != side]
            if others != ways:
                plain = laid(seen.room, form, body, front, others, [], tall, OUTSIDE_WINDOW, touch, False, cut, side, land=True)
                shut += shut_side(seen.room, side, opened, land_rows(seen.room, form, plain, shift), hung)
    return rows + hung, shut


def outside(home: dict, members: list[Seen], kept: dict[str, list[str]]) -> dict:
    """The house as the land shows it: the forms of its rooms, laid at the size of its site, with the door where its way is."""
    look, front = homes.Look.from_saved(home["look"]), home["door_side"]
    if look.extra_doors:
        openings = tuple((word, 0.0) for word in look.extra_doors if word not in dict(look.doorways))
        look = replace(look, doorways=(*look.doorways, *openings), extra_doors=())
    long = look.length if (look.front == "long") == (front in ("north", "south")) else look.depth
    deep = look.depth if long == look.length else look.length
    own = homes.laid(look, home["look"]["seed"], front)["placements"]
    doors = seen_doors(look, front)
    spans = spans_settled(doors, share(members, "x", long), long, front)
    held = doorways_held(doors, spans, long)
    leaves = [row for row in home["placements"] if row["part"] == "door_leaf"]
    if len(leaves) > 1:
        raise NoPlan(f"{len(leaves)} leaves hang in the doorway of the home on the land; a doorway has one")
    entered = next((seen.room for seen, _ in spans if any(way.side == front for way in held[seen.room])), members[0].room)
    leaves = [door_iron.mounted(row, door_iron.style_of(group(forms()[entered], "wall")["material"], choice(forms()[entered], "wall_pattern") == "patched"), home["leaf_kind"]) for row in leaves]
    states = {choice(forms()[seen.room], "state") != "kept" for seen in members}
    if len(states) > 1:
        raise NoPlan("one house on the land is worn as a whole: its rooms must be of one state")
    hung = [row for row in own if "/hall/" in row["key"]] + leaves
    reach = min(trimmable(forms()[seen.room]) for seen in members)
    (rows, shut), _, _ = door_view.cleared(lambda cut, lift: on_the_land(members, kept, look, front, spans, held, deep, hung, cut, lift), lambda made: door_view.lack(made[0]), reach)
    return {**{name: value for name, value in home.items() if name not in ("placements", "shut")}, "key": "whole-" + "-".join(seen.room for seen in members), "old": states.pop(), "placements": rows, **({"shut": shut} if shut else {})}


def fit_door(body: Body, way: Way, count: int, glass: Glass = OUTSIDE_WINDOW) -> Way:
    """Reserve the standard bay where possible, or let its jambs meet the wall directly."""
    low, high = body.reach(way.side)
    end = min(way.at - low, high - way.at)
    if end < (way.width + JAMBS) / 2 - 1e-6:
        raise NoPlan(f"the {way.side} doorway and its jambs reach past the plot")
    inset = POST_WIDE + 0.05
    runs = beside(low + inset, high - inset, way.side, [way])
    if end + 1e-6 >= span_of(way) / 2 + POST_WIDE and sum(holds(b - a, glass) for a, b in runs) >= count:
        return way
    return way._replace(compact=True)


def frame_door(ground: dict[str, list[dict]], body: Body, way: Way, tall: float) -> None:
    """Cut the exterior skin and any corner infill at the real jambs. Keep the land's hall, threshold and leaf."""
    side = way.side
    along = 0 if side in ("north", "south") else 2
    face = body.line(side)
    sign = SIDES[side][1]
    half = span_of(way) / 2
    low, high = way.at - half, way.at + half
    head = min(tall, way.height + LINTEL)

    def pieces(row: dict) -> list[dict]:
        corner = row["key"].startswith("post/") and sign * row["origin"][2 - along] >= face - POST_WIDE
        if not corner and not row["key"].startswith(side + "/"):
            return [row]
        axis = along if row["yaw"] % 180 == 0 else 2 - along
        centre, radius = row["origin"][along], row["size"][axis] / 2
        start, end = centre - radius, centre + radius
        if end <= low or start >= high:
            return [row]
        if row["part"] == "brace":
            return []
        if row["part"] not in ("wall", "wall_half", "plain_end", "vale_log", "post_outside", "sill_beam", "stud", "mid_rail", "top_rail"):
            raise NoPlan(f"the {side} jambs would cut {row['key']}")
        kept = []
        for suffix, a, b in (("low", start, low), ("high", high, end)):
            if b - a < 0.001:
                continue
            piece = {**row, "key": row["key"] + "/" + suffix, "origin": list(row["origin"]), "size": list(row["size"])}
            piece["origin"][along] = round((a + b) / 2, 4)
            piece["size"][axis] = round(b - a, 4)
            kept.append(piece)
        foot, top = (row["origin"][1] + sign * row["size"][1] / 2 for sign in (-1, 1))
        a, b = max(start, low), min(end, high)
        if top - max(foot, head) >= (LOG_LEAST if row["part"] == "vale_log" else 0.001) and b - a >= 0.001:
            piece = {**row, "key": row["key"] + "/over", "origin": list(row["origin"]), "size": list(row["size"])}
            piece["origin"][along], piece["origin"][1] = round((a + b) / 2, 4), round((max(foot, head) + top) / 2, 4)
            piece["size"][axis], piece["size"][1] = round(b - a, 4), round(top - max(foot, head), 4)
            kept.append(piece)
        return kept

    for wall, rows in ground.items():
        ground[wall] = [piece for row in rows for piece in pieces(row)]
    for name, at in (("left", low + JAMBS / 4), ("right", high - JAMBS / 4)):
        ground[side].append(box(side, "door/jamb-" + name, "door", at, head / 2, face - WALL / 2 + 0.05, (JAMBS / 2, head, WALL + 0.1), TIMBER, role="frame"))
    ground[side].append(box(side, "door/lintel", "door", way.at, (way.height + head) / 2, face - WALL / 2 + 0.05, (way.width, head - way.height, WALL + 0.1), TIMBER, role="frame"))


def dark(made: Laid, form: dict) -> list[dict]:
    return [row for row in broken_roof.shut({"placements": made.roof}).get("board", [])] if "roof_broken" in form else []


def look_high(ways: list[Way]) -> float:
    return max((way.height for way in ways), default=0.0)


def seen_doors(look: homes.Look, front: str) -> list[Way]:
    wide, high = homes.table()["doors"][look.door]
    turn = homes.FACING[front] - homes.SIDES[homes.front_of(look)]
    ways = []
    for word, at in [("front", look.shift), *look.doorways]:
        local = homes.wall_of(look, word)
        x, _, z = homes.turned(homes.turned((at, 0.0, homes.halves(look)[local]), homes.SIDES[local]), turn)
        side = homes.COMPASS[(homes.LOCAL_SIDES.index(word) + homes.COMPASS.index(front)) % 4]
        ways.append(Way(side, round(x if side in ("north", "south") else z, 4), wide, high))
    return ways


class Look(NamedTuple):
    """What a house shows that must be the same on both of its sides."""
    windows: tuple[tuple[str, int], ...]
    gable_windows: int
    holes: int
    chimneys: int
    dormers: int
    covers: tuple[str, ...]
    gables: int
    old: bool


def look_of(rows: list[dict], old: bool) -> Look:
    glass = [row["key"] for row in rows if row["part"] == "blind_glass"]
    ground = [next(word for word in key.split("/") if word in SIDES) for key in glass if "roof/" not in key]
    named = {row["key"].split("roof/", 1)[1].split("/")[1] for row in rows if "roof/" in row["key"] and "/hole-" in row["key"]}
    return Look(tuple((side, ground.count(side)) for side in SIDES), len(glass) - len(ground), len(named), sum(row["part"] in STACKS for row in rows),
                sum(row["part"] == "dormer_wall" for row in rows), tuple(sorted({row["material"] for row in rows if row["part"] == "roof_plane"})),
                sum(row["part"] == "gable" for row in rows), old)
