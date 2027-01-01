from __future__ import annotations

import hashlib
import math
import os
from dataclasses import dataclass, field, replace

from bake.edges import plots_beside
from bake.edges.plots_beside import SIDES
from bake.inputs import folk, open_air, ring_course
from bake.room_rules.side_records import kit_house, plot_house
from bake.shared import hand_layer_files
from bake.shared.common import PROJECT
from bake.shared.grid import CELL_UNITS, LEVEL_HEIGHT
from bake.side_plan import side_hand

FOLDER = os.path.join("data", "house_kit", "plots")
LETTER = {"north": "n", "east": "e", "south": "s", "west": "w"}
SIDE = {letter: side for side, letter in LETTER.items()}
NEAR = 1.01
WHOLE_WITHIN = 2e-3
TRIES = 96
CHOICES = ("roofs", "paints", "accents", "patterns", "ridges")
RIDGES = ("x", "z")
STATED = {"paint": "paints", "accent": "accents", "pattern": "patterns"}
MOST_ALIKE = 1
CLOSED, LOW, FRONT, BOARD = "x", "l", "f", "b"
HIDDEN, HIDDEN_FRONT, PAINTED = "h", "g", "p"
BROKEN_ROOFS, ROOF_LAYOUTS = (kit_house.HOLED, kit_house.HALF), 4
ONE_TILE = (1, 1)


class NoPlot(ValueError):
    pass


@dataclass(frozen=True)
class Way:
    width: float
    height: float
    at: float = 0.0

    @property
    def word(self):
        aside = round(self.at * 100)
        return "%dx%d%s" % (round(self.width * 100), round(self.height * 100), "%s%d" % ("p" if aside > 0 else "m", abs(aside)) if aside else "")

    @classmethod
    def read(cls, word):
        sign = -1 if "m" in word else 1
        size, _, aside = word.replace("m", "p").partition("p")
        width, height = size.split("x")
        return cls(int(width) / 100, int(height) / 100, sign * int(aside or 0) / 100)


PAINTED_DOOR, NARROW_PAINTED_DOOR = Way(2.75, 3.4), Way(1.1, 2.6)


