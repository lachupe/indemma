"""The land of the ways across room sides (borders design P1.8, step 1): every walked way on the land meets the walk rule.

A walked way is an OPEN or OPENING edge between two rooms of the land (or land and water) whose plates stand on the final land. Along its line, 4 units
each side of the side, no step may be over WALK_STEP between points 0.5 apart (bake/side_pieces/way_clear.py way_land_bad(), T3). The planes stage, the banks and
the lips leave crests, lips and steep water edges in many ways' lines (568 on bake 8, storage/p18-land-shapes/T3-CLASSES.md); this pass, the last change
to the land before the decks are cleared (tools/planes_faces_stage.py join_tiles()), grades them:

  grade     the way's centre profile projected onto the nearest profile with no step over GRADE (a crest across a ford is cut through, a steep water
            edge spread back), applied across the way's width with a soft shoulder; the land's points the stage holds (plates' stands, doors, decks) and
            the water's are never moved
  lengthen  when the two ends are too far apart in height for 8 units, the slope reaches further into both rooms' cells (LONG_LEN), never into a
            held point
  steps     a land-water way whose drop to the water is over HIGH_BANK (the user, 2026-11-05, Q2): treads down the bank on the way's line, a flat
            landing just over the water; rough on a wild bank, even on a made way (Q1); and a made way on the land whose drop is over HIGH_BANK
            (Q1: built steps on a made way)
  notch     a way the plates' stands or the rooms' flat cores block (step 2: steep:held, 47 in trial 3) is graded again with those points of its strip
            let go, so its slope reaches into the stand's edge; never a room's core (cores_mask(): its floor), the plates' middles (where a room's floor is read, R9), the doors' thresholds, the
            decks and the open sides' aprons (`firm`) and the water never move

Exempt, each with a reason in the report (the user's Q3: water-to-water joins are swum, left to the cascades work): `swum`, `city` (the city draws its
own ways), `bridge` (T12: a bridge's rooms are not touched), `plate` (a room of no land plate: indoors, under, a local space).
A way out of a house whose pad is laid on the land (surface.json `house_pads`, FIX.1396) is a walked way, whatever its room, its street or its
door's secret: the pad stays level (pads_mask()) and the slope begins past
its rim, at the gentlest of DOOR_GRADES the ground before the door has the length for.

Nothing here reads or writes a file but `apply()`, `ways_of_folder()` and `write_taken()`, which take the stage's folder or a path; the rest are pure functions over numpy arrays (tests/test_side_land.py).
"""
from __future__ import annotations

import json
import math
import re
import zlib
from collections import Counter

import numpy as np

from bake.shared import land_mask
from bake.shared.common import is_deck
from bake.shared.grid import CELL_UNITS, FINE
from bake.side_pieces import walk_step

CELL, PER = CELL_UNITS, FINE
STEP = 0.5
WALK = walk_step.WALK_STEP
GRADE = 0.5
GRADE_LONG = 0.57
DOOR_GRADES = (0.4, 0.55, 0.7, 0.85)
MOST = 4.0
HALF_LEN = 4.0
LONG_LEN = 6.0
HALF_W = 1.3
SHOULDER = 2.0
STEPS_HALF_W = 2.2
STEPS_SHOULDER = 4.0
HIGH_BANK = 3.0
CUT_LEAST = 0.4
OWN_MARGIN = 2
MIDDLE = 2.0
LANDING = 2
DRY = 0.05
ROUNDS = 8
MADE = re.compile(r"\b(road|roads|trail|path|track|lane|street|stair|stairs|steps|highway|causeway|pass|switchback)\b", re.I)
CLIMB = re.compile(r"\b(steps?|stairs?|stairway|staircase|stepping[- ]stones?|carved|hewn|path (?:\w+ ){0,3}up|climb\w*|clamber\w*|scrambl\w*|ladder)\b", re.I)
BUILT = re.compile(r"\b(stairs?|stairway|staircase|steps|carved|hewn|built|masonry|flagstones?|paved)\b", re.I)
BLOCKED = re.compile(r"\b(sheer|unclimbable|impassable|block(?:s|ed)? (?:any|every|all|the way)|no way (?:out|up|down)|cannot (?:climb|get out|leave)|"
                     r"impossible to (?:climb|get out|leave))\b", re.I)
STAIR_CUT = "stair cut"
NORMAL = {"north": (0, 1), "south": (0, -1), "east": (1, 0), "west": (-1, 0)}
SKIP_CLASSES = {"city": "city", "indoors": "plate", "under": "plate", "underwater": "plate", "other": "plate"}


def classes_of(edge):
    """(class of a, class of b) from the edge's class_pair "a>b/passage" (EdgeWays.group(): land, water, city, indoors, under, underwater, other)."""
    pair = str(edge.get("class_pair") or "").split("/")[0]
    a, _, b = pair.partition(">")
    return a, b


def pads_of(surface):
    """{room: its house's place in surface.json's `house_pads` list} of the houses whose pad is laid on the land."""
    rows = (surface.get("house_pads") or {}).get("list") or ()
    return {str(room): at for at, row in enumerate(rows) if row.get("laid") for room in row["rooms"]}


def leaves_a_house(edge, pads):
    return pads.get(str(edge.get("a"))) != pads.get(str(edge.get("b")))


def class_reason(edge, pads=None):
    """Why an edge is no walked way on the land by its rooms' classes alone (None: it may be one): plate (indoors, under, a local space), city, swum
    (water to water, the user's Q3). bake/side_pieces/side_pieces.py's T3 counts the land only where this is None. On a way out of a house of `pads`
    (pads_of()) the house and a street before it are land."""
    ca, cb = classes_of(edge)
    if pads and leaves_a_house(edge, pads):
        ca, cb = ("land" if str(edge.get(end)) in pads or kind == "city" else kind for end, kind in (("a", ca), ("b", cb)))
    reason = SKIP_CLASSES.get(ca) or SKIP_CLASSES.get(cb)
    return reason or ("swum" if ca == "water" and cb == "water" else None)


