from __future__ import annotations

import math
import re
from collections import Counter

from bake.inputs import side_words
from bake.shared import grid, vocab

STONE, RUINED, PALISADE = "stone", "ruined", "palisade"
LAID = (STONE, RUINED, PALISADE)
LOW_WALL = "low_wall"
COURSE = {"hedge": "hedgerow", "fence": "fence"}
STATED = {"town_wall": STONE, "hedge": "hedge", "fence": "fence", "low_wall": "low_wall"}
HAND = {"space:lorien": "hedge"}
MIN_ROOMS = 3
MIN_SKY = 4
CITY_ROOMS = 20
SMALL = 8
HOBBIT = re.compile(r"\b(?:hobbits?|hobbiton|smials?)\b", re.I)
DWARVEN = re.compile(r"\b(?:dwarven|dwarvish|dwarves|dwarf)\b", re.I)
NAMED = re.compile(r"\b(?:camps?|encampments?|villages?|hamlets?|settlements?)\b", re.I)
FARM = re.compile(r"\b(?:farm\w*|homesteads?|cottages?|orchards?|corrals?)\b", re.I)
ELVEN = re.compile(r"\b(?:elven|elvish|elves|elf)\b", re.I)
HEDGE_SAID = re.compile(r"\bhedges?\b|\bhedgerows?\b", re.I)
FENCE_SAID = re.compile(r"\bfences?\b|\bfenced\b", re.I)
CITY = "CITY"
OUTSIDE_MOST = 1.3
SIDES = ("west", "north", "east", "south")
RING_LETTER = "r"
OPEN_BY = ("waterfront", "sea", "bridge", "bank", "hand")
WALL_SAID = re.compile(r"\b(?:city|town|outer|curtain|defensive)[ -]walls?\b|\bwalls? of the (?:city|town|fortress|citadel)\b|\bramparts?\b|\bbattlements?\b", re.I)
PALISADE_SAID = re.compile(r"\bpalisades?\b|\bstockades?\b", re.I)
WATERFRONT = re.compile(r"\b(?:coves?|beach(?:es)?|piers?|quays?|docks?|wharf|wharves|jetty|jetties|harbou?rs?|landing|ferry|ferries|ship|deck|gangway)\b", re.I)
OPENING_SAID = re.compile(r"\b(?:openings?|gaps?|breach\w*|way out|ways out|exit|exits|leads? out|open to the)\b", re.I)
WET = vocab.terrain("water_and_under")
WAY_KINDS = ("opening", "drawn", "open")
DISTANT_WALL = re.compile(r"\b(?:city|town) walls?\b[^.]{0,48}\bin the distance\b", re.I)
OUTSIDE_GATE = re.compile(r"\b(?:outside|before|approaching)\b[^.]*\bgates?\b", re.I)
NO_EXIT = ("closed", "void")
STEP = {"north": (0, 1), "south": (0, -1), "east": (1, 0), "west": (-1, 0)}
HAND_BUILT = ("drystone_wall", "ruined_wall", "fence", "hedgerow")


def text_of(fact):
    return "%s. %s" % (fact.get("name") or "", fact.get("text") or "")


def kind_of(place, rooms, facts, areas, stated, ringed, members=0, open_city=0):
    """(kind, by) of a settlement's ring, never none (the user, 2026-11-15: "It is in general always a ring"): see the module's words.
    `rooms` its rooms, `areas` {room: area}, `stated` {area: town_edge}, `members` and `open_city` its sizes."""
    if place in HAND:
        return HAND[place], "hand"
    if ringed:
        return PALISADE, "the edge table's ring (a palisaded settlement)"
    area = Counter(areas.get(r, "") for r in rooms if facts.get(r, {}).get("terrain") == CITY).most_common(1)
    area = area[0][0] if area else ""
    if area in HAND:
        return HAND[area], "hand"
    if STATED.get(stated.get(area, "")):
        return STATED[stated[area]], "town_edge %s of %s" % (stated[area], area)
    texts = [text_of(facts.get(r) or {}) for r in rooms]
    need = 1 if members < SMALL else 2
    said = [(sum(1 for t in texts if rx.search(t)), kind, least) for rx, kind, least in
            ((WALL_SAID, STONE, 1 if members < SMALL else 3), (PALISADE_SAID, PALISADE, need), (FENCE_SAID, "fence", need), (HEDGE_SAID, "hedge", need))]
    said = [(n, kind) for n, kind, least in said if n >= least]
    if said:
        n, kind = max(said, key=lambda x: x[0])
        return kind, "named in %d rooms" % n
    names = [str((facts.get(r) or {}).get("name") or "") for r in rooms]
    if open_city >= CITY_ROOMS:
        return STONE, "default: a city's stone wall"
    if DWARVEN.search(place) or sum(1 for t in texts if DWARVEN.search(t)) >= 2:
        return STONE, "default: a dwarven place's stone wall"
    if HOBBIT.search(place) or sum(1 for t in texts if HOBBIT.search(t)) >= 2:
        return "fence", "default: a hobbit village's fence"
    if ELVEN.search(place) or sum(1 for t in texts if ELVEN.search(t)) >= 2:
        return "low_wall", "default: an elven place's low wall"
    if FARM.search(place) or sum(1 for t in names if FARM.search(t)) >= 2 and not any(NAMED.search(t) for t in names):
        return "fence", "default: a farm's fence"
    return PALISADE, "default: a village's or camp's palisade"


