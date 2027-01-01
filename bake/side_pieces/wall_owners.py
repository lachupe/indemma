from __future__ import annotations

from collections import Counter, defaultdict
from typing import NamedTuple

from bake.coarse_plan import plan_world as pw
from bake.room_rules.side_records.frame_rect import lattice_rect
from bake.shared import grid, meet
from bake.shared.secret_faces import covered_on
from bake.side_pieces import street_rows
from bake.ways import way_records

STOREY, FLOOR, SKY, TERRAIN = 4, 5, 8, 9
ROOFED, OPEN, CITY, INDOORS = "roofed", "open", "CITY", "INDOORS"
OWN, HOUSE, PLANNED, LOT, ROW = "own", "house", "planned", "street_plot", "street_row"
RING, WORDS, GROUND, COVERED = "ring", "words", "town_ground", "covered"
HOUSES = (OWN, HOUSE, PLANNED, LOT, ROW)
OWNED, TOO_LONG, TWO_OWNERS, NO_OWNER = "owned", "too_long", "two_owners", "no_owner"
BUILT_OPEN, TOWN_GROUND = "built_open", "town_ground"
NO_WAY = ("closed", "void")
SLACK = 1.0
LOT_HOUSE = 0.85
LATTICE = 0.5


class Claim(NamedTuple):
    owner: str
    room: str
    low: float
    high: float


def axis(side):
    return 0 if side in ("north", "south") else 1


def line(row, side):
    p, q = sorted(pw.corners_of({"rect": lattice_rect(row)}, side))
    return list(p), list(q)


def faces(e):
    return (e["a"], e["dir_a"]), (e.get("b"), e.get("dir_b") or pw.OPPOSITE.get(e["dir_a"]))


def street_front(e, k, rows, frame_of):
    o = "b" if k == "a" else "a"
    here, home, portal = rows.get(e.get(k)), rows.get(e.get(o)), e.get("portal") or {}
    if here is None or home is None or e.get("stretch") or not e.get("kit_" + k) or not portal or "hill_flank" in portal:
        return False
    return here[SKY] == OPEN and home[SKY] == ROOFED and frame_of.get(e[k]) != frame_of.get(e[o])


def street_width(e, inside):
    stated = (e["portal"].get("hand_front") or {}).get("width")
    return stated / grid.CELL_UNITS if stated else min(inside, 1.0)


def door_at(e, k, rows, ways):
    rid, side = faces(e)["ab".index(k)]
    p, q = line(rows[rid], side)
    along = axis(side)
    window = ((ways.get(e["key"]) or {}).get("faces") or {}).get(k, {}).get("window") or {}
    p[along] += (0.5 + (window.get("at") or (0.0, 0.0))[along] / grid.CELL_UNITS) * (q[along] - p[along])
    return p


def level(row):
    return row[STOREY] * grid.LEVEL_HEIGHT + row[FLOOR]


def houses_above(rid, side, edges, rows, frame_of, ways):
    row, along = rows[rid], axis(side)
    p, _ = line(row, side)
    out = []
    for e in edges:
        for k, (over, across) in zip("ab", faces(e), strict=True) if e.get("dir_a") in pw.SIDES else ():
            kit, up = e.get("kit_" + k) or {}, rows.get(over)
            if up is None or not (kit.get("of") or kit.get("roofed")) or axis(across) != along or frame_of.get(over) != frame_of.get(rid):
                continue
            if up[STOREY] != row[STOREY] + 1 or abs(level(up) - level(row) - grid.LEVEL_HEIGHT) > meet.MEET_WITHIN:
                continue
            r, t = line(up, across)
            if meet.on_one_line(p[1 - along], r[1 - along]):
                r, t = front_stretch(e, k, rows, ways) if street_front(e, k, rows, frame_of) and not covered_on(e, k) else (r, t)
                out.append((r[along], t[along]))
    return out


def front_under(e, k, rows, ways, edges, frame_of):
    rid, side = faces(e)["ab".index(k)]
    (p, q), (r, t) = line(rows[rid], side), front_stretch(e, k, rows, ways)
    along = axis(side)
    if (q[along] - p[along]) - (t[along] - r[along]) > meet.MEET_WITHIN:
        for low, high in merged(houses_above(rid, side, edges, rows, frame_of, ways)):
            if min(high, t[along]) - max(low, r[along]) > meet.MEET_WITHIN:
                r[along], t[along] = max(p[along], min(low, r[along])), min(q[along], max(high, t[along]))
    return r, t