def walked_ways(edges, sides, plates, names=None, stairs=(), walks=None, pads=None):
    """The walked ways and the exempt ones: ([way], Counter of exempt reasons). A way is {key, a, b, cx, cy, ax, ay, water, made}: its centre on
    the side (world units, room centres at cell * CELL), the unit axis from a to b, whether one end is water, whether it is a made way (a ROAD room or
    words that name a road, trail, path, stair...). `plates`: surface.json's plates (`c` in cells); `sides`: the side plan's sides or taken_of() them (an entrance's `at`
    is the way's centre); `names`: room id -> (name, terrain[, words]), for the made test and a flight's reason (CLIMB, BUILT, BLOCKED): the way's
    `climb` (the climb word, "" for none) and `built`; a way the words call sheer or blocked is exempt ("blocked by words"). `stairs`: the
    pairs (a, b) a socket's fit check laid a stair on (surface.json `sockets`, bake/sockets/socket_fit.py stairs(); the user, 2026-11-15, Weathertop's
    north path: "a stair cut into the hill"): a made way whose climb is that stair, its steps built (hewn), whatever its words say. `walks`: the
    hand's walks (bake/inputs/hand_readers.py walk_grades(): {frozenset({a, b}): grade}): such a way's `grade`, which grade_way() lays it at (rise over run). `pads`: pads_of(); a
    house's way out has the DOOR_GRADES grade_way() tries (`grades`, rise over run)."""
    names = names or {}
    walks = walks or {}
    pads = pads or {}
    stairs = {frozenset((str(a), str(b))) for a, b in stairs}
    out, exempt = [], Counter()
    for e in edges:
        if e.get("kind") not in ("open", "opening", "drawn") or not e.get("b"):
            continue
        ca, cb = classes_of(e)
        reason, housed = class_reason(e, pads), leaves_a_house(e, pads)
        pa, pb = plates.get(str(e["a"])), plates.get(str(e["b"]))
        if reason is None and (pa is None or pb is None or (not housed and "city" in (pa.get("class"), pb.get("class")))):
            reason = "plate" if pa is None or pb is None else "city"
        if reason is None and (pa.get("kind") == "bridge" or pb.get("kind") == "bridge" or is_deck(pa) or is_deck(pb)):
            reason = "bridge"
        rec = sides.get(e["key"]) or {}
        ent = rec.get("entrance")
        if reason is None and ent and not housed and (rec.get("secret") or ent.get("state") == "secret" or rec.get("frame") == "plate"):
            reason = "closed until found" if rec.get("frame") != "plate" else "plate"
        if reason:
            exempt[reason] += 1
            continue
        ax, ay = NORMAL.get(e.get("dir_a"), (0, 0))
        n = 1.0
        if not (ax or ay):
            exempt["plate"] += 1
            continue
        if ent:
            cx, cy = ent["at"][0] - CELL / 2.0, ent["at"][1] - CELL / 2.0
        else:
            cx, cy = (pa["c"][0] + pb["c"][0]) * CELL / 2.0, (pa["c"][1] + pb["c"][1]) * CELL / 2.0
        rows = [names.get(str(r)) or ("", "") for r in (e["a"], e["b"])]
        made = any(row[1] == "ROAD" for row in rows) or e.get("way_kind") == "road" or bool(MADE.search(" ".join(row[0] for row in rows)))
        words = " ".join(row[0] + " " + (row[2] if len(row) > 2 else "") for row in rows)
        if BLOCKED.search(words):
            exempt["blocked by words"] += 1
            continue
        climb = CLIMB.search(words)
        if frozenset((str(e["a"]), str(e["b"]))) in stairs:
            out.append({"climb": STAIR_CUT, "built": True, "key": e["key"], "a": str(e["a"]), "b": str(e["b"]), "cx": cx, "cy": cy, "ax": ax / n,
                        "ay": ay / n, "water": "water" in (ca, cb), "water_end": 1 if cb == "water" else (-1 if ca == "water" else 0), "made": True})
            continue
        out.append({"climb": climb.group(0).lower() if climb else "", "built": bool(BUILT.search(words)),"key": e["key"], "a": str(e["a"]), "b": str(e["b"]), "cx": cx, "cy": cy, "ax": ax / n, "ay": ay / n,
                    "water": "water" in (ca, cb), "water_end": 1 if cb == "water" else (-1 if ca == "water" else 0), "made": made})
        grade = walks.get(frozenset((str(e["a"]), str(e["b"]))))
        if grade is not None:
            out[-1]["grade"] = float(grade)
        elif housed:
            out[-1]["grades"] = DOOR_GRADES
    return out, exempt


def ts(half):
    return np.arange(-half, half + 1e-6, STEP)


def steep(h, limit=WALK):
    """Whether a profile sampled STEP apart has a step over the walk rule (or over `limit`: a hand's walk, way_limits()); of a table of profiles
    (table_of()), each row's answer."""
    return (np.abs(np.diff(h)) > limit + 1e-9).any(axis=-1)


def way_limits(way):
    """(the step a way's profile may take between samples STEP apart, the step this pass lays it at): the walk rule's and GRADE, or a hand's walk's
    `grade` (rise over run, walked_ways() `walks`) for both where it is gentler."""
    if way.get("grade") is None:
        return WALK, GRADE
    s = min(GRADE, float(way["grade"]) * STEP)
    return s, s


def first_limit(way):
    """The step grade_way() tests a way by at its turn: a house's way (`grades`) by its gentlest grade."""
    grades = way.get("grades")
    return way_limits(dict(way, grade=grades[0]) if grades else way)[0]


