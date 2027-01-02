"""The abrupt face: one owner of how a closed side between different land stands and looks (FEAT.226 round 6; the canyons of FEAT.227
reuse it: storage-notes canyon-design-2026-11-12.md section 4).

The user's rule 1 (2026-11-12): a closed side between different land is an ABRUPT face that reads as impassable by itself; exits stay
walkable; the land is smooth inside a body. A face has an owner (OWNERS: a hill's side to other land, a canyon's wall, a fall's drop, a
cliff the words name) and from it:
  - its angle (angle()): at least the owner's least (LEAST_ANGLE: a hill the earth cliff, 78, letter C; a canyon or a fall sheer, 84)
    whatever gentler angle a word, a side fact or the land gives; a steeper one (a sheer word's 84) stays;
  - its zone (side_strip(), pair_points()): the window points the pair's band and top take: the part of its two rooms, and along the
    middle of their shared side whatever third stand area is near (the corner rule, CORNER_END, holds only at the side's ends);
  - its band and profile (band(), profile()): the band between the two stand areas at the face's angle where it fits, the land falling
    from the top to the foot across it;
  - its material (material()): the rock the land reading gives its rooms (FEAT.289: the compiled room_land row's `rock`, ROCK_FACE: granite,
    dark rock, slate, grey rock -> rock; limestone, chalk -> chalk; sandstone; clay, peat -> clay; an earth bank -> bank; ice), else the
    area's rock (the shader's region rock): never the soft earth or grass of a gentle slope where nothing names earth. The faces' families (bake/planes/face_kinds.py) take it, and mark
    the face's texels ABRUPT in faces.bin, so the land shader draws it as rock from a lower slope than open land (an abrupt face of 45
    degrees read as a grassy step: 489 Limestone Hills' north, round 5);
  - its census (census(), summary()): planes_faces.json `abrupt_face_sides`, every face side's letter, angle, drop, reason and owner;
  - its HOLD (FEAT.227 R2; the user: "an actual crevice, not a smooth hill-like function"): a sharp face's points (its bed or strip, its
    wall and its lip) are held at their values, not weighted: sweep() lays the cross-section at a distance off a line (a canyon's axis:
    the bed, the wall up at the face's angle, the rim lip RIM_HOLD wide), hold() puts the points into the membrane's held set (the
    tile's solve and its style blend keep them, planes_region.held_points_step()), and Guard puts them back after each pass of the
    join that would soften them (tools/planes_join.py: the pits, the summits, the faces' wander, the banks). The crests of Ridges B
    reuse all three: sweep() with the rim under the strip is a crest's face falling to the land beside it (bake/planes/crest_planes.py);
  - its HORN (FEAT.227 Ridges B; Fable R2): a mountain drawn as one summit with knife-edge aretes is the max of the aretes' wedges,
    each arete a crest falling along its own long profile with a face at the horn's angle on each hand (bake/land/horn_rule.py horn()); its seat a
    small flat top (Celebdil's, for Durin's Tower). bake/land/horns.py lays it on the land and holds it.

    from bake.planes import abrupt_face as af
    af.hill_faces(land, side_hand.slopes(hand))   # {frozenset({a, b}): owner} (PlanesContext.abrupt_faces)
    af.angle(owner, ang, why)            # (angle, why): at least the owner's least
    af.side_strip(pair, box, win, valid_of), af.pair_points(...)    # the zone (planes_region.face_bands_step())
    af.band(drop, gap, ang), af.profile(o, drop, width, foot)       # the band's width and offset; the land across it
    af.material(owner, rocks)            # (face family name, why) from the rooms' read rock families
    af.read_family(rocks)                # (face family name, why) of the read rock families, or None
    af.census(side_kinds, reg_ids, faces, into), af.summary(into, rims)   # the planes' report
    af.rim_material(rocks), af.rim_census(rows, rock_of, rims)   # a gem bed's rim cliff (FIX.688, socket_fit.rim_sides())
    af.sweep(o, bed, rim, half, ang)     # (values, part) of the cross-section o units off its line: BED, WALL, LIP or FREE
    af.hold(fixed, rfix, base, mask, values)        # the held points into the membrane's held set (in place)
    af.Guard(shape, flat, values)        # the world's held points; .hold(fine, name) puts them back after a pass, .release(mask)
    af.crossings(wall, tubes)            # held wall points on the exits' walk tubes (the check: 0, C12)
"""
from __future__ import annotations

