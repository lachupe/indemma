"""The least inside size of a one-plan house, from what has to stand and be walked in it."""
from __future__ import annotations

import functools
import json
import math
import re
import statistics
from collections import deque
from pathlib import Path
from typing import NamedTuple

from bake.room_rules.room_facts import props_shown
from tools.house_lab import whole_plan
from tools.house_lab.whole_plan import INSIDE_WINDOW, SIDES, Body, Way

ROOT = Path(__file__).resolve().parents[2]
NUMBER = r"([0-9.]+)"
OWNED = {
    "arranged_most": ("src/runtime/rooms/prop_arrangement.gd", r"const MOST: int = ([0-9]+)"),
    "figure_wide": ("src/runtime/bodies/entity_view.gd", rf"const BODY_WIDTH: float = {NUMBER}"),
    "flat": ("src/runtime/houses/whole_house.gd", rf"const FLAT: float = {NUMBER}"),
    "figure_high": ("src/runtime/ground/settlement_houses.gd", rf"const FIGURE_HEIGHT: float = {NUMBER}"),
    "entry_reach": ("src/runtime/world/room_occupants.gd", rf"const ENTRY_RADIUS: float = {NUMBER}"),
    "at_door": ("src/runtime/houses/whole_house.gd", rf"const AT_DOOR: float = {NUMBER}"),
    "glass_near": ("src/runtime/houses/whole_house.gd", rf"const GLASS_NEAR: float = {NUMBER}"),
    "pitch": ("src/runtime/world/camera_rig.gd", rf"var pitch: float = {NUMBER}"),
    "eye": ("src/runtime/world/first_person_view.gd", rf"const EYE: float = {NUMBER}"),
    "eye_fov": ("src/runtime/world/first_person_view.gd", rf"camera\.fov = {NUMBER}"),
    "stand_clear": ("src/runtime/houses/house_furniture.gd", rf"point\.distance_to\(area\.stand\) < {NUMBER} \* area\.play_scale"),
    "bench_long": ("src/runtime/houses/house_furniture.gd", rf'"Bench", at, axis\.x != 0, Vector2\({NUMBER}, '),
    "bench_deep": ("src/runtime/houses/house_furniture.gd", rf'"Bench", at, axis\.x != 0, Vector2\([0-9.]+, {NUMBER}\)'),
    "set_long": ("src/runtime/houses/house_furniture.gd", rf'"TableSet", Vector3\(x \* 3\.9, 0, z \* 3\.9\), x == z, Vector2\({NUMBER}, '),
    "set_deep": ("src/runtime/houses/house_furniture.gd", rf'"TableSet", Vector3\(x \* 3\.9, 0, z \* 3\.9\), x == z, Vector2\([0-9.]+, {NUMBER}\)'),
}
MARGIN = 0.1
SPACING = 0.2
STEP = 0.2
FIRST, LAST = 4.0, 15.0
ASPECT = 16 / 9
DOOR_DEEP = 1.2
TRIES, BUDGET = 8, 120
FAR = 0.25
OFF_FLOOR = ("cobweb", "key_rack", "guild_banner", "sign_trade")
SET_BY = {"hearth": "hearth", "shelf": "shelves"}
SEATS = ("chair", "bench", "stool")
HAND = tuple(ROOT / "data" / "overlays" / name for name in ("readings.json", "layout_hand.json"))
HAND_REPLACES = ("reading", "flag")
HAND_FIELDS = ("add", "hand", "suppress")


class Thing(NamedTuple):
    name: str
    radius: float
    high: float
    place: str
    side: str = ""


class Block(NamedTuple):
    x: float
    z: float
    half_x: float
    half_z: float
    round: bool
    high: float

    def gap(self, x: float, z: float) -> float:
        if self.round:
            return math.hypot(x - self.x, z - self.z) - self.half_x
        return math.hypot(max(abs(x - self.x) - self.half_x, 0.0), max(abs(z - self.z) - self.half_z, 0.0))

    def meets(self, other: Block) -> bool:
        if self.round and other.round:
            return math.hypot(self.x - other.x, self.z - other.z) < self.half_x + other.half_x - 0.01
        if self.round:
            return other.gap(self.x, self.z) < self.half_x - 0.01
        if other.round:
            return self.gap(other.x, other.z) < other.half_x - 0.01
        return abs(self.x - other.x) < self.half_x + other.half_x - 0.01 and abs(self.z - other.z) < self.half_z + other.half_z - 0.01