def graded(h, s=GRADE, fixed=None):
    """The profile with no step over `s` nearest to `h` that keeps its two ends and the `fixed` samples (bool, e.g. over water or on a plate's
    stand) as they are; None when no such profile exists (the fixed heights too far apart for the samples between them). Clipped into the band the
    fixed samples allow, then relaxed forward and back until every step holds: a crest across the way is cut through, a pit filled, a steep edge
    spread back from the water."""
    h = np.asarray(h, float)
    n = len(h)
    fix = np.zeros(n, bool) if fixed is None else np.asarray(fixed, bool).copy()
    fix[0] = fix[-1] = True
    k = np.nonzero(fix)[0]
    i = np.arange(n)
    dist = np.abs(i[:, None] - k[None, :]) * s
    lo = (h[k][None, :] - dist).max(axis=1)
    hi = (h[k][None, :] + dist).min(axis=1)
    if (lo > hi + 1e-9).any():
        return None
    p = np.clip(h, lo, hi)
    for _ in range(4 * n):
        before = p.copy()
        for m in range(1, n):
            p[m] = min(max(p[m], p[m - 1] - s), p[m - 1] + s)
        for m in range(n - 2, -1, -1):
            p[m] = min(max(p[m], p[m + 1] - s), p[m + 1] + s)
        p[fix] = h[fix]
        if np.array_equal(p, before):
            break
    return p


def pinned(land, way, half):
    """The samples of a way's line the pass cannot move: all four points of their triangle held or wet, or over water (a walk on the sheet)."""
    t, X, Y = line(way, half)
    i, j = land.ij(X, Y)
    i0, j0 = np.floor(i).astype(int), np.floor(j).astype(int)
    w, d = land.fine.shape[1] - 1, land.fine.shape[0] - 1
    stuck = np.ones(len(t), bool)
    for dj in (0, 1):
        for di in (0, 1):
            jj, ii = np.clip(j0 + dj, 0, d), np.clip(i0 + di, 0, w)
            stuck &= land.held[jj, ii] | land.wet[jj, ii]
    if way.get("water"):
        stuck |= np.isfinite(land.level(X, Y)) & (land.level(X, Y) >= land.at(X, Y))
    return stuck


def stepped(h, water_at, made, seed, s=GRADE, level=None, risers_at=None):
    """Steps down a high bank (the user's Q2), the profile read from the land end (index 0) to the first wet sample `water_at`: risers of at most
    `s` with treads between them, then a flat landing DRY over the water's edge for LANDING samples. On a made way the risers are even; on a wild bank
    (Q1: no built steps out in the wild) rough, uneven by `seed`. None when the bank is too short for its drop (graded() serves then).
    `risers_at`: a list that gets each riser's sample (from the land end), for the treads' stones (bake/side_pieces/side_pieces.py lay_steps())."""
    h = np.asarray(h, float)
    top, low = h[0], (h[water_at] if level is None else level) + DRY
    drop = top - low
    flight = water_at - LANDING
    risers = int(math.ceil(drop / s - 1e-9))
    if drop <= s or risers > flight:
        return None
    rnd = np.random.default_rng(seed)
    if not made:
        risers = min(flight, int(math.ceil(drop / (0.8 * s))))
    rise = np.full(risers, drop / risers)
    at = np.linspace(1, flight, risers)
    if not made:
        w = rnd.uniform(0.75, 1.25, risers)
        rough = drop * w / w.sum()
        if rough.max() <= s:
            rise = rough
        jittered = np.round(np.clip(at + rnd.uniform(-0.35, 0.35, risers) * flight / risers, 1, flight)).astype(int)
        if len(set(jittered.tolist())) == risers:
            at = np.sort(jittered)
    at = np.round(at).astype(int)
    if risers_at is not None:
        risers_at[:] = sorted(set(at.tolist()))
    p = np.array(h, float)
    level = top
    for i in range(1, water_at):
        level -= rise[at == i].sum()
        p[i] = max(level, low) if i <= flight else low
    p[water_at:] = np.minimum(p[water_at:], low)
    return p


