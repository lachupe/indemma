from __future__ import annotations

from bake.edges import checks, doors, portals
from bake.room_facts import presentation as p
from bake.room_facts.catalogue import DIRECTIONS, OPPOSITE, SIDES

VERTICAL = ("up", "down")
BENT = "bent"
LOOP = "loop"
DROPPED = ("evidence", "loop", "unmapped", "also")


def new_edge():
    return {"key": "", "a": "", "b": "", "dir_a": "", "dir_b": "", "exit_a": False, "exit_b": False, "closure_a": {}, "closure_b": {},
            "passage": "none", "way_kind": "", "door": {}, "doorway_prop": {}, "portal": {}, "arch": {}, "home": {}, "way": {},
            "discovery": {}, "one_way": False, "one_way_kind": "", "high_face": "", "cue": "", "class_pair": "", "kind": "", "kind_by": "",
            "through": False, "beside": "", "far": "", "bent": False, "loop": False, "unmapped": False, "also": []}


def compact(edge):
    kept = {}
    for field, value in edge.items():
        if field in DROPPED or (field == "passage" and value == "none"):
            continue
        if field == "bent" and not edge["far"]:
            continue
        if field == "bent" or (value != "" and value != {} and value is not False):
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
        self.way_keys = {}
        self.closed = []
        self.made_from = {}
        self.questions = {}
        self.clashes = []
        self._into = None
        self.doors = doors.Doors(step, self)
        step.records = self
        self.portals = portals.Portals(step)

    def leads(self, rid, direction, to):
        entry = self.catalogue.exits_of(rid).get(direction, {})
        return p.visible_exit(entry) and to in entry.get("outgoing", ())

    def leaders(self, far, back, direction):
        if self._into is None:
            index = {}
            for room in self.catalogue.rooms:
                for d, entry in self.catalogue.exits_of(room).items():
                    if not p.visible_exit(entry):
                        continue
                    for target in entry.get("outgoing", ()):
                        index.setdefault((str(target), OPPOSITE.get(d, ""), d), []).append(room)
            self._into = {at: sorted(rooms, key=int) for at, rooms in index.items()}
        return self._into.get((far, back, direction), [])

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

    def compute(self, rid, direction):
        faces = self.faces(rid, direction)
        if not faces:
            return None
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
        return edge

    def record(self, rid, direction):
        face = (rid, direction)
        if face in self.by_face:
            return self.by_face[face]
        self.step.land.begin()
        made = self.compute(rid, direction)
        self.note(made["key"] if made is not None else "", self.step.land.end())
        if made is None:
            return None
        a_face = (made["a"], made["dir_a"])
        self.clashes.extend(checks.clash(self.held_across(made), made, rid, direction))
        first = self.by_face.get(a_face)
        if first is None:
            first = made
            self.by_face[a_face] = made
            self.way_keys[a_face] = made["key"]
            if made["b"]:
                self.by_face[(made["b"], made["dir_b"])] = made
                self.way_keys[(made["b"], made["dir_b"])] = made["key"]
        self.by_face.setdefault(face, first)
        self.way_keys.setdefault(face, first["key"])
        return first

    def held_across(self, made):
        if not made["b"]:
            return None
        return self.by_face.get((made["a"], made["dir_a"])) or self.by_face.get((made["b"], made["dir_b"]))

    def note(self, key, asked):
        if not key or not asked:
            return
        self.questions[key] = sorted(set(self.questions.get(key, ())) | set(asked))

    def noted(self, make):
        self.step.land.begin()
        edge = make()
        self.note(edge["key"], self.step.land.end())
        return edge

    def remake(self, edge):
        if edge["key"] not in self.made_from:
            return self.compute(edge["a"], edge["dir_a"])
        rid, direction = self.made_from[edge["key"]]
        if not edge["b"] and edge["unmapped"]:
            return self.single(rid, direction)
        again = self.pair(rid, direction, edge["b"] if edge["a"] == rid else edge["a"])
        again["beside"] = edge["beside"]
        return again

    def has_face(self, rid, direction):
        held = self.record(rid, direction)
        return held is not None and ((held["a"], held["dir_a"]) == (rid, direction) or (held["b"], held["dir_b"]) == (rid, direction))

    def ways(self):
        seen, found = set(), []
        for room in self.catalogue.rooms:
            exits = self.catalogue.exits_of(room)
            for direction in DIRECTIONS:
                if direction not in exits or not p.visible_exit(exits[direction]):
                    continue
                made = self.record(room, direction)
                if made is not None and made["key"] not in seen:
                    seen.add(made["key"])
                    found.append(made)
        return found

    def keep(self, edge, rid, direction):
        self.closed.append(edge)
        self.made_from[edge["key"]] = (rid, direction)
        self.by_face[(edge["a"], edge["dir_a"])] = edge
        if edge["b"]:
            self.by_face[(edge["b"], edge["dir_b"])] = edge

    def single(self, rid, direction):
        edge = new_edge()
        edge["a"], edge["dir_a"], edge["key"] = rid, direction, "%s:%s|" % (rid, direction)
        edge["exit_a"] = edge["unmapped"] = True
        edge["passage"] = "vertical" if direction in VERTICAL else "none"
        self.step.decide_void(edge)
        return edge

    def pair(self, rid, direction, other):
        back = OPPOSITE[direction]
        edge = new_edge()
        if not other or before(rid, other):
            edge["a"], edge["dir_a"], edge["b"], edge["dir_b"] = rid, direction, other, back if other else ""
        else:
            edge["a"], edge["dir_a"], edge["b"], edge["dir_b"] = other, back, rid, direction
        edge["key"] = "%s:%s|%s" % (edge["a"], edge["dir_a"], "%s:%s" % (edge["b"], edge["dir_b"]) if edge["b"] else "")
        self.step.decide_closed(edge)
        return edge

    def make_closed(self):
        for rid in sorted(self.catalogue.rooms, key=int):
            exits = self.catalogue.exits_of(rid)
            for direction in DIRECTIONS:
                if self.has_face(rid, direction):
                    continue
                if p.visible_exit(exits.get(direction, {})):
                    self.keep(self.noted(lambda: self.single(rid, direction)), rid, direction)
                    continue
                if direction not in SIDES:
                    continue
                partner = touching = ""
                for other in self.layout.beside(rid, SIDES.index(direction)):
                    if other == rid or other not in self.catalogue.rooms:
                        continue
                    if not self.has_face(other, OPPOSITE[direction]):
                        partner = other
                        break
                    touching = touching or other
                edge = self.noted(lambda: self.pair(rid, direction, partner))
                if not partner:
                    edge["beside"] = touching
                self.keep(edge, rid, direction)

    def sides(self):
        found = self.ways()
        seen = {edge["key"] for edge in found}
        self.make_closed()
        return found + [edge for edge in self.closed if edge["key"] not in seen]