@functools.cache
def numbers() -> dict[str, float]:
    found = {}
    for name, (path, pattern) in OWNED.items():
        hit = re.search(pattern, (ROOT / path).read_text(encoding="utf-8"))
        if not hit:
            raise whole_plan.NoPlan(f"{path} no longer says {name} as the sizing reads it")
        found[name] = float(hit.group(1))
    return found


@functools.cache
def catalogue() -> dict:
    return json.loads((ROOT / "data" / "props" / "rules.json").read_text(encoding="utf-8"))["kinds"]


@functools.cache
def hand_rooms() -> dict[str, dict]:
    """What the hand layers say of the things of each room, by its key on the map; the later layer wins a field."""
    found: dict[str, dict] = {}
    for path in HAND:
        for key, entry in json.loads(path.read_text(encoding="utf-8"))["rooms"].items():
            found.setdefault(key, {}).update({field: entry[field] for field in HAND_FIELDS if field in entry})
    return found


def shown_in(record: dict, stated: dict) -> list[dict]:
    """The things of a room as the game shows them, the hand's included before a bake has carried them into the world:
    where the hand adds things, the bake leaves the reading's and the flags' out (bake/props/decide.py)."""
    look = {**(record.get("look") or {}), **stated}
    if look.get("add"):
        look["baked_props"] = [item for item in look.get("baked_props") or [] if item.get("origin") not in HAND_REPLACES]
    return props_shown.shown_items("", look)


def clears_floor(item: dict, name: str) -> bool:
    """Exact wall pieces hang from their base. Keep anything within reach of the player in the fit."""
    if not item.get("pieces"):
        return False
    if item.get("anchor") == "wall":
        return float(item.get("up", 0.0)) >= numbers()["figure_high"]
    return item.get("anchor") == "floor" and name == "rug" and 0.0 < float(item.get("height", 0.0)) <= numbers()["flat"]


def things_of(record: dict, form: dict) -> list[Thing]:
    found = []
    shown = shown_in(record, hand_rooms().get(form.get("key", ""), {}))
    set_by = SET_BY if any(re.split("[@:]", item["prop"])[0] == "hearth" for item in shown) else {**SET_BY, "stove": "hearth"}
    for item in shown:
        name, _, side = item["prop"].partition("@")
        name = name.split(":")[0]
        if name in OFF_FLOOR or clears_floor(item, name) or ("at" in item and "size" not in form):
            continue
        spec = catalogue().get(name, {})
        pieces = spec.get("pieces", [])
        high = max((piece.get("height", 0.0) for piece in pieces), default=0.0)
        thing = Thing(name, float(spec.get("footprint", 0.5)), float(high), spec.get("place", "wall"), side if side in SIDES else form.get(set_by.get(name, ""), {}).get("is", ""))
        count = 1
        if whole_plan.small(form) and "at" not in item and item.get("origin") != "seeded":
            count = max(1, int(item.get("stand", item.get("n", 1))))
            if "stand" not in item and (isinstance(spec.get("arranged"), dict) or spec.get("arranged")):
                count = min(count, int(numbers()["arranged_most"]))
        found.extend([thing] * count)
    return found


def furniture_of(record: dict, kind: str, things: list[Thing]) -> str:
    """What the client adds of itself (house_furniture.gd purpose()): benches beside a table, or a table set."""
    rows = json.loads((ROOT / "data" / "vocab" / "room_words.json").read_text(encoding="utf-8"))
    words = record.get("text", "")

    def said(name: str) -> bool:
        return re.search(pattern_of(rows, f"house_furniture.{name}"), words, re.IGNORECASE) is not None

    if kind == "stable":
        return "stable"
    if said("DINING") or (said("TABLES") and said("SEATS")):
        return "sets"
    names = {thing.name for thing in things}
    return "benches" if "table" in names and not names & set(SEATS) else ""