import math
import re
from typing import NamedTuple

import numpy as np

from bake.planes.face_angles import ANGLE_BANK, ANGLE_BROAD, ANGLE_EARTH, ANGLE_SHEER, LEAST_ANGLE
from bake.planes.face_parts import BED, FREE, LAID, LIP, WALL
from bake.shared import land_mask

OWNERS = ("hill", "canyon", "fall", "cliff", "bank", "ridge")
RIM_HOLD = 2.0
LAID_OVER = 0.02
CORNER_END = 2.0
ROCK = "rock"
ROCK_FACE = {"granite": "rock", "dark_rock": "rock", "slate_shale": "rock", "grey_rock": "rock", "limestone": "chalk", "chalk": "chalk",
             "sandstone": "sandstone", "clay": "clay", "peat": "clay", "earth_bank": "bank", "ice": "ice"}
STONE = ("rock", "chalk", "sandstone", "ice")


class Face(NamedTuple):
    """One abrupt face: the higher room, the lower (None: a free side), its drop (units), angle (degrees), material (a face family's name),
    owner (OWNERS) and whether it is sharp (its band and lip held, not weighted: the canyons' walls)."""
    hi: str
    lo: str | None
    drop: float
    angle: float
    material: str
    owner: str
    sharp: bool = False


def faces_of(pairs, owner):
    """{frozenset({a, b}): owner} of the pairs [(a, b)] (landform_field.face_pairs() for the hills)."""
    assert owner in OWNERS, owner
    return {frozenset(p): owner for p in pairs}


def hill_faces(land, lines):
    """{frozenset({a, b}): "hill"} of the hills' faces (landform_field.face_pairs()) that no hand `slope` line gentles (`lines`:
    side_hand.slopes()). The hill keeps its height over the room across: only the face's angle and rock are the hand's to take."""
    from bake.land import landform_field
    from bake.side_plan import side_hand
    return faces_of([(i, j) for i, j in landform_field.face_pairs(land)
                     if not side_hand.slope_line(lines, i, landform_field.side_toward(land, i, j), j)], "hill")


def canyon_faces(canyons, walls):
    """{frozenset: owner} of the canyons' faces: each walled side to a room across (`walls`, landform_field.canyon_pairs(): [(rim,
    member, depth)]) and each walled member's own cell (frozenset({member}): its walls stand inside it, bake/planes/canyon_planes.py), owner
    "canyon", or "bank" for a brook's earth banks in the fields (the user's CU2)."""
    rows = {i: row for t in canyons for i, row in (t.get("rooms") or {}).items()}

    def owner(i):
        return "bank" if (rows.get(i) or {}).get("bank") == "earth" else "canyon"
    out = {frozenset((i,)): owner(i) for i, row in rows.items() if "wall" in (row.get("walls") or {}).values()}
    out.update({frozenset((j, i)): owner(i) for j, i, _d in walls})
    return out


def angle(owner, ang, why):
    """(angle, why) of a face of `owner`: at least LEAST_ANGLE[owner] whatever gentler angle a word, a side fact or the land gives (a
    60-degree "rocky" or the 40 of soft land drew 489 Limestone Hills' north as a ramp over both rooms' bands), so the closed side reads
    impassable by itself; a steeper angle (a sheer word's 84) stays."""
    least = LEAST_ANGLE[owner]
    if ang is None or ang < least:
        name = "a hill face's earth cliff" if owner == "hill" else "a %s face" % owner
        return least, name + ("" if ang is None else " (over %s's %g)" % (why, ang))
    return ang, why


def read_family(rocks):
    """(face family name, why) of the first read rock family of `rocks` (the face's rooms' room_land `rock` values, None where unread),
    or None when none is read."""
    for family in rocks:
        if family in ROCK_FACE:
            return ROCK_FACE[family], "the land reading's %s" % family
    return None