@dataclass(frozen=True)
class Plot:
    kind: str
    wall: str
    state: str
    people: str
    look: tuple
    storeys: int
    size: tuple
    cells: dict
    around: dict = field(default_factory=dict)
    closed: dict = field(default_factory=dict)
    front: tuple = ()
    spans: dict = field(default_factory=dict)
    hidden: dict = field(default_factory=dict)
    hidden_front: tuple = ()
    painted: tuple = ()
    higher: dict = field(default_factory=dict)
    roof: str = ""
    low: dict = field(default_factory=dict)

    @property
    def base(self):
        return replace(self, hidden={}, hidden_front=())

    @property
    def dressed_front(self):
        return self.front[1] if self.front and (self.front[2] or plot_house.table()["types"][self.kind].get("front")) else ""

    @property
    def gable_side(self):
        if self.front:
            return self.front[1]
        return self.painted[1] if self.painted and plot_house.table()["types"][self.kind].get("gable_front") else ""

    @property
    def painted_door(self):
        cell, side = self.painted
        axis = 0 if side in ("north", "south") else 1
        return PAINTED_DOOR if self.size[axis] * self.span(cell)[axis] > 1.0 - WHOLE_WITHIN else NARROW_PAINTED_DOOR

    def span(self, cell):
        return self.spans.get(cell, ONE_TILE)

    @property
    def parted(self):
        return len(self.cells) > 1 and (bool(self.spans) or any(abs(v - 1.0) > WHOLE_WITHIN for v in self.size))

    @property
    def tiles(self):
        return tuple(max(cell[axis] + self.span(cell)[axis] for cell in self.cells) for axis in (0, 1))

    @property
    def outline(self):
        return tuple(count * size for count, size in zip(self.tiles, self.size, strict=True))

    @property
    def offsets(self):
        first = next(iter(self.cells))
        doubled = [tuple(2 * (cell[axis] - first[axis]) + self.span(cell)[axis] - self.span(first)[axis] for axis in (0, 1)) for cell in self.cells]
        return [tuple(v / 2 if v % 2 else v // 2 for v in offset) for offset in doubled]

    def stretches(self, side):
        wide, deep = self.tiles
        found = []
        for cell in self.cells:
            (x, y), (across, along) = cell, self.span(cell)
            if {"west": x == 0, "south": y == 0, "east": x + across == wide, "north": y + along == deep}[side]:
                found.append((cell, *((x / wide, (x + across) / wide) if side in ("north", "south") else ((deep - y - along) / deep, (deep - y) / deep))))
        return found

    @property
    def name(self):
        cells = [".".join(["%d.%d" % cell, *(["%dx%d" % self.span(cell)] if cell in self.spans else []), *(LETTER[side] + ways[side].word for side in SIDES if side in ways),
                           *([CLOSED + "".join(LETTER[side] for side in SIDES if side in self.closed[cell])] if self.closed.get(cell) else []),
                           *([LOW + "".join(LETTER[side] for side in SIDES if side in self.low[cell])] if self.low.get(cell) else []),
                           *([(BOARD if self.front[2] else FRONT) + LETTER[self.front[1]] + self.front[2]] if self.front and self.front[0] == cell else []),
                           *(HIDDEN + LETTER[side] + self.hidden[cell][side].word for side in SIDES if side in self.hidden.get(cell, ())),
                           *([HIDDEN_FRONT + LETTER[self.hidden_front[1]] + self.hidden_front[2]] if self.hidden_front and self.hidden_front[0] == cell else []),
                           *([PAINTED + LETTER[self.painted[1]]] if self.painted and self.painted[0] == cell else [])]) for cell, ways in self.cells.items()]
        sides = []
        for side in SIDES:
            beside, up = beside_word(self.around[side], self.storeys), higher_word(self.higher.get(side, ()))
            if beside or up:
                sides.append("%s_%s" % (LETTER[side], ".".join(filter(None, (beside, up)))))
        return "-".join([self.kind, self.wall, self.state, self.people, ".".join(map(str, self.look)), "s%d" % self.storeys, "x".join(f"{v * 100:g}" for v in self.size),
                         *([self.roof] if self.roof else []), *cells, *sides])

    @classmethod
    def read(cls, name):
        kind, wall, state, people, look, storeys, size, *rest = name.split("-")
        cells, around, closed, front, spans, hidden, hidden_front, painted, higher, low = {}, {side: read_beside("") for side in SIDES}, {}, (), {}, {}, (), (), {}, {}
        roof = rest.pop(0) if rest and read_roof(rest[0])[0] else ""
        for word in rest:
            if word[0] in SIDE:
                side, parts = SIDE[word[0]], word[2:].split(".")
                around[side] = read_beside(".".join(part for part in parts if not part.startswith("up")))
                floors = tuple(round(int(part[2:]) / 100, 2) for part in parts if part.startswith("up"))
                if floors:
                    higher[side] = floors
                continue
            x, y, *ways = word.split(".")
            cell = (int(x), int(y))
            spans.update((cell, tuple(map(int, way.split("x")))) for way in ways if way[0].isdigit())
            closed[cell] = {SIDE[letter] for way in ways if way[0] == CLOSED for letter in way[1:]}
            low.update({cell: found} if (found := {SIDE[letter] for way in ways if way[0] == LOW for letter in way[1:]}) else {})
            cells[cell] = {SIDE[way[0]]: Way.read(way[1:]) for way in ways if way[0] in SIDE}
            front = next(((cell, SIDE[way[1]], way[2:]) for way in ways if way[0] in (FRONT, BOARD)), front)
            hidden.update({cell: found} if (found := {SIDE[way[1]]: Way.read(way[2:]) for way in ways if way[0] == HIDDEN}) else {})
            hidden_front = next(((cell, SIDE[way[1]], way[2:]) for way in ways if way[0] == HIDDEN_FRONT), hidden_front)
            painted = next(((cell, SIDE[way[1]]) for way in ways if way[0] == PAINTED), painted)
        return cls(kind, wall, state, people, tuple(map(int, look.split("."))), int(storeys[1:]), tuple(float(v) / 100 for v in size.split("x")),
                   cells, around, closed, front, spans, hidden, hidden_front, painted, higher, roof, low)


def roof_mark(state, key):
    if state in plot_house.WALKED_ROOFS:
        return state
    return "%s%d" % (state, drawn(key, "broken roof", 0, ROOF_LAYOUTS)) if state in BROKEN_ROOFS else ""


def read_roof(word):
    if word in plot_house.WALKED_ROOFS:
        return word, 0
    return next(((state, int(word[len(state):])) for state in BROKEN_ROOFS if word.startswith(state) and word[len(state):].isdigit()), ("", 0))


def beside_word(found, storeys):
    out = [] if found["out"] else ["in"]
    if storeys > 1 and found["street"]:
        out.append("street")
    if storeys > 1 and found["out"] and found["free"] < float("inf"):
        out.append("free%d" % round(found["free"] * 100))
    out += ["held%dto%d" % (round(low * 100), round(high * 100)) for low, high in sorted(set(found["held"]))]
    out += ["corner%d" % round(at * 100) for at in sorted(set(found["corners"]))]
    return ".".join(out)


def higher_word(floors) -> str:
    return ".".join("up%d" % round(float(floor) * 100) for floor in floors)


def read_beside(word):
    found = {"free": float("inf"), "out": True, "street": False, "held": [], "corners": []}
    for part in filter(None, word.split(".")):
        if part == "in":
            found["out"] = False
        elif part == "street":
            found["street"] = True
        elif part.startswith("free"):
            found["free"] = int(part[4:]) / 100
        elif part.startswith("held"):
            low, high = part[4:].split("to")
            found["held"].append((int(low) / 100, int(high) / 100))
        else:
            found["corners"].append(int(part[6:]) / 100)
    return found


def roofs_of(people, kind, gabled=False):
    held, dress = plot_house.table()["types"][kind], plot_house.table()["dresses"][people]
    found = [roof for roof in dress.get("trade_roofs", {}).get(kind, dress["roofs"])
             if roof[0] in held.get("coverings", (roof[0],)) and (not (gabled or held.get("gable_front")) or roof[2] == "gable")]
    if not found:
        raise NoPlot("the %s people have no roof a %s may wear: data/house_kit/plot_houses.json dresses.%s" % (people, kind, people))
    return found


def looks_of(house):
    dress, walls = plot_house.table()["dresses"][house["people"]], plot_house.table()["walls"][house["wall"]]
    gabled = any(front.get("wall") for front in house.get("fronts") or ())
    return {"roofs": roofs_of(house["people"], house["kind"], gabled), "paints": walls["paints"], "accents": dress["accents"], "patterns": dress["patterns"], "ridges": RIDGES}


def drawn(key, choice, turn, count):
    return int.from_bytes(hashlib.sha256(f"{turn}/{choice}/{key}".encode()).digest()[:4], "big") % count


def seen_look(house, look):
    options = looks_of(house)
    return options["roofs"][look[0]], (house["wall"], options["paints"][look[1]]), options["accents"][look[2]]


def alike(one, other):
    return sum(a == b for a, b in zip(one, other, strict=True))


def neighbours(rows, one, other):
    def gap(a, b, axis):
        return max(rows[a][axis], rows[b][axis]) - min(rows[a][axis] + rows[a][axis + 2], rows[b][axis] + rows[b][axis + 2])
    return any(gap(a, b, 0) < NEAR and gap(a, b, 1) < NEAR for a in one for b in other)


def looks(rows, houses):
    chosen = {}
    for house in sorted(houses, key=lambda one: (bool(one.get("joined")), one["key"])):
        beside = [chosen[other["key"]][1] for other in houses if other["key"] in chosen and neighbours(rows, house["rooms"], other["rooms"])]
        options, best = looks_of(house), None
        across, along = (side / tile for side, tile in zip(house_row(rows, house["rooms"])[2:4], tile_of(rows, house["rooms"]), strict=True))
        square = abs(across - along) <= WHOLE_WITHIN and across > 1.0 + WHOLE_WITHIN
        for turn in range(TRIES):
            look = tuple(drawn(house["key"], choice, turn, len(options[choice])) for choice in CHOICES)
            if square and options["roofs"][look[0]][2] != "gable":
                continue
            seen = seen_look(house, look)
            cost = (max((alike(seen, other) for other in beside), default=0), sum(alike(seen, other) for other in beside), turn)
            best = min(best or (cost, look, seen), (cost, look, seen), key=lambda found: found[0])
            if cost[0] <= MOST_ALIKE:
                break
        chosen[house["key"]] = best[1:]
    made = {key: look for key, (look, _seen) in chosen.items()}
    return {**made, **own_looks(rows, houses, made)}


def own_looks(rows, houses, drawn_looks):
    found = {house["key"]: own_look(house, drawn_looks[house["key"]]) for house in houses if house["key"] in plot_house.table()["looks"]}
    worn = {**drawn_looks, **found}
    for house in (one for one in houses if one["key"] in found):
        for other in houses:
            if other["key"] != house["key"] and neighbours(rows, house["rooms"], other["rooms"]) \
                    and alike(seen_look(house, worn[house["key"]]), seen_look(other, worn[other["key"]])) > MOST_ALIKE:
                raise NoPlot("the look stated for %s shares more than one of roof, wall and accent with its neighbour %s: data/house_kit/plot_houses.json looks"
                             % (house["key"], other["key"]))
    return found


def every_look_worn(houses):
    """Refuses a row of `looks` that finds no house of its own in the full list of a whole map."""
    rooms = {house["key"]: house["rooms"][0] for house in houses}
    for key, row in plot_house.table()["looks"].items():
        if key not in rooms:
            raise NoPlot("the look of %s, room %s, is stated but no plot house has this key: data/house_kit/plot_houses.json looks" % (key, row.get("room")))
        if row.get("room") != rooms[key]:
            raise NoPlot("the look of %s names the room %s, but its house stands on %s: data/house_kit/plot_houses.json looks" % (key, row.get("room"), rooms[key]))


def own_look(house, look):
    row, options = plot_house.table()["looks"][house["key"]], looks_of(house)
    asked = {name: value for name, value in row.items() if name not in ("room", "why")}
    if not asked or not row.get("why"):
        raise NoPlot("the look of %s states a paint, an accent or a pattern, and why: data/house_kit/plot_houses.json looks" % house["key"])
    made = dict(zip(CHOICES, look, strict=True))
    for name, value in asked.items():
        held = options.get(STATED.get(name), ())
        if value not in held:
            raise NoPlot("the look of %s has the %s %r, but a %s house of the %s people may have: %s"
                         % (house["key"], name, value, house["wall"], house["people"], ", ".join(held) or "no such choice"))
        made[STATED[name]] = held.index(value)
    return tuple(made[choice] for choice in CHOICES)


def ways_of(sides, members, hidden=False):
    found = {}
    for row in sides:
        faces = list(row["faces"].values())
        if all(face["room"] in members for face in faces) or plots_beside.concealed(faces) != hidden:
            continue
        for face in faces:
            if face["room"] in members and face.get("exit") and face["dir"] in SIDES:
                window = face["window"]
                found.setdefault(face["room"], {})[face["dir"]] = Way(window["width"], window["height"], window["at"][0 if face["dir"] in ("north", "south") else 1])
    return found


def shut(sides, members):
    outer = [faces for faces in (list(row["faces"].values()) for row in sides)
             if any(face.get("exit") for face in faces) and any(face["room"] in members and face["dir"] in SIDES for face in faces)
             and not all(face["room"] in members for face in faces)]
    return bool(outer) and all(plots_beside.concealed(faces) for faces in outer)


def painted_walls(plot, walls):
    return [wall for wall in walls if wall[1] != plot.dressed_front]


def painted_wall(key, walls):
    return walls[drawn(key, "painted", 0, len(walls))] if walls else ()


def painted_side(key, plot, walls):
    return painted_wall(key, painted_walls(plot, walls))


def tile_of(rows, members):
    def tile(axis):
        lengths = [rows[room][axis] for room in members]
        metres = [length * CELL_UNITS for length in lengths]
        if all(abs(value - round(value)) < WHOLE_WITHIN for value in metres):
            return math.gcd(*map(round, metres)) / CELL_UNITS
        return min(lengths)

    return tile(2), tile(3)


def spans_in(rows, members, size):
    spans = {room: tuple(rows[room][axis + 2] / size[axis] for axis in (0, 1)) for room in members}
    found = {room: tuple(map(round, span)) for room, span in spans.items()}
    if any(abs(a - b) > WHOLE_WITHIN for room in members for a, b in zip(spans[room], found[room], strict=True)):
        raise NoPlot("the rooms %s share no tile" % ", ".join(members))
    return {room: span for room, span in found.items() if span != ONE_TILE}


def house_row(rows, members):
    west, south = (min(rows[room][axis] for room in members) for axis in (0, 1))
    east, north = (max(rows[room][axis] + rows[room][axis + 2] for room in members) for axis in (0, 1))
    return [west, south, east - west, north - south, *rows[members[0]][4:]]


def in_parts(rows, members):
    return len(members) > 1 and any(abs(rows[room][axis] - 1.0) > WHOLE_WITHIN for room in members for axis in (2, 3))


def surrounded(rows, houses):
    parted = [house for house in houses if in_parts(rows, house)]
    for house in parted:
        if not plot_house.fill_one_rectangle([rows[room][:4] for room in house]):
            raise NoPlot("the rooms %s fill no rectangle" % ", ".join(house))
    whole, inner = {house[0]: house_row(rows, house) for house in parted}, {room for house in parted for room in house[1:]}
    return plots_beside.standing({room: whole.get(room, row) for room, row in rows.items() if room not in inner},
                                 [house[:1] if house[0] in whole else house for house in houses])


def cells_in(rows, members, size=()):
    first, size = rows[members[0]], size or tile_of(rows, members)
    cells = {room: tuple((rows[room][axis] - first[axis]) / size[axis] for axis in (0, 1)) for room in members}
    found = {room: (round(x), round(y)) for room, (x, y) in cells.items()}
    if any(abs(a - b) > WHOLE_WITHIN for room in members for a, b in zip(cells[room], found[room], strict=True)) or len(set(found.values())) != len(members):
        raise NoPlot("the rooms %s lie on no grid" % ", ".join(members))
    west, south = (min(cell[axis] for cell in found.values()) for axis in (0, 1))
    return {room: (x - west, y - south) for room, (x, y) in found.items()}


STEP = {"north": (0, 1), "east": (1, 0), "south": (0, -1), "west": (-1, 0)}
OPPOSITE = {"north": "south", "east": "west", "south": "north", "west": "east"}


def row_cell(row):
    return math.floor(row[0] + row[2] / 2 + 0.5), math.floor(row[1] + row[3] / 2 + 0.5)


def legend_cell(frames, home_frame, room=""):
    held = frames.get(home_frame) or {}
    front = held.get("front") or {}
    front_room, side = str(front.get("room", "")), str(front.get("dir", ""))
    room = room or str(held.get("entrance", ""))
    if not front_room or side not in STEP or room not in held.get("rooms", {}):
        return "", []
    parent = next((name for name, frame in frames.items() if front_room in frame.get("rooms", {})), "")
    if not parent:
        return "", []
    front_cell = row_cell(frames[parent]["rooms"][front_room])
    dx, dy = STEP[side]
    template = held["rooms"][room]
    return parent, [front_cell[0] + dx - 0.5, front_cell[1] + dy - 0.5, 1.0, 1.0, *template[4:8], "roofed", *template[9:]]


def front_offset(street, cell, side):
    axis = 0 if side in ("north", "south") else 1
    return (street[axis] + street[axis + 2] / 2 - cell[axis] - cell[axis + 2] / 2) * CELL_UNITS


def at_the_street(ways, frames, home_frame, room, cell):
    front = frames[home_frame].get("front") or {}
    side = OPPOSITE.get(str(front.get("dir", "")), "")
    way = ways.get(room, {}).get(side)
    street = next((frame["rooms"][str(front.get("room"))] for frame in frames.values() if str(front.get("room")) in frame.get("rooms", {})), None)
    if way is None or street is None:
        return ways
    at = way.at + front_offset(street, cell, side)
    if abs(at) + way.width / 2 > CELL_UNITS / 2:
        return ways
    return {**ways, room: {**ways[room], side: replace(way, at=at)}}


def legend_rows(frames, houses=()):
    found = {}
    for house in houses:
        if house.get("legend"):
            parent, row = legend_cell(frames, house["legend"]["frame"], house["rooms"][0])
            if row:
                found.setdefault(parent, {})[house["rooms"][0]] = row
    for name, frame in frames.items():
        room = str(frame.get("entrance", ""))
        if room:
            parent, row = legend_cell(frames, name, room)
            if row:
                found.setdefault(parent, {})[room] = row
    return found


def home_frame_of(frames, rooms):
    return next((name for name, frame in frames.items()
                 if frame.get("kind") == "legendhome" and all(room in frame.get("rooms", {}) for room in rooms)), "")


def blank_walls(rows, room, members, storeys, sight):
    closed, low = plots_beside.closed_sides(rows, room, members), set()
    for side in (side for side in SIDES if side not in closed):
        stands, axis = open_air.before(rows, room, side, sight.facts, sight.walls, members, sight.tops), 0 if side in ("north", "south") else 1
        middle, floor = (rows[room][axis] + rows[room][axis + 2] / 2) * CELL_UNITS, open_air.floor_of(rows[room]) + open_air.WINDOW_UP
        shut = [open_air.shut(stands, middle, floor + storey * LEVEL_HEIGHT) for storey in range(storeys)]
        (closed if all(shut) else low if shut[0] else set()).add(side)
    return closed, low


@dataclass(frozen=True)
class Sight:
    facts: dict = field(default_factory=dict)
    walls: dict = field(default_factory=dict)
    tops: dict = field(default_factory=dict)


def sight_of(catalogue, overlay, frames, edges):
    rooms = [rid for frame in frames.values() for rid in frame["rooms"] if rid in catalogue.rooms]
    facts = {rid: {"name": catalogue.name(rid), "terrain": catalogue.field(rid, "terrain"), "text": catalogue.field(rid, "description")} for rid in rooms}
    areas = {rid: catalogue.field(rid, "area") for rid in rooms}
    town_edge = areas, {area: edge for area in set(areas.values()) if (edge := str((overlay.data["areas"].get(area) or {}).get("town_edge") or ""))}
    held = {"frames": frames, "edges": edges}
    return Sight(facts, open_air.town(held, facts, town_edge, ring_course.read(), side_hand.hand_sides(hand_layer_files.OVERLAYS))[1])


def table(houses, frames, sides, sight=None):
    legends = [house for house in houses if house.get("legend")]
    by_frame, by_room = {}, {}
    for house in sorted((house for house in houses if not house.get("legend")), key=lambda one: one["key"]):
        by_frame.setdefault(next(name for name, frame in frames.items() if house["rooms"][0] in frame["rooms"]), []).append(house)
    for house in legends:
        parent, row = legend_cell(frames, house["legend"]["frame"], house["rooms"][0])
        if not row:
            raise NoPlot("the legend home %s lies in no town frame of its front" % house["rooms"][0])
        by_frame.setdefault(parent, []).append(house)
    legend_cells = legend_rows(frames, legends)
    for row in sides:
        for face in row["faces"].values():
            by_room.setdefault(face["room"], {})[row["key"]] = row
    out = []
    wall_top = float(folk.size_of("")["storey"])
    for frame, own in sorted(by_frame.items()):
        own = sorted(own, key=lambda one: one["key"])
        stacked = {room for house in own for room in house.get("over_or_under", ())}
        here = legend_cells.get(frame, {})
        rows = {room: row for room, row in frames[frame]["rooms"].items() if room not in stacked}
        rows.update(here)
        town_rows = dict(frames[frame]["rooms"])
        town_rows.update(here)
        seen = replace(sight or Sight(), tops={room: open_air.house_top(house["storeys"]) for house in own for room in house["rooms"]})
        around, look = surrounded(rows, [house["rooms"] for house in own]), looks(rows, own)
        for house in own:
            members = house["rooms"]
            legend = house.get("legend")
            inside = set(frames[legend["frame"]].get("rooms", {})) - set(members) if legend else set()
            beside = [row for key, row in sorted({key: row for room in members for key, row in by_room.get(room, {}).items()}.items())
                      if not any(face["room"] in inside for face in row["faces"].values())]
            ways, hidden = ways_of(beside, members), ways_of(beside, members, hidden=True)
            if legend:
                ways = at_the_street(ways, frames, legend["frame"], members[0], rows[members[0]])
            size = tile_of(rows, members)
            cells, spans = cells_in(rows, members, size), spans_in(rows, members, size)
            dark = house.get("windowless") or ()
            fronts = house.get("fronts") or ()
            front = next((one for one in fronts if one.get("wall") or one["side"] in ways.get(one["room"], {})), {})
            behind = next((one for one in fronts if one["side"] in hidden.get(one["room"], {})), {}) if not front else {}
            blank = {room: (set(SIDES), set()) if room in dark else blank_walls(rows, room, members, house["storeys"], seen) for room in members}
            for closed, low in ([blank[front["room"]]] if front and front["room"] not in dark else []):
                closed -= {front["side"]} - plots_beside.closed_sides(rows, front["room"], members)
                low.discard(front["side"])
            plot = Plot(house["kind"], house["wall"], house["state"], house["people"], look[house["key"]], house["storeys"], size,
                        {cells[room]: ways.get(room, {}) for room in members}, around[members[0]],
                        {cells[room]: closed for room, (closed, _low) in blank.items()},
                        (cells[front["room"]], front["side"], front["board"]) if front else (), {cells[room]: span for room, span in spans.items()},
                        {cells[room]: hidden[room] for room in members if room in hidden}, (cells[behind["room"]], behind["side"], behind["board"]) if behind else (),
                        higher=plots_beside.higher_sides(town_rows, members, wall_top, set(house.get("over_or_under", ()))), roof=roof_mark(house.get("roof", ""), house["key"]),
                        low={cells[room]: low for room, (_closed, low) in blank.items() if low})
            if shut(beside, members):
                plot = replace(plot, painted=painted_side(house["key"], plot, [(cells[room], side) for room, side in plots_beside.open_walls(rows, members)]))
            out.append({"rooms": members, "design": plot.name, **({"key": house["key"]} if plot.painted else {})})
    return out


def built(plots, project=PROJECT, lacking=None):
    missing = [plot["design"] for plot in plots if not os.path.exists(os.path.join(project, FOLDER, plot["design"] + ".json"))]
    if missing and lacking is not None:
        lacking.extend(missing)
        return [plot for plot in plots if plot["design"] not in missing]
    if missing:
        raise NoPlot("no plot house of %d designs: python3 -m tools.house_lab.plot_houses %s" % (len(missing), " ".join(missing)))
    return plots
