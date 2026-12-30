#!/usr/bin/env python3
import argparse
import collections
import csv
import hashlib
import json
import math
import pathlib
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[2]))

from bake.shared import mapxml  # noqa: E402
from bake.shared import paths as store_paths  # noqa: E402
from bake.shared.grid import CELL_UNITS as CELL  # noqa: E402
from tools.placement_walk import floors  # noqa: E402

ROOT = store_paths.ROOT
FORMAT = 2
STEP = {"north": (0, 1), "south": (0, -1), "east": (1, 0), "west": (-1, 0)}
FLAT = 14.0
STEEP = 30.0
FACE = 1.5
PAPER_HALF = 1.5
LARGEST = 100000.0
WALKED = ("level", "step", "proposed", "paper")
NEVER = ("FALL", "RANDOM")


class Refused(Exception):
    pass


def number(value, what):
    if isinstance(value, bool) or not isinstance(value, (int, float)) or not -LARGEST <= value <= LARGEST:
        raise Refused(f"{what} is not a number within {LARGEST:.0f}: {value!r:.60}")
    return float(value)


def numbers(value, count, what):
    if not isinstance(value, (list, tuple)) or len(value) != count:
        raise Refused(f"{what} needs {count} numbers: {value!r:.60}")
    return [number(v, what) for v in value]


def table(value, what):
    if not isinstance(value, dict):
        raise Refused(f"{what} is not an object: {value!r:.60}")
    return value


def row(value, what):
    if not isinstance(value, list):
        raise Refused(f"{what} is not a list: {value!r:.60}")
    return value


def text(value, what):
    if not isinstance(value, str):
        raise Refused(f"{what} is not a text: {value!r:.60}")
    return value


def optional(given, key, check, empty, what):
    return empty if given.get(key) is None else check(given[key], f"{what} {key}")


def hashed_json(path):
    raw = pathlib.Path(path).read_bytes()
    try:
        return json.loads(raw), hashlib.sha256(raw).hexdigest()
    except (ValueError, RecursionError) as error:
        raise Refused(f"{pathlib.Path(path).name} is not JSON: {error}") from error


def read_rooms(placement, known):
    given = optional(table(placement, "the placement"), "rooms", table, {}, "the placement's")
    if not given:
        raise Refused("the placement has no rooms")
    unknown = sorted(set(given) - set(known))
    if unknown:
        raise Refused(f"{len(unknown)} rooms of the placement are not on this map, first {unknown[:5]}")
    out = {}
    for room, entry in given.items():
        parts = optional(table(entry, f"room {room}"), "parts", row, [], f"room {room}")
        if not parts:
            raise Refused(f"room {room} has no parts")
        at = [v * CELL for v in numbers(entry.get("at"), 2, f"room {room} at")]
        z = number(entry.get("z"), f"room {room} z")
        boxes = []
        for part in parts:
            x, y, w, d = numbers(part, 4, f"room {room} part")
            if w <= 0 or d <= 0:
                raise Refused(f"room {room} has a part without a size")
            boxes.append(((x - w / 2) * CELL, (x + w / 2) * CELL, (y - d / 2) * CELL, (y + d / 2) * CELL))
        out[room] = floors.Floor(boxes, z, at)
    return out


def exit_targets(known, a, way):
    return [t for e in known[a].exits if e.dir == way for t in e.to]


def checked_way(way, rooms, known, what):
    if not isinstance(way, (list, tuple)) or len(way) != 3:
        raise Refused(f"{what} has no way [room, direction, room]")
    a, direction, b = (str(v) for v in way)
    for room in (a, b):
        if room not in rooms:
            raise Refused(f"{what} names room {room}, which the placement lacks")
    if b not in exit_targets(known, a, direction):
        raise Refused(f"{what}: the map has no exit {direction} from {a} to {b}")
    return a, direction, b