def fill_between(rows, facts, member, sky, rounds=2):
    """`member` with the open rooms of `rows` (under the sky, on dry land, no road) that meet two or more of the town's rooms side by side: a
    field, a market or a park between the streets is inside the ring, not a hole in it (Bree's woodworkers' cabins 117619)."""
    member = list(member)
    rect = {r: tuple(float(v) for v in rows[r][:4]) for r in rows}

    def meets(a, b):
        return int(rows[a][4]) == int(rows[b][4]) and grid.sides_touch(rect[a], rect[b])

    for _ in range(rounds):
        inside = set(member)
        more = [r for r in sorted(rows) if r not in inside and sky(r) == "open" and (facts.get(r) or {}).get("terrain") not in WET + ("ROAD",)
                and sum(1 for o in inside if meets(r, o)) >= 2]
        if not more:
            break
        member += more
    return member


def towns(table, facts, town_edge):
    """The towns of the edge table: {"kind": {room: the ring's kind} of each town's rooms on its main storey, "town": {room: place} of every
    room of a town, "sides": {"room:side": kind} the edge table letters as a ring's, "stacked": {"room:side"} a side that looks under the
    town's rooms of another storey (side_city.stacked_town()'s rule on the table's rows), "gates": {room: (side, model row)} a palisaded
    settlement's front way, "places": {place: {"kind", "by", "rooms"}} for the report}. `facts` {room: {"terrain", "name", "text"}}."""
    areas, stated = town_edge or ({}, {})
    out = {"kind": {}, "town": {}, "sides": {}, "stacked": set(), "gates": {}, "places": {}, "ringed": set(), "open": set(),
           "frame": {rid: fid for fid, f in (table.get("frames") or {}).items() for rid in f["rooms"]}}
    groups = {fid: (f["rooms"], f.get("rings") or ()) for fid, f in (table.get("frames") or {}).items()}
    moved = table.get("world") or {}
    cells = {}
    for rid, fact in facts.items():
        if fact.get("terrain") == CITY and rid not in out["frame"] and "x" in fact:
            if DISTANT_WALL.search(str(fact.get("text") or "")):
                continue
            cells.setdefault((int(fact["x"]), int(fact["y"])), []).append(rid)
    seen = set()
    for cell in sorted(cells):
        if cell in seen:
            continue
        stack, cluster = [cell], []
        seen.add(cell)
        while stack:
            x, y = stack.pop()
            cluster += cells[(x, y)]
            for nb in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                if nb in cells and nb not in seen:
                    seen.add(nb)
                    stack.append(nb)
        first = sorted(cluster)[0]
        groups["land:%s/%s" % (areas.get(first, ""), first)] = ({r: moved.get(r) or [float(facts[r]["x"]), float(facts[r]["y"]), 1.0, 1.0, 0] for r in cluster}, ())
    for place in sorted(groups):
        rows, rings = groups[place]
        def sky(r, rows=rows):
            return str(rows[r][8]) if len(rows[r]) > 8 else "open"
        member = [r for r in rows if sky(r) != "underground" and (facts.get(r, {}).get("terrain") == CITY or sky(r) == "roofed")]
        open_city = [r for r in member if facts.get(r, {}).get("terrain") == CITY and sky(r) == "open"]
        names = [str((facts.get(r) or {}).get("name") or "") for r in rows]
        if rings:
            member = [r for r in rows if RING_LETTER in str(rows[r][7])]
        elif open_city and (len(member) >= MIN_ROOMS and (len(open_city) >= MIN_SKY or NAMED.search(place) or any(NAMED.search(t) for t in names))
                            or place.startswith("land:") and STATED.get(stated.get(place[5:].split("/")[0], "")) == STONE):
            pass
        elif not open_city and not place.startswith("land:") and (NAMED.search(place) or sum(1 for t in names if NAMED.search(t)) >= 2) \
                and any(sky(r) == "roofed" for r in rows) and sum(1 for r in rows if sky(r) == "open") >= 2:
            member = [r for r in rows if sky(r) != "underground" and facts.get(r, {}).get("terrain") not in WET]
        else:
            continue
        if not rings and not place.startswith("land:"):
            member = fill_between(rows, facts, member, sky)
            member = [r for r in member if not (OUTSIDE_GATE.search(str((facts.get(r) or {}).get("name") or "")) and max(float(rows[r][2]), float(rows[r][3])) <= OUTSIDE_MOST)]
        kind, by = kind_of(place, list(rows), facts, areas, stated, bool(rings), len(member), len(open_city))
        storey = Counter(int(rows[r][4]) for r in (open_city or member)).most_common(1)[0][0] if (open_city or member) else 0
        out["places"][place] = {"kind": kind, "by": by, "rooms": len(member)}
        out["ringed"].update({place} if rings else ())
        out["open"].update(open_city)
        level = {tuple(float(v) for v in rows[r][:4]) for r in member if len(rows[r]) <= 5 or not float(rows[r][5] or 0.0)}
        for r in member:
            out["town"][r] = place
            if len(rows[r]) > 5 and float(rows[r][5] or 0.0) and tuple(float(v) for v in rows[r][:4]) in level:
                continue
            if int(rows[r][4]) == storey or rings:
                out["kind"][r] = kind
        for r in member if rings else ():
            for i, side in enumerate(SIDES):
                if str(rows[r][7])[i:i + 1] == RING_LETTER:
                    out["sides"]["%s:%s" % (r, side)] = kind
        for ring in rings:
            if ring.get("gate"):
                out["gates"][str(ring.get("room") or ring["key"].split("/")[-1].split("#")[0])] = (ring["gate"], ring.get("gate_model") or {})
        rect = {r: (float(rows[r][0]), float(rows[r][1]), float(rows[r][0]) + float(rows[r][2]), float(rows[r][1]) + float(rows[r][3])) for r in member}
        if not rings:
            for r in islands({r: rect[r] for r in member if r in out["kind"]}, {r for r in member if sky(r) == "open"}):
                del out["kind"][r]
        for r in member:
            if r not in out["kind"] or rings:
                continue
            x0, y0, x1, y1 = rect[r]
            probes = {"north": (x0, y1, x1, y1 + 0.5), "south": (x0, y0 - 0.5, x1, y0), "east": (x1, y0, x1 + 0.5, y1), "west": (x0 - 0.5, y0, x0, y1)}
            for side, box in probes.items():
                for o in member:
                    if o != r and int(rows[o][4]) < storey and overlap(rect[o], box):
                        out["stacked"].add("%s:%s" % (r, side))
                        break
    return out


