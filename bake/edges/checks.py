from __future__ import annotations

import json

from bake.edges import kinds, portals
from bake.room_rules.room_facts import presentation as p
from bake.room_rules.room_facts.catalogue import DIRECTIONS, SIDES
from bake.shared import gate_tower

KINDS = (kinds.CLOSED, kinds.OPEN, kinds.OPENING, kinds.DRAWN, kinds.VERTICAL, kinds.VOID)
SHOWN = 40
SAMPLES = 12
GUARDS = {"problems": "", "exit_problems": "exit.record", "clash": "exit.record", "doorway_problems": "way.side_opening"}


class Problems(ValueError):
    def __init__(self, lines):
        self.lines = list(lines)
        super().__init__("%d problems, nothing written" % len(self.lines))

    def said(self):
        return self.lines[:SHOWN] + [str(self)]


def far_of(edge, rid):
    if rid == edge["a"] and edge["exit_a"]:
        return edge["b"] or edge["far"]
    if rid == edge["b"] and edge["exit_b"]:
        return edge["a"]
    return ""


def faces_of(edge):
    return [(rid, direction) for rid, direction in ((edge["a"], edge["dir_a"]), (edge["b"], edge["dir_b"])) if rid]


def closures_of(edge):
    return (edge["closure_a"], edge["closure_b"]) if edge["b"] else (edge["closure_a"],)


def bare(closure):
    return str(closure.get("kind", "none")) == "none"


def town_side_open(edge):
    pair = edge["class_pair"]
    if edge["kind"] != kinds.CLOSED or not (pair.startswith("city>") or ">city/" in pair):
        return False
    return all(bare(closure) and not str(closure.get("open_by", "")) for closure in closures_of(edge))


def by_hand(edge):
    return edge["kind_by"].startswith("hand")


def of_edge(edge, twice=False):
    key, kind = edge["key"], edge["kind"]
    leads = edge["exit_a"] or edge["exit_b"] or edge.get("kind_by") == kinds.FLIGHT
    found = []
    if kind not in KINDS:
        found.append("%s: kind \"%s\" is none of the kinds" % (key, kind))
    if twice:
        found.append("%s: two edges with one key" % key)
    if edge["through"] and kind == kinds.CLOSED:
        found.append("%s: a through-way is closed" % key)
    if leads and kind == kinds.CLOSED:
        found.append("%s: a way crosses the side and it is closed" % key)
    if not leads and kind in (kinds.OPENING, kinds.DRAWN, kinds.VERTICAL) and not edge["portal"]:
        found.append("%s: no way crosses the side and it is %s" % (key, kind))
    if not leads and kind == kinds.OPEN and not by_hand(edge):
        found.append("%s: no way crosses the side and it is open with no hand layer" % key)
    if edge["passage"] == "vertical" and kind not in (kinds.VERTICAL, kinds.VOID):
        found.append("%s: a way up or down is %s" % (key, kind))
    into = edge["passage"] == "into-space" or (bool(edge["portal"]) and edge["passage"] != "vertical")
    if into and kind != kinds.DRAWN and not by_hand(edge) and not portals.unmodelled(edge):
        found.append("%s: a way into a space is %s, not drawn" % (key, kind))
    prop = edge["doorway_prop"]
    if kind == kinds.OPEN and prop and not bool(prop.get("dropped", False)) and not edge["door"] and edge["passage"] == "level" and not edge["portal"]:
        found.append("%s: an archway stands on a way that is open floor: no wall for it (FIX.530)" % key)
    if town_side_open(edge):
        found.append("%s: a town's side with no way out is closed by nothing and nothing says why (FIX.530)" % key)
    return found


def problems(made, rooms=(), catalogue=None):
    found, keys, faces = [], set(), set()
    for edge in made:
        found.extend(of_edge(edge, edge["key"] in keys))
        keys.add(edge["key"])
        faces.update(faces_of(edge))
    for room in rooms:
        for direction in SIDES:
            if (str(room), direction) not in faces:
                found.append("%s:%s: a side with no edge" % (room, direction))
    if catalogue is not None:
        found.extend(exit_problems(made, catalogue, rooms))
    return found