def front_stretch(e, k, rows, ways):
    (rid, side), (home, back) = faces(e) if k == "a" else reversed(faces(e))
    p, q = line(rows[rid], side)
    r, t = line(rows[home], back)
    along = axis(side)
    wide = street_width(e, t[axis(back)] - r[axis(back)])
    if q[along] - p[along] - wide <= meet.MEET_WITHIN:
        return p, q
    low = min(max(door_at(e, k, rows, ways)[along] - wide / 2.0, p[along]), q[along] - wide)
    p[along], q[along] = low, low + wide
    return p, q


def merged(spans):
    out = []
    for low, high in sorted(spans):
        if out and low <= out[-1][1] + meet.MEET_WITHIN:
            out[-1][1] = max(out[-1][1], high)
        else:
            out.append([low, high])
    return out


def past(span, claimed):
    low, high = span
    return max(0.0, high - low - sum(max(0.0, min(high, b) - max(low, a)) for a, b in merged(claimed)))


class WallOwners:
    def __init__(self, table, lots=None, rings=None, wall_named=(), rows=()):
        self.lots, self.rings, self.wall_named, self.street_rows = lots or {}, rings or {}, frozenset(wall_named), rows
        self.rows = {rid: row for f in table["frames"].values() for rid, row in f["rooms"].items()}
        self.frame_of = {rid: name for name, f in table["frames"].items() for rid in f["rooms"]}
        self.ways = way_records.sides(table)
        self.planned = {rid for part in ("plots", "houses") for house in table.get(part) or () for rid in house["rooms"]}
        self.edges = table["edges"]
        self.on, self.storeys = defaultdict(list), defaultdict(list)
        for e in table["edges"]:
            for k, (rid, side) in zip("ab", faces(e), strict=True) if e.get("dir_a") in pw.SIDES else ():
                if rid:
                    self.on[(rid, side)].append((e, k))
        self.members, streets = defaultdict(list), defaultdict(Counter)
        for rid, row in self.rows.items():
            self.members[self.frame_of[rid]].append(rid)
            if row[SKY] != OPEN:
                self.storeys[(self.frame_of[rid], row[STOREY])].append(rid)
            else:
                streets[self.frame_of[rid]][row[STOREY]] += 1
        self.main_storey = {frame: count.most_common(1)[0][0] for frame, count in streets.items()}

    def length(self, rid, side):
        p, q = line(self.rows[rid], side)
        return (q[axis(side)] - p[axis(side)]) * grid.CELL_UNITS

    def kind_of(self, rid):
        return PLANNED if rid in self.planned else HOUSE

    def claims(self, rid, side):
        row = self.rows[rid]
        if row[SKY] != OPEN:
            return [Claim(OWN, rid, 0.0, self.length(rid, side))]
        out = self.houses_beside(rid, side) + self.houses_entered(rid, side) + self.house_planned(rid, side) + self.row_planned(rid, side)
        for e, k in self.on[(rid, side)]:
            said = e.get("closure_" + k) or {}
            for owner, told in ((GROUND, said.get("town_side")), (WORDS, said.get("named"))):
                if told:
                    out.append(Claim(owner, str(said.get("by") or rid), 0.0, self.length(rid, side)))
        if not out and INDOORS in row[TERRAIN:TERRAIN + 1] and self.built_by_itself(rid, side):
            out.append(Claim(OWN, rid, 0.0, self.length(rid, side)))
        if not out and self.town_wall(rid, side):
            out.append(Claim(RING, rid, 0.0, self.length(rid, side)))
        return sorted(set(out), key=lambda c: (c.low, c.high, c.owner, c.room))

    def house_planned(self, rid, side):
        lot = self.lots.get((rid, side))
        if not lot or lot["frame"] != self.frame_of[rid] or abs(self.length(rid, side) - grid.CELL_UNITS) > meet.MEET_WITHIN:
            return []
        wide = (grid.CELL_UNITS - 2.0 * lot.get("inset_m", 0.0)) * (1.0 if lot.get("fill") else LOT_HOUSE)
        return [Claim(LOT, rid, (grid.CELL_UNITS - wide) / 2.0, (grid.CELL_UNITS + wide) / 2.0)]

    def row_planned(self, rid, side):
        line_m = [[(at - LATTICE) * grid.CELL_UNITS for at in corner] for corner in line(self.rows[rid], side)]
        return [Claim(ROW, rid, low, high) for row in self.street_rows if row["frame"] == self.frame_of[rid]
                for low, high in street_rows.spans_on(row, rid, side, line_m)]

    def town_wall(self, rid, side):
        row, frame = self.rows[rid], self.frame_of[rid]
        faces_on = self.on[(rid, side)]
        if frame not in self.rings or CITY not in row[TERRAIN:TERRAIN + 1] or not faces_on:
            return False
        if any(e.get("kind") not in NO_WAY or e.get("b" if k == "a" else "a") for e, k in faces_on) or self.room_beyond(rid, side):
            return False
        if row[STOREY] != self.main_storey[frame] and rid not in self.wall_named:
            return False
        return not self.built_by_itself(rid, side) and not self.ring_beyond(rid, side)

    def room_beyond(self, rid, side):
        (p, q), along, out = line(self.rows[rid], side), axis(side), pw.OPPOSITE[side]
        way = 1 if side in ("north", "east") else -1
        for other in self.members[self.frame_of[rid]]:
            r, t = line(self.rows[other], out)
            shared = min(q[along], t[along]) - max(p[along], r[along])
            if other != rid and shared > meet.MEET_WITHIN and way * (r[1 - along] - p[1 - along]) > -meet.MEET_WITHIN:
                return True
        return False

    def ring_beyond(self, rid, side):
        (p, q), along = line(self.rows[rid], side), axis(side)
        way = 1 if side in ("north", "east") else -1
        runs = [(max(low, p[along]), min(high, q[along])) for lies, at, low, high in self.rings[self.frame_of[rid]]
                if lies == along and way * (at - p[1 - along]) > meet.MEET_WITHIN and min(high, q[along]) > max(low, p[along])]
        return 2.0 * sum(high - low for low, high in merged(runs)) > q[along] - p[along]

    def built_by_itself(self, rid, side):
        for e, k in self.on[(rid, side)]:
            kit, closed = e.get("kit_" + k) or {}, e.get("closure_" + k) or {}
            if kit.get("cause") == "building" and kit.get("built") and str(closed.get("by")) == rid:
                return True
        return False

    def houses_beside(self, rid, side):
        row, along, back = self.rows[rid], axis(side), pw.OPPOSITE[side]
        p, q = line(row, side)
        out = []
        for other in self.storeys[(self.frame_of[rid], row[STOREY])]:
            r, t = line(self.rows[other], back)
            low, high = max(p[along], r[along]), min(q[along], t[along])
            if other != rid and meet.on_one_line(p[1 - along], r[1 - along]) and high - low > meet.MEET_WITHIN:
                out.append(self.claim(other, p[along], low, high))
        return out

    def houses_entered(self, rid, side):
        p, _ = line(self.rows[rid], side)
        along = axis(side)
        out = []
        for e, k in self.on[(rid, side)]:
            if street_front(e, k, self.rows, self.frame_of):
                low, high = (corner[along] for corner in front_under(e, k, self.rows, self.ways, self.edges, self.frame_of))
                out.append(self.claim(e["b" if k == "a" else "a"], p[along], low, high))
                if covered_on(e, k):
                    out.append(Claim(COVERED, rid, 0.0, self.length(rid, side)))
        return out

    def claim(self, house, start, low, high):
        return Claim(self.kind_of(house), house, (low - start) * grid.CELL_UNITS, (high - start) * grid.CELL_UNITS)

    def judge(self, rid, side, walls):
        claims = self.claims(rid, side)
        unowned = sum(past(span, [(c.low, c.high) for c in claims]) for span in merged(walls))
        houses = [c for c in claims if c.owner in HOUSES]
        twice = any(self.frame_of[a.room] != self.frame_of[b.room] and min(a.high, b.high) - max(a.low, b.low) > SLACK
                    for i, a in enumerate(houses) for b in houses[i + 1:])
        verdict = TWO_OWNERS if twice else OWNED
        if not claims:
            verdict = BUILT_OPEN if self.built_by_itself(rid, side) else NO_OWNER
        elif unowned > SLACK:
            verdict = TOO_LONG
        elif all(c.owner == GROUND for c in claims):
            verdict = TOWN_GROUND
        return {"verdict": verdict, "claims": claims, "unowned": round(unowned, 2)}