def islands(rects, streets):
    """The rooms of `rects` ({room: (x0, y0, x1, y1)}, one storey of a town) in groups of touching rooms with no room of `streets` (its open
    CITY rooms) among them: a building of the town laid apart from it, which keeps its own walls and gets no ring."""
    left, out = set(rects), []
    while left:
        group, walk = set(), [left.pop()]
        while walk:
            r = walk.pop()
            group.add(r)
            a = rects[r]
            near = [o for o in left if grid.rects_meet(grid.sized(a), grid.sized(rects[o]))]
            for o in near:
                left.discard(o)
                walk.append(o)
        if not group & streets:
            out += sorted(group)
    return out


def overlap(a, b):
    return grid.rects_overlap(grid.sized(a), grid.sized(b))


def exception(e, here, there, side, closure, fact, across):
    """Why a side of the outline carries no ring ("" : it does). The user, 2026-11-15: "It is in general always a ring, except for exceptions:
    piers, harbours, ferries, places where descriptions literally state, that there is some opening and exit out": a side the edge table
    leaves open by a stated reason (`open_by`), a pier's, quay's, harbour's, ferry's or ship's room (its name), a side whose own sentence
    states an opening or a way out. Nothing else: the sea or a river beside a town is no exception (the wall stands on the shore)."""
    if (closure or {}).get("open_by") in OPEN_BY:
        return str(closure["open_by"])
    if WATERFRONT.search(fact.get("name") or ""):
        return "waterfront"
    if e.get("kind") in NO_EXIT and OPENING_SAID.search(side_words.side_sentences(fact.get("text"), side)):
        return "opening"
    return ""