def pattern_of(doc: object, name: str) -> str:
    stack = [doc]
    while stack:
        here = stack.pop()
        if isinstance(here, dict):
            if name in here:
                held = here[name]
                return held if isinstance(held, str) else held.get("pattern") or held.get("rx") or next(value for value in held.values() if isinstance(value, str))
            stack.extend(here.values())
        elif isinstance(here, list):
            stack.extend(here)
    raise whole_plan.NoPlan(f"the room words no longer hold {name}")


def arrival(body: Body, way: Way) -> tuple[float, float]:
    axis, sign, _ = SIDES[way.side]
    out = min(numbers()["entry_reach"], body.line(way.side) - whole_plan.WALL - numbers()["at_door"])
    return (way.at, sign * out) if axis == "z" else (sign * out, way.at)


class Room:
    def __init__(self, form: dict, body: Body, ways: list[Way], kept: list[Way], solids: tuple[Block, ...] = ()) -> None:
        self.doors = [*ways, *kept]
        self.west, self.east, self.north, self.south = (line - whole_plan.WALL for line in body)
        self.body = body
        front = (ways or kept)[0].side
        self.glass = [(side, at) for side in SIDES if (count := whole_plan.windows_on(form, side, front, ()))
                      for at in whole_plan.spots(count, body, side, ways, kept, INSIDE_WINDOW, whole_plan.small(form))]
        clear = (whole_plan.DOOR_SPANS[1] + INSIDE_WINDOW.span) / 2 + whole_plan.APART
        if whole_plan.small(form) and any(abs(at) < clear - 1e-6 for _, at in self.glass):
            raise whole_plan.NoPlan("a window has no pier between it and the middle of its wall")
        self.solids = solids
        self.arrivals = [arrival(body, way) for way in self.doors]

    def line(self, side: str) -> float:
        return getattr(self, side)

    def holds(self, block: Block, placed: list[Block], table: Block | None = None) -> bool:
        if block.x - block.half_x < -self.west - 1e-6 or block.x + block.half_x > self.east + 1e-6:
            return False
        if block.z - block.half_z < -self.north - 1e-6 or block.z + block.half_z > self.south + 1e-6:
            return False
        if table is not None and block.gap(0.0, 0.0) < numbers()["stand_clear"] - 1e-6:
            return False
        if any(block.meets(other) for other in (*placed, *self.solids) if other is not table):
            return False
        for way in self.doors:
            if self.before(block, way.side, way.at, way.width / 2, DOOR_DEEP):
                return False
        if any(self.before(block, side, at, INSIDE_WINDOW.wide / 2, numbers()["glass_near"]) for side, at in self.glass):
            return False
        return not self.hides(block)

    def before(self, block: Block, side: str, at: float, half: float, deep: float) -> bool:
        axis, sign, _ = SIDES[side]
        along, half_along = (block.x, block.half_x) if axis == "z" else (block.z, block.half_z)
        out, half_out = (block.z, block.half_z) if axis == "z" else (block.x, block.half_x)
        return out * sign + half_out > self.line(side) - deep + 1e-6 and abs(along - at) < half_along + half - 1e-6

    def hides(self, block: Block) -> bool:
        """The figure's middle behind a thing from the orbit camera, or the eye's view filled on arrival."""
        high, middle = block.high, numbers()["figure_high"] / 2
        if high > middle:
            clear = (high - middle) / math.tan(numbers()["pitch"])
            if any(block.gap(x, z) < clear - 1e-6 for x, z in ((0.0, 0.0), *self.arrivals)):
                return True
        if high > numbers()["eye"] / 2:
            quarter = math.atan(math.tan(math.radians(numbers()["eye_fov"]) / 2) * ASPECT) / 2
            wide = max(block.half_x, block.half_z)
            return any(math.hypot(block.x - x, block.z - z) < wide / math.tan(quarter) for x, z in self.arrivals)
        return False

    def walked(self, placed: list[Block]) -> bool:
        reach = numbers()["figure_wide"] / 2 + MARGIN
        low_x, low_z = -self.west + reach, -self.north + reach
        wide, deep = int((self.east - reach - low_x) / SPACING) + 1, int((self.south - reach - low_z) / SPACING) + 1
        blocks = [*placed, *self.solids]

        def node(x: float, z: float) -> tuple[int, int]:
            return min(max(round((x - low_x) / SPACING), 0), wide - 1), min(max(round((z - low_z) / SPACING), 0), deep - 1)

        def free(i: int, j: int) -> bool:
            x, z = low_x + i * SPACING, low_z + j * SPACING
            return all(block.gap(x, z) >= reach - 1e-6 for block in blocks)

        start = node(0.0, 0.0)
        wanted = {node(x, z) for x, z in self.arrivals}
        if not free(*start) or not all(free(*end) for end in wanted):
            return False
        seen, queue = {start}, deque([start])
        while queue:
            i, j = queue.popleft()
            for step in ((i + 1, j), (i - 1, j), (i, j + 1), (i, j - 1)):
                if step not in seen and 0 <= step[0] < wide and 0 <= step[1] < deep and free(*step):
                    seen.add(step)
                    queue.append(step)
        beside = [any(solid.gap(low_x + i * SPACING, low_z + j * SPACING) <= reach + SPACING for i, j in seen) for solid in self.solids]
        return not wanted - seen and all(beside)