def material(owner, rocks):
    """(face family name, why) of an abrupt face of `owner` between rooms whose read rock families are `rocks` (read_family()), else
    the owner's own: a brook's earth bank in the fields clay, any other the area's rock (ROCK: the shader's region rock)."""
    assert owner in OWNERS, owner
    read = read_family(rocks)
    if read:
        return read[0], "%s face, %s" % (owner, read[1])
    if owner == "bank":
        return "clay", "a brook's earth bank in the fields"
    return ROCK, "%s face, the area's rock" % owner


def plate_sd_at(p, rows, columns):
    """A plate's signed distance (units) at window points (absolute rows, columns) and its gradient (east, north) a unit, as
    face_bands_step()'s np.gradient over the plate's box gives it inside."""
    from bake.surface import surface_plates
    from bake.planes.planes_faces import UNIT as unit

    def sd(c, r):
        return surface_plates.plate_sd(p, (c - p["ci"]) * unit, -(r - p["cj"]) * unit)
    c, r = columns.astype(np.float64), rows.astype(np.float64)
    gx = (sd(c + 1, r) - sd(c - 1, r)) / (2.0 * unit)
    gr = (sd(c, r + 1) - sd(c, r - 1)) / (2.0 * unit)
    return sd(c, r), np.stack([gx, -gr], -1)


def side_strip(pair, box, win, valid_of):
    """The window points (flat indices) of a face pair's shared side that take its band and top whatever third stand area is near: within
    half a cell of the side line and farther than CORNER_END units from both its ends. `pair`: classes_and_words_step()'s {letter, mid,
    len} in cells (None: rooms that share no side, no strip); `win` (j0, j1, i0, i1); `valid_of(rows, columns)` the points it may take.
    487's stand, reaching the corner of 488|489, had vetoed 489 Limestone Hills' hill face over the whole north side (round 5)."""
    from bake.shared.grid import east_cells, north_cells
    from bake.planes.planes_faces import FINE as fine
    j0, j1, i0, i1 = win
    if pair is None:
        return np.zeros(0, np.int64)
    (mx, my), half = pair["mid"], pair["len"] / 2.0
    ns = pair["letter"] in "ns"
    x_lo, x_hi = (mx - half, mx + half) if ns else (mx - 0.5, mx + 0.5)
    y_lo, y_hi = (my - 0.5, my + 0.5) if ns else (my - half, my + half)
    ca = max(int(math.floor((x_lo - box["west"] + 0.5) * fine)), i0)
    cb = min(int(math.ceil((x_hi - box["west"] + 0.5) * fine)) + 1, i1)
    ra = max(int(math.floor((box["north"] + 0.5 - y_hi) * fine)), j0)
    rb = min(int(math.ceil((box["north"] + 0.5 - y_lo) * fine)) + 1, j1)
    if ca >= cb or ra >= rb:
        return np.zeros(0, np.int64)
    R, Cc = np.mgrid[ra:rb, ca:cb]
    ex, ny = east_cells(box, Cc.astype(np.float64)), north_cells(box, R.astype(np.float64))
    along, across = (np.abs(ex - mx), np.abs(ny - my)) if ns else (np.abs(ny - my), np.abs(ex - mx))
    m = ((half - along) * 16.0 > CORNER_END) & (across <= 0.5)
    m &= valid_of(R, Cc)
    return ((R[m] - j0) * (i1 - i0) + (Cc[m] - i0)).astype(np.int64)


