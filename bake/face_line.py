"""The one line a natural face follows on the fine grid (the user's rule: nothing natural on a cell line; cliffs, sides, tops and edges
wander, the land itself is the cliff; built things keep straight edges).

Every maker of a natural face after the surface stands its face where this module says, off the cell line (or the bisector) it is laid
from: the planes stage's face bands and side strips (bake/planes_region.py), the up/down steps and the massifs' plateaus
(tools/massifs.py), the word cliffs (tools/word_cliffs.py). Before it each had its own wobble (1.2 to 3.5 units of value noise round
the line): value noise has a spread of 0.2, so the wobble stood about a unit off the line, and a cell line lies a unit from the points
either side of it: the face stayed between the same two points, on the cell line, three quarters of its length (a whole cell side
in a quarter of the sides; bake/straight_faces.py counts them).

- One field over the world (warp()): (east, north) offsets in units at a point, a function of the point alone. The two rooms of a side,
  two tiles at a seam and the two sides that meet at a corner read the same line, and the lines join at corners because the field is
  continuous there: a maker evaluates its geometry at the point less the warp (a domain warp), or adds toward() to a distance measured
  from a side.
- A meander, not a noise round the line: the offset is WANDER (less up to AMP_VARY of it) times the sine of a phase that runs along the
  line a cycle in LENGTH units, the phase pushed by a slow noise (PHASE_PUSH cycles over PHASE_SCALE units) that never stops it, so
  the bays differ in length (27 to 80 units) and depth and the line crosses the cell line at a slope: it keeps the line's two points
  for five points at the most, never a cell's eight (tests.test_face_line); at a bay's far end it runs along a grid line for a few points as any gentle curve
  on a grid of 2 units does (the cut's crossing in cuts.bin carries the curve there). A noise round the line lingers near it where the
  noise lingers near its middle (value noise of WANDER, shaped: a run of a cell's length on the line once in 1,600 points).
- bounded(): an offset clamped into the room a maker leaves between what it keeps (stand areas, walks, doors): the face never crosses
  them; a maker that has no such room passes the offset through and its own keep masks hold.
- Built faces (walls, towns, built floors, the hand's square rooms) take no warp: the makers pass `natural=False` (none()).
"""
from __future__ import annotations

import numpy as np

from bake.shared.noise import value_noise

WANDER = 3.5                # units: the most a natural face's line stands off the line it is laid from (near two points of the fine grid)
AMP_VARY = 0.4              # the share of WANDER a slow noise takes off the bays' depth (AMP_SCALE units across)
AMP_SCALE = 37.0
LENGTH = 40.0               # units along the line a bay and back: the line's slope at most 2 pi WANDER / LENGTH = 0.55, a point across in
                            # two along (16 and 28 left it stepping a point a row, the word cliffs' one-point teeth: blades)
PHASE_PUSH = 0.8            # cycles a slow noise pushes the phase by, over PHASE_SCALE units: its pull along the line (at most about
PHASE_SCALE = 96.0          # 1.5 * PUSH / SCALE = 0.0125 a unit) stays under the run's own 1 / LENGTH (0.025), so the phase never stops
SEED_EAST = (3.1, 7.3, 11.7, 2.9)       # the noises' offsets for the east offset and the north one: far apart, so the two are unalike
SEED_NORTH = (41.9, 23.3, 57.1, 31.7)


def _one(along, xs, zs, seed):
    a, b, c, d = seed
    phase = along / LENGTH + PHASE_PUSH * value_noise(xs / PHASE_SCALE + a, zs / PHASE_SCALE + b)
    amp = WANDER * (1.0 - AMP_VARY * value_noise(xs / AMP_SCALE + c, zs / AMP_SCALE + d))
    return amp * np.sin(2.0 * np.pi * phase)


def warp(xs, zs):
    """(east, north) offsets in units of the natural face line at world points (east xs, north zs in units): a line laid on x = X
    stands at X + east there (a meander along north), one laid on y = Y at Y + north (along east)."""
    xs, zs = np.asarray(xs, np.float64), np.asarray(zs, np.float64)
    return _one(zs, xs, zs, SEED_EAST), _one(xs, xs, zs, SEED_NORTH)


OUT = {"e": (1.0, 0.0), "w": (-1.0, 0.0), "n": (0.0, 1.0), "s": (0.0, -1.0)}


def toward(xs, zs, letter, share=1.0):
    """Units the natural face line on a room's side `letter` stands out of the room (into the cell across; negative: into the room) at
    world points: add it to a distance measured into the room from the side (that distance is 0 on the wandering line), or take it from
    one measured out of it. The rooms on both sides of the side get the same line (the opposite letter, the opposite sign). `share`
    (SHARES) shallows the bays where a maker's side cannot take them whole (a word cliff whose bay tip would stand as a blade)."""
    ex, ny = OUT[letter]
    xs, zs = np.broadcast_arrays(np.asarray(xs, np.float64), np.asarray(zs, np.float64))
    # only the warp's component along `letter` (bake-speed 4c): the other times 0 adds a zero, which changes nothing but the sign of an
    # exact zero, so where the one used is exactly zero the sum is made whole as warp() gives it (the same values, half the noise)
    used = np.array(_one(zs, xs, zs, SEED_EAST) * ex if ex else _one(xs, xs, zs, SEED_NORTH) * ny, np.float64)
    zero = used == 0.0
    if zero.any():
        we, wn = warp(xs[zero], zs[zero])
        used[zero] = we * ex + wn * ny
    return share * used


def line_by(cache, ex, ny, letter):
    """toward(ex * 16, ny * 16, letter) for a window's points (east ex, north ny in cells), kept in `cache` (a dict the caller holds for one
    window) by letter: the line is a function of the point alone, so every shape on a side of that letter reads the same array (made once,
    read-only; bake-speed 4c)."""
    if letter not in cache:
        cache[letter] = toward(ex * 16.0, ny * 16.0, letter)
        cache[letter].flags.writeable = False
    return cache[letter]


SHARES = (1.0, 0.6, 0.35)   # the shares a maker tries in turn (0.35: the wander about a point, still off the line's two points at its bays)


def bounded(offset, least, most):
    """`offset` clamped to [least, most] (units, arrays), 0 where the room left is none (most < least)."""
    offset = np.asarray(offset, np.float64)
    least, most = np.broadcast_to(least, offset.shape), np.broadcast_to(most, offset.shape)
    return np.where(most >= least, np.clip(offset, least, np.maximum(most, least)), 0.0)


def none(xs):
    """No wander (a built face): zeros of xs's shape."""
    return np.zeros(np.shape(xs))