class Fine:
    """height_fine as GroundHeight reads it (side_pieces.Ground's triangles) over an array this pass edits in place, with the masks it keeps off:
    `held` (plates' stands, doors, decks: the floors' points) and `wet` (the water's points: the bed is the water rules'), and the water's `sheet`
    (its level per point, NaN dry). `loose`: the held points a notch may let go within a way's strip (the stands and cores but their plates'
    middles and the `firm` points); None: none. `owners`: {room: (j0, j1, i0, i1)} each plate's points grown by OWN_MARGIN: a notch lets go
    only its own two rooms' (own_loose()); None: every loose point. `bank`: the strips of the water's closed sides (bank_strips(); water_verdict R6), their floor per
    point (the water's level + CLOSED_BANK; NaN off them): no cut takes a closed side's bank (trials 4, 5: 7433, 118251, 22339); None: none."""

    def __init__(self, fine, west, north, per=PER, sheet=None, held=None, wet=None, loose=None, bank=None, owners=None):
        self.fine, self.west, self.north, self.per, self.sheet = fine, west, north, per, sheet
        self.held = held if held is not None else np.zeros(fine.shape, bool)
        self.wet = wet if wet is not None else np.zeros(fine.shape, bool)
        self.loose, self.bank, self.owners = loose, bank, owners

    def bank_want(self, rows, cols):
        """The bank rule's want (banks.wanted()) at the points (rows, cols): the height a dry point beside water must keep; -inf where no water
        is within the reach (or no sheet)."""
        out = np.full(len(rows), -np.inf)
        if self.sheet is None or not len(rows):
            return out
        from bake.water import banks
        r = int(math.floor(banks.V.BANK_REACH / banks.V.POINT_UNITS + 1e-6)) + 1
        j0, i0 = max(int(np.min(rows)) - r, 0), max(int(np.min(cols)) - r, 0)
        window = self.sheet[j0:int(np.max(rows)) + r + 1, i0:int(np.max(cols)) + r + 1]
        if not np.isfinite(window).any():
            return out
        want = banks.wanted(window)[0][np.asarray(rows) - j0, np.asarray(cols) - i0]
        return np.where(np.isfinite(want), want, -np.inf)

    def ij(self, X, Y):
        return (np.asarray(X, float) / CELL - (self.west - 0.5)) * self.per - 0.5, ((self.north + 0.5) - np.asarray(Y, float) / CELL) * self.per - 0.5

    def xy(self, i, j):
        return ((np.asarray(i, float) + 0.5) / self.per + self.west - 0.5) * CELL, ((self.north + 0.5) - (np.asarray(j, float) + 0.5) / self.per) * CELL

    def nearest(self, X, Y):
        i, j = self.ij(X, Y)
        return (np.clip(np.round(j).astype(int), 0, self.fine.shape[0] - 1), np.clip(np.round(i).astype(int), 0, self.fine.shape[1] - 1))

    def at(self, X, Y):
        px, py = self.ij(X, Y)
        ix, iy = np.floor(px), np.floor(py)
        fx, fy = px - ix, py - iy
        ixi, iyi = ix.astype(np.int64), iy.astype(np.int64)
        w, d = self.fine.shape[1] - 1, self.fine.shape[0] - 1
        x0, x1, y0, y1 = np.clip(ixi, 0, w), np.clip(ixi + 1, 0, w), np.clip(iyi, 0, d), np.clip(iyi + 1, 0, d)
        f = self.fine
        h00, h10, h01, h11 = f[y0, x0].astype(float), f[y0, x1].astype(float), f[y1, x0].astype(float), f[y1, x1].astype(float)
        even = ((ixi + iyi) & 1) == 0
        ev = np.where(fx >= fy, h00 + fx * (h10 - h00) + fy * (h11 - h10), h00 + fy * (h01 - h00) + fx * (h11 - h01))
        od = np.where(fx + fy <= 1.0, h00 + fx * (h10 - h00) + fy * (h01 - h00), h11 + (1 - fx) * (h01 - h11) + (1 - fy) * (h10 - h11))
        return np.where(even, ev, od)

    def level(self, X, Y):
        """The water's level over (X, Y): the highest sheet among the four points of its triangle (a bed point among them is water), NaN dry."""
        if self.sheet is None:
            return np.full(np.shape(X), np.nan)
        i, j = self.ij(X, Y)
        i0, j0 = np.floor(i).astype(int), np.floor(j).astype(int)
        w, d = self.fine.shape[1] - 1, self.fine.shape[0] - 1
        near = np.stack([self.sheet[np.clip(j0 + dj, 0, d), np.clip(i0 + di, 0, w)].astype(float) for dj in (0, 1) for di in (0, 1)])
        out = np.full(near.shape[1:], np.nan)
        some = np.isfinite(near).any(axis=0)
        out[some] = np.nanmax(near[:, some], axis=0)
        return out


def line(way, half):
    t = ts(half)
    return t, way["cx"] + way["ax"] * t, way["cy"] + way["ay"] * t


def profile(land, way, half):
    """The way's line sampled STEP apart over `half` each side: what a walker stands on, the land, or on a land-water way the water's sheet over
    it (a walk into the water: its bed under the sheet is no step)."""
    t, X, Y = line(way, half)
    h = land.at(X, Y)
    if np.any(way.get("water")):
        h = np.where(way["water"], np.fmax(h, land.level(X, Y)), h)
    return t, h


def table_of(ways):
    """Many ways as one: line() and profile() read it like a single way and answer with a row for each; `limit`: each one's step (first_limit())."""
    def column(values, kind):
        return np.array(values, kind).reshape(-1, 1)
    return {**{name: column([w[name] for w in ways], float) for name in ("cx", "cy", "ax", "ay")},
            "water": column([bool(w.get("water")) for w in ways], bool), "limit": column([first_limit(w) for w in ways], float)}


def read_boxes(land, table):
    """(first rows, last rows, first columns, last columns) of the fine points each way's test reads (its line at HALF_LEN)."""
    _t, X, Y = line(table, HALF_LEN)
    i, j = land.ij(X, Y)
    rows, columns = land.fine.shape
    return tuple(np.clip(edge, 0, most - 1) for edge, most in ((np.floor(j.min(axis=1)), rows), (np.floor(j.max(axis=1)) + 1, rows),
                                                               (np.floor(i.min(axis=1)), columns), (np.floor(i.max(axis=1)) + 1, columns)))


def patch(land, way, half):
    """The fine points under a way's graded strip: (rows, cols, t along, weight, v across), the weight 1 inside HALF_W, easing to 0 over SHOULDER
    across and over one unit past `half` along."""
    hw, sh = way.get("half_w", HALF_W), way.get("shoulder", SHOULDER)
    reach = math.hypot(half + 1.0, hw + sh) + 2.0
    i0, j0 = land.ij(way["cx"] - reach, way["cy"] + reach)
    i1, j1 = land.ij(way["cx"] + reach, way["cy"] - reach)
    I = np.arange(max(int(math.floor(i0)), 0), min(int(math.ceil(i1)) + 1, land.fine.shape[1]))
    J = np.arange(max(int(math.floor(j0)), 0), min(int(math.ceil(j1)) + 1, land.fine.shape[0]))
    if not len(I) or not len(J):
        return None
    jj, ii = np.meshgrid(J, I, indexing="ij")
    X, Y = land.xy(ii, jj)
    dx, dy = X - way["cx"], Y - way["cy"]
    t = dx * way["ax"] + dy * way["ay"]
    v = np.abs(-dx * way["ay"] + dy * way["ax"])
    across = np.clip(1.0 - (v - hw) / sh, 0.0, 1.0)
    along = np.clip(1.0 - (np.abs(t) - half) / (2.0 * STEP), 0.0, 1.0)
    wgt = across * across * (3 - 2 * across) * along
    keep = wgt > 0
    return jj[keep], ii[keep], t[keep], wgt[keep], v[keep]