def pair_points(flat, nearest, ph, pl, kh, pair, box, win):
    """The face pair's points and their distances: (rows, columns in the window, sd to the high and the low stand area, their gradients).
    `flat`: the window points (flat) whose two nearest stand areas are the pair's, clear of a third; `nearest` (k1, sd1, sd2, g1, g2):
    the parting's arrays; `ph`, `pl` the high and low plates (`kh` the high one's index); `pair` the shared side (side_strip())."""
    from bake.planes.planes_faces import FACE_REACH as reach
    k1, sd1, sd2, g1, g2 = nearest
    j0, j1, i0, i1 = win
    W = i1 - i0

    def outside_both(rows, columns):
        sh, sl = plate_sd_at(ph, rows, columns)[0], plate_sd_at(pl, rows, columns)[0]
        return (sh > 0) & (sl > 0) & (np.minimum(sh, sl) <= reach)
    strip = np.setdiff1d(side_strip(pair, box, win, outside_both), flat)
    strip = strip[sd1.ravel()[strip] > 0]
    pj, pi_ = flat // W, flat % W
    first_h = k1[pj, pi_] == kh
    sdh = np.where(first_h, sd1[pj, pi_], sd2[pj, pi_])
    sdl = np.where(first_h, sd2[pj, pi_], sd1[pj, pi_])
    gh = np.where(first_h[:, None], g1[pj, pi_], g2[pj, pi_])
    gl = np.where(first_h[:, None], g2[pj, pi_], g1[pj, pi_])
    if len(strip):
        sj, si = strip // W, strip % W
        (sh_, gh_), (sl_, gl_) = plate_sd_at(ph, sj + j0, si + i0), plate_sd_at(pl, sj + j0, si + i0)
        pj, pi_ = np.concatenate([pj, sj]), np.concatenate([pi_, si])
        sdh, sdl = np.concatenate([sdh, sh_]), np.concatenate([sdl, sl_])
        gh, gl = np.concatenate([gh, gh_]), np.concatenate([gl, gl_])
    return pj, pi_, sdh, sdl, gh, gl


def placed_band(drop, gap, ang, line=None, hill=False):
    from bake.land import face_line
    from bake.planes.planes_faces import UNIT as unit
    drop, gap = np.broadcast_arrays(np.asarray(drop, np.float64), np.asarray(gap, np.float64))
    width, top, room_w, want = band(drop, gap, ang)
    if line is None:
        return width, top, room_w, want
    line = np.broadcast_to(np.asarray(line, np.float64), width.shape)
    half = gap / 2.0
    floor = 0.25 * unit
    least = -(half - unit) - top
    most = (half - unit) - top - width
    shift = face_line.bounded(line, least, most)
    unmet = line - shift
    move = np.minimum(np.abs(unmet), np.maximum(width - floor, 0.0)) if hill else np.zeros_like(width)
    width = width - move
    top = top + shift + np.where(unmet > 0.0, move, 0.0)
    return width, top, room_w, want


def band(drop, gap, ang):
    """The face's band across a gap between the two stand areas (arrays, units): (width, offset of its top from the bisector toward
    the high room (<= 0), room it may take, width its angle asks). The band lies between the two stand areas less a point at each: on
    the low side of the bisector where it fits, reaching over it toward the high room where not, and steeper than its angle where even
    the whole gap is too narrow (round 3); never under a quarter point wide."""
    from bake.planes.planes_faces import UNIT as unit
    room_w = np.maximum(gap - 2.0 * unit, 0.0)
    want = np.maximum(drop / math.tan(math.radians(ang)), unit)
    width = np.maximum(np.minimum(want, room_w), 0.25 * unit)
    half = gap / 2.0
    top = np.maximum(-(half - unit), np.minimum(0.0, (half - unit) - width))
    return width, top, room_w, want


def profile(o, drop, width, foot):
    """The land across a face at `o` units from its top toward its foot: the top (foot + drop) at o <= 0, the foot at o >= width, falling
    evenly between (bounded by the two planes: no overshoot)."""
    return foot + drop * (1.0 - np.clip(o / width, 0.0, 1.0))