def steps(low: float, high: float) -> list[float]:
    if high < low:
        return []
    count = int((high - low) / SPACING + 1e-6)
    return sorted({round(low + i * SPACING, 3) for i in range(count + 1)} | {round(high, 3)})


def places(room: Room, thing: Thing) -> list[Block]:
    r = thing.radius
    xs, zs = (-room.west + r, room.east - r), (-room.north + r, room.south - r)
    spots: list[tuple[float, float]] = []
    if thing.place == "corner" and not thing.side:
        spots = [(x, z) for x in xs for z in zs]
    elif thing.side or thing.place in ("wall", "edge", "approach"):
        for side in [thing.side] if thing.side else SIDES:
            axis, sign, _ = SIDES[side]
            line = sign * (room.line(side) - r)
            along = steps(*(xs if axis == "z" else zs))
            along.sort(key=lambda value: -abs(value))
            spots += [(value, line) if axis == "z" else (line, value) for value in along]
    else:
        spots = [(x, z) for x in steps(*xs) for z in steps(*zs)]
        spots.sort(key=lambda spot: math.hypot(abs(spot[0]) - room.east / 2, abs(spot[1]) - room.south / 2))
    return [Block(x, z, r, r, True, thing.high) for x, z in spots]


def spread(found: list[Block]) -> list[Block]:
    every = max(1, len(found) // TRIES)
    return found[::every][:TRIES]


def beside_table(room: Room, table: Block, away: float, placed: list[Block]) -> list[Block]:
    long, deep = numbers()["bench_long"] / 2, numbers()["bench_deep"] / 2
    found = []
    for dx, dz in ((0, 1), (0, -1), (-1, 0), (1, 0)):
        bench = Block(table.x + dx * away, table.z + dz * away, deep if dx else long, long if dx else deep, False, 0.0)
        if room.holds(bench, [*placed, *found], table):
            found.append(bench)
        if len(found) == 2:
            break
    return found


def table_set(room: Room, placed: list[Block]) -> Block | None:
    long, deep = numbers()["set_long"] / 2, numbers()["set_deep"] / 2
    for turned in (False, True):
        hx, hz = (deep, long) if turned else (long, deep)
        for x in steps(-room.west + hx, room.east - hx):
            for z in steps(-room.north + hz, room.south - hz):
                block = Block(x, z, hx, hz, False, 0.0)
                if block.gap(0.0, 0.0) >= numbers()["stand_clear"] and room.holds(block, placed):
                    return block
    return None


class SearchExhausted(whole_plan.NoPlan):
    """The search stopped before it could rule out a placement."""


def arranged(room: Room, things: list[Thing], furniture: str) -> list[Block] | None:
    """One way of standing everything that leaves the walks open, or none found."""
    order = sorted(things, key=lambda thing: (not thing.side, thing.place == "quadrant", -thing.radius, thing.name))
    budget = BUDGET
    sampled = False

    def put(at: int, placed: list[Block]) -> list[Block] | None:
        nonlocal budget, sampled
        if at == len(order):
            added: list[Block] = []
            if furniture == "benches":
                table = next(block for block, thing in zip(placed, order, strict=True) if thing.name == "table")
                added = beside_table(room, table, next(thing.radius for thing in order if thing.name == "table"), placed)
                if len(added) < 2:
                    return None
            elif furniture == "sets" and sum(thing.name == "table" for thing in order) < 3:
                block = table_set(room, placed)
                if block is None:
                    return None
                added = [block]
            return [*placed, *added] if room.walked([*placed, *added]) else None
        fitting = [block for block in places(room, order[at]) if room.holds(block, placed)]
        if not fitting and not order[at].side:
            fitting = [block for block in places(room, order[at]._replace(place="wall")) + places(room, order[at]._replace(place="quadrant")) if room.holds(block, placed)]
        candidates = spread(fitting)
        sampled |= len(candidates) < len(fitting)
        for block in candidates:
            if budget <= 0:
                raise SearchExhausted(f"furniture search exhausted {BUDGET} placements at {order[at].name}")
            budget -= 1
            found = put(at + 1, [*placed, block])
            if found is not None:
                return found
        return None

    result = put(0, [])
    if result is None and sampled:
        raise SearchExhausted(f"furniture search exhausted its sample of {TRIES} placements per object")
    return result


def square(side: float) -> Body:
    half = round(side / 2 + whole_plan.WALL, 4)
    return Body(half, half, half, half)


def fault(form: dict, body: Body, ways: list[Way], kept: list[Way], things: list[Thing], furniture: str, solids: tuple[Block, ...] = ()) -> str:
    """Which demand a house of this body fails, or nothing."""
    try:
        room = Room(form, body, ways, kept, solids)
    except whole_plan.NoPlan as found:
        return f"walls: no real pier beside a doorway and its windows: {found}"
    if not room.walked([]):
        return "walk: no clear way from a doorway to the middle of the bare floor"
    for at in range(1, len(things) + 1):
        if arranged(room, things[:at], "") is None:
            return f"things: {things[at - 1].name} cannot stand off the doorways, the glass, the view and the walk"
    if furniture and arranged(room, things, furniture) is None:
        return f"furniture: the {'benches beside the table' if furniture == 'benches' else 'table set'} the client adds find no place"
    return ""


class Least(NamedTuple):
    side: float
    set_by: str


@functools.cache
def searched(form_text: str, ways: tuple[Way, ...], kept: tuple[Way, ...], things: tuple[Thing, ...], furniture: str, solids: tuple[Block, ...]) -> Least:
    form, side, last = json.loads(form_text), FIRST, "nothing: it holds at the smallest size tried"
    uncertain = None
    while side <= LAST + 1e-6:
        try:
            found = fault(form, square(side), list(ways), list(kept), list(things), furniture, solids)
        except SearchExhausted as error:
            uncertain, found = error, str(error)
        if not found:
            return Least(round(side, 1), last)
        side, last = side + STEP, found
    if uncertain:
        raise uncertain
    raise whole_plan.NoPlan(f"no inside size up to {LAST} m holds it: {last}")


def least(form: dict, ways: list[Way], kept: list[Way], things: list[Thing], furniture: str, solids: tuple[Block, ...] = ()) -> Least:
    return searched(json.dumps(form, sort_keys=True), tuple(ways), tuple(kept), tuple(things), furniture, solids)


def of_its_kind(things: list[Thing], kind: str) -> list[Thing]:
    """What the sizing counts in a house: what the room has, and what its kind is for where the room lacks it. Nothing here is drawn."""
    wanted = next((row["holds"] for row in whole_plan.rule("function").values() if kind in row["kinds"]), [])
    left, made = [thing.name for thing in things], list(things)
    for slot in wanted:
        held = next((name for name in slot if name in left), None)
        if held:
            left.remove(held)
        else:
            made += things_of({"look": {"baked_props": [{"prop": slot[0]}]}}, {})
    return made


def walls_of(form: dict, ways: list[Way], kept: list[Way]) -> float:
    """The least side whose walls carry their doorways and windows with a pier beside them."""
    side, last = FIRST, ""
    while side <= LAST + 1e-6:
        try:
            Room(form, square(side), ways, kept)
            return round(side, 1)
        except whole_plan.NoPlan as found:
            side, last = side + STEP, str(found)
    raise whole_plan.NoPlan(f"no wall up to {LAST} m carries its doorways and windows: {last}")


class Sized(NamedTuple):
    body: Body | None
    side: float
    word: str
    walls: float = 0.0
    use: float = 0.0
    allowance: float = 0.0


def sized(form: dict, cell: tuple[float, float], ways: list[Way], kept: list[Way], things: list[Thing], record: dict, solids: tuple[Block, ...] = ()) -> Sized:
    """The body of a room. A small one is as large as its walls need or its use does, with room to walk round what it holds; None is the whole cell."""
    stated, word = form.get("body"), whole_plan.choice(form, "size", "plain")
    said = form.get("body" if stated else "size", {})
    if (stated or "size" in form) and not any(said.get(how) for how in ("words", "ours", "elsewhere")):
        raise whole_plan.NoPlan("a size that is not the plain one needs the words that give it, or a reason")
    if word not in ("plain", "large", *whole_plan.rule("small sizes")):
        raise whole_plan.NoPlan(f"no size is called {word}")
    kind = form["kind"]["is"]

    def failed(body: Body, held: list[Thing]) -> str:
        return fault(form, body, ways, kept, held, furniture_of(record, kind, held), solids)

    if stated:
        body = Body(**stated["is"])
        found = failed(body, things)
        if found:
            raise whole_plan.NoPlan(f"the stated size is below the least: {found}")
        return Sized(body, round(min(body.size) - 2 * whole_plan.WALL, 2), word)
    if word not in whole_plan.rule("small sizes"):
        side = round(min(cell) * whole_plan.CELL + 2 * (whole_plan.STANDS_OUT - whole_plan.WALL), 2)
        found = failed(square(side), things)
        if found:
            raise whole_plan.NoPlan(f"the room is too small for what it holds: {found}")
        return Sized(None, side, word)
    held = of_its_kind(things, kind)
    walls, allowance = walls_of(form, ways, kept), whole_plan.rule("allowance")[word]
    use = least({**form, "windows": {"is": {}}}, ways, kept, held, furniture_of(record, kind, held), solids).side
    side = round(max(walls, use + 2 * allowance), 1)
    uncertain = None
    while True:
        try:
            found = failed(square(side), held)
        except SearchExhausted as error:
            uncertain, found = error, str(error)
        if not found:
            return Sized(square(side), side, word, walls, use, allowance)
        if side >= LAST and uncertain:
            raise uncertain
        if side >= LAST:
            raise whole_plan.NoPlan(f"no inside size up to {LAST} m holds it: {found}")
        side = round(side + STEP, 1)


def far(found: dict[str, Sized]) -> list[str]:
    """The rooms far from the middle size of the small houses called as they are."""
    small = whole_plan.rule("small sizes")
    computed = {word: [row.side for row in found.values() if row.body and row.walls and row.word == word] for word in small}
    every = [side for sides in computed.values() for side in sides]
    flagged = []
    for room, row in found.items():
        if row.body and every:
            usual = statistics.median(computed.get(row.word) or every)
            if abs(row.side - usual) > FAR * usual:
                flagged.append(room)
    return flagged
