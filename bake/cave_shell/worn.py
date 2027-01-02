"""Which rock nobody cut is carved into water-worn and broken stone, and how much of that form it takes (carved.py makes it).

Rooms whose walls are no bare rock, or smooth, round, in columns or burrowed by their words, keep their form (share()); toward them, toward
openings, the ends of ways and faces dressed for wall art the form runs out (shares_at()); a vast place's own hollow past its rooms is carved
as they are (vast_share())."""
from __future__ import annotations

import re

import numpy as np

from bake.cave_shell import blocks, mesh, tone
from bake.shared.noise import smoothstep

FORMS = {"natural": 1.0, "collapsed": 1.0, "water-worn": 0.7}
EVEN = re.compile(r"\b(?:round(?:ed)?(?! (?:opening|hole|boulder|rock)s?\b)|circular|cylindrical|tub(?:e|ular)|bored|smooth(?:ed|ened|ly|ness)?|polished)\b")
UNEVEN = re.compile(r"\b(?:rough(?:ly)?|uneven(?:ly)?|jagged|craggy|ragged|sharp|protruding)\b")
ROOM_OVER = 4.0            # units past the middle between a carved room and one that keeps its form over which the form comes in
CALM_OVER = 2.5
TOLD_PAST = 1.0            # units past ROOM_OVER from which a carved room's own rock tells its share
TOLD_OFF = 3.0             # units into a room that keeps its form from the side to one that is carved
VAST_OFF = 3.5             # units off a room that keeps its form from which a vast place's own hollow is carved
VAST_SEEN = 30.0           # units past the rooms as far as which it is
DRESSED = 1.5              # units further round a face dressed flat for what is painted or cut on it that the rock stays plain
PATCH_IN = (3.5, 5.0)      # units in from a hidden way's patch's edges, but its far ends, where its own rock begins to take over from the tiles', and has: farther
                           # than any wall goes, so that none the two share ends elsewhere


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
    return bool(shares(f).any())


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
    return np.maximum(blocks.depth_at(f, x, y, told, ROOM_OVER), vast_share(f, x, y, told))


def told_at(f, x, y):
    """Where at plan points room_share() is that of a room the point plainly lies in, off the sides to rooms whose rock is carved otherwise."""
    told = shares(f)
    if not (told > 0.0).any() or not (told == 0.0).any():
        return np.ones(len(x), bool)

    def read(px, py):
        apart = f.apart(px, py)
        plain = apart[told == 0.0].min(axis=0)
        off = plain - apart[told > 0.0].min(axis=0)
        vast = plain >= VAST_OFF + CALM_OVER + TOLD_PAST
        return np.stack([(off >= ROOM_OVER + TOLD_PAST) | (off <= -TOLD_OFF), vast]).astype(float)
    known, vast = (mesh.fields.in_blocks(lambda px, py, k=k: read(px, py)[k], x, y) > 0.5 for k in range(2))
    return known | vast & (vast_share(f, x, y, told) > 0.0)


def calm_at(f, x, y):
    """How much of the form is kept at plan points by an opening, a way's end, a mouth, a shaft, a pit, the face of the rock round a bridge or one
    dressed for wall art: none there."""
    from bake.cave_shell import mesh, ways
    near = ways.openings_field(x, y, f.kept("worn_openings", lambda: openings_of(f)))
    if f.mouths:
        near = np.minimum(near, f.near_lines(x, y, [mesh.fields.mouth_line(r, d) for r, d, _outside in f.mouths]))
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
