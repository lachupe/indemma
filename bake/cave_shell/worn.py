"""Rock nobody cut: the walls and roofs of natural caves carved out by water and broken by falls, with bays, overhangs, hollows and slabs.

The form is one field over space (form()), so what two tiles, two storeys' rooms or a hidden way's patch share stands at the same place. The
roof takes it in height (rise(), read by mesh.roof_field(), so that what hangs from the roof hangs from this one), the walls take it out into
the rock and, over a figure's head, into the hollow (worn_mesh.carve(), on a storey's finished mesh). Floors, openings and the ends of ways stay as they
are, and no rock comes into the hollow lower than HEAD over the ground. Rooms whose walls are no bare rock, or smooth, round, in columns or
burrowed by their words, keep their form (share())."""
from __future__ import annotations

import re

import numpy as np

from bake.cave_shell import blocks, mesh, tone
from bake.cave_shell.distinct import distinct
from bake.shared.noise import cell_hash, smoothstep

FORMS = {"natural": 1.0, "collapsed": 1.0, "water-worn": 0.7}
EVEN = re.compile(r"\b(?:round(?:ed)?(?! (?:opening|hole|boulder|rock)s?\b)|circular|cylindrical|tub(?:e|ular)|bored|smooth(?:ed|ened|ly|ness)?|polished)\b")
UNEVEN = re.compile(r"\b(?:rough(?:ly)?|uneven(?:ly)?|jagged|craggy|ragged|sharp|protruding)\b")
UP, DOWN = 3.0, 2.2        # units a roof goes up into the rock, and down into the hollow, at most
ROOF_OVER = 1.4            # units under the roof over which no wall comes into the hollow, nor the roof down so near a wall: they would pass each other
LOW_WAY = (1.2, 4.0)       # units in from the walls where the roof begins to be carved, and where it is whole: a passage keeps its own
CLEAR = 3.1                # units a roof that comes down leaves over the ground
OPEN = (1.0, 4.5)          # units from rock to the middle of a hollow: the narrowest carved at all, and one carved whole
LEAST = 0.28               # what a narrow passage keeps of the form
SOLID = 0.45               # share of the rock between two hollows each may take
LOOK, LOOK_STEP = 6.0, 0.5
SPOT = 1.0                 # units from one spot the hollow and its rock are measured at to the next
SIDE_OVER = 0.14           # share of a slab's size over which its side falls
BAY_ROOM = 2.6             # units a wall may move either way from which its bays are whole
CALM_OVER = 2.5
TOLD_OFF = 3.0             # units into a room that keeps its form from the side to one that is carved
VAST_OFF = 3.5             # units off a room that keeps its form from which a vast place's own hollow is carved
VAST_SEEN = 30.0           # units past the rooms as far as which it is
DRESSED = 1.5              # units further round a face dressed flat for what is painted or cut on it that the rock stays plain
PATCH_IN = (3.5, 5.0)      # units in from a hidden way's patch's edges, but its far ends, where its own rock begins to take over from the tiles', and has: farther
                           # than any wall goes, so that none the two share ends elsewhere
TILTED = np.array([[0.92, 0.14, 0.36], [-0.07, 0.98, -0.20], [-0.38, 0.16, 0.91]])
EDGES = np.array([[1, 1, 0], [-1, 1, 0], [1, -1, 0], [-1, -1, 0], [1, 0, 1], [-1, 0, 1], [1, 0, -1], [-1, 0, -1], [0, 1, 1], [0, -1, 1], [0, 1, -1],
                  [0, -1, -1], [1, 1, 0], [-1, 1, 0], [0, -1, 1], [0, -1, -1]], float)


def share(room):
    """How much of the carved form a room's rock takes, 0 to 1: all natural rock but that whose words call its walls round or smooth and nowhere
    rough."""
    if room.form not in FORMS or tone.surface_of(room) not in blocks.BARE:
        return 0.0
    even = tone.said_of_walls(room.name, room.desc, EVEN) and not tone.said_of_walls(room.name, room.desc, UNEVEN)
    return 0.0 if even else FORMS[room.form]


def shares(f):
    return f.kept("worn_shares", lambda: np.array([0.0 if r.id in f.place.uncarved else share(r) for r in f.members]))


def on(f):
    return not getattr(f, "plain_rock", False) and shares(f).any()