def lay(land, way, half, target, orig):
    """Lays the way's `target` profile (sampled as ts(half)) across its strip: each point goes from the land as it came (`orig`, {(row, col):
    height}, filled on a point's first touch) toward the target at its place along the way by the strip's weight, so the way reads as a trodden
    track 2.6 wide with soft shoulders; no point moves over MOST, a held or wet point never, and no dry point goes under the bank rule's want
    (banks.wanted(): a cut beside water left a ledge, trial 4 at 110749) or a closed side's bank (land.bank). The tread itself (weight 1, its target in reach) keeps
    its height where a needle or pit is settled; its shoulder and the free land beside the strip give way (they join `orig`). Returns the points set."""
    got = patch(land, way, half)
    if got is None:
        return 0
    jj, ii, tt, wgt, vv = got
    want = np.interp(np.clip(tt, -half, half), ts(half), target)
    top, left = max(int(jj.min()) - 1, 0), max(int(ii.min()) - 1, 0)
    win = top, min(int(jj.max()) + 2, land.fine.shape[0]), left, min(int(ii.max()) + 2, land.fine.shape[1])
    box = slice(win[0], win[1]), slice(win[2], win[3])
    before = land.fine[box].copy()
    rows, columns = np.meshgrid(np.arange(*win[:2]), np.arange(*win[2:]), indexing="ij")
    floor = land.bank_want(rows.ravel(), columns.ravel()).reshape(before.shape)
    if land.bank is not None:
        floor = np.fmax(floor, land.bank[box])
    new, least = before.copy(), np.minimum(before.astype(np.float64), floor)
    keep = land.held[box] | land.wet[box]
    if land.loose is not None:
        keep |= land.loose[box]
    n = 0
    for j, i, h, w, v in zip(jj.tolist(), ii.tolist(), want.tolist(), wgt.tolist(), vv.tolist(), strict=True):
        if (j, i) not in orig:
            if land.held[j, i] or land.wet[j, i]:
                continue
            orig[(j, i)] = float(land.fine[j, i])
        o = orig[(j, i)]
        q = j - top, i - left
        least[q] = min(o, floor[q])
        new[q] = max(o + max(-MOST, min(MOST, (h - o) * w)), least[q])
        keep[q] = w > 0.999 and abs(h - o) <= MOST
        n += 1
    land_mask.write(land.fine, new, win=win, keep=keep, floor=least)
    for j, i in np.argwhere(land.fine[box] != before).tolist():
        orig.setdefault((int(j) + top, int(i) + left), float(before[j, i]))
    return n


def treads(way, half, risers, sign, width):
    """A flight for its stones: the top end (x, y), the unit way down (dx, dy; `sign` +1 down along the way's axis), each tread's distance from the
    top (between one riser and the next; the last, the landing), the flight's `width` and whether it is a made way."""
    x0, y0 = way["cx"] - sign * way["ax"] * half, way["cy"] - sign * way["ay"] * half
    at = [r * STEP for r in risers]
    mids = [(a + b) / 2.0 for a, b in zip(at, at[1:] + [at[-1] + 2 * STEP])] if at else []
    at = [(r if sign > 0 else 2 * int(round(half / STEP)) - r + 1) for r in risers]
    return {"key": way["key"], "x": round(x0, 3), "y": round(y0, 3), "dx": sign * way["ax"], "dy": sign * way["ay"], "treads": [round(m, 3) for m in mids],
            "width": width, "made": bool(way.get("built")), "words": way.get("climb", ""), "at": at}


def restore(land, orig):
    """The points a try changed (`orig`, lay()'s) as they were before it."""
    if not orig:
        return
    j, i = np.array(list(orig)).T
    win = j0, j1, i0, i1 = int(j.min()), int(j.max()) + 1, int(i.min()), int(i.max()) + 1
    before = land.fine[j0:j1, i0:i1].copy()
    before[j - j0, i - i0] = list(orig.values())
    land_mask.lay_window(land.fine, win, before)
    orig.clear()


def water_index(land, way, half):
    """(The first sample at the water, counted from the way's land end: its triangle meets the water, so it reads the level once the bank is down;
    the water's level there); None if its line meets no water."""
    t, X, Y = line(way, half)
    if way["water_end"] < 0:
        X, Y = X[::-1], Y[::-1]
    lev = land.level(X, Y)
    hit = np.nonzero(np.isfinite(lev))[0]
    return (int(hit[0]), float(lev[hit[0]])) if len(hit) else None


def dry_over(land, way, half, target):
    """The target kept DRY over the water at the dry samples of a land-water way (R1, R2: no dry point under the sheet beside it)."""
    t, X, Y = line(way, half)
    lev = land.level(X, Y)
    if not np.isfinite(lev).any():
        return target
    return np.where(np.isfinite(lev), target, np.maximum(target, float(np.nanmin(lev)) + DRY))


def grade_way(land, way, seed=0):
    """One way: (outcome, points set). Outcomes: ok (the land already met the rule), graded, lengthened, steps; notched (graded only with the
    stands' and cores' points of its strip let go, land.loose); and the ways left steep, with the reason: steep:held (the steps lie on held or wet
    points: a plate's middle, a door, the water), steep:face (a point would move more than MOST: a face, for a cleft or steps), steep:far (the ends
    too far apart in height even at LONG_LEN). A way left steep keeps the land it came with. A way of several `grades` is laid at the first that
    fits, and by the walk rule where none does."""
    for grade in way.get("grades") or ():
        trial = {**{k: v for k, v in way.items() if k != "grades"}, "grade": grade}
        found = grade_way(land, trial, seed)
        if not found[0].startswith("steep"):
            way.update(trial)
            return found
    if not steep(profile(land, way, HALF_LEN)[1], way_limits(way)[0]):
        return "ok", 0
    outcome, n = _grade(land, way, seed)
    if outcome.startswith("steep") and land.loose is not None:
        j0, j1, i0, i1 = window = way_window(land, way)
        held = land.held[j0:j1, i0:i1]
        kept = held.copy()
        held &= ~own_loose(land, way, window)
        try:
            again, m = _grade(land, way, seed)
        finally:
            held[:] = kept
        if not again.startswith("steep"):
            notch = notched(land, way, way.pop("_moved", {}))
            if notch:
                way["notch"] = notch
            return ("notched" if again in ("graded", "lengthened") else again), m
    way.pop("_moved", None)
    return outcome, n


