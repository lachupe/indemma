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
    area's rock (the shader's region rock): never the soft earth or grass of a gentle slope where nothing names earth. The faces' families (bake/face_kinds.py) take it, and mark
    the face's texels ABRUPT in faces.bin, so the land shader draws it as rock from a lower slope than open land (an abrupt face of 45
    degrees read as a grassy step: 489 Limestone Hills' north, round 5);
  - its census (census(), summary()): planes_faces.json `abrupt_face_sides`, every face side's letter, angle, drop, reason and owner;
  - its HOLD (FEAT.227 R2; the user: "an actual crevice, not a smooth hill-like function"): a sharp face's points (its bed or strip, its
    wall and its lip) are held at their values, not weighted: sweep() lays the cross-section at a distance off a line (a canyon's axis:
    the bed, the wall up at the face's angle, the rim lip RIM_HOLD wide), hold() puts the points into the membrane's held set (the
    tile's solve and its style blend keep them, planes_region.held_points_step()), and Guard puts them back after each pass of the
    join that would soften them (tools/planes_join.py: the pits, the summits, the faces' wander, the banks). The crests of Ridges B
    reuse all three: sweep() with the rim under the strip is a crest's face falling to the land beside it (bake/crest_planes.py);
  - its HORN (FEAT.227 Ridges B; Fable R2): a mountain drawn as one summit with knife-edge aretes is the max of the aretes' wedges,
    each arete a crest falling along its own long profile with a face at the horn's angle on each hand (horn()); its seat a small flat
    top (Celebdil's, for Durin's Tower). bake/horns.py lays it on the land and holds it.

    from bake import abrupt_face as af
    af.faces_of(landform_field.face_pairs(land), "hill")   # {frozenset({a, b}): owner} (PlanesContext.abrupt_faces)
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
    af.horn(px, py, row, floors)         # (envelope, parts, crest distance) of a hand horn at cell places (bake/horns.py lays it)
"""
from __future__ import annotations

import math
import re
from typing import NamedTuple

import numpy as np

OWNERS = ("hill", "canyon", "fall", "cliff", "bank", "ridge")
ANGLE_EARTH = 78.0          # a hill's earth cliff (planes_faces.ANGLE_EARTH reads it: letter C from 75)
ANGLE_SHEER = 84.0          # a canyon's wall, a fall's drop, a sheer word
ANGLE_BANK = 50.0           # a brook-like gully's low earth bank in the fields (the user's CU2): a bank, not a cliff
ANGLE_BROAD = 45.0          # a broad ridge's flank (Fable R4: broad 45-60): a crest's least; a crest the words leave plain takes a hill's
LEAST_ANGLE = {"hill": ANGLE_EARTH, "canyon": ANGLE_SHEER, "fall": ANGLE_SHEER, "cliff": ANGLE_EARTH, "bank": ANGLE_BANK,
               "ridge": ANGLE_BROAD}
CREST_HALF = 1.0            # units either side of an arete's line held as its knife edge (one fine point: an edge, not a strip)
from bake.grid import CELL_UNITS as UNITS  # noqa: E402  (FIX.800: the one home; units a cell)
RIM_HOLD = 2.0              # units of a sharp face's rim lip held at the rim past the wall's top (the edge stays an edge)
FREE, BED, WALL, LIP = 0, 1, 2, 3       # sweep()'s parts of a cross-section
CORNER_END = 2.0            # units from an end of the shared side within which the corner rule (CORNER_CLEAR) still holds: a point of the grid
ROCK = "rock"
# The land reading's rock family (lc-3 `rock`, land_fields.ROCK_FAMILY) -> the face family (face_kinds.KINDS): the one place a read rock
# becomes a face's look. STONE: the families that are rock whatever the land (they win over the mountains' grey, face_kinds rule 1b).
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


def canyon_faces(canyons, walls):
    """{frozenset: owner} of the canyons' faces: each walled side to a room across (`walls`, landform_field.canyon_pairs(): [(rim,
    member, depth)]) and each walled member's own cell (frozenset({member}): its walls stand inside it, bake/canyon_planes.py), owner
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


# ------------------------------------------------------------------------------------------------------------------ the zone
def _grid():
    from bake import planes_faces as pf       # (here: planes_faces imports this module, a cycle at the top)
    return pf