def plain(f, made):
    """What `made`() builds of the storey before its rock is carved: with its plain roof, which worn_mesh.carve() then lifts once."""
    f.plain_rock = True
    try:
        return made()
    finally:
        f.plain_rock = False


def hashed(cell, seed):
    return np.rint(cell_hash(cell[..., 0], cell[..., 1], cell[..., 2] * 64 + seed) * 16777215.0).astype(np.int64)


def noise(p, seed):
    """Gradient noise at points (n, 3), about -1 to 1."""
    low = np.floor(p).astype(np.int64)
    off = p - low
    ease = off ** 3 * (off * (off * 6.0 - 15.0) + 10.0)
    out = np.zeros(len(p))
    for corner in np.ndindex(2, 2, 2):
        corner = np.array(corner)
        weight = np.where(corner == 1, ease, 1.0 - ease).prod(axis=1)
        out += weight * (EDGES[hashed(low + corner, seed) & 15] * (off - corner)).sum(axis=1)
    return out


def near_seeds(p, seed):
    """[(square of the distance to a cell's seed, the seed's number)] of the 27 cells round each point."""
    low = np.floor(p).astype(np.int64)
    off = p - low
    for step in np.ndindex(3, 3, 3):
        step = np.array(step) - 1
        told = hashed(low + step, seed)
        seat = np.stack([told & 255, told >> 8 & 255, told >> 16 & 255], axis=1) / 255.0
        yield ((step + seat - off) ** 2).sum(axis=1), told


def cups(p, seed, soft=0.12):
    """Rounded hollows with ridges between them, high in the middle of a hollow."""
    return 0.42 - np.minimum(-soft * np.log(np.maximum(sum(np.exp(-d / soft) for d, _told in near_seeds(p, seed)), 1e-9)), 0.8)


def broken(p, seed):
    """(the face of a slab each point lies on, how far it stands out, 0 to 1): flat slabs with steep sides between them."""
    first, second = (np.full(len(p), np.inf) for _ in range(2))
    own, other = (np.zeros(len(p), np.int64) for _ in range(2))
    for d, told in near_seeds(p, seed):
        closest, next_ = d < first, (d >= first) & (d < second)
        second = np.where(closest, first, np.where(next_, d, second))
        other = np.where(closest, own, np.where(next_, told, other))
        first, own = np.where(closest, d, first), np.where(closest, told, own)
    mine, theirs = (((slab * 2654435761 >> 7) & 1023) / 1023.0 for slab in (own, other))
    flat = np.clip((np.sqrt(second) - np.sqrt(first)) / SIDE_OVER, 0.0, 1.0)
    side = (np.minimum(own, other) * 7919 + np.maximum(own, other)) * 2 + 1
    return np.where(flat < 1.0, side, own * 2), mine + (theirs - mine) * (1.0 - flat) / 2.0


def wet_at(p):
    """How much water has run down the rock at points, 0 to 1."""
    return np.clip(noise(p / [7.0, 7.0, 16.0] + 31.0, 31) * 3.0 - 0.25, 0.0, 1.0)


def slabs(p, wet):
    """(units the slabs the rock is broken into stand out at points, the face of a slab each lies on, -1: the rock is whole)."""
    falls = fallen(p, wet)
    face, out = broken(p @ TILTED.T / [3.4, 2.8, 1.7], 52)
    return falls * (out - 0.5) * 3.6, np.where(falls > 0.35, face, -1)


def fallen(p, wet):
    return np.clip(noise(p / 8.0 + 51.0, 51) * 6.0 + 0.7, 0.0, 1.0) * (1.0 - wet)