def path_strips(path, what):
    pieces = optional(path, "pieces", row, [], what)
    if not pieces:
        raise Refused(f"{what} has no pieces")
    out = []
    for piece in pieces:
        table(piece, f"{what} piece")
        points = [numbers(p, 3, f"{what} point") for p in optional(piece, "points", row, [], f"{what} piece")]
        if len(points) < 2:
            raise Refused(f"{what} has a piece with fewer than two points")
        widths = optional(piece, "widths", row, [], f"{what} piece") or [piece.get("width_m")] * len(points)
        if len(widths) != len(points):
            raise Refused(f"{what} has {len(points)} points and {len(widths)} widths in one piece")
        wide = [number(w, f"{what} width") for w in widths]
        if min(wide) <= 0:
            raise Refused(f"{what} has a width of nothing")
        out.append([[*p, w / 2] for p, w in zip(points, wide, strict=True)])
    return out


def path_legs(path, strips, what):
    fold = optional(path, "fold", table, {}, what)
    if not fold:
        return [[p for strip in strips for p in strip]], ""
    names = [piece.get("name") for piece in path["pieces"]]
    after = text(fold.get("after_piece"), f"{what} fold after_piece")
    if names.count(after) != 1 or names[-1] == after:
        raise Refused(f"{what}: the fold follows no piece of this path")
    cut = names.index(after) + 1
    before, beyond = strips[cut - 1], strips[cut]
    offset = numbers(fold.get("offset_m"), 3, f"{what} fold")
    if any(abs(before[-1][k] + offset[k] - beyond[0][k]) > 0.05 for k in range(3)):
        raise Refused(f"{what}: the fold's offset does not lead from {before[-1][:3]} to {beyond[0][:3]}")
    if abs(before[-1][2] - before[-2][2]) > 1e-3 or abs(beyond[0][2] - beyond[1][2]) > 1e-3:
        raise Refused(f"{what}: the fold stands on a slope, not on a landing")
    note = f"with a fold: a jump of {math.dist(offset, (0, 0, 0)):.0f} m on a level landing"
    return [[p for strip in strips[:cut] for p in strip], [p for strip in strips[cut:] for p in strip]], note


def read_designs(files, placement, digest, rooms, known):
    out = {}
    for name, given in files:
        made_for = optional(table(given, name), "scenario_sha256", text, "", name)
        if made_for and made_for != digest:
            raise Refused(f"{name} was made for placement {made_for[:12]}, not for {digest[:12]}")
        for path in row(given.get("paths"), f"{name} paths"):
            title = optional(table(path, f"{name}, a path"), "id", text, "", f"{name}, a path's")
            what = f"{name}, path {title or '?'}"
            a, _, b = checked_way(path.get("way"), rooms, known, what)
            pair = frozenset((a, b))
            if pair in out:
                raise Refused(f"{what}: {a} and {b} already have a path in {out[pair]['source']}")
            strips = path_strips(path, what)
            legs, note = path_legs(path, strips, what)
            out[pair] = dict(ends=(a, b), kind="proposed", title=optional(path, "title", text, "", what) or title, source=name, strips=strips, legs=legs, note=note,
                             holds=[text(h, f"{what} hold") for h in optional(path, "holds", row, [], what)])
    for source, kind, label in (("proposed_roads", "proposed", "Road"), ("gentler_lines", "paper", "Paper line"), ("lines", "paper", "Paper line")):
        for key, line in optional(placement, source, table, {}, "the placement's").items():
            what = f"{label} {key}"
            ends = pair_ends(key, rooms, known)
            points = row(table(line, what).get("points"), f"{what} points")
            half = PAPER_HALF if kind == "paper" else half_width(line, what)
            made = whole_line(rooms, ends, kind, what, points, half)
            out.setdefault(frozenset(ends), made)
    return out


def half_width(road, what):
    given = [number(v, f"{what} half width") for v in row(road.get("half_width_m"), f"{what} half_width_m")]
    if not given or min(given) <= 0:
        raise Refused(f"{what} has a width of nothing")
    return min(given)