def hand_open(hand, room, side, e):
    """"hand" where a hand line (data/overlays/sides_hand.json, side_hand.hand_sides()) gives the side of the outline a natural kind (rock, a
    shore, a cliff, reeds) and the side has no way: the hand chose its look, the town's wall does not stand there (MAPEDIT.914, the user,
    2026-11-17, at the Grey Havens' Rocky Crag 1619: "this and i think all western rooms shall have no walls"; "still walls" on 2026-11-20,
    when the frames' sides read no hand line at all). A built kind (a wall, a fence) keeps the ring behind it; "" otherwise."""
    given = (hand or {}).get((room, side))
    return "hand" if given and given[0] not in HAND_BUILT and e.get("kind") in NO_EXIT else ""


class Outside:
    """What lies outside a town's rooms on one storey: the lattice round their rectangles (RES points a cell, MARGIN cells out) flooded from
    its border through whatever no room covers. A yard the rooms enclose is not outside."""
    RES, MARGIN = 8, 2

    def __init__(self, rects):
        from collections import deque
        self.x0 = math.floor(min(r[0] for r in rects)) - self.MARGIN
        self.y0 = math.floor(min(r[1] for r in rects)) - self.MARGIN
        self.w = (math.ceil(max(r[2] for r in rects)) + self.MARGIN - self.x0) * self.RES
        self.h = (math.ceil(max(r[3] for r in rects)) + self.MARGIN - self.y0) * self.RES
        covered = bytearray(self.w * self.h)
        for x0, y0, x1, y1 in rects:
            for j in range(max(0, int(round((y0 - self.y0) * self.RES))), min(self.h, int(round((y1 - self.y0) * self.RES)))):
                a, b = max(0, int(round((x0 - self.x0) * self.RES))), min(self.w, int(round((x1 - self.x0) * self.RES)))
                covered[j * self.w + a:j * self.w + b] = b"\x01" * max(0, b - a)
        self.out = bytearray(self.w * self.h)
        queue = deque([0])
        self.out[0] = 1
        while queue:
            i = queue.popleft()
            x, y = i % self.w, i // self.w
            for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                if 0 <= nx < self.w and 0 <= ny < self.h and not covered[ny * self.w + nx] and not self.out[ny * self.w + nx]:
                    self.out[ny * self.w + nx] = 1
                    queue.append(ny * self.w + nx)

    def beyond(self, stretch, n):
        """Whether the ground just past a side's stretch (lattice corners (p, q)), on the side `n` points to, is outside: half its samples or more."""
        if stretch is None:
            return False
        (px, py), (qx, qy) = stretch
        hits = 0
        for t in (0.1, 0.3, 0.5, 0.7, 0.9):
            x = px + (qx - px) * t + n[0] * 1.5 / self.RES
            y = py + (qy - py) * t + n[1] * 1.5 / self.RES
            i, j = int(math.floor((x - self.x0) * self.RES)), int(math.floor((y - self.y0) * self.RES))
            hits += 1 if 0 <= i < self.w and 0 <= j < self.h and self.out[j * self.w + i] else 0
        return hits >= 3


def outlined(ring, outside, e, here, there, side, stretch):
    town, tag = ring["town"], "%s:%s" % (here, side)
    way = e.get("kind") in WAY_KINDS
    if town.get(here) in (ring.get("ringed") or ()):
        return tag in (ring.get("sides") or {}) or way and (ring.get("gates") or {}).get(here, ("",))[0] == side
    if there and town.get(there) == town.get(here) or tag in (ring.get("stacked") or ()) and not (way and there):
        return False
    return outside[town[here]].beyond(stretch, STEP[side])


def why_none(e, here, there, side, closure, fact, across, hand):
    return exception(e, here, there, side, closure, fact, across) or hand_open(hand, here, side, e)