def form(p):
    """(units the bays of the rock stand out at points (x, y, height), about -6 to 6, units its slabs, cracks and hollows stand out on them, about -3 to
    3)."""
    wander = np.stack([noise(p / 7.0 + k * 17.3, k) for k in (1, 2, 3)], axis=1) * 2.6
    q = p + wander
    large = noise(q / [10.0, 10.0, 6.5], 11) * 5.0 + noise(q / [5.0, 5.0, 14.0] + 9.0, 13) * 2.6 + noise(q / 4.2 + 5.0, 12) * 2.2
    wet = wet_at(p)
    falls = fallen(p, wet)
    bays = -1.7 * cups(q / 3.4, 21) * (1.0 - 0.5 * wet) * (1.0 - 0.7 * falls)
    bowls = -0.8 * cups((p + wander * 0.5) / [1.7, 1.7, 1.3], 22) * (1.0 - wet) * (1.0 - 0.8 * falls)
    flutes = -0.75 * cups((p + wander * 0.35) / [0.9, 0.9, 7.0], 32) * wet
    cracks = -0.9 * np.clip(1.0 - np.abs(noise((p + wander * 0.4) / [2.6, 2.6, 1.5] + 8.0, 43)) * 3.0, 0.0, 1.0) ** 2 * (1.0 - 0.7 * wet)
    grain = noise((p + wander * 0.3) / 1.5 + 3.0, 42) * 0.55 * (1.0 - 0.6 * wet)
    return large + bays, bowls + flutes + cracks + grain + slabs(p, wet)[0] - 0.3


def bounded(large, small, low, high):
    """The form kept between -low and high: its middle lies midway, so that no side of it goes flat against a bound, and where there is little room
    its bays give way to its slabs and cracks."""
    half, middle = (high + low) / 2.0, (high - low) / 2.0
    out = large * np.clip(half / BAY_ROOM, 0.15, 1.0) + small
    return np.where(half > 1e-6, middle + half * np.tanh(out / np.maximum(half, 0.9)), 0.0)


def as_tiles(f, x, y, read):
    """read(a field) at plan points; in a hidden way's patch as the tiles' own field gives it at its edges, so that the patch meets their rock."""
    own = read(f)
    if f.tiles is None:
        return own
    theirs, (x0, y0, x1, y1) = read(f.tiles), f.cut_box
    inside = [off for k, off in enumerate((x - x0, y - y0, x1 - x, y1 - y)) if k not in f.cut_far]
    share = smoothstep(*PATCH_IN, np.minimum.reduce([np.full(len(x), np.inf), *inside]))
    return theirs + share * (own - theirs)


def openings_of(f):
    """The plan boxes of the openings up and down that show and of the vaults' smoke holes: what lines them stands on their edges. A hidden
    one is left out, as the calm rock round it would give it away."""
    from bake.cave_shell import ways
    return [box for _room, box in ways.shaft_boxes(f.place, f.storey) + ways.up_boxes(f.place, f.storey)] + [
        dome.hole_box() for dome in f.place.domes if dome.storey == f.storey and dome.hole]


def shares_at(f, x, y):
    """How much of the form is kept at plan points: the nearest rooms' share(), none by what calm_at() keeps plain."""
    return as_tiles(f, x, y, lambda g: room_share(g, x, y)) * calm_at(f, x, y)


def room_share(f, x, y):
    told = shares(f)
    if not told.any():
        return np.zeros(len(x))
    return np.maximum(blocks.depth_at(f, x, y, told), vast_share(f, x, y, told))


def told_at(f, x, y):
    """Where at plan points room_share() is that of a room the point plainly lies in, off the sides to rooms whose rock is carved otherwise."""
    told = shares(f)
    if not (told > 0.0).any() or not (told == 0.0).any():
        return np.ones(len(x), bool)

    def read(px, py):
        apart = f.apart(px, py)
        off = apart[told == 0.0].min(axis=0) - apart[told > 0.0].min(axis=0)
        return ((off >= blocks.OWN_OVER) | (off <= -TOLD_OFF)).astype(float)
    return (mesh.fields.in_blocks(read, x, y) > 0.5) | (vast_share(f, x, y, told) > 0.0)


def calm_at(f, x, y):
    """How much of the form is kept at plan points by an opening, a way's end, a shaft, a pit, the face of the rock round a bridge or one
    dressed for wall art: none there."""
    from bake.cave_shell import mesh, ways
    near = ways.openings_field(x, y, f.kept("worn_openings", lambda: openings_of(f)))
    faces = f.kept("worn_decks", lambda: mesh.deck_lines(f))
    if faces:
        near = np.minimum(near, f.near_lines(x, y, faces))
    if f.prepared:
        near = np.minimum(near, f.near_lines(x, y, f.prepared) - DRESSED)
    return as_tiles(f, x, y, lambda g: blocks.calm(g, x, y, CALM_OVER)) * np.clip((near - blocks.OPENING_NEAR) / CALM_OVER, 0.0, 1.0)