def whole_line(rooms, ends, kind, title, points, half):
    strip = [[*numbers(p, 3, f"{title} point"), half] for p in points]
    if len(strip) < 2:
        raise Refused(f"{title} has fewer than two points")
    a, b = ([*rooms[r].centre, rooms[r].z] for r in ends)
    if math.dist(strip[0][:3], a) + math.dist(strip[-1][:3], b) > math.dist(strip[-1][:3], a) + math.dist(strip[0][:3], b):
        strip.reverse()
    return dict(ends=ends, kind=kind, title=title, source="placement", strips=[strip], legs=[strip], note="", holds=[])


def pair_ends(key, rooms, known):
    a, _, b = key.partition("-")
    for room in (a, b):
        if room not in rooms:
            raise Refused(f"line {key} names room {room}, which the placement lacks")
    if not any(t == b for e in known[a].exits for t in e.to) and not any(t == a for e in known[b].exits for t in e.to):
        raise Refused(f"line {key}: the map joins these rooms by no exit")
    return a, b


def read_drops(path):
    if path is None:
        return set()
    try:
        with open(path, newline="", encoding="utf-8") as file:
            rows = list(csv.DictReader(file))
    except (ValueError, csv.Error) as error:
        raise Refused(f"{pathlib.Path(path).name} is not a table: {error}") from error
    if not rows or "pair" not in rows[0] or "verdict" not in rows[0]:
        raise Refused("the verdicts file has no pair and verdict columns")
    short = next((n for n, r in enumerate(rows, 2) if not r["pair"] or r["verdict"] is None), 0)
    if short:
        raise Refused(f"the verdicts file has no pair or verdict in row {short}")
    return {frozenset(r["pair"].split("-")) for r in rows if r["verdict"] == "open edge"}


def direction_fault(a, way, b):
    dx, dy, dz = b.centre[0] - a.centre[0], b.centre[1] - a.centre[1], b.z - a.z
    if way in STEP:
        ex, ey = STEP[way]
        if dx * ex + dy * ey <= 1e-5:
            return f"the map says {way}, but the room lies the other way"
        return f"the room is out of line to the {way}" if abs(dx * ey + dy * ex) >= CELL - 1e-5 else ""
    if way not in ("up", "down"):
        return f"{way} has no side"
    if (dz <= 1e-6) if way == "up" else (dz >= -1e-6):
        return f"the map says {way}, but the room is at the wrong height"
    return f"the room is not straight {'above' if way == 'up' else 'below'}" if max(abs(dx), abs(dy)) >= CELL - 1e-5 else ""


def reach_of(floor, x, y, normal, most):
    at = 0.0
    while at < most and floor.holds(x + normal[0] * (at + floors.CELL), y + normal[1] * (at + floors.CELL)):
        at += floors.CELL
    return at


def level_join(a, b):
    face = floors.shared_face(a.boxes, b.boxes)
    rise = b.z - a.z
    run = math.dist(a.centre, b.centre)
    steep = math.degrees(math.atan2(abs(rise), run)) if run else 90.0
    if face is None:
        apart = floors.gap(a.boxes, b.boxes)
        return None, f"the rooms are {apart:.0f} m apart" + (f" and {abs(rise):.1f} m different in height" if abs(rise) > 0.5 else "") + ", and no passage is drawn"
    if face[0] < FACE:
        return None, "the rooms meet only at a corner"
    if steep > FLAT:
        return None, f"one floor is {abs(rise):.1f} m higher, and no stair is drawn"
    (x, y), normal = face[1], face[2]
    if abs(rise) <= floors.FOOT:
        side = [[x - normal[0] * floors.SLACK, y - normal[1] * floors.SLACK, a.z], [x + normal[0] * floors.SLACK, y + normal[1] * floors.SLACK, b.z]]
        return dict(kind="level", legs=[side], strips=[], note=""), ""
    lower, inward = (a, (-normal[0], -normal[1])) if rise > 0 else (b, normal)
    room = reach_of(lower, x, y, inward, abs(rise) / math.tan(math.radians(FLAT)))
    if room <= 0 or math.degrees(math.atan2(abs(rise), room)) > STEEP:
        return None, f"the rooms touch, but the {abs(rise):.1f} m between the floors is too steep for the room"
    foot = [x + inward[0] * room, y + inward[1] * room, lower.z]
    head = [x, y, max(a.z, b.z)]
    half = min(face[0] / 2, PAPER_HALF)
    ramp = [foot, head] if rise > 0 else [head, foot]
    return dict(kind="step", legs=[ramp], strips=[[[*p, half] for p in ramp]], note=f"a plain test ramp over {abs(rise):.1f} m, not a design"), ""