def exit_problems(made, catalogue, rooms=()):
    found, flagged, closed = [], {}, {}
    for edge in made:
        for rid, direction in faces_of(edge):
            face = "%s:%s" % (rid, direction)
            if edge["kind"] == kinds.CLOSED:
                closed[face] = edge["key"]
            far = far_of(edge, rid)
            if far:
                flagged.setdefault(face, []).append((edge["key"], far))
        if edge["kind"] == kinds.VOID and (edge["exit_a"] or edge["exit_b"]) and not edge["unmapped"]:
            found.append("%s: a void with an exit that leads to a room of the map (FIX.833)" % edge["key"])
    for room in rooms or catalogue.rooms:
        rid = str(room)
        exits = catalogue.exits_of(rid)
        for direction in DIRECTIONS:
            entry = exits.get(direction, {})
            if not p.visible_exit(entry):
                continue
            leads = [str(target) for target in entry.get("outgoing", ()) if str(target) in catalogue.rooms]
            if not leads:
                continue
            face = "%s:%s" % (rid, direction)
            named = flagged.get(face, [])
            right = [name for name in named if name[1] in leads]
            if len(right) != 1:
                found.append("%s: an exit to %s is flagged on %d records naming it (%s) (FIX.833)" % (
                    face, leads[0], len(right), ", ".join("%s -> %s" % name for name in named)))
            if face in closed:
                found.append("%s: an exit to %s sits on the closed record %s (FIX.833)" % (face, leads[0], closed[face]))
    return found


def clash(held, made, rid, direction):
    if held is None or held["key"] == made["key"] or far_of(held, rid) or not far_of(made, rid):
        return []
    return ["%s:%s: record() found its face across held by %s, which _pairs() gave to this exit (FIX.833)" % (rid, direction, held["key"])]


def doorway_problems(records):
    found = []
    for record in records:
        doorway = record.get("doorway") if isinstance(record, dict) else None
        if not isinstance(doorway, dict) or not str(doorway.get("file", "")):
            continue
        opening = doorway.get("opening")
        if not isinstance(opening, dict) or not opening:
            found.append("%s: doorway piece %s has no measured opening (data/doorway_openings.json: run tools/doorway_openings.py; FIX.922)" % (
                str(record.get("key", "")), str(doorway["file"])))
    return found


def gate_problems(catalogue, made, records):
    if catalogue.lineage() != "same":
        return []
    lines, gates = [], {}
    for key, side in gate_tower.GATES.items():
        room = catalogue.room_of_key(key)
        if room:
            gates[(room, side)] = key
        else:
            lines.append("%s:%s: the gate tower's room is not on the map" % (key, side))
    for edge, record in zip(made, records, strict=False):
        for face in faces_of(edge):
            if face in gates and gate_tower.held_by(record) != face[0]:
                lines.append("%s: the gate tower of %s stands over no gate" % (edge["key"], gates[face]))
    return lines


def found(catalogue, made, records, clashes, rooms=None):
    lines = []
    if rooms is None or rooms:
        lines.extend(problems(made, list(catalogue.rooms) if rooms is None else rooms, catalogue))
    lines.extend(clashes)
    lines.extend(doorway_problems(records))
    lines.extend(gate_problems(catalogue, made, records))
    return lines


def stop(lines):
    if lines:
        raise Problems(lines)


def closed_looks_open(made, samples=SAMPLES):
    closed = looking = 0
    by_pair, shown = {}, []
    for edge in made:
        if edge["kind"] != kinds.CLOSED:
            continue
        closed += 1
        if all(bare(closure) for closure in closures_of(edge)):
            looking += 1
            by_pair[edge["class_pair"]] = by_pair.get(edge["class_pair"], 0) + 1
            if len(shown) < samples:
                shown.append(edge["key"])
    return {"closed": closed, "open_looking": looking, "by_pair": by_pair, "samples": shown}


def counted(counts):
    return json.dumps(counts, sort_keys=True, separators=(",", ":"), ensure_ascii=False)


def report(made, unplaced=()):
    by_kind, by_how = {}, {}
    through = through_door = 0
    for edge in made:
        by_kind[edge["kind"]] = by_kind.get(edge["kind"], 0) + 1
        how = "%s / %s" % (edge["kind"], edge["kind_by"])
        by_how[how] = by_how.get(how, 0) + 1
        if edge["through"]:
            through += 1
            if edge["door"]:
                through_door += 1
    looks = closed_looks_open(made)
    listed = ["%s %s -> %s" % (row["room"], row["dir"], ",".join(row["to"])) for row in unplaced]
    return "\n".join([
        "edges: %d" % len(made), "by kind: %s" % counted(by_kind), "by rule: %s" % counted(by_how),
        "through-ways: %d (with a door: %d, kept as openings)" % (through, through_door),
        "T0 (report only): %d closed edges, %d read open today (no boundary on either face)" % (looks["closed"], looks["open_looking"]),
        "  by class pair: %s" % counted(looks["by_pair"]), "  samples: %s" % ", ".join(looks["samples"]),
        "counts.unplaced: %d exits with no side (direction unknown), listed, not drawn: %s" % (len(unplaced), "; ".join(listed))])


def summary(table):
    return "%d edges, %d doors, %d asking the land" % (len(table["edges"]), len(table["doors"]), len(table["land_if"]))