def vast_share(f, x, y, told):
    """shares_at() of the hollow a vast place runs on into past its rooms: that of its own rooms, off every other, as far as lamps reach."""
    reaching = np.array([bool(r.reach) for r in f.members])
    if not (told[reaching] > 0.0).any():
        return np.zeros(len(x))
    others = told == 0.0

    def read(px, py):
        apart = f.apart(px, py)
        off = apart[others].min(axis=0) if others.any() else np.full(len(px), np.inf)
        return np.clip((off - VAST_OFF) / CALM_OVER, 0.0, 1.0) * np.clip((VAST_SEEN - apart.min(axis=0)) / (0.3 * VAST_SEEN), 0.0, 1.0)
    return told[reaching].max() * mesh.fields.in_blocks(read, x, y)


def spots(x, y, read):
    """read(x, y) -> rows, read once at each spot of a grid of SPOT and laid evenly between."""
    gx, gy = x / SPOT, y / SPOT
    i, j = np.floor(gx).astype(np.int64), np.floor(gy).astype(np.int64)
    u, v = gx - i, gy - j
    corner = np.concatenate([np.stack([i + a, j + b], axis=1) for a, b in ((0, 0), (1, 0), (0, 1), (1, 1))])
    cell, _first, back, _count = distinct(corner)
    rows = np.asarray(read(cell[:, 0] * SPOT, cell[:, 1] * SPOT))[:, back.reshape(-1)].reshape(-1, 4, len(x))
    return (rows * np.stack([(1 - u) * (1 - v), u * (1 - v), (1 - u) * v, u * v])).sum(axis=1)


def surroundings(f, x, y):
    """(the way out into the rock, x and y, units from the rock to the middle of the hollow, units of rock to the middle between this hollow and
    the next, or to a built room) at plan points."""
    way, here = blocks.outward(f, x, y), f(x, y)
    deep, rock = np.maximum(-here, 0.0), np.zeros(len(x))
    inward, outward = np.ones(len(x), bool), np.ones(len(x), bool)
    for t in np.arange(LOOK_STEP, LOOK + LOOK_STEP / 2, LOOK_STEP):
        depth = -f(x - way[:, 0] * t, y - way[:, 1] * t)
        inward &= depth > deep - 0.05
        deep = np.where(inward, np.maximum(depth, deep), deep)
        px, py = x + way[:, 0] * t, y + way[:, 1] * t
        thick = f(px, py)
        outward &= (thick > rock) | (thick < 0.0) & (rock == 0.0)
        if f.built:
            stands = mesh.in_built(f, px, py)
            rock = np.where(stands & outward, rock * 0.5, rock)
            outward &= ~stands
        rock = np.where(outward, np.maximum(thick, rock), rock)
    return np.stack([way[:, 0], way[:, 1], deep, rock])


def opened(deep):
    return LEAST + (1.0 - LEAST) * np.clip((deep - OPEN[0]) / (OPEN[1] - OPEN[0]), 0.0, 1.0)


def rise(f, x, y, F, roof, limit):
    """Units the carved roof stands over the plain one, `roof`, at plan points of any shape, `limit` the height the rock over it ends at."""
    x, y, F, roof, limit = np.broadcast_arrays(*(np.asarray(row, float) for row in (x, y, F, roof, limit)))
    out = np.zeros(x.size)
    if not on(f) or not x.size:
        return out.reshape(x.shape)
    at = np.flatnonzero((F.ravel() < 0.0) & np.isfinite(roof.ravel()))
    px, py = x.ravel()[at], y.ravel()[at]
    kept = shares_at(f, px, py)
    at, px, py, kept = (row[kept > 0.0] for row in (at, px, py, kept))
    if not len(at):
        return out.reshape(x.shape)
    depth, plain = -F.ravel()[at], roof.ravel()[at]
    floor = mesh.heights(f, px, py)[0]
    kept = kept * np.clip((depth - LOW_WAY[0]) / (LOW_WAY[1] - LOW_WAY[0]), 0.0, 1.0)
    low = np.clip(plain - floor - CLEAR, 0.0, DOWN) * kept * np.clip((depth - ROOF_OVER) / ROOF_OVER, 0.0, 1.0)
    high = np.clip(limit.ravel()[at] - plain - 0.2, 0.0, UP) * kept
    out[at] = -bounded(*form(np.stack([px, py, plain + f.storey * mesh.LEVEL], axis=1)), high, low)
    return out.reshape(x.shape)