def own_loose(land, way, window):
    """The loose points of `window` (way_window()) a notch of `way` may let go: land.loose less every other room's plate (land.owners), so a
    notch cuts only into the stands of the two rooms it joins, never a third room's floor its strip crosses (s1130h: 97603 north to 97606 runs
    under the rock pillar 97983 one storey up between them; the notch cut 2.73 into the pillar's floor, a ground seam)."""
    top, bottom, left, right = window
    out = land.loose[top:bottom, left:right].copy()
    t, X, Y = line(way, LONG_LEN + HALF_W + SHOULDER + 1.0)
    reach = HALF_W + SHOULDER + 1.0
    j, i = land.nearest(np.concatenate([X - reach, X + reach]), np.concatenate([Y - reach, Y + reach]))
    j0, j1, i0, i1 = int(j.min()), int(j.max()) + 1, int(i.min()), int(i.max()) + 1
    own = {str(way.get("a")), str(way.get("b"))}
    for room, (a0, a1, b0, b1) in (land.owners or {}).items():
        if a1 > j0 and a0 < j1 and b1 > i0 and b0 < i1 and room not in own:
            out[max(a0 - top, 0):max(a1 - top, 0), max(b0 - left, 0):max(b1 - left, 0)] = False
    return out


def owners_of(plates, box, shape):
    """{room: (j0, j1, i0, i1)} each plate's fine points grown by OWN_MARGIN each side (Fine.owners)."""
    from bake.water.deck_plates import _points_of, _rect
    out = {}
    for room, p in plates.items():
        if "c" not in p:
            continue
        j0, j1, i0, i1 = _points_of(_rect(p), box, shape)
        if j0 < j1 and i0 < i1:
            out[str(room)] = (max(j0 - OWN_MARGIN, 0), min(j1 + OWN_MARGIN, shape[0]), max(i0 - OWN_MARGIN, 0), min(i1 + OWN_MARGIN, shape[1]))
    return out


def notched(land, way, moved):
    """Where a notch cut into a stand (`moved`: {(row, col): height before} of the way's strip): the bank-notched-lip model's place on the way's line
    at the cut points' middle, the way down (dx, dy), the strip's width and the deepest cut; None when the stand was only filled, not cut (CUT_LEAST)."""
    cut = [(j, i, h - float(land.fine[j, i])) for (j, i), h in moved.items() if land.loose[j, i] and h - float(land.fine[j, i]) > 0.0]
    if not cut or max(d for _, _, d in cut) < CUT_LEAST:
        return None
    X, Y = land.xy(np.array([i for _, i, _ in cut]), np.array([j for j, _, _ in cut]))
    t = float(np.mean((X - way["cx"]) * way["ax"] + (Y - way["cy"]) * way["ay"]))
    ends = profile(land, way, HALF_LEN)[1]
    down = 1.0 if ends[-1] <= ends[0] else -1.0
    return {"key": way["key"], "notch": True, "x": round(way["cx"] + way["ax"] * t, 3), "y": round(way["cy"] + way["ay"] * t, 3),
            "dx": down * way["ax"], "dy": down * way["ay"], "width": round(2 * (HALF_W + SHOULDER), 3), "depth": round(max(d for _, _, d in cut), 3)}


def _grade(land, way, seed):
    orig = {}
    outcome = "steep:far"
    limit, lay_at = way_limits(way)
    tries = ((HALF_LEN, GRADE), (5.0, GRADE), (LONG_LEN, GRADE), (LONG_LEN, GRADE_LONG)) if way.get("grade") is None else \
        ((HALF_LEN, lay_at), (5.0, lay_at), (LONG_LEN, lay_at))
    for half, s in tries:
        restore(land, orig)
        h0 = profile(land, way, half)[1]
        target, kind, flight = None, "graded" if half == HALF_LEN else "lengthened", None
        if way["water"] and way["water_end"]:
            got = water_index(land, way, half)
            if got is not None:
                k, lev = got
                from_land = h0 if way["water_end"] > 0 else h0[::-1]
                if from_land[0] - lev > HIGH_BANK and way.get("climb"):
                    risers = []
                    st = stepped(from_land, k, way.get("built", False), seed, s, lev, risers)
                    if st is not None:
                        target, kind = (st if way["water_end"] > 0 else st[::-1]), "steps"
                        flight = treads(way, half, risers, 1 if way["water_end"] > 0 else -1, 2 * STEPS_HALF_W - 1.0)
                    elif half < LONG_LEN:
                        continue
        pin = pinned(land, way, half)
        if target is None:
            want = h0
            if way["water"]:
                lev = land.level(*line(way, half)[1:])
                shore = np.isfinite(lev) & ~pin
                want = np.where(shore, np.minimum(h0, lev + DRY), h0)
                pin = pin | shore
            target = graded(want, s, pin)
            if target is None:
                continue
            if way["made"] and way.get("climb") and not way["water"] and abs(h0[0] - h0[-1]) > HIGH_BANK:
                down = 1 if h0[0] >= h0[-1] else -1
                top = h0 if down > 0 else h0[::-1]
                risers = []
                st = stepped(top, len(top) - 1, way.get("built", False), seed, s, top[-1] - DRY, risers)
                if st is not None and np.abs((st if down > 0 else st[::-1]) - h0)[pin].max(initial=0.0) < 1e-6:
                    target, kind = (st if down > 0 else st[::-1]), "steps"
                    flight = treads(way, half, risers, down, 2 * HALF_W - 0.4)
        if way["water"]:
            target = dry_over(land, way, half, target)
        if np.abs(target - h0).max() > MOST:
            outcome = "steep:face"
            continue
        aim = target.copy()
        strip = dict(way, half_w=STEPS_HALF_W, shoulder=STEPS_SHOULDER) if kind == "steps" and way["water"] else way
        for _ in range(ROUNDS):
            lay(land, strip, half, aim, orig)
            if not steep(profile(land, way, HALF_LEN)[1], limit):
                if flight:
                    way["steps"] = dict(flight, rises=[round(float(abs(target[r - 1] - target[r])), 3) for r in flight.pop("at")])
                way["_moved"] = orig
                return kind, len(orig)
            aim = np.clip(aim + (target - profile(land, way, half)[1]), h0 - MOST, h0 + MOST)
        if outcome == "steep:far":
            outcome = "steep:held"
    restore(land, orig)
    return outcome, 0