class Study:

    def __init__(self, rooms, known, designs, drops, hidden):
        self.rooms = rooms
        self.known = known
        self.designs = designs
        self.drops = drops
        self.hidden = hidden
        self.routes = []
        self.links = []
        self.tiles = collections.defaultdict(set)

    def build(self):
        for pair in sorted(self.designs, key=sorted):
            if pair in self.drops:
                raise Refused(f"{'-'.join(sorted(pair))} is an open edge in the verdicts, but {self.designs[pair]['source']} draws a path there")
        members = collections.OrderedDict()
        for a in sorted(self.rooms, key=int):
            for e in self.known[a].exits:
                for b in dict.fromkeys(e.to):
                    self.exit_of(a, e, b, members)
        for pair in members:
            self.pair_of(pair, members[pair])
        for name, floor in self.rooms.items():
            for route, given in enumerate(self.routes):
                if name in given["ends"]:
                    floor.cut(route, given["strips"])
        self.stands = {}
        for name, floor in self.rooms.items():
            self.stands[name] = floor.stand()
            if self.stands[name] is None:
                raise Refused(f"room {name} has no floor left to stand on")
            for box in floor.boxes:
                for tile in tiles_of(*box):
                    self.tiles[tile].add(("room", name))
        for n, route in enumerate(self.routes):
            for strip in route["strips"]:
                for box in floors.strip_boxes([strip], -math.inf, math.inf):
                    for tile in tiles_of(*box):
                        self.tiles[tile].add(("route", n))
        for link in self.links:
            if link.pop("later", False):
                self.walk(link)
        return self

    def exit_of(self, a, e, b, members):
        link = dict(a=a, way=e.dir, b=b, kind="", note="", route=-1, legs=[])
        self.links.append(link)
        if b == a:
            link.update(kind="jump", note="this way leads back to the same room")
        elif any(f in e.flags for f in NEVER):
            link.update(kind="jump", note="a fall" if "FALL" in e.flags else "this way leads to a random room")
        elif b not in self.rooms:
            link.update(kind="outside", note="outside the study: today's game continues")
        elif frozenset((a, b)) in self.drops:
            link.update(kind="drop", note="an open edge or a drop, and no path belongs here")
        else:
            members.setdefault(frozenset((a, b)), []).append(link)

    def pair_of(self, pair, links):
        design = self.designs.get(pair)
        a, b = design["ends"] if design else (links[0]["a"], links[0]["b"])
        faults = {id(k): direction_fault(self.rooms[k["a"]], k["way"], self.rooms[k["b"]]) for k in links}
        join, why = (design, "") if design else level_join(self.rooms[a], self.rooms[b])
        if not design and join and not all(k["way"] in STEP for k in links):
            join, why = None, f"{abs(self.rooms[a].z - self.rooms[b].z):.1f} m in height, and no stair, ladder or drop is drawn"
        if not design and join and all(faults.values()):
            join = None
        route = -1
        if join and join["strips"]:
            route = len(self.routes)
            self.routes.append(dict(ends=(a, b), kind=join["kind"], title=join.get("title") or f"Step {a}-{b}", source=join.get("source", "this tool"),
                                    strips=join["strips"], holds=join.get("holds", []), broken=""))
        for link in links:
            fault = faults[id(link)]
            if join is None or (fault and not design):
                link.update(kind="incomplete", note=fault or why)
                continue
            link.update(kind=join["kind"], route=route, later=True, note=join["note"], ends=(a, b), legs=join["legs"])
            if fault:
                link["note"] = "; ".join(n for n in (join["note"], f"drawn, but {fault}") if n)

    def walk(self, link):
        ends, legs = link.pop("ends"), link["legs"]
        a, b = (self.rooms[r] for r in ends)
        if (link["a"], link["b"]) != ends:
            legs, a, b = [leg[::-1] for leg in reversed(legs)], b, a
        first, last = legs[0][0], legs[-1][-1]
        out, back = a.way(self.stands[link["a"]], first), b.way(last, self.stands[link["b"]])
        link["legs"] = []
        why = "the room's floor is cut in two" if out is None or back is None else ""
        if not why:
            runs = [list(leg) for leg in legs]
            runs[0] = self.ending(a, out, first) + runs[0]
            runs[-1] = runs[-1] + self.ending(b, back, last)
            runs = [floors.joined(run) for run in runs]
            why = next((w for w in (self.unsound(run, link) for run in runs) if w), "")
        if why:
            if link["route"] >= 0:
                self.routes[link["route"]]["broken"] = why
            link.update(kind="incomplete", note=why)
        else:
            link["legs"] = runs

    def ending(self, floor, points, joint):
        if floor.holds(*joint[:2]):
            return points
        cell = floor.nearest(*joint[:2])
        spot = floor.middle(cell)
        leaving = points[0][:2] != [joint[0], joint[1]]
        inner = floor.way(points[0] if leaving else spot, spot if leaving else points[-1])
        return inner or points

    def unsound(self, points, link):
        ends = {link["a"], link["b"]}
        for x, y, z in floors.samples(points):
            held = False
            for kind, name in self.tiles.get((math.floor(x / CELL), math.floor(y / CELL)), ()):
                if kind == "room":
                    floor = self.rooms[name]
                    rise = floor.z - z
                    if name in ends and abs(rise) <= floors.FOOT and floor.holds(x, y, floors.SLACK):
                        held = True
                    elif floors.FOOT < rise < floors.HEAD and floor.holds(x, y):
                        return f"the way runs through the floor of room {name} at {spot(x, y, z)}"
                    continue
                route = self.routes[name]
                for strip in route["strips"]:
                    for height in floors.strip_heights(strip, x, y, floors.SLACK if name == link["route"] else 0.0):
                        if name == link["route"] and abs(height - z) <= floors.FOOT:
                            held = True
                        elif name != link["route"] and route["kind"] == "proposed" and floors.FOOT < height - z < floors.HEAD:
                            return f"the way runs through {route['title']} at {spot(x, y, z)}"
            if not held:
                return f"no floor under the way at {spot(x, y, z)}"
        return ""

    def closures(self):
        openings, shut = collections.defaultdict(list), []
        seen = set()
        for link in self.links:
            pair = (frozenset((link["a"], link["b"])), link["route"])
            if link["kind"] not in WALKED or pair in seen:
                continue
            seen.add(pair)
            secret = any({k["a"], k["b"]} == set(pair[0]) and (k["a"], k["way"]) in self.hidden for k in self.links)
            for here, there in ((link["a"], link["b"]), (link["b"], link["a"])):
                floor = self.rooms[here]
                strips = self.routes[link["route"]]["strips"] if link["route"] >= 0 else []
                boxes = floors.strip_boxes(strips, floor.z - floors.UNDER, floor.z + floors.HEAD) if link["kind"] in ("proposed", "paper") else self.rooms[there].boxes
                openings[here] += boxes
                if secret:
                    whole = floors.rim(floor.boxes)
                    left = floors.rim(floor.boxes, boxes)
                    shut.append(dict(room=here, other=there, edges=[e for line in whole for e in taken(line, left)],
                                     lid=[list(r) for r in floors.merged(floor.lids.get(link["route"], ()))]))
        return {name: floors.rim(floor.boxes, openings[name]) for name, floor in self.rooms.items()}, shut