def plate_sd_at(p, rows, columns):
    """A plate's signed distance (units) at window points (absolute rows, columns) and its gradient (east, north) a unit, as
    face_bands_step()'s np.gradient over the plate's box gives it inside."""
    from bake import surface_plates
    unit = _grid().UNIT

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
    from bake.grid import east_cells, north_cells
    fine = _grid().FINE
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
    reach = _grid().FACE_REACH
    k1, sd1, sd2, g1, g2 = nearest
    j0, j1, i0, i1 = win
    W = i1 - i0

    def outside_both(rows, columns):
        sh, sl = plate_sd_at(ph, rows, columns)[0], plate_sd_at(pl, rows, columns)[0]
        return (sh > 0) & (sl > 0) & (np.minimum(sh, sl) <= reach)
    strip = np.setdiff1d(side_strip(pair, box, win, outside_both), flat)
    strip = strip[sd1.ravel()[strip] > 0]                   # (never inside a third room's stand area)
    pj, pi_ = flat // W, flat % W
    first_h = k1[pj, pi_] == kh
    sdh = np.where(first_h, sd1[pj, pi_], sd2[pj, pi_])
    sdl = np.where(first_h, sd2[pj, pi_], sd1[pj, pi_])
    gh = np.where(first_h[:, None], g1[pj, pi_], g2[pj, pi_])
    gl = np.where(first_h[:, None], g2[pj, pi_], g1[pj, pi_])
    if len(strip):                                          # (the strip's points another pair's part or a third stand area claims)
        sj, si = strip // W, strip % W
        (sh_, gh_), (sl_, gl_) = plate_sd_at(ph, sj + j0, si + i0), plate_sd_at(pl, sj + j0, si + i0)
        pj, pi_ = np.concatenate([pj, sj]), np.concatenate([pi_, si])
        sdh, sdl = np.concatenate([sdh, sh_]), np.concatenate([sdl, sl_])
        gh, gl = np.concatenate([gh, gh_]), np.concatenate([gl, gl_])
    return pj, pi_, sdh, sdl, gh, gl


# ------------------------------------------------------------------------------------------------------------------ the band and profile
def band(drop, gap, ang):
    """The face's band across a gap between the two stand areas (arrays, units): (width, offset of its top from the bisector toward
    the high room (<= 0), room it may take, width its angle asks). The band lies between the two stand areas less a point at each: on
    the low side of the bisector where it fits, reaching over it toward the high room where not, and steeper than its angle where even
    the whole gap is too narrow (round 3); never under a quarter point wide."""
    unit = _grid().UNIT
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


# ------------------------------------------------------------------------------------------------------------------ the hold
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


def arete_heights(arete, floors):
    """An arete's points [(x, y, h)] with the last point's null height the floor of its `ends_on` room (`floors` {room id: floor}), else
    the last height it states (a flat end, never a rise)."""
    pts = [list(p) for p in arete["points"]]
    if pts[-1][2] is None:
        end = (floors or {}).get(str(arete.get("ends_on")))
        pts[-1][2] = float(end) if end is not None else float(pts[-2][2])
    return [(float(x), float(y), float(h)) for x, y, h in pts]


def horn_face_angle(row, px, py):
    """The horn's face angle at cell places: its `face_angle`, or a `faces` override (a compass word: north, east, south, west) for the
    places within 45 degrees of that bearing from the summit (the great south face steeper than the north, Fable R2)."""
    ang = np.full(np.shape(px), float(row.get("face_angle") or ANGLE_EARTH))
    x0, y0 = row["at"]
    bearing = np.degrees(np.arctan2(np.asarray(py) - y0, np.asarray(px) - x0)) % 360.0
    for word, deg in (row.get("faces") or {}).items():
        toward = {"east": 0.0, "north": 90.0, "west": 180.0, "south": 270.0}[word]
        gap = np.abs((bearing - toward + 180.0) % 360.0 - 180.0)
        ang = np.where(gap <= 45.0, float(deg), ang)
    return ang


def horn(px, py, row, floors=None):
    """A hand horn (data/overlays/land_hand.json `horns`, bake/horns.py) at cell places (px, py; arrays): (envelope, parts, o). Each
    arete is a crest along its points, falling from the summit along its long profile (a knee where the profile flattens); at o units off
    its line the land stands its profile less the face's fall (the horn's angle, or its per-face override): the max over the aretes, and
    over the seat (a flat top `radius` cells round its point at its height, its edge falling at the same angle). Parts: BED on the knife
    edge (CREST_HALF either side of a line) and the seat, WALL on the faces. `o` the units to the nearest arete line or the seat's edge
    (0 inside it), for the carving that may only cut gullies into the faces (bake/horns.py lay())."""
    px, py = np.asarray(px, np.float64), np.asarray(py, np.float64)
    tan = np.tan(np.radians(horn_face_angle(row, px, py)))
    env = np.full(px.shape, -np.inf)
    near = np.full(px.shape, np.inf)
    for arete in row.get("aretes") or ():
        pts = arete_heights(arete, floors)
        for (ax, ay, ah), (bx, by, bh) in zip(pts, pts[1:]):
            vx, vy = bx - ax, by - ay
            ll = max(vx * vx + vy * vy, 1e-12)
            t = np.clip(((px - ax) * vx + (py - ay) * vy) / ll, 0.0, 1.0)
            o = np.hypot(px - (ax + t * vx), py - (ay + t * vy)) * UNITS
            env = np.maximum(env, ah + (bh - ah) * t - np.maximum(o - CREST_HALF, 0.0) * tan)
            near = np.minimum(near, o)
    x0, y0 = row["at"]
    o = np.maximum(np.hypot(px - x0, py - y0) * UNITS - 2.0 * CREST_HALF, 0.0)
    env = np.maximum(env, float(row["height"]) - o * tan)          # (the summit a point wide, whichever fine point is nearest)
    near = np.minimum(near, o)
    seat = row.get("seat")
    if seat:
        sx, sy = seat["at"]
        o = np.maximum(np.hypot(px - sx, py - sy) - float(seat["radius"]), 0.0) * UNITS
        env = np.maximum(env, float(seat["height"]) - o * tan)
        near = np.minimum(near, o)
    parts = np.where(near <= CREST_HALF, BED, WALL).astype(np.int8)
    return env, parts, near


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