def way_window(land, way):
    """(j0, j1, i0, i1): the fine points grade_way() can read for `way` (FEAT.517 R2 A): its strip at LONG_LEN with the steps' wide shoulders,
    the notch's third rooms beside its line (own_loose()), the bank rule's reach round every point it lays (Fine.bank_want()) and the
    triangles' corners, with a margin."""
    from bake.water import banks
    reach_units = math.hypot(LONG_LEN + 1.0, STEPS_HALF_W + STEPS_SHOULDER) + 2.0 + HALF_W + SHOULDER + 1.0
    pad = int(math.floor(banks.V.BANK_REACH / banks.V.POINT_UNITS + 1e-6)) + 1 + 4
    i0, j0 = land.ij(way["cx"] - reach_units, way["cy"] + reach_units)
    i1, j1 = land.ij(way["cx"] + reach_units, way["cy"] - reach_units)
    rows, columns = land.fine.shape
    return (max(int(math.floor(j0)) - pad, 0), min(int(math.ceil(j1)) + pad + 1, rows),
            max(int(math.floor(i0)) - pad, 0), min(int(math.ceil(i1)) + pad + 1, columns))


def grade_patch(land, way):
    """grade_way() seeded by the way's key: (outcome, points set, the box (first row, last row, first column, last column) of the fine points it
    changed, None for none)."""
    j0, j1, i0, i1 = way_window(land, way)
    before = land.fine[j0:j1, i0:i1].copy()
    outcome, moved = grade_way(land, way, zlib.crc32(way["key"].encode("utf-8")))
    rows, columns = np.nonzero(land.fine[j0:j1, i0:i1] != before)
    box = (j0 + rows.min(), j0 + rows.max(), i0 + columns.min(), i0 + columns.max()) if len(rows) else None
    return outcome, moved, box


def grade_all(land, ways):
    """Every way in key order, each on the land the ways before it left: only a way steep at its turn moves a point, so all are tested at once and
    the steep ones graded, and after each the later ways are tested again whose lines read a point it changed. Returns {by: outcomes by kind
    (made, wild, water), points, steep: the ways left steep, steps: the flights and notches laid}."""
    out = {"by": Counter(), "points": 0, "steep": [], "steps": []}
    order = sorted(ways, key=lambda w_: w_["key"])
    table = table_of(order)
    top, bottom, left, right = read_boxes(land, table)
    waits = steep(profile(land, table, HALF_LEN)[1], table["limit"])
    outcomes = ["ok"] * len(order)
    at = 0
    while waits[at:].any():
        at += int(np.argmax(waits[at:]))
        w = order[at]
        outcomes[at], moved, box = grade_patch(land, w)
        out["points"] += moved
        if outcomes[at].startswith("steep"):
            out["steep"].append(w["key"])
        out["steps"].extend(w.pop(name) for name in ("steps", "notch") if name in w)
        at += 1
        if box is not None:
            again = at + np.flatnonzero((top[at:] <= box[1]) & (bottom[at:] >= box[0]) & (left[at:] <= box[3]) & (right[at:] >= box[2]))
            some = {name: column[again] for name, column in table.items()}
            waits[again] = steep(profile(land, some, HALF_LEN)[1], some["limit"])
    out["by"].update("%s:%s" % ("water" if w["water"] else ("made" if w["made"] else "wild"), outcome) for w, outcome in zip(order, outcomes, strict=True))
    return out


def faults(land, ways):
    """T3L: the keys of the ways whose land (or water) breaks the walk rule along HALF_LEN each side."""
    broken = steep(profile(land, table_of(ways), HALF_LEN)[1])
    return [w["key"] for w, breaks in zip(ways, broken.tolist(), strict=True) if breaks]


TAKEN = "land_sides.json"


def taken_of(sides):
    """What walked_ways() takes of a side plan's `sides`: {edge key: its secret, its plate frame, its entrance's place and state}, no row for a side it
    takes nothing of. A field walked_ways() reads of a side stands here too."""
    out = {}
    for key, record in sides.items():
        row, entrance = {}, record.get("entrance")
        if record.get("secret"):
            row["secret"] = True
        if record.get("frame") == "plate":
            row["frame"] = "plate"
        if entrance:
            row["entrance"] = {"at": entrance["at"], "state": entrance.get("state")}
        if row:
            out[key] = row
    return out


def write_taken(path, sides):
    with open(path, "w", encoding="utf-8") as handle:
        json.dump({"sides": taken_of(sides)}, handle, separators=(",", ":"), sort_keys=True)


def ways_of_folder(world, map_path=None):
    """The walked ways of a world folder (edges.json.gz, the side plan's land_sides.json, surface.json's plates; the map for the rooms'
    names and terrains when given)."""
    edges = world.parsed("edges.json.gz")["edges"]
    sides = world.load(TAKEN)["sides"] if world.exists(TAKEN) else {}
    surface = world.load("surface.json")
    names = {}
    if map_path:
        from bake.shared import mapxml
        names = {m.id: (m.name, m.terrain, m.desc) for m in mapxml.rooms_of(map_path)}
    stairs = [p for row in (surface.get("sockets") or {}).get("list") or [] for p in row.get("stairs") or ()]
    from bake.inputs.hand_readers import read_land_extras, walk_grades
    return walked_ways(edges, sides, surface["plates"], names, stairs, walk_grades(read_land_extras()["walks"]), pads_of(surface))


def middles_mask(shape, box, plates):
    """Bool: every plate's middle, MIDDLE units about its centre (pits.held_mask()'s disc): where a room's floor is read, never notched."""
    from bake.land import pits
    return pits.held_mask(shape, box, {k: {"c": p["c"], "rim": [MIDDLE]} for k, p in plates.items()}, (), None, PER)