def sweep(o, bed, rim, half, ang, lip=RIM_HOLD):
    """The cross-section of a sharp face swept along a line, at `o` units off it (arrays; `bed`, `rim`, `half` per point): (values,
    parts). The bed (or a crest's strip) for o <= half (BED); the wall from it to the rim at `ang` degrees (WALL: its foot at half, its
    top at half + |rim - bed| / tan(ang), never under a quarter unit wide); the rim `lip` units past the top (LIP); FREE beyond, its value
    the rim. The rim under the bed is a crest's face falling away (Ridges B): the same function."""
    o, bed, rim, half, ang = (np.asarray(v, np.float64) for v in (o, bed, rim, half, ang))
    width = np.maximum(np.abs(rim - bed) / np.tan(np.radians(ang)), 0.25)
    s = np.clip((o - half) / width, 0.0, 1.0)
    values = bed + (rim - bed) * s
    parts = np.where(o <= half, BED, np.where(o <= half + width, WALL, np.where(o <= half + width + lip, LIP, FREE)))
    return values, parts.astype(np.int8)


def hill_points(ctx, full_weight):
    """Only the winning band of a closed hill face, after all openings have been cut."""
    hills = [ctx.pc.abrupt_faces.get(frozenset(pair)) == "hill" for pair, _ in ctx.fp_list]
    if not any(hills):
        return np.zeros_like(ctx.fixed)
    winning = (ctx.band_pair >= 0) & np.asarray(hills)[ctx.band_pair]
    free = ~ctx.fixed & (ctx.canyon_part == FREE) & ~ctx.canyon_deck & ~ctx.is_bridge
    clear = ~(ctx.walk_tube | ctx.road_mask | ctx.door_any | ctx.side_wet | ctx.vacated | ctx.ledge_mask)
    return winning & free & clear & (ctx.band_w >= full_weight) & (ctx.ledge_w == 0) & (ctx.side_w == 0)


def hold(fixed, rfix, base, mask, values):
    """The held points `mask` at `values` into the membrane's held set (`fixed`, `rfix` = value - `base`: planes_region's arrays, in
    place): the solve leaves them as they are and style_step() keeps the solve on every held point, so nothing in the tile softens them.
    Returns how many."""
    fixed |= mask
    rfix[mask] = values[mask] - base[mask]
    return int(mask.sum())


def wall_points(part, held):
    """Bool: the held points (`held`) that are a sharp face's wall or rim lip (`part`, sweep()'s parts): the land the river's carve and
    fill leave as laid (planes_faces.carve_and_fill() `walls`), the Guard's walls()."""
    part = np.asarray(part)
    return np.asarray(held, bool) & ((part == WALL) | (part == LIP))


def heights_at(fine, held_faces):
    """The land at each row of `held_faces` (the tiles' held points, canyon_planes.result()), one array per row: laid_over()'s `before`."""
    return [np.array(fine[h["rows"], h["columns"]], np.float32) for h in held_faces]


def laid_over(held_faces, before, fine, rim=None):
    """(the rows of `held_faces` as the join holds them, how many points changed): a wall or lip point that the massifs, the up/down steps or
    the word cliffs laid other land on since the tiles (`before`, heights_at()) is held at that land, which is meant there; put back at the
    tile's height it stood through the new cliff point by point (FEAT.643). A crest's top strip (`crest`) goes
    with its flanks; a canyon's bed and the hand's ground stay held as laid. So does a point the rim rule held (`rim`: rim_level.gather(),
    FIX.1455): the room stays level up to a rim the hand placed, whatever cliff is laid beyond it. A point that took other land is no
    canyon's wall any more, so it yields to the pits' rule (`soft`, Guard.pit_keep()): held hard it drained the hollow a cliff dug beside it,
    and the fill left that hollow open (107788 west)."""
    level = np.zeros(fine.shape, bool)
    for rows in (rim or {}).values():
        at = np.asarray(rows, np.float64).reshape(-1, 3)[:, :2].astype(int)
        level[at[:, 0], at[:, 1]] = True
    out, changed = [], 0
    for held, was in zip(held_faces, before, strict=True):
        now = np.array(fine[held["rows"], held["columns"]], np.float32)
        part = np.asarray(held["parts"])
        over = (np.abs(now - was) > LAID_OVER) & ((part == WALL) | (part == LIP) | np.asarray(held["crest"], bool))
        over &= ~level[held["rows"], held["columns"]]
        changed += int(over.sum())
        soft = np.asarray(held.get("soft", np.zeros(len(part), bool)), bool) | over
        out.append(dict(held, values=np.where(over, now, held["values"]).astype(np.float32), soft=soft))
    return out, changed