def taken(line, left):
    axis, at, lo, hi = line
    spans = [(lo, hi)]
    for other in left:
        if other[:2] == (axis, at):
            spans = floors.without(spans, other[2], other[3])
    return [[axis, at, a, b] for a, b in spans if b - a > 0.05]


def spot(x, y, z):
    return f"{x:.1f} east, {y:.1f} north, {z:.1f} up"


def tiles_of(x0, x1, y0, y1):
    slack = floors.SLACK
    for i in range(math.floor((x0 - slack) / CELL), math.floor((x1 + slack) / CELL) + 1):
        for j in range(math.floor((y0 - slack) / CELL), math.floor((y1 + slack) / CELL) + 1):
            yield i, j


def prepare(placement, digest, name, path_files, verdicts, known, hidden):
    rooms = read_rooms(placement, known)
    designs = read_designs([(n, given) for n, given, _ in path_files], placement, digest, rooms, known)
    drops = read_drops(verdicts)
    study = Study(rooms, known, designs, drops, hidden).build()
    edges, shut = study.closures()
    low = [min(b[k] for f in rooms.values() for b in f.boxes) for k in (0, 2)]
    high = [max(b[k] for f in rooms.values() for b in f.boxes) for k in (1, 3)]
    counts = collections.Counter(k["kind"] for k in study.links)
    return dict(
        format=FORMAT,
        placement=dict(name=name, sha256=digest, rooms=len(rooms)),
        paths=[dict(name=n, sha256=d) for n, _, d in path_files],
        unread=sorted(k for k in ("fork_roads",) if placement.get(k)),
        origin=[round((low[k] + high[k]) / 2) for k in (0, 1)] + [0],
        counts=dict(sorted(counts.items())),
        rooms={n: dict(name=known[n].name, z=f.z, stand=rounded(study.stands[n]), floor=[rounded(r) for r in f.rects()], edges=[rounded(e) for e in edges[n]])
               for n, f in rooms.items()},
        routes=[dict(ends=list(r["ends"]), kind=r["kind"], title=r["title"], source=r["source"], broken=r["broken"], holds=r["holds"],
                     strips=[[rounded(p) for p in s] for s in r["strips"]]) for r in study.routes],
        links=[[k["a"], k["way"], k["b"], k["kind"], k["route"], k["note"], [[rounded(p) for p in leg] for leg in k["legs"]]] for k in study.links],
        shut=[dict(s, edges=[rounded(e) for e in s["edges"]], lid=[rounded(r) for r in s["lid"]]) for s in shut])