class Guard:
    """The world's held points (flat indices into a grid of `shape`, their `values`) through the join's passes (tools/planes_join.py):
    hold(fine, name) puts back what a pass moved (and counts it in `restored`, by pass), release(mask) lets the points of `mask` go (a
    door's threshold, a cave mouth's footprint: a later pass that owns them). The cave mouths' guard (bake/mouth_held.py Held) is the same idea for their land."""

    def __init__(self, shape, flat=(), values=(), parts=(), soft=()):
        self.mask = np.zeros(shape, bool)
        self.values = np.zeros(shape, np.float32)
        self.part = np.zeros(shape, np.int8)            # sweep()'s parts (BED, WALL, LIP; FREE off the held points)
        self.soft = np.zeros(shape, bool)               # the points that yield to the pits' rule (pit_keep(), settle()): a crest's flank, a horn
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
        """Bool over the grid: the held points the pits' rule (bake/pits.py fill()) leaves as they are and drains over: a canyon's (its
        bed, walls and lips are the hollow its words ask for). A crest's flank and a horn's land are no hollow's floor nor its dam: a closed
        hollow on them is filled like any other (a crest's lip held under the land the tile solved round it, 118550's east face; the
        horn's land between its aretes), then settle() holds them where the fill left them."""
        return self.mask & ~self.soft

    def settle(self, fine):
        """The soft held points take the land as it stands (after the pits' fill): held there from now on."""
        m = self.mask & self.soft
        self.values[m] = fine[m]

    def walls(self):
        """Bool over the grid: the held wall and lip points (a sharp face's own, never another stage's step: mouth_land.rim_steps())."""
        return wall_points(self.part, self.mask)

    def hold(self, fine, name):
        # read at the held points only (FEAT.517 R2 A: the whole grid's difference was a second a pass, 17 passes a join): the same points
        if getattr(self, "_flat", None) is None:
            self._flat = np.flatnonzero(self.mask)
        flat = self._flat
        if fine.flags.c_contiguous and fine.shape == self.mask.shape:
            values = self.values.ravel()[flat]
            moved = flat[np.abs(fine.ravel()[flat].astype(np.float64) - values) > 0.01]
            n = int(len(moved))
            if n:
                fine.ravel()[moved] = self.values.ravel()[moved].astype(fine.dtype)
                self.restored[name] = self.restored.get(name, 0) + n
            return n
        moved = self.mask & (np.abs(fine.astype(np.float64) - self.values) > 0.01)
        n = int(moved.sum())
        if n:
            fine[moved] = self.values[moved]
            self.restored[name] = self.restored.get(name, 0) + n
        return n

    def release(self, mask):
        self.mask &= ~np.asarray(mask, bool)
        self._flat = None

    def add(self, mask, values, parts, lower_wins=True, soft=False):
        """More held points (`mask` over the grid at `values`, sweep()'s `parts`; `soft`: they yield to the pits' rule, pit_keep()): a
        horn's (bake/horns.py). Where a point is held already (a canyon's) the lower of the two wins (Fable R7: a gorge cuts a horn's foot,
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


# ------------------------------------------------------------------------------------------------------------------ the census
def census(side_kinds, reg_ids, faces, into):
    """Every abrupt face's side record of a tile (`side_kinds` of the tile whose rooms are `reg_ids`; `faces` {frozenset: owner}) into
    `into` {"a-b": [letter, angle, drop, why, owner]}, for the stage's report `abrupt_face_sides` (summary())."""
    from bake import side_angle
    reg = set(reg_ids)
    for sk in side_kinds:
        owner = faces.get(frozenset((sk["a"], sk["b"])))
        if owner and (sk["a"] in reg or sk["b"] in reg):
            into["%s-%s" % (sk["a"], sk["b"])] = [side_angle.letter(sk), sk.get("angle"), sk["drop"], sk.get("why", sk["kind"]), owner]


def canyon_summary(rows):
    """planes_faces.json `canyons`: the tiles' canyon rows (bake/canyon_planes.py: bodies, members, falls, held, bed, wall, lip,
    notches, crossing) summed; `crossing` is the check (an exit's tube over a held wall: 0, bake/verify.py)."""
    out = {}
    for row in rows:
        for k, v in (row or {}).items():
            out[k] = out.get(k, 0) + int(v)
    return out


RIM_OWNER = "cliff"         # a gem bed's side that drops more than the land between can ease (FIX.688, socket_fit.rim_sides())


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
        w = re.sub(r"\d+(\.\d+)?", "#", str(row[3]))        # (the room ids and the overridden angle out: one count a reason)
        why[w] = why.get(w, 0) + 1
    return {"kinds": kinds, "why": why, "sides": dict(sorted(into.items())), "rims": dict(sorted((rims or {}).items()))}
