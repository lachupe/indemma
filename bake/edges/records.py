from __future__ import annotations

import copy

from bake.shared import game_defaults
from bake.edges import checks, doors, portals
from bake.room_rules.room_facts import presentation as p, reads
from bake.room_rules.room_facts.catalogue import DIRECTIONS, OFFSETS, OPPOSITE, SIDES

VERTICAL = ("up", "down")
RUNS = ("runs_a", "runs_b")
BENT = "bent"
LOOP = "loop"
DROPPED = ("evidence", "loop", "unmapped", "also")
WAY = "way"
SINGLE = "single"
PAIR = "pair"
PAIRING = "pairing"


def new_edge():
    return copy.deepcopy({field: value for field, value in game_defaults.EDGE.items() if field not in RUNS})


def compact(edge):
    kept = {}
    for field, value in edge.items():
        if field in DROPPED or (field == "passage" and value == "none"):
            continue
        if value != "" and value != {} and value is not False:
            kept[field] = value
    return kept


def before(one, other):
    return int(one) < int(other)


class Records:
    def __init__(self, step):
        self.step = step
        self.catalogue = step.catalogue
        self.layout = step.layout
        self.by_face = {}
        self.closed = []
        self.questions = {}
        self.clashes = []
        self.order = None
        self.of_room = {}
        self.place = {}
        self._into = None
        self._made = 0
        self._raw, self._emitted, self._rows, self._land = {}, {}, {}, {}
        self._final, self._entry_of, self._now = {}, {}, []
        self.loose = {}
        self.doors = doors.Doors(step, self)
        step.records = self
        self.portals = portals.Portals(step)

    def leads(self, rid, direction, to):
        entry = self.catalogue.exits_of(rid).get(direction, {})
        return p.visible_exit(entry) and to in entry.get("outgoing", ())

    def into(self):
        index = {}
        for room in self.catalogue.rooms:
            for d, entry in self.catalogue.rooms[room]["exits"].items():
                if not p.visible_exit(entry):
                    continue
                for target in entry.get("outgoing", ()):
                    index.setdefault((str(target), OPPOSITE.get(d, ""), d), []).append(room)
        return {at: sorted(rooms, key=int) for at, rooms in index.items()}

    def leaders(self, far, back, direction):
        if self._into is None:
            self._into = reads.unread(self.into)
        raw = self._into.get((far, back, direction), [])
        reads.touch(far)
        reads.touch_all(raw)
        return [room for room in raw if self.leads(room, direction, far)]

    def claimer(self, far, back, direction):
        if back in SIDES:
            for other in self.layout.beside(far, SIDES.index(back)):
                if other != far and other in self.catalogue.rooms and self.leads(other, direction, far):
                    return other
        found = self.leaders(far, back, direction)
        return found[0] if found else ""

    def pairs(self, rid, direction, far):
        back = OPPOSITE[direction]
        entry = self.catalogue.exits_of(far).get(back, {})
        if p.visible_exit(entry) and p.far_end(self.step, far, back):
            return p.far_end(self.step, far, back) == rid
        return self.claimer(far, back, direction) in ("", rid)

    def faces(self, rid, direction):
        if rid not in self.catalogue.rooms:
            return ()
        far = p.far_end(self.step, rid, direction)
        back = OPPOSITE[direction]
        if not far:
            claimer = self.claimer(rid, direction, back)
            if claimer and self.pairs(claimer, back, rid):
                return self.faces(claimer, back)
            return ()
        if far == rid:
            return (rid, direction, rid, back, LOOP)
        if not self.pairs(rid, direction, far):
            return (rid, direction, far, back, BENT)
        if before(far, rid):
            return (far, back, rid, direction)
        return (rid, direction, far, back)

    def entry(self, how, key, a, dir_a, b, dir_b, **more):
        self._made += 1
        return dict({"n": self._made, "how": how, "key": key, "a": a, "dir_a": dir_a, "b": b, "dir_b": dir_b, "rank": None,
                     "exit_a": False, "exit_b": False, "far": ""}, **more)

    def way_entry(self, faces):
        own = faces[4] if len(faces) > 4 else ""
        leads = self.leads(faces[0], faces[1], faces[2])
        if own:
            return self.entry(WAY, "%s:%s|" % faces[:2], faces[0], faces[1], "", "", faces=tuple(faces), exit_a=leads, far=faces[2])
        return self.entry(WAY, "%s:%s|%s:%s" % faces[:4], *faces[:4], faces=tuple(faces), exit_a=leads, exit_b=self.leads(faces[2], faces[3], faces[0]))

    def pairing(self, rid, direction):
        face = (rid, direction)
        if face in self.by_face:
            return self.by_face[face]
        faces = self.faces(rid, direction)
        if not faces:
            return None
        made = self.way_entry(faces)
        a_face = (made["a"], made["dir_a"])
        self.clashes.extend(checks.clash(self.held_across(made), made, rid, direction))
        first = self.by_face.get(a_face)
        if first is None:
            first = made
            self.by_face[a_face] = made
            if made["b"]:
                self.by_face[(made["b"], made["dir_b"])] = made
        self.by_face.setdefault(face, first)
        return first

    def held_across(self, made):
        if not made["b"]:
            return None
        return self.by_face.get((made["a"], made["dir_a"])) or self.by_face.get((made["b"], made["dir_b"]))

    def has_face(self, rid, direction):
        held = self.pairing(rid, direction)
        return held is not None and ((held["a"], held["dir_a"]) == (rid, direction) or (held["b"], held["dir_b"]) == (rid, direction))

    def ways(self):
        seen, found = set(), []
        for room in self.catalogue.rooms:
            exits = self.catalogue.exits_of(room)
            for direction in DIRECTIONS:
                if direction not in exits or not p.visible_exit(exits[direction]):
                    continue
                made = self.pairing(room, direction)
                if made is not None and made["key"] not in seen:
                    seen.add(made["key"])
                    made["rank"] = [0, room, DIRECTIONS.index(direction)]
                    found.append(made)
        return found

    def keep(self, made, rid, direction):
        made["rank"] = [1, rid, DIRECTIONS.index(direction)]
        self.closed.append(made)
        self.by_face[(made["a"], made["dir_a"])] = made
        if made["b"]:
            self.by_face[(made["b"], made["dir_b"])] = made

    def single_entry(self, rid, direction):
        return self.entry(SINGLE, "%s:%s|" % (rid, direction), rid, direction, "", "", at=(rid, direction), exit_a=True)

    def pair_entry(self, rid, direction, other, beside):
        back = OPPOSITE[direction]
        if not other or before(rid, other):
            a, dir_a, b, dir_b = rid, direction, other, back if other else ""
        else:
            a, dir_a, b, dir_b = other, back, rid, direction
        key = "%s:%s|%s" % (a, dir_a, "%s:%s" % (b, dir_b) if b else "")
        return self.entry(PAIR, key, a, dir_a, b, dir_b, at=(rid, direction), partner=other, beside=beside)

    def make_closed(self):
        rooms = sorted(self.catalogue.rooms, key=int)
        for rid in rooms:
            exits = self.catalogue.exits_of(rid)
            for direction in DIRECTIONS:
                if not self.has_face(rid, direction) and p.visible_exit(exits.get(direction, {})):
                    self.keep(self.single_entry(rid, direction), rid, direction)
        for rid in rooms:
            for direction in SIDES:
                if self.has_face(rid, direction):
                    continue
                partner = touching = ""
                for other in self.layout.beside(rid, SIDES.index(direction)):
                    if other == rid or other not in self.catalogue.rooms:
                        continue
                    if not self.has_face(other, OPPOSITE[direction]):
                        partner = other
                        break
                    touching = touching or other
                self.keep(self.pair_entry(rid, direction, partner, "" if partner else touching), rid, direction)
        self.closed.sort(key=lambda made: (int(made["rank"][1]), made["rank"][2]))

    def paired(self):
        if self.order is None:
            self.order = reads.unread(self.pair_all)
        return self.order

    def pair_all(self):
        found = self.ways()
        seen = {made["key"] for made in found}
        self.make_closed()
        order = found + [made for made in self.closed if made["key"] not in seen]
        self.place = {room: at for at, room in enumerate(self.catalogue.rooms)}
        for made in order:
            made["listed"] = True
            for room in dict.fromkeys((made["a"], made["b"])):
                if room:
                    self.of_room.setdefault(room, []).append(made)
        return order

    def of(self, rid):
        self.paired()
        reads.touch(reads.room_token(PAIRING, rid))
        return self.of_room.get(rid, [])

    def at(self, rid, direction):
        self.paired()
        reads.touch(reads.room_token(PAIRING, rid))
        return self.by_face.get((rid, direction))

    def fact(self, made):
        return [made["key"], made["how"], list(made.get("faces", made.get("at", ()))), made.get("partner", ""), made.get("beside", ""),
                made["rank"], bool(made.get("listed", False))]

    def pairing_of(self, rid):
        self.paired()
        return {"records": [self.fact(made) for made in self.of_room.get(rid, [])],
                "faces": {direction: self.fact(self.by_face[(rid, direction)]) for direction in DIRECTIONS if (rid, direction) in self.by_face}}

    def earlier(self, one, other):
        if not one.get("listed", False):
            return False
        return (one["rank"][0], self.place[one["rank"][1]], one["rank"][2]) < (other["rank"][0], self.place[other["rank"][1]], other["rank"][2])

    def note(self, key, asked):
        if not key or not asked:
            return
        self.questions[key] = sorted(set(self.questions.get(key, ())) | set(asked))

    def alone(self, key, make):
        land = self.step.land
        with land.alone():
            land.begin()
            try:
                made = make()
            finally:
                self.note(key, land.end())
        return made

    def way(self, faces):
        edge = new_edge()
        edge["a"], edge["dir_a"], edge["b"], edge["dir_b"] = faces[:4]
        edge["key"] = "%s:%s|%s:%s" % faces[:4]
        own = faces[4] if len(faces) > 4 else ""
        edge["exit_a"] = self.leads(edge["a"], edge["dir_a"], edge["b"])
        edge["exit_b"] = self.leads(edge["b"], edge["dir_b"], edge["a"])
        edge["one_way"] = edge["exit_a"] != edge["exit_b"]
        self.step.decide(edge, own, self.doors, self.portals)
        if own:
            edge["far"], edge["bent"], edge["loop"] = edge["b"], own != LOOP, own == LOOP
            edge["b"], edge["dir_b"], edge["exit_b"], edge["closure_b"] = "", "", False, {}
            edge["discovery"]["secret_b"] = False
            edge["key"] = "%s:%s|" % (edge["a"], edge["dir_a"])
        return self.across_map(edge)

    def single(self, rid, direction):
        edge = new_edge()
        edge["a"], edge["dir_a"], edge["key"] = rid, direction, "%s:%s|" % (rid, direction)
        edge["exit_a"] = edge["unmapped"] = True
        edge["passage"] = "vertical" if direction in VERTICAL else "none"
        self.step.decide_void(edge, self.doors)
        return self.across_map(edge)

    def pair(self, rid, direction, other):
        back = OPPOSITE[direction]
        edge = new_edge()
        if not other or before(rid, other):
            edge["a"], edge["dir_a"], edge["b"], edge["dir_b"] = rid, direction, other, back if other else ""
        else:
            edge["a"], edge["dir_a"], edge["b"], edge["dir_b"] = other, back, rid, direction
        edge["key"] = "%s:%s|%s" % (edge["a"], edge["dir_a"], "%s:%s" % (edge["b"], edge["dir_b"]) if edge["b"] else "")
        self.step.decide_closed(edge, self.doors)
        return edge

    def decided(self, made):
        if made["how"] == WAY:
            return self.way(made["faces"])
        if made["how"] == SINGLE:
            return self.single(*made["at"])
        edge = self.pair(made["at"][0], made["at"][1], made["partner"])
        edge["beside"] = made["beside"]
        return self.across_map(edge)

    def across_map(self, edge):
        side = edge["dir_a"]
        if edge["b"] or edge["beside"] or side not in SIDES:
            return edge
        here = edge["a"]
        coord = tuple(at + step for at, step in zip(self.catalogue.rooms[here]["coord"], OFFSETS[SIDES.index(side)], strict=True))
        frame = self.layout.frame_of(here)
        over = [rid for rid in self.catalogue.cells.get(coord, ()) if self.catalogue.drawn(rid) and self.layout.frame_of(rid) != frame]
        edge["across_map"] = min(over, key=int, default="")
        return edge

    def held(self, edge, made):
        self._entry_of[id(edge)] = made
        return edge

    def raw(self, made):
        return reads.memo(self._raw, made["n"], lambda: self.held(self.alone(made["key"], lambda: self.decided(made)), made))

    def emitted(self, made):
        return reads.memo(self._emitted, made["n"], lambda: self.alone(made["key"], lambda: self.emit(made)))

    def emit(self, made):
        from bake.edges import step as edges
        return edges.emitted(self, self.held(copy.deepcopy(self.raw(made)), made))

    def emitting(self, edge):
        return Emitting(self, edge)

    def record(self, rid, direction):
        made = self.at(rid, direction)
        if made is None:
            return None
        if self._now and self._entry_of.get(id(self._now[-1])) is made:
            return self._now[-1]
        if not self._now or self.earlier(made, self._entry_of[id(self._now[-1])]):
            if made.get("listed", False):
                self.emitted(made)
            if made["n"] in self._final:
                return self._final[made["n"]]
        return self.raw(made)

    def remake(self, made):
        if made["how"] == WAY:
            faces = self.faces(made["a"], made["dir_a"])
            return self.way(faces) if faces else None
        return self.decided(made)

    def sides(self):
        return [self.raw(made) for made in self.paired()]


class Emitting:
    def __init__(self, held, edge):
        self.held, self.edge = held, edge
        self.known = id(edge) in held._entry_of

    def __enter__(self):
        if self.known:
            self.held._final.setdefault(self.held._entry_of[id(self.edge)]["n"], self.edge)
            self.held._now.append(self.edge)
        return self.edge

    def __exit__(self, *failed):
        if self.known:
            self.held._now.pop()
        return False