def rounded(values):
    return [round(v, 3) for v in values]


def main(argv=None):
    parser = argparse.ArgumentParser(description="Turn a room placement study into a stage the game client can walk. Nothing is baked.")
    parser.add_argument("--placement", required=True, type=pathlib.Path)
    parser.add_argument("--paths", action="append", default=[], type=pathlib.Path)
    parser.add_argument("--verdicts", type=pathlib.Path)
    parser.add_argument("--map", required=True)
    parser.add_argument("--out", required=True, type=pathlib.Path)
    parser.add_argument("--expect", default="", help="the placement's SHA-256, or the start of it")
    given = parser.parse_args(argv)
    try:
        if given.out.resolve().is_relative_to(ROOT):
            raise Refused("write the stage outside the checkout: it is private study data")
        placement, digest = hashed_json(given.placement)
        if not digest.startswith(given.expect):
            raise Refused(f"the placement is {digest[:12]}, not {given.expect}")
        path_files = [(p.name, *hashed_json(p)) for p in given.paths]
        listed = mapxml.rooms_of(given.map)
        stage = prepare(placement, digest, given.placement.name, path_files, given.verdicts, {r.id: r for r in listed}, mapxml.hidden_ways(listed))
    except (Refused, OSError) as error:
        print(f"placement_walk: refused: {error}", file=sys.stderr)
        return 2
    given.out.parent.mkdir(parents=True, exist_ok=True)
    given.out.write_text(json.dumps(stage, separators=(",", ":"), ensure_ascii=False))
    print(f"placement_walk: {digest[:12]}, {stage['placement']['rooms']} rooms, exits {stage['counts']}")
    for route in stage["routes"]:
        if route["kind"] in ("proposed", "paper"):
            print(f"  {route['ends'][0]}-{route['ends'][1]} {route['kind']}: {route['title']}" + (f": NOT WALKABLE, {route['broken']}" if route["broken"] else ""))
        for hold in route["holds"]:
            print(f"      open point: {hold}")
    if stage["unread"]:
        print(f"  not read from the placement (give them with --paths): {', '.join(stage['unread'])}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