def pads_mask(shape, box, surface):
    """Bool: the points of every laid house pad (surface.json `house_pads`: `centre` cells, `half` units): the level ground under a house."""
    out = np.zeros(shape, bool)
    for row in (surface.get("house_pads") or {}).get("list") or ():
        if not row.get("laid"):
            continue
        (x, y), (hx, hy) = row["centre"], (half / CELL for half in row["half"])
        west, east = ((side - (box["west"] - 0.5)) * PER - 0.5 for side in (x - hx, x + hx))
        north, south = (((box["north"] + 0.5) - side) * PER - 0.5 for side in (y + hy, y - hy))
        rows, columns = (slice(max(math.ceil(a - 1e-6), 0), max(math.floor(b + 1e-6) + 1, 0)) for a, b in ((north, south), (west, east)))
        out[rows, columns] = True
    return out


def cores_mask(shape, rooms):
    """Bool: every room's core (heights.json rooms[].core [i0, i1, j0, j1], the fine points its floor stands on: bake/tools/ground_census.py
    floor_seams() reads a hollow there): a notch lets go a stand's rim, never a floor's core. 98046 Grassy Meadow (the doors package,
    2026-12-03): the climb east down to 98040 was notched 1.9 into the core's east column, a ground seam once the floor rose 0.4."""
    out = np.zeros(shape, bool)
    for room in rooms.values():
        c = room.get("core") if isinstance(room, dict) else None
        if c and len(c) == 4:
            out[max(int(c[2]), 0):max(int(c[3]), 0), max(int(c[0]), 0):max(int(c[1]), 0)] = True
    return out


def bank_strips(shape, box, plates, doc):
    """float32: the floor of the strip of points just across each closed side the water lists (water.json `closed_sides`), the land
    water_ends.closed_faults() reads for R6: the room's water level + CLOSED_BANK (a float16 step over it); NaN elsewhere."""
    from bake.water import bank_ways
    from bake.water import water_verdict as V
    out = np.full(shape, np.nan, np.float32)
    levels, reach = V.reach_levels(doc), doc.get("rooms") or {}
    for rid, side in V.listed_sides(doc):
        plate = plates.get(rid)
        if plate is None or not (0 < int(reach.get(rid, 0)) < len(levels)):
            continue
        top = float(levels[int(reach[rid])]) + V.CLOSED_BANK
        top += float(V.step_of(top))
        j0, j1, i0, i1 = V._points_of(V._rect(plate), box, shape)
        if j0 >= j1 or i0 >= i1:
            continue
        if side == "north" and j0 > 0:
            out[j0 - 1, i0:i1] = np.fmax(out[j0 - 1, i0:i1], top)
        elif side == "south" and j1 < shape[0]:
            out[j1, i0:i1] = np.fmax(out[j1, i0:i1], top)
        elif side == "west" and i0 > 0:
            out[j0:j1, i0 - 1] = np.fmax(out[j0:j1, i0 - 1], top)
        elif side == "east" and i1 < shape[1]:
            out[j0:j1, i1] = np.fmax(out[j0:j1, i1], top)
    J, I = np.nonzero(np.isfinite(out))
    on_way = bank_ways.share(I, J, doc.get("open_ways"), box) < 1.0
    out[J[on_way], I[on_way]] = np.nan
    return out


def apply(world, fine, box, held, wet, sheet, map_path=None, firm=None, water=None, say=print):
    """tools/planes_faces_stage.py join_tiles(): grade every walked way of `world` on `fine` (float32, edited in place). `held`, `wet`: boolean
    masks on the fine grid; `sheet`: the water's level per point (NaN dry); `firm`: the held points no notch lets go (doors, decks, open sides;
    None: all held are firm); `water`: the stage's water doc with its `closed_sides` (the disk's water.json has none yet in a bake).
    Returns the report (planes_faces.json `joined.side_land`)."""
    house_pads = pads_mask(fine.shape, box, world.load("surface.json"))
    held = held | house_pads
    loose = None if firm is None else held & ~firm & ~house_pads & ~middles_mask(fine.shape, box, world.load("surface.json")["plates"]) \
        & ~cores_mask(fine.shape, world.load("heights.json").get("rooms") or {})
    water = water if water is not None else world.load("water.json") if world.exists("water.json") else None
    bank = None if water is None else bank_strips(fine.shape, box, world.load("surface.json")["plates"], water)
    plates = world.load("surface.json")["plates"]
    land = Fine(fine, box["west"], box["north"], sheet=sheet, held=held, wet=wet, loose=loose, bank=bank,
                owners=None if loose is None else owners_of(plates, box, fine.shape))
    ways, exempt = ways_of_folder(world, map_path)
    before = faults(land, ways)
    rep = grade_all(land, ways)
    after = faults(land, ways)
    report = {"ways": len(ways), "exempt": dict(sorted(exempt.items())), "steep_before": len(before), "steep_after": len(after), "points": rep["points"],
              "by": dict(sorted(rep["by"].items())), "still_steep": after[:300], "made_steep": sorted(set(after) - set(before)),
              "steep_pairs": [[w["a"], w["b"]] for w in ways if w["key"] in set(after)]}
    world.dump("side_land.json", {"what": "bake/side_pieces/side_land.py: the flights down the high banks to the water (the user's Q2) and down the made ways' high drops "
                                          "(Q1), each tread's distance from its top and its rise; and the notches cut into a stand (`notch`: the lip model's place, the way down, "
                                          "the cut's depth); bake/side_pieces/side_pieces.py lays them as the pseudo side steps:<edge key>",
                                  "flights": rep["steps"]},
               separators=(",", ":"))
    say("side land: %d walked ways (exempt %s); over the walk rule before %d, after %d (made steep %d); %d points set; %s" % (
        len(ways), json.dumps(report["exempt"]), len(before), len(after), len(report["made_steep"]), rep["points"], json.dumps(report["by"])))
    return report