class Guard:
    """The world's held points (flat indices into a grid of `shape`, their `values`) through the join's passes (tools/planes_join.py):
    hold(fine, name) puts back what a pass moved (and counts it in `restored`, by pass), release(mask) lets the points of `mask` go (a
    door's threshold, a cave mouth's footprint: a later pass that owns them). `still` (bool over the grid, None: every point): the points beside
    the held ones that never move; the others settle where the held land put back leaves them a needle or a pit (bake/shared/land_mask.py). The cave mouths' guard (bake/planes/mouth_held.py Held) is the same idea for their land."""

    def __init__(self, shape, flat=(), values=(), parts=(), soft=()):
        self.mask = np.zeros(shape, bool)
        self.values = np.zeros(shape, np.float32)
        self.part = np.zeros(shape, np.int8)
        self.soft = np.zeros(shape, bool)
        self.still = None
        flat = np.asarray(flat, np.int64)
        if flat.size:
            self.mask.ravel()[flat] = True
            self.values.ravel()[flat] = np.asarray(values, np.float32)
            if len(parts):
                self.part.ravel()[flat] = np.asarray(parts, np.int8)
            if len(soft):
                self.soft.ravel()[flat] = np.asarray(soft, bool)
        self.restored = {}

    def pit_keep(self):
        """Bool over the grid: the held points the pits' rule (bake/land/pits.py fill()) leaves as they are and drains over: a canyon's (its
        bed, walls and lips are the hollow its words ask for). A crest's flank and a horn's land are no hollow's floor nor its dam: a closed
        hollow on them is filled like any other (a crest's lip held under the land the tile solved round it, 118550's east face; the
        horn's land between its aretes), then settle() holds them where the fill left them."""
        return self.mask & ~self.soft

    def settle(self, fine):
        """The soft held points take the land as it stands (after the pits' fill): held there from now on."""
        m = self.mask & self.soft
        self.values[m] = fine[m]

    def follow(self, fine, mask):
        """The held points of `mask` take the land as it stands, as held from now on: a later rule that owns them moved them."""
        m = self.mask & np.asarray(mask, bool)
        self.values[m] = fine[m]

    def walls(self):
        """Bool over the grid: the held wall and lip points (a sharp face's own, never another stage's step: mouth_land.rim_steps())."""
        return wall_points(self.part, self.mask)

    def laid(self):
        """Bool over the grid: the held points of the hand's laid ground (bake/planes/laid_ground.py): their water is the hand's too."""
        return self.mask & (self.part == LAID)

    def hold(self, fine, name):
        if getattr(self, "_flat", None) is None:
            self._flat = np.flatnonzero(self.mask)
        flat = self._flat
        moved = flat[np.abs(fine.ravel()[flat].astype(np.float64) - self.values.ravel()[flat]) > 0.01]
        n = int(len(moved))
        if n:
            land_mask.hold_points(fine, *np.unravel_index(moved, fine.shape), self.values.ravel()[moved], self.mask, self.still)
            self.restored[name] = self.restored.get(name, 0) + n
        return n

    def release(self, mask):
        self.mask &= ~np.asarray(mask, bool)
        self._flat = None

    def add(self, mask, values, parts, lower_wins=True, soft=False):
        """More held points (`mask` over the grid at `values`, sweep()'s `parts`; `soft`: they yield to the pits' rule, pit_keep()): a
        horn's (bake/land/horns.py). Where a point is held already (a canyon's) the lower of the two wins (Fable R7: a gorge cuts a horn's foot,
        a horn never fills a gorge)."""
        mask = np.asarray(mask, bool)
        values = np.asarray(values, np.float32)
        both = mask & self.mask
        if lower_wins and both.any():
            low = both & (values < self.values)
            self.values[low] = values[low]
            self.part[low] = np.asarray(parts, np.int8)[low]
            self.soft[low] = soft
        new = mask & ~self.mask
        self.values[new] = values[new]
        self.part[new] = np.asarray(parts, np.int8)[new]
        self.soft[new] = soft
        self.mask |= new
        self._flat = None
        return int(new.sum())


def crossings(wall, tubes):
    """The held wall (and lip) points that lie on an exit's walk tube (bool arrays): an exit never crosses a held wall (C12; the walk is
    a notch through it, planes_region.held_points_step()). Returns their count: 0 on a correct tile."""
    return int((np.asarray(wall, bool) & np.asarray(tubes, bool)).sum())


def census(side_kinds, reg_ids, faces, into):
    """Every abrupt face's side record of a tile (`side_kinds` of the tile whose rooms are `reg_ids`; `faces` {frozenset: owner}) into
    `into` {"a-b": [letter, angle, drop, why, owner]}, for the stage's report `abrupt_face_sides` (summary())."""
    from bake.planes import side_angle
    reg = set(reg_ids)
    for sk in side_kinds:
        owner = faces.get(frozenset((sk["a"], sk["b"])))
        if owner and (sk["a"] in reg or sk["b"] in reg):
            into["%s-%s" % (sk["a"], sk["b"])] = [side_angle.letter(sk), sk.get("angle"), sk["drop"], sk.get("why", sk["kind"]), owner]


def canyon_summary(rows):
    """planes_faces.json `canyons`: the tiles' canyon rows (bake/planes/canyon_planes.py: bodies, members, falls, held, bed, wall, lip,
    notches, crossing) summed; `crossing` is the check (an exit's tube over a held wall: 0, bake/tools/verify.py)."""
    out = {}
    for row in rows:
        for k, v in (row or {}).items():
            out[k] = out.get(k, 0) + int(v)
    return out


RIM_OWNER = "cliff"


def rim_material(rocks):
    """(face family name, why) of a gem bed's rim cliff (FIX.688) between rooms whose read rock families are `rocks`: a read STONE family,
    else the area's rock; never clay or a bank (an owned cliff is stone: the dry hills' sandstone "earth" of face_kinds' soft rule was the bug)."""
    read = read_family(rocks)
    if read and read[0] in STONE:
        return read[0], "%s face, %s" % (RIM_OWNER, read[1])
    return ROCK, "%s face, the area's rock" % RIM_OWNER


def rim_rooms(row, warn):
    """The room ids whose readings a rim cliff's material reads: the gem's rooms and the room across (a bed across is no room)."""
    return [str(i) for i in (row.get("rooms") or {})] + [str(warn.get("across"))]


def rim_census(rows, rock_of, into):
    """Every drawn gem bed's rim cliff (surface.json `sockets` rows' `rim`, socket_fit.mark_rims()) into `into` {"gem id:side": [letter,
    angle, drop, why, owner, family]} (summary()'s `rims`); `rock_of(room id)` the room's read rock family or None."""
    ang = angle(RIM_OWNER, None, "")[0]
    for row in rows:
        if not row.get("laid") or not row.get("drawn", True):
            continue
        for warn in row.get("rim") or ():
            family, why = rim_material([rock_of(i) for i in rim_rooms(row, warn)])
            into["%s:%s" % (row["id"], warn["side"])] = ["C", ang, warn["drop"], "a gem bed's rim over %.2f, %s" % (warn["gap"], why),
                                                        RIM_OWNER, family]


def summary(into, rims=None):
    """The report's `abrupt_face_sides`: the letters by owner and the reasons counted, every room pair's side row (`sides`) and every gem
    bed's rim cliff (`rims`, rim_census(); not room pairs, so the cover's sharp edges do not read them)."""
    kinds, why = {}, {}
    for row in list(into.values()) + list((rims or {}).values()):
        by = kinds.setdefault(row[4], {})
        by[row[0]] = by.get(row[0], 0) + 1
        w = re.sub(r"\d+(\.\d+)?", "#", str(row[3]))
        why[w] = why.get(w, 0) + 1
    return {"kinds": kinds, "why": why, "sides": dict(sorted(into.items())), "rims": dict(sorted((rims or {}).items()))}
