"""The shell's meshes for one storey, from its field: the wall band along the outline, the rough ceiling, and from above the rim and the
rock's cap. Plan x east, y north; a vertex is (x, height over the storey's level, -y), as the side pieces' (bake/side_pieces/side_pieces.py).

The finish shapes the wall too: natural rock splays at the foot, bulges and curls in at the top; dug rock stands nearly upright."""
from __future__ import annotations

import functools
import itertools
from typing import NamedTuple

import numpy as np

from bake.side_pieces.walk_step import WALK_STEP
from bake.cave_shell import aprons, brows, chasms, field as fields, isles, joins, openings, outline, overhead, pits, rooms, untangle
from bake.cave_shell import mouths as open_mouths
from bake.cave_shell.distinct import distinct
from bake.cave_shell.space import dark_over
from bake.shared.noise import value_noise
from bake.cave_shell import trunk_hollow, worked, worked_doors, worked_vaults, worked_walls

BAND_ROWS = 7
SINK = 0.7          # the wall's foot below the floor
RIM = 2.2           # the rim's width out from the wall's top: what the map camera sees from above
GRID = fields.GRID
HEIGHT = {"passage": 3.5, "chamber": 4.3, "high": 5.6}
UNDER_ROOM = 4.3    # the highest a ceiling stands under a room of the storey above
HIGH = ("high ", "great ", "vast ", "huge ")
MASSIF_GROW = fields.MASSIF_GROW
CAP_OVER = 0.25
LOW_ROWS = 7           # wall rows up to the rock's top
HIGH_STEP = 0.9        # units of wall a row above it
FLOOR_OVER = 0.03      # over the room's own floor, which stays under it
FOOT_WIDTH, FOOT_RISE = 2.4, 0.55   # the ground rising to meet a wall
MOUND = 5.0            # how high the ground of a vast place heaps
MOUND_IN = 2.0         # units past a room's side over which the heaps rise
CELL_CLEAR = 8.0       # units a vast place's heart keeps off its rooms
HEART_UP = 3.5
BED_UNDER, BED_INTO = 0.06, 2.5   # the bed of the solid rock: how far under the floor, how far it runs in under the hollow
BED_PAST = 0.25
FIELD_PAST = 2.0        # units a room's field runs past its sides
DOOR_SCAN, DOOR_TOP, DOOR_DEPTH = 10.0, 7.0, 1.1   # a rock door: how far its opening is looked for, its highest top, half its depth
SEED = 7.0              # the shell's noise: the floor and what stands on it read the same one
VEIL_DEPTHS = (7.0, 20.0, 36.0)   # how far inside the wall the mist banks stand
VEIL_STEP = 5.0
VEIL_CLEAR = 5.0        # units they keep off the walkable rooms
VEIL_LEAST = 5          # points; a shorter scrap is no bank
HEART_PAST = 14.0
FOOT_LEAN = 0.7
HEAD_LEAN = 1.9
DOME = 0.14            # how far a tall wall curves in, per unit of height past the plain cave's
SHAFT_PULLED = ("floor", "bed", "ceiling", "dark", "lid")
SHAFT_CUT, SHAFT_KEEP = 0.4, 0.6
SHAFT_LIP = 3.0
SHAFT_LIPS = ("floor", "walls", "walls_high", "rim", "ceiling", "bed")
VOID_NEAR = 3.0      # units from an open shaft over which a wall comes upright and its rim narrows to nothing
OPEN_NEAR = 0.5      # units off a side into a built room a point of the outline counts as on it (fields.openings()): no wall there
CAP_SHORT, CAP_ROUND, CAP_WANDER, CAP_ASIDE = 0.1, 0.6, 2.0, 1.0
END_NEAR = 1.0       # units off a way out's flat end, or off a side into a built room, over which its wall comes upright
OPEN_LEVEL = 2.0     # units off a side into a built room over which the cave's ground comes level with the room's floor
JAMB_STEP = fields.JAMB_STEP
CUT_PAST = 0.3
JAMB_LAP = 0.3       # units a jamb runs on past the rock's edge on the side, behind the wall's cut end, so that no seam shows between them
JAMB_ALONG = 0.5     # units between a jamb's columns
JAMB_OFF = fields.JAMB_OFF
JAMB_OVER = 0.05     # units a jamb rises past the rock's cap
WALL_REACH = 2.0     # units along a side past the rock's edge within which the wall's points by the side carry its jamb on (jamb_runs())
BUILT_CEILING = fields.BUILT_CEILING  # units over a built room's floor a jamb rises to, under the storey above (LEVEL)
LINTEL_LAP = 0.15    # units a jamb's lintel over a way's hollow reaches down past the cave's roof there, so that no seam shows between them
WAY_AT = fields.WAY_AT
ARCH_LOOKS = (JAMB_OFF, OPEN_NEAR, 1.2)
ARCH_LAP = 0.1
ARCH_SWELL, ARCH_FADE = 0.45, 1.0
ROOF_LOOKS = 5
EDGE_IN, EDGE_OUT = 2.5, fields.EDGE_OUT   # units inside and outside the rock's edge over which its top rolls down
SHELF_HEIGHT, SHELF_DEPTH = 1.9, 0.42   # the ledges of a natural wall: units from one to the next, and how far they stand out
FLOOR_GRAIN = 0.2      # how rough the ground is, away from where figures walk
WATER_DEPTH = 1.2      # how far under a room of water's face its bed lies
BANK_IN, BANK_OUT = 1.2, 1.6   # units inside and outside a room of water over which the floor comes up out of it
BANK_WANDER = 2.2      # how far its bank wanders in and out


from bake.shared.grid import LEVEL_HEIGHT as LEVEL  # noqa: E402  (FIX.800: the one home; a storey's step (Grid.LEVEL_HEIGHT))


def under(o, storey):
    """The height over storey `storey`'s base a ceiling may reach under room `o` of a storey above: under its floor."""
    return rooms.over_base(o, storey) - (LEVEL - UNDER_ROOM)


def slabs_of(place, storey):
    """(slabs, lids) over the rock of `storey`: an overhead.Slab for each cell of a built room of a storey above; of a bridge straight over a
    cave's water the part over that water and its mouths is open, and the rest of its cell, which has no floor of its own, is a lid too: the rock's top there."""
    slabs, lids = [], []
    for o in place.rooms.values():
        if o.storey <= storey or o.shell or o in place.voids:
            continue
        cell = (o.west * fields.CELL, o.south * fields.CELL, (o.west + o.width) * fields.CELL, (o.south + o.height) * fields.CELL)
        water = [rooms.overlap(o, r) for r in place.rooms.values() if r.storey == storey and rooms.deck_over_water(o, r)]
        water += [part for strip in (fields.mouths_under(place, o, storey) if water else ()) for part in overhead.without(strip, water)]
        rest = [overhead.Slab(*part, under(o, storey)) for part in overhead.without(cell, water)]
        slabs += [overhead.Slab(*part, under(o, storey), True) for part in water] + rest
        lids += rest if water else []
    return slabs, lids


def over_rock(f):
    return f.kept("over_rock", lambda: slabs_of(f.place, f.storey))


def bank_slabs(f):
    """A closed overhead.Slab for each built room of another storey that stands on this one (rooms.seen_from()), from under its floor up."""
    banks = [f.place.rooms[k] for k in f.place.banks]
    return [overhead.Slab(o.west * fields.CELL, o.south * fields.CELL, (o.west + o.width) * fields.CELL, (o.south + o.height) * fields.CELL,
                          under(o, f.storey)) for o in banks]


def dry_banks(f):
    """[((x0, y0, x1, y1), height)] where the mouth of the water under a bridge (rooms.water_past()) opens over a dry cave beside that water: the
    strip from the rock behind the mouth to BANK_LAP past the bridge's side, and the height of the bank's ground there, BANK_UNDER below the
    bridge's underside, at which the open cell (slabs_of()) cuts the rock off."""
    return f.kept("dry_banks", lambda: dry_banks_of(f.place, f.storey))


def dry_banks_of(place, storey):
    out = []
    for deck, step, side, _room in rooms.water_past(place, storey):
        back = fields.MOUTH_IN + fields.RIB_HALF
        for r in place.rooms.values():
            dry = None if r.storey != storey or r.wet else rooms.on_side(r, step, side)
            if dry is not None and rooms.overlap(place.rooms[deck], r) is not None:
                xs = [dry[0] - step[0] * back, dry[0] + step[0] * BANK_LAP, dry[2] - step[0] * back, dry[2] + step[0] * BANK_LAP]
                ys = [dry[1] - step[1] * back, dry[1] + step[1] * BANK_LAP, dry[3] - step[1] * back, dry[3] + step[1] * BANK_LAP]
                out.append(((min(xs), min(ys), max(xs), max(ys)), under(place.rooms[deck], storey) - BANK_UNDER))
    return out


def on_dry_banks(f, px, py, ground):
    """`ground` level at the height of the bank over a dry cave under a bridge (dry_banks()): no water is drawn there, so the water's bed would
    leave a dry trench between the bridge and the water, and ground over the bridge's underside is cut away."""
    for (x0, y0, x1, y1), height in dry_banks(f):
        ground = np.where((px >= x0) & (px <= x1) & (py >= y0) & (py <= y1), height, ground)
    return ground


def open_plane(f, px, py):
    """The height of the rock's top at plan points under the open part of a bridge's cell, its sides included: its ledge beside the water;
    inf elsewhere."""
    top = np.full(np.shape(px), np.inf)
    for slab in over_rock(f)[0]:
        if slab.open:
            top = np.where((px >= slab.x0) & (px <= slab.x1) & (py >= slab.y0) & (py <= slab.y1), np.minimum(top, slab.under), top)
    return top


def along_a_deck(f, side, step):
    """Whether the rock behind `side` (`step` the way into it) is the cell of a bridge over the storey's water, where no rock is."""
    x, y = (side[0] + side[2]) / 2.0 + step[0] * GRID, (side[1] + side[3]) / 2.0 + step[1] * GRID
    slabs, lids = over_rock(f)
    return any((slab.open or slab in lids) and slab.x0 < x < slab.x1 and slab.y0 < y < slab.y1 for slab in slabs)


def under_built(place, r):
    """The highest a ceiling of room `r` may stand under a built room of a storey above it (its kit's floor and walls stay there): under it,
    whatever was told or lost in darkness; None where none stands over it (the Last Bridge Fortress: a tunnel's ceiling two storeys down rose
    through the Granite Chamber 5595, the user, 2026-11-25)."""
    lows = [under(o, r.storey) - r.floor for o in place.rooms.values()
            if o.storey > r.storey and not o.shell and o not in place.voids and not rooms.deck_over_water(o, r)
            and min(o.west + o.width, r.west + r.width) > max(o.west, r.west) and min(o.south + o.height, r.south + r.height) > max(o.south, r.south)]
    return min(lows) if lows else None


def room_height(place, r):
    """Units from a room's floor to its ceiling (own_height()), never into a built room above (under_built())."""
    cap = under_built(place, r)
    own = own_height(place, r)
    return own if cap is None else min(own, cap)


def own_height(place, r):
    """What a room was told, else by its kind (a room of worked stone: its walls to the roof's spring, arched()). The shell's storey above is not drawn from below, so a told ceiling may rise past it."""
    return arched(place, r)[0] if worked.is_worked(r) else flat_height(place, r)


def arched(place, r):
    """(how high the walls of a room of worked stone stand, how high its roof's crown) over its floor (worked_vaults.sprung()): what it was told is its
    crown, under a room of the storey above and any built room over it."""
    kind = worked_vaults.kind(r)
    told = flat_height(place, r) if r.ceiling > 0 or r.unseen else None
    high = r.name.lower().startswith(HIGH) or (r.big and r.folk)
    if told is None and (high or r.ceiling < 0 or r.size.height != 1.0):
        told = flat_height(place, r) + (0.0 if high else worked_vaults.VAULTS[kind][1] - HEIGHT[kind])
    lids = [cap for cap in (under_built(place, r), None if told is not None and r.ceiling > 0 else under_storey(place, r)) if cap is not None]
    return worked_vaults.sprung(kind, told, min(lids, default=np.inf))


def under_storey(place, r):
    """The highest an untold ceiling of room `r` may stand under the rooms of the storey above it; None where none lies over it."""
    lows = [under(o, r.storey) - r.floor for o in place.rooms.values()
            if o.storey == r.storey + 1 and not rooms.deck_over_water(o, r) and min(o.west + o.width, r.west + r.width) > max(o.west, r.west)
            and min(o.south + o.height, r.south + r.height) > max(o.south, r.south)]
    return min(lows) if lows else None


def flat_height(place, r):
    if r.unseen:
        return dark_over(r)
    if r.ceiling > 0:
        return r.ceiling
    tall = HEIGHT["high"] if r.name.lower().startswith(HIGH) or (r.big and r.folk) else HEIGHT["chamber" if r.chamber else "passage"]
    tall = (HEIGHT["chamber"] if r.roofed else tall * r.size.height) - min(r.ceiling, 0.0)
    for o in place.rooms.values():
        if o.storey == r.storey + 1 and not rooms.deck_over_water(o, r) and min(o.west + o.width, r.west + r.width) > max(o.west, r.west) \
                and min(o.south + o.height, r.south + r.height) > max(o.south, r.south):
            return min(tall, under(o, r.storey) - r.floor)
    return tall


def brow_cuts(f):
    """The storey's cuts (brows.cuts()). A patch has the tiles' own, those that stand on its grid; but at a room of worked stone a patch that opens a
    level way, be a way up or down in it or not, has its own, as a framed way there has a brow."""
    over = (lambda i, x, y: float(worked_roofs(f).height(i, np.array([x]), np.array([y]))[0])) if f.worked else None

    def own():
        return brows.cuts(f, [room_height(f.place, r) for r in f.members], over)

    def at_worked(cut):
        return any(i >= 0 and worked.is_worked(f.members[i]) for i in (cut.room, cut.other))

    def make():
        if getattr(f, "tiles", None) is None:
            return own()
        theirs = [cut for cut in brow_cuts(f.tiles) if brows.on_grid(f, cut)]
        if not (f.worked and f.cuts):
            return theirs
        return [cut for cut in theirs if not at_worked(cut)] + [cut for cut in own() if at_worked(cut)]

    return f.kept("brows", make)


def give_brow_cuts(f, cuts):
    f.kept("brows", lambda: cuts)


def unparted(f, px, py):
    """(floor, ceiling) at plan points as the rooms alone have them, no brow parting two ceilings: what the ground, the walls' foot and a
    passage's roof keep to."""
    fl, ce = ramped(f, px, py, *graded(f, px, py, *blended(f, px, py)))
    return fl, crowned(f, px, py, fl, lofted(f, px, py, vaulted(f, px, py, ce)))


def heights(f, px, py, way=None):
    """(floor, ceiling) at plan points: the rooms' own, blended so no step stands at a seam, no steeper than the walk between two linked
    rooms (graded()), ramped over the side passages (ramped()). At a mouth with a brow (brow_cuts()) the ceiling steps from the room's to
    the passage's: `way`, the cut in whose passage each point lies (-1: none; brows.before(): on its brow), else read off the plan
    (brows.passage_at()). The passage's roof is never over the room's at its brow (under_brows())."""
    if way is None:
        way = brows.passage_at(brow_cuts(f), px, py)
    fl, ce = roofed(f, px, py, way)
    return fl, under_brows(f, px, py, way, ce)


def roofed(f, px, py, way):
    """heights() with each point under its own roof, no passage held under the room it is cut into."""
    fl, ce = blended(f, px, py, way)
    fl, ce = graded(f, px, py, fl, ce)
    fl, ce = ramped(f, px, py, fl, ce)
    return fl, rounded(f, px, py, fl, crowned(f, px, py, fl, lofted(f, px, py, vaulted(f, px, py, ce)), way), way)


def under_brows(f, px, py, way, ce):
    """The ceiling with each passage's roof, as far as its crossing, brought under the roof of the room whose brow stands over it: a brow
    goes up from its passage's roof, and one taller there, climbing from a framed opening to the high room across, turned its wall over."""
    found = [] if way is None else brow_cuts(f)
    for k, cut in enumerate(found):
        mine = (way == k) & ((cut.other < 0) | (cut.seen(px, py)[0] >= 0.0))
        if mine.any():
            ce = np.array(ce, float)
            front = np.full(int(mine.sum()), brows.before(k))
            ce[mine] = np.minimum(ce[mine], roofed(f, px[mine], py[mine], front)[1])
    return ce


def vaulted(f, px, py, ce):
    """The ceiling swelling from the hall's own at its walls to the top of its vault (space.Dome)."""
    for dome in f.place.domes:
        if dome.storey == f.storey:
            ce = ce + (dome.top - ce) * dome.over(px, py)
    return ce


def deck_lofts(f):
    """[((x0, y0, x1, y1), height)] the cave's roof stands at least so high over the water under each bridge, and DECK_PAST round it, so that
    the bridge's open cell (slabs_of()) takes all of it away however low the water's own roof is."""
    return f.kept("deck_lofts", lambda: [((slab.x0 - DECK_PAST, slab.y0 - DECK_PAST, slab.x1 + DECK_PAST, slab.y1 + DECK_PAST), slab.under)
                                         for slab in over_rock(f)[0] if slab.open])


def mouth_lofts(f):
    """[((x0, y0, x1, y1), height)] the same over the mouths of that water, up to the edge of the bridge's ceiling (fields.water_mouths())."""
    out = []
    for step, _side, (x0, y0, x1, y1), height in f.water_mouths:
        in_x, in_y = -step[0] * fields.RIB_HALF, -step[1] * fields.RIB_HALF
        out.append(((min(x0, x0 + in_x), min(y0, y0 + in_y), max(x1, x1 + in_x), max(y1, y1 + in_y)), height - LINTEL_LAP))
    return out


def lofted(f, px, py, ce):
    """The ceiling raised over the ways into built rooms and over the water under a bridge (fields.lofts(), deck_lofts(), mouth_lofts()); the patch of level ways alone eases into the tiles' own at
    its edges."""
    own = under_lofts(f, px, py, ce)
    if not getattr(f, "level_only", False):
        return own
    theirs = under_lofts(f.tiles, px, py, ce)
    return theirs + f.cut_share(px, py, own - theirs)


def under_lofts(f, px, py, ce):
    lofts = getattr(f, "lofts", []) + deck_lofts(f) + mouth_lofts(f)
    limit = roof_limit(f, px, py) if lofts else None
    for (x0, y0, x1, y1), least in lofts:
        past = np.maximum(fields.outline_rect(px, py, x0, y0, x1, y1), 0.0)
        ce = np.maximum(ce, np.minimum(least + LINTEL_LAP, limit) - past * LOFT_SLOPE)
    return ce


CROWN_ROUND = 0.25
LOFT_SLOPE = 1.0
DECK_PAST = 2.0 * GRID
BANK_LAP, BANK_UNDER = 0.3, 0.05
TUNNEL_SPRING, TUNNEL_CURVE = 0.4, 0.6


def round_arch(out):
    """How far a round arch has come down (0 to 1) at the share `out` (0 to 1) of the way from its middle to its side, or in from its wall at
    the share `out` of the way up from its spring."""
    return 1.0 - np.sqrt(1.0 - out * out)


def crowned(f, px, py, fl, ce, way=None):
    """The ceiling brought down to the crown of each framed opening (fields.crowns()), rising away from it at CROWN_SLOPE; at a brow
    (brow_cuts()) the room in front of it (outside its passage, `way`) keeps its own ceiling. Without `way` no brow is read (unparted())."""
    found, ce = [] if way is None else brow_cuts(f), np.array(ce, float)
    dressed = getattr(f, "dressed_heads", {})
    room = brows.roofed_by(found, way, fields.in_blocks(lambda x, y: own_cell(f, x, y), px, py)) if any(cut.crown for cut in found) else None
    for (x0, y0, x1, y1), height in getattr(f, "crowns", []):
        past = np.maximum(fields.outline_rect(px, py, x0, y0, x1, y1), 0.0)
        wide = max(x1 - x0, y1 - y0) / 2.0
        off = np.abs(px - (x0 + x1) / 2.0) if x1 - x0 > y1 - y0 else np.abs(py - (y0 + y1) / 2.0)
        round_ = min(wide * CROWN_ROUND, height - fields.CROWN_LEAST * 0.85) * round_arch(np.minimum(off / wide, 1.0))
        if (x0, y0, x1, y1) in dressed:
            head, middle, half = dressed[x0, y0, x1, y1]
            round_ = worked_doors.dropped(head, half, (px if x1 - x0 > y1 - y0 else py) - middle)
        for k, cut in enumerate(found):
            if cut.crown == ((x0, y0, x1, y1), height):
                if (x0, y0, x1, y1) in dressed:
                    past = np.where(way == k, 0.0, past)
                past = np.where((way < 0) & (room == cut.room), np.inf, past)
        ce = np.minimum(ce, fl + height - round_ + past * fields.CROWN_SLOPE)
    return ce


def rounded(f, px, py, fl, ce, way):
    """The ceiling round between the walls of each framed passage behind a brow (`way`) as far as its crossing, not in the room past it,
    springing no lower than its walls do at an opening without one (arch_push()); the walls stand no nearer than the opening is wide, so rock across the way's end does not press it down. A bare neck's is the lower room's own, over its whole width."""
    ce = np.array(ce, float)
    for k, cut in enumerate(brow_cuts(f)):
        mine = (way == k) & ((cut.other < 0) | (cut.seen(px, py)[0] >= 0.0))
        if cut.crown is None or cut.crown[0] in getattr(f, "dressed_heads", {}) or not mine.any():
            continue
        _d, along = cut.seen(px[mine], py[mine])
        walls = np.abs(along) - np.minimum(f.distance(px[mine], py[mine], False), 0.0)
        off = np.minimum(np.abs(along) / np.maximum(walls, np.where(along < 0.0, -cut.lo, cut.hi)), 1.0)
        tall = ce[mine] - fl[mine]
        up = np.maximum(1.0 - (1.0 - off) / ARCH_SHARE, 0.0)
        spring = np.minimum(tall * ARCH_SPRING, walls * 1.4)
        ce[mine] -= np.clip(tall - fields.CROWN_LEAST * 0.85, 0.0, spring) * round_arch(up)
    return ce


def blended(f, px, py, way=None):
    """(floor, ceiling) at plan points: the rooms' own, each weighed by how near it lies, under any built room of a storey above. A room
    and the one past its brow take no share of each other's ceiling (shut_ceilings()), but the lower one, and with it the passage (`way`), stands
    as high as the blend of all or as its own room is tall, whichever is lower."""
    floors, ceilings = f.kept("heights", lambda: fields.columns([(r.floor, r.floor + room_height(f.place, r)) for r in f.members], 2))

    parted = f.kept("parted", lambda: parted_floors(f))
    follows = f.kept("follows", lambda: worked.followed(f.place, f.members)) if f.worked else None

    def read(x, y):
        w = f.height_weights(x, y)
        if parted is not None:
            w = np.where(parted[own_cell(f, x, y)].T, 0.0, w)
        if follows is not None:
            w = np.where(follows[own_cell(f, x, y)].T, w, 0.0)
        total = fields.running(w)
        return np.stack([fields.running(w * floors) / total, fields.running(w * ceilings) / total])

    fl, ce = fields.in_blocks(read, px, py)
    shut = f.kept("shut", lambda: shut_ceilings(f)) if way is not None else None
    if shut is not None:
        tall = f.kept("tall", lambda: fields.columns([(room_height(f.place, r),) for r in f.members], 1))[0]

        def own_roof(x, y, way):
            cell = brows.roofed_by(brow_cuts(f), way, own_cell(f, x, y))
            w = np.where(shut[cell].T, 0.0, f.height_weights(x, y))
            return np.stack([fields.running(w * tall) / fields.running(w), tall[cell, 0], shut[cell].any(axis=1)])

        over, own, apart = fields.in_blocks(own_roof, *brows.across(brow_cuts(f), px, py, way), way)
        ce = np.where(apart > 0.0, fl + np.maximum(over, np.minimum(ce - fl, own)), ce)
    if f.worked:
        ce = level_roofs(f, px, py, fl, ce, way)
    return fl, np.minimum(ce, roof_limit(f, px, py))


def worked_roofs(f):
    """The roofs of the storey's rooms of worked stone (worked_vaults.Roofs)."""
    return f.kept("worked_roofs", lambda: worked_walls.roofs(f, [room_height(f.place, r) for r in f.members],
                                                             [arched(f.place, r)[1] if worked.is_worked(r) else 0.0 for r in f.members]))


def level_roofs(f, px, py, fl, ce, way):
    """The ceiling `ce` with that of each room of worked stone (worked.py) at the height of its own vault over the floor (worked_vaults.py), easing to
    its neighbours' through the wall between them; in a passage under a brow (`way`) the vault is the lower room's."""
    keeps = f.kept("worked_rows", lambda: np.flatnonzero([worked.is_worked(r) for r in f.members]))
    found = brow_cuts(f) if way is not None else []

    def read(x, y, fl, ce, way):
        cx, cy, hx, hy = fields.columns([(*r.centre, *r.half) for r in f.worked], 4)
        nearest = keeps[np.argmin(np.maximum(np.abs(x - cx) - hx, np.abs(y - cy) - hy), axis=0)]
        room = brows.roofed_by(found, way, nearest) if found else nearest
        share = np.where(np.isin(room, keeps), worked.straight(worked.past(f.shapes.worked, x, y) / 2.0), 0.0)
        return ce + (fl + worked_roofs(f).heights(room, x, y) - ce) * share

    return fields.in_blocks(read, px, py, fl, ce, np.full(np.shape(px), -1) if way is None else way)


def shut_ceilings(f):
    """Whose ceilings each of the storey's rooms at a brow takes no share of (a row a room, a column the other): the room's across the brow
    (brow_cuts()) and those past a rib whose floors stand apart (parted_floors()); None where no brow is."""
    tall = [room_height(f.place, r) for r in f.members]
    pairs = [(cut.room, cut.other) for cut in brow_cuts(f) if cut.other >= 0 and tall[cut.other] < tall[cut.room]]
    if not pairs:
        return None
    parted = parted_floors(f)
    out = np.zeros((len(f.members), len(f.members)), bool)
    for a, b in pairs:
        out[a, b] = out[b, a] = True
        if parted is not None:
            out[[a, b]] |= parted[[a, b]]
    return out


PARTED = 1.0


def parted_floors(f):
    """Which two of the storey's rooms a rib of rock parts whose floors stand more than PARTED apart (a row and a column a room): the ground
    of one never rises or falls to the other's through the rock; None where there are none."""
    at = {r.id: i for i, r in enumerate(f.members)}
    out = np.zeros((len(at), len(at)), bool)
    for a, b, _side in f.ribs:
        if a in at and b in at and abs(f.members[at[a]].floor - f.members[at[b]].floor) > PARTED:
            out[at[a], at[b]] = out[at[b], at[a]] = True
    return out if out.any() else None


def own_cell(f, x, y):
    """The index of the storey's room whose rectangle each plan point lies in, or lies nearest to."""
    cx, cy, hx, hy = fields.columns([(*r.centre, *r.half) for r in f.members], 4)
    return np.argmin(np.maximum(np.abs(x - cx) - hx, np.abs(y - cy) - hy), axis=0)


def built_over(f):
    """(centre x, centre y, half width, half depth, the height under it) of each built room of a storey above, a column each: a room's
    rectangle with the half unit past it that its floor covers. A bridge over water covers the dry part of its cell alone."""
    slabs, lids = over_rock(f)
    rows = [((slab.x0 + slab.x1) / 2, (slab.y0 + slab.y1) / 2, (slab.x1 - slab.x0) / 2 + past, (slab.y1 - slab.y0) / 2 + past, slab.under)
            for slab in slabs if not slab.open for past in (0.0 if slab in lids else 0.5,)]
    return np.asarray(rows, float).reshape(-1, 5).T


def roof_limit(f, px, py):
    px, py = np.asarray(px, float), np.asarray(py, float)
    top = np.full(px.shape, np.inf)
    if px.size:
        cx, cy, hx, hy, _low = table = f.kept("built_over", lambda: built_over(f))
        met = (np.abs(np.clip(cx, px.min(), px.max()) - cx) < hx) & (np.abs(np.clip(cy, py.min(), py.max()) - cy) < hy)
        for x, y, half_x, half_y, low in table[:, met].T:
            top[(np.abs(px - x) < half_x) & (np.abs(py - y) < half_y) & (top > low)] = low
        top[np.isfinite(open_plane(f, px, py))] = np.inf
    mouth = mouth_limit(f, px, py)
    top = np.minimum(np.minimum(top, mouth), np.where(np.isfinite(mouth), np.inf, under_passed(f, px, py)))
    for box in isles.boxes(f):
        top = np.where(past_box(box, px, py) <= 0.0, np.inf, top)
    return top


def mouth_limit(f, px, py):
    """The highest the roof stands over the mouth of the water under a bridge (fields.water_mouths()): the edge of the bridge's own ceiling at
    its side, so that no gap shows over that ceiling from across the water, and higher the farther from it; inf elsewhere."""
    top = np.full(np.shape(px), np.inf)
    for step, (x0, y0, x1, y1), box, height in f.water_mouths:
        out = (px - x0) * step[0] + (py - y0) * step[1]
        deep = max((c - a) * s for a, s, ends in ((x0, step[0], box[::2]), (y0, step[1], box[1::2])) for c in ends if s)
        along, low, high = (py, y0, y1) if step[0] else (px, x0, x1)
        near = (out >= -fields.MOUTH_IN - fields.RIB_HALF) & (out <= deep) & (along >= low) & (along <= high)
        top = np.where(near, np.minimum(top, height + np.maximum(out, 0.0) * LOFT_SLOPE), top)
    return top


def passed_reach(f, px, py, built, level, passing, lower):
    """Where the rock round a built room belongs to a cave passing under it (`lower`) or over it: the room's footprint and one cell of the
    grid past it, so that no face spanning a cell hangs into the room, nearer such a cave than one level with the room."""
    rooms_past = [c for c in passing if (c.floor < built.floor) == lower]
    (cx, cy), (hx, hy) = built.centre, built.half
    near = (np.abs(px - cx) < hx + GRID) & (np.abs(py - cy) < hy + GRID)
    if not rooms_past or not near.any():
        return np.zeros(np.shape(px), bool)
    past = fields.rooms_rect(px, py, rooms_past)
    return near & (past <= fields.rooms_rect(px, py, level))


def under_passed(f, px, py):
    """The highest the rock stands over a cave passing under a built room of its own storey: under its floor, where it keeps no rock."""
    top = np.full(np.shape(px), np.inf)
    for built, level, passing in f.passed:
        top = np.where(passed_reach(f, px, py, built, level, passing, True), np.minimum(top, under(built, f.storey)), top)
    return top


def over_passed(f, px, py):
    """The lowest the rock of a cave passing over a built room of its own storey comes: the room's ceiling."""
    foot = np.full(np.shape(px), -np.inf)
    for built, level, passing in f.passed:
        reach = passed_reach(f, px, py, built, level, passing, False)
        foot = np.where(reach, np.maximum(foot, built.floor + fields.BUILT_CEILING), foot)
    return foot


WALK_APART = 0.5
WALK_GRADE = WALK_STEP / WALK_APART
GRADE_SAMPLE = 0.25


def path_points(path, apart=GRADE_SAMPLE):
    """Points along a walking line, about `apart` apart, both ends included."""
    pts = [np.asarray([path[0]], float)]
    for (x0, y0), (x1, y1) in itertools.pairwise(path):
        n = max(2, int(np.hypot(x1 - x0, y1 - y0) / apart) + 1)
        t = np.linspace(0.0, 1.0, n)[1:]
        pts.append(np.stack([x0 + (x1 - x0) * t, y0 + (y1 - y0) * t], 1))
    return np.concatenate(pts)


def grades(f):
    """The ramps of the storey's linked rooms whose blended floor along their walking line is steeper than the walk (WALK_GRADE): each
    (room, foot, head) two lines, from the lower room's floor to the shared side's mouth and on to the upper room's, each as long as the
    rise at the walk's grade needs. Pairs that walk within the grade have none."""
    if getattr(f, "grade_ramps", None) is not None:
        return f.grade_ramps
    ids = {r.id for r in f.members}
    f.grade_ramps = []
    for a, b, _way, path in getattr(f.place, "links", []):
        if a not in ids or b not in ids or len(path) != 3:
            continue
        ra, rb = f.place.rooms[a], f.place.rooms[b]
        pts = path_points(path)
        fl, _ce = blended(f, pts[:, 0], pts[:, 1])
        run = np.hypot(*np.diff(pts, axis=0).T)
        if (np.abs(np.diff(fl)) <= WALK_GRADE * run + 1e-9).all():
            continue
        half = abs(rb.floor - ra.floor) / WALK_GRADE / 2.0
        mouth = np.asarray(path[1], float)
        middle = (ra.floor + rb.floor) / 2.0
        for room, centre in ((ra, path[0]), (rb, path[2])):
            toward = np.asarray(centre, float) - mouth
            end = mouth + toward * min(1.0, half / max(np.hypot(*toward), 1e-9))
            f.grade_ramps.append((room, (end[0], end[1], room.floor), (mouth[0], mouth[1], middle)))
    return f.grade_ramps


def graded(f, px, py, fl, ce):
    """(floor, ceiling) with grades()' ramps laid over the blend like ramped()'s passages, the nearest ramp's line taking each point; the
    roof keeps the height it had over it."""
    ramps = grades(f)
    if not ramps:
        return fl, ce
    best_off, best_ramp, best_reach = np.full(px.shape, np.inf), np.zeros(px.shape), np.zeros(px.shape)
    for r, foot, head in ramps:
        ramp, off = fields.passage_ramp(px, py, foot, head)
        take = off < best_off
        best_off = np.where(take, off, best_off)
        best_ramp = np.where(take, ramp, best_ramp)
        best_reach = np.where(take, f.way_radius(r) + fields.PASSAGE_PAST, best_reach)
    t = np.clip((best_off - best_reach) / PASSAGE_FADE, 0.0, 1.0)
    share = 1.0 - t * t * (3.0 - 2.0 * t)
    tall = ce - fl
    fl = fl + (best_ramp - fl) * share
    return fl, fl + tall


PASSAGE_FADE = 2.0     # units past a side passage's hollow over which its ramp eases out to the storey's own floor and roof


MODEL_BED = 0.25
TREAD_RISE = 0.32
STEP_OFF = 0.5


def floor_passages(f):
    yield from getattr(f, "passages", ())
    yield from getattr(f, "hidden_landings", ())


def passage_ground(f, px, py, foot, head, span):
    ramp, off = fields.passage_ramp(px, py, foot, head, span)
    if (foot, head) not in f.stepped:
        return ramp, off
    low, high = sorted((foot, head), key=lambda end: end[2])
    dx, dy = high[0] - low[0], high[1] - low[1]
    run = max(np.hypot(dx, dy), 1e-9)
    past = ((px - high[0]) * dx + (py - high[1]) * dy) / run
    bed = MODEL_BED * np.clip(-past / run, 0.0, 1.0)
    drop = bed + TREAD_RISE * (1.0 - np.clip(past / STEP_OFF, 0.0, 1.0))
    return np.maximum(ramp - drop, low[2]), off


def ramped(f, px, py, fl, ce):
    """(floor, ceiling) with the storey's side passages (FIX.795 step 3, field.passage_ramp()): over each passage's hollow the ground is its
    ramp, from the lower room's floor at its foot to the upper room's at its head, and the roof keeps the height it had over it; both ease
    back over PASSAGE_FADE past the hollow. The piece the game lays on the passage's line stands on that ground."""
    for r, foot, head, span in floor_passages(f):
        ramp, off = passage_ground(f, px, py, foot, head, span)
        reach = f.way_radius(r) + fields.PASSAGE_PAST
        t = np.clip((off - reach) / PASSAGE_FADE, 0.0, 1.0)
        share = 1.0 - t * t * (3.0 - 2.0 * t)
        plane = getattr(f, "passage_planes", {}).get((foot, head))
        if plane:
            share = np.where(fields.past_plane(plane, px, py), 0.0, share)
        tall = ce - fl
        fl = fl + (ramp - fl) * share
        ce = ce + (fl + tall - ce) * share
    return fl, ce


def massif(f, px, py):
    """The rock the cave is cut in (negative inside): every room of the storey a little grown, its edge wandering with the land's. Along a side
    into a built room (and behind a ruined kit's gaps) it stands whole to the side, its top unrolled, since the room looks at it (jambs())."""
    if f.trunk:
        return f(px, py) - trunk_hollow.WALL
    grown = f.kept("massif", lambda: fields.rects([(*r.centre, r.half[0] + MASSIF_GROW, r.half[1] + MASSIF_GROW, 3.0) for r in f.members]))
    m = fields.in_blocks(lambda x, y: fields.melted(np.full(x.shape, 1e9), fields.rect_rows(grown, x, y), [3.0] * len(f.members)), *f.bent(px, py))
    m = fields.melted_near(m, [fields.outline_rect(px, py, *box) - MASSIF_GROW for box in [*chasms.cells(f), *isles.boxes(f)]], 3.0)
    for (dx, dy), (x0, y0, x1, y1), _built, _ways in fields.closing_rows(f.place, f.storey):
        far = EDGE_IN + EDGE_OUT
        sx0, sx1 = sorted((x0, x1 + dx * far))
        sy0, sy1 = sorted((y0, y1 + dy * far))
        m = np.minimum(m, fields.outline_rect(px, py, sx0, sy0, sx1, sy1) - EDGE_IN)
    return m


def in_built(f, px, py):
    """Whether plan points lie inside a built room of the storey (its builder's kit walls and floor stay there): the shell lays no rock over one,
    no cap, rim or bed (5591 Storage Room in the Last Bridge Fortress: the cap and the rim of the tunnels beside it ran across its floor as
    room-high slabs, the user, 2026-11-25)."""
    return fields.in_blocks(f.shut, px, py) < 0.0


def off_built(f, part):
    """(points, triangles) of a mesh part without its triangles whose middle lies inside a built room of the storey (in_built())."""
    v, tri = part
    if not len(tri) or not f.built:
        return part
    mid = v[tri].mean(axis=1)                    # a point is (x, height, -y)
    return v, tri[~in_built(f, mid[:, 0], -mid[:, 2])]


def grid_mesh(X, Y, H, keep, flip, only=None):
    """A height grid's kept cells (of those in `only`, where given) as (points, triangles); `flip` winds them to face up, else down."""
    index = -np.ones(X.shape, int)
    cells = keep[:-1, :-1] & keep[1:, :-1] & keep[:-1, 1:] & keep[1:, 1:]
    if only is not None:
        cells = cells & only
    used = np.zeros(X.shape, bool)
    used[:-1, :-1] |= cells
    used[1:, :-1] |= cells
    used[:-1, 1:] |= cells
    used[1:, 1:] |= cells
    index[used] = np.arange(int(used.sum()))
    v = np.stack([X[used], H[used], -Y[used]], axis=1)
    j, i = np.nonzero(cells)
    a, b, c, d = index[j, i], index[j, i + 1], index[j + 1, i], index[j + 1, i + 1]
    tri = np.stack([a, c, b, b, c, d] if flip else [a, b, c, b, d, c], axis=1).reshape(-1, 3)
    return v, tri


def normals(v, tri):
    n = np.zeros(v.shape)
    face = np.cross(v[tri[:, 1]] - v[tri[:, 0]], v[tri[:, 2]] - v[tri[:, 0]])
    for k in range(3):
        np.add.at(n, tri[:, k], -face)      # Godot's front faces wind clockwise
    return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)


def floor_field(f, X, Y, CF, seed):
    """The cave's ground. Flat on the walking lines, where figures stand and under every way up or down (stands_flat()), so nobody walks
    on a bump and a way reaches its storey; away from them it rolls, rises to
    meet the wall, and past the rooms of a vast place it heaps into mounds, lower ones under a lower roof. Never under the walked level. Level, at its own room's floor, at a side a way
    crosses into a room it does not draw (OPEN_LEVEL), whose ground meets it there (MapElevation.holds_level()), and at a way out's flat end."""
    base, roof = heights(f, X, Y)
    heap = np.minimum(MOUND, roof - base)
    share, own = way_floors(f, X, Y)
    base = base + share * (own - base)      # a way stands at its own room's floor, not at the blend of its neighbours' (FIX.931, 60833)
    free = f.clearance(X, Y)
    cut = getattr(f, "cut_lines", [])
    if cut:            # a hidden way's patch: its way walked flat, as the tiles' ways are (it is no walking line to the wander, fields.StoreyField)
        t = np.clip((f.near_lines(X, Y, cut) - fields.CLEAR_FROM) / (fields.CLEAR_TO - fields.CLEAR_FROM), 0.0, 1.0)
        free = np.minimum(free, t * t * (3 - 2 * t))
    lines = getattr(f, "openings", []) + getattr(f, "way_ends", []) + [fields.mouth_line(r, d) for r, d, _o in getattr(f, "mouths", [])]
    level = stands_flat(f, X, Y)
    if lines:
        level = level * np.clip(f.near_lines(X, Y, lines) / OPEN_LEVEL, 0.0, 1.0)
    for box in isles.boxes(f):
        level = level * np.clip((past_box(box, X, Y) - HALL_FOOT) / WAY_LEVEL, 0.0, 1.0)
    free = free * level
    soft = f.blended(X, Y, "soft")
    roll = (value_noise(X / 3.7 + seed, Y / 3.7) * 0.34 + value_noise(X / 11.0, Y / 11.0 + seed) * 0.5
            + value_noise(X / 1.7 - seed, Y / 1.7 + 3.3) * FLOOR_GRAIN) * soft
    foot = np.clip(1.0 - np.maximum(-CF, 0.0) / FOOT_WIDTH, 0.0, 1.0) ** 2 * (FOOT_RISE * soft + 0.08)
    if f.worked:
        foot = foot * (1.0 - worked.eased(f.worked_off(X, Y)))
    out = np.ones(X.shape)     # the mounds rise over MOUND_IN past the rooms' sides: cut off at a side they stood up as a cliff (FIX.796)
    for r in f.members:
        (cx, cy), (hx, hy) = r.centre, r.half
        out = np.minimum(out, np.clip(np.maximum(np.abs(X - cx) - hx, np.abs(Y - cy) - hy) / MOUND_IN, 0.0, 1.0))
    mounds = np.maximum(value_noise(X / 17.0 + 2.1, Y / 17.0 + seed) - 0.42, 0.0) * heap * out
    tunnel, across, bowl = tunnel_section(f, X, Y, CF)
    ground = base + FLOOR_OVER + free * (1.0 - tunnel) * (roll + foot + mounds + aprons.height(f, X, Y)) \
        + level * tunnel * bowl * (1.0 - across) ** 2
    return pits.sunk(f, X, Y, on_dry_banks(f, X, Y, out_of_water(f, X, Y, water_bed(f, X, Y, ground))), FLOOR_OVER)


def out_of_water(f, X, Y, ground):
    """`ground` with each side passage's ramp (FIX.795 step 3) kept over a room of water's bed (water_bed()) where the ramp has risen out of
    the water: the piece climbs out of the pool on the ramp, never over the bed's slump past the bank."""
    for r, foot, head, span in getattr(f, "passages", []):
        ramp, off = passage_ground(f, X, Y, foot, head, span)
        dry = (off <= f.way_radius(r)) & (ramp > min(foot[2], head[2]) + 0.05)
        plane = getattr(f, "passage_planes", {}).get((foot, head))
        if plane:
            dry &= ~fields.past_plane(plane, X, Y)
        ground = np.where(dry, np.maximum(ground, ramp + FLOOR_OVER), ground)
    return ground


# FIX.725: a way up stands on the room's floor and reaches the storey above from it (tests/stairs_smoke.gd). Against a wall, where it
# stands, the cave's ground rose to meet the wall (FOOT_RISE) and rolled: the game set the way on that ground (RoomWaysBuilder
# way_floor()) and its top stood 0.4 to 0.7 over its storey (105740, 105370, 100835). The ground lies level over every way's footprint,
# up and down, and comes up again over WAY_LEVEL round it.
WAY_LEVEL = 1.5
# A way is stepped onto from beside its footprint: a stair's foot lands just past it (the game lays the flight's foot on the drawn
# ground, GroundWayBuilder.laid_stair()); 109529's rock-cut steps stood 0.67 over their floor (ways_ends_smoke STAIRS). The ground stays
# level WAY_APRON round the footprint before it starts to rise.
WAY_APRON = 1.2
HALL_FOOT = 3.0


def way_boxes(f):
    """[(the way's room, (x0, y0, x1, y1))]: the footprint of every way up or down of the storey, hidden ones too (Place.way_spots: ways.piece_box(), ways.hole_box())."""
    from bake.cave_shell import ways
    out = []
    for (k, direction), anchor in getattr(f.place, "way_spots", {}).items():     # a hidden way too: found, the game draws it there
        room = f.place.rooms[k]
        if room.storey != f.storey:
            continue
        out.append((room, ways.hole_box(anchor, room) if direction == "down" else ways.piece_box("up", anchor, room)))
    return out


def past_box(box, X, Y):
    """How far plan points lie past the box (0 inside it)."""
    x0, y0, x1, y1 = box
    return np.hypot(np.maximum(np.maximum(x0 - X, X - x1), 0.0), np.maximum(np.maximum(y0 - Y, Y - y1), 0.0))


def floor_model_boxes(f):
    return [(f.place.rooms[k], box) for k, box in getattr(f.place, "floor_models", []) if f.place.rooms[k].storey == f.storey]


def level_boxes(f):
    return way_boxes(f) + floor_model_boxes(f)


def way_floors(f, X, Y):
    share, own = np.zeros(X.shape), np.zeros(X.shape)
    for room, box in level_boxes(f):
        s = 1.0 - np.clip((past_box(box, X, Y) - WAY_APRON) / WAY_LEVEL, 0.0, 1.0)
        take = s > share
        own = np.where(take, room.floor, own)
        share = np.maximum(share, s)
    return share, own


def stands_flat(f, X, Y):
    from bake.cave_shell import ways
    out = np.ones(X.shape)
    for _room, box in level_boxes(f):
        out = np.minimum(out, np.clip((past_box(box, X, Y) - WAY_APRON) / WAY_LEVEL, 0.0, 1.0))
    for ax, ay in ways.arrow_points(f.place, f.storey):
        out = np.minimum(out, np.clip((np.hypot(X - ax, Y - ay) - ways.ARROW_HALF) / WAY_LEVEL, 0.0, 1.0))
    for r, foot, head, span in floor_passages(f):
        _ramp, off = fields.passage_ramp(X, Y, foot, head, span)
        out = np.minimum(out, np.clip((off - f.way_radius(r)) / WAY_LEVEL, 0.0, 1.0))
    for x0, y0, x1, y1 in thresholds(f):
        past = np.hypot(np.maximum(np.maximum(x0 - X, X - x1), 0.0), np.maximum(np.maximum(y0 - Y, Y - y1), 0.0))
        out = np.minimum(out, np.clip(past / WAY_LEVEL, 0.0, 1.0))
    return out


# FIX.764 (ceilings_smoke): a door's leaf stands on the ground at its threshold. A hidden way is no walking line (field.py
# secret_lines), so the ground rose to the wall's foot there, 1.4 to 2.3 over the room's floor (34286 west, 34302 south, 750 east:
# their rock doors, CaveRubble, stood on that hump). Every door of a shell room, hidden or not, has its threshold level: DOOR_HALF along
# the side either way, from DOOR_OUT past its side in to where the hollow opens (the field's edge on the line in from the side's
# middle; about 4 units in a one-cell room) and DOOR_IN past it, where the leaf stands.
DOOR_HALF, DOOR_IN, DOOR_OUT = 1.6, 1.5, 0.6


def thresholds(f):
    """[(x0, y0, x1, y1)] in plan units: the thresholds of the doors of the storey's shell rooms, of the cave's own rock (Place.doors) and
    hidden (Place.secrets), where each crosses its side (rooms.side_point()), worked out once a field."""
    return f.kept("thresholds", lambda: door_thresholds(f))


def door_thresholds(f):
    from bake.cave_shell.rooms import STEP, side_point
    sides = {tuple(k.split(":", 1)) for k in getattr(f.place, "doors", {})}
    sides |= {(room, word) for room, _step, word, _other in getattr(f.place, "secrets", [])}
    out = []
    for room_id, word in sorted(sides):
        room = f.place.rooms.get(room_id)
        if room is None or room.storey != f.storey or word not in STEP:
            continue
        hx, hy = room.half
        dx, dy = STEP[word]
        sx, sy = side_point(room, (dx, dy))
        reach = hx if dx else hy
        t = np.linspace(0.0, reach, int(reach / 0.25) + 1)
        inside = f(sx - dx * t, sy - dy * t) < 0.0
        opens = float(t[np.argmax(inside)]) if inside.any() else reach * 0.5
        if dx:
            xs = sorted((sx - dx * (opens + DOOR_IN), sx + dx * DOOR_OUT))
            out.append((xs[0], sy - DOOR_HALF, xs[1], sy + DOOR_HALF))
        else:
            ys = sorted((sy - dy * (opens + DOOR_IN), sy + dy * DOOR_OUT))
            out.append((sx - DOOR_HALF, ys[0], sx + DOOR_HALF, ys[1]))
    return out


def water_bed(f, X, Y, ground):
    """Under a room of water the floor goes down into a bed below the water's face, and its bank wanders (the user, 2026-11-24, at 117983: the water's flat
    face cut the cave's floor in a long straight line where the floor ran on, flat, under it)."""
    for r in f.members:
        if not r.wet:
            continue
        (cx, cy), (hx, hy) = r.centre, r.half
        out = np.maximum(np.abs(X - cx) - hx, np.abs(Y - cy) - hy) + (value_noise(X / 2.9 + 5.3, Y / 2.9 - seed_of(f)) - 0.5) * BANK_WANDER
        share = np.clip((out + BANK_IN) / (BANK_IN + BANK_OUT), 0.0, 1.0)
        share = share * share * (3.0 - 2.0 * share)
        bed = r.floor - WATER_DEPTH + (value_noise(X / 4.1, Y / 4.1 + 1.7) - 0.5) * 0.5
        ground = np.minimum(ground, bed + (ground - bed) * share)
    return ground


def seed_of(f):
    return getattr(f, "seed", SEED)


def roof_field(f, X, Y, F, base, seed):
    """The cave's rough ceiling over `base`: it rises away from the walls, as much as the rooms' forms let it (Finish.rise), lumpy by their
    Finish.lump, broken up into fallen-out slabs by their Finish.slab (a collapsed hollow's), or the one crown of a hall that rises (isles.crowned()). What hangs from it reads this same height."""
    soft, rise, lump, slab = f.blends(X, Y, ("soft", "rise", "lump", "slab"))
    away = np.clip(-F, 0, 6)
    roof = base + soft * (away * 0.22 * rise + lump * ((value_noise(X / 5.3 + seed, Y / 5.3) - 0.5) * 1.1
                                                      + (value_noise(X / 2.4, Y / 2.4 + 4.4) - 0.5) * 0.35)) \
        + slab * np.clip(away / SLAB_IN, 0.0, 1.0) * slabs(X, Y, seed)
    roof = isles.crowned(f, X, Y, -F, base, roof)
    rough = np.minimum(roof, roof_limit(f, X, Y))
    return np.maximum(rough, np.minimum(lofted(f, X, Y, rough), base))


def tunnel_section(f, X, Y, F):
    tunnel, half, bowl = f.tunnelled(X, Y)
    across = np.clip(np.divide(-F, half, out=np.zeros(np.shape(F)), where=half > 0), 0.0, 1.0)
    return tunnel, across, bowl


SLAB_SIZE, SLAB_STEPS, SLAB_IN = 2.7, 4, 1.5


def slabs(X, Y, seed):
    """0..1 at plan points: how far the roof's slab there has fallen out, in SLAB_STEPS flat steps over cells about SLAB_SIZE across, so that
    the broken roof stands in blocks with edges between them, not in rounded lumps."""
    turned_x, turned_y = X * 0.83 + Y * 0.56, Y * 0.83 - X * 0.56
    return np.floor(value_noise(np.floor(turned_x / SLAB_SIZE) + seed * 0.37, np.floor(turned_y / SLAB_SIZE) + 2.9) * SLAB_STEPS) / (SLAB_STEPS - 1)


def room_field(f, r):
    """(west, north, depths, floors) of room `r` in its own frame (x east, z south, from its middle), a unit apart, FIELD_PAST past its sides."""
    (cx, cy), (hx, hy) = r.centre, r.half
    lx = np.arange(-hx - FIELD_PAST, hx + FIELD_PAST + 0.5, 1.0)
    lz = np.arange(-hy - FIELD_PAST, hy + FIELD_PAST + 0.5, 1.0)
    LX, LZ = np.meshgrid(lx, lz)
    X, Y = cx + LX, cy - LZ
    F = f(X, Y)
    return float(lx[0]), float(lz[0]), -F, floor_field(f, X, Y, F, SEED) - r.floor


def door_clear(f, a, b):
    """The opening between rooms `a` and `b` a rock door fills: [half its width, its top over the floor, half its depth]."""
    side = rooms.shared_side(a, b)
    mx, my = rooms.crossing_of(a, side)
    return opening_clear(f, mx, my, (0.0, 1.0) if side[0] == side[2] else (1.0, 0.0))


def side_clear(f, r, step):
    """The same for a door on room `r`'s side `step` (dx, dy) with no room of the shell across it. Where the side point is open, the width is the
    framed neck's, RIB_HALF inside the side line; the top stays the side point's (FIX.432)."""
    mx, my = rooms.side_point(r, step)
    along = (abs(step[1]), abs(step[0]))
    clear = opening_clear(f, mx, my, along)
    if float(f(np.array([mx]), np.array([my]))[0]) < 0.0:
        clear[0] = opening_clear(f, mx - step[0] * fields.RIB_HALF, my - step[1] * fields.RIB_HALF, along)[0]
    return clear


def plain_widths(f, place, storey):
    """{(row key, face): width} of the windows with nothing in them (rooms.Place.plain, way_records.plain_windows()) on the shell rooms of
    `storey`: the hollow's width along the side where the way crosses it (rooms.side_point(), opening_clear()), the opening the shell
    cut there, in the way's own shape (way_records.RoomFrame.shape() back); a crossing that is rock is none of the shell's. A way into a
    built room is not one: the built room's own side decides it."""
    planned = {(k, step): (other, at) for k, step, other, _radius, at in fields.level_ways(place, storey)}
    out = {}
    for key, face, k, side, _window, _far in getattr(place, "plain", []):
        r = place.rooms.get(k)
        if r is None or r.storey != storey or not r.shell or side not in rooms.STEP or (k, rooms.STEP[side]) not in planned:
            continue
        o, (mx, my) = planned[(k, rooms.STEP[side])]
        if o is not None and rooms.end_of(place, k, o.id, rooms.STEP[side]) == rooms.ROOM_END:
            continue
        dx, dy = rooms.STEP[side]
        if float(f(np.array([mx]), np.array([my]))[0]) >= 0.0:
            continue
        out[(key, face)] = round(2.0 * opening_clear(f, mx, my, (abs(dy), abs(dx)))[0] / r.way_frame.scale, 2)
    return out


def opening_clear(f, mx, my, along):
    """[half the width of the hollow along a side at (mx, my), its top, half a door's depth]."""
    t = np.arange(0.0, DOOR_SCAN, 0.1)
    reach = []
    for sign in (-1.0, 1.0):
        solid = f(mx + sign * along[0] * t, my + sign * along[1] * t) >= 0
        reach.append(float(t[int(np.argmax(solid))]) if solid.any() else DOOR_SCAN)
    fl, ce = heights(f, np.array([mx]), np.array([my]))
    return [round(min(reach), 2), round(min(float(ce[0] - fl[0]), DOOR_TOP), 2), DOOR_DEPTH]


def hearts(f):
    """{vast place: where its glow stands}: the deepest point of its hollow past its rooms, and a light's range that comes back to them."""
    out = {}
    halls = {r.hall for r in f.members if r.hall and r.reach}
    if not halls:
        return out
    xs, ys = f.grid()
    X, Y = np.meshgrid(xs[::2], ys[::2])
    depth = -f(X, Y)
    past = np.ones(X.shape, bool)
    for r in f.members:
        (cx, cy), (hx, hy) = r.centre, r.half
        past &= (np.abs(X - cx) > hx + CELL_CLEAR) | (np.abs(Y - cy) > hy + CELL_CLEAR)
    if not past.any():
        return out
    at = np.unravel_index(np.argmax(np.where(past, depth, -1e9)), X.shape)
    x, y = float(X[at]), float(Y[at])
    for hall in halls:
        far = max(float(np.hypot(r.centre[0] - x, r.centre[1] - y)) for r in f.members if r.hall == hall)
        out[hall] = {"x": round(x, 2), "y": round(y, 2), "up": HEART_UP, "range": round(far + HEART_PAST, 1), "veils": veils(f, xs[::2], ys[::2])}
    return out


def veils(f, xs, ys):
    """Lines inside a vast hollow, past its rooms, for its mist: contours of the depth, so that they follow the cave and never leave it."""
    X, Y = np.meshgrid(xs, ys)
    F = f(X, Y)
    runs = []
    for deep in VEIL_DEPTHS:
        for loop in outline.outline(xs, ys, F + deep):
            line = outline.smooth(outline.resample(np.asarray(loop), VEIL_STEP), 8)
            keep = np.ones(len(line), bool)
            for r in f.members:
                (cx, cy), (hx, hy) = r.centre, r.half
                keep &= (np.abs(line[:, 0] - cx) > hx + VEIL_CLEAR) | (np.abs(line[:, 1] - cy) > hy + VEIL_CLEAR)
            if keep.all():
                line, keep = np.vstack([line, line[:1]]), np.ones(len(line) + 1, bool)
            elif keep.any():
                turn = int(np.argmin(keep))
                line, keep = np.roll(line, -turn, 0), np.roll(keep, -turn)
            start = None
            for i, kept in enumerate(list(keep) + [False]):
                if kept and start is None:
                    start = i
                elif not kept and start is not None:
                    if i - start >= VEIL_LEAST:
                        px, py = line[start:i, 0], line[start:i, 1]
                        lift = floor_field(f, px, py, f(px, py), SEED) - heights(f, px, py)[0]
                        runs.append([[round(float(a), 2), round(float(b), 2), round(float(c), 2)] for a, b, c in zip(px, py, lift, strict=True)])
                    start = None
    return runs


def unseen_share(f, px, py):
    unseen = [bool(r.unseen) for r in f.members]

    def share(x, y):
        w = f.height_weights(x, y)
        return fields.running(w * np.array(unseen, float)[:, None]) / fields.running(w)
    return fields.in_blocks(share, px, py)


def quads(first, rows, n):
    k = np.arange(n)
    k2 = (k + 1) % n
    out = []
    for r in range(rows):
        a, b = first + r * n + k, first + r * n + k2
        c, d = a + n, b + n
        out.append(np.stack([a, b, c, b, d, c], axis=1).reshape(-1, 3))
    return np.concatenate(out) if out else np.zeros((0, 3), int)


def shelf(px, py, h):
    """How far a natural wall's ledge stands out at a height, -1 to 1: beds of rock that wander, thin out and tilt along the wall."""
    tilt = 1.6 * value_noise(px / 8.0 + 1.3, py / 8.0) + 0.5 * value_noise(px / 2.6, py / 2.6 + 7.7)
    wave = np.sin((h + tilt) * 2.0 * np.pi / SHELF_HEIGHT)
    return np.sign(wave) * np.abs(wave) ** 0.6 * (0.45 + 1.1 * value_noise(px / 6.1 - 2.0, py / 6.1 + 5.0))


WATER_LINES, WATER_LINE_HALF = (0.75, 1.55, 2.5), 0.22


def water_lines(over):
    """0..1 at heights `over` the floor: the grooves the water cut along a water-worn wall where it stood a while (WATER_LINES), each a
    smooth notch WATER_LINE_HALF high, the lowest the deepest."""
    return sum(np.exp(-((over - line) / WATER_LINE_HALF) ** 2) * (1.0 - 0.25 * i) for i, line in enumerate(WATER_LINES))


def by_void(f, px, py):
    """1 at an open shaft's edge (rooms.Place.open_over(): the column under a void), falling to 0 at VOID_NEAR units from it."""
    return np.clip(1.0 - np.abs(f.shaft(px, py)) / VOID_NEAR, 0.0, 1.0)


def open_at(f, px, py):
    """Which outline points lie on a side a way crosses into a built room (fields.openings()): the shell's wall is left out between two of
    them, the built room's own door and kit walls standing there; not on a side whose way goes through a declared opening (openings.py),
    which cuts the wall itself."""
    lines = getattr(f, "unwalled", [])
    return f.near_lines(px, py, lines) < OPEN_NEAR if lines else np.zeros(np.shape(px), bool)


def in_open(f, px, py, mouths=None):
    out = np.zeros(np.shape(px), bool)
    for _r, _d, o in getattr(f, "mouths", []) if mouths is None else mouths:
        (cx, cy), (hx, hy) = o.centre, o.half
        out |= (np.abs(px - cx) < hx) & (np.abs(py - cy) < hy)
    return out


def at_way_ends(f, px, py, lines=None):
    """1 on a way out's flat end (fields.way_end()), falling to 0 at END_NEAR from it: the wall there stands upright and bears no rim,
    the way walks on out under it. An end short of the side, rock behind it, bears its rim (bare_ends())."""
    lines = getattr(f, "way_ends", []) if lines is None else lines
    return np.clip(1.0 - f.near_lines(px, py, lines) / END_NEAR, 0.0, 1.0) if lines else np.zeros(np.shape(px))


def bare_ends(f):
    return [line for line, end in zip(getattr(f, "way_ends", []), getattr(f, "blind_ends", []), strict=True) if end[3] > 0.0]


ARCH_PAST = 1.0
ARCH_SPRING = 0.5
ARCH_SHARE = 0.85
ARCH_ROWS = 5
RAGGED = 0.45
WALK_HALF, WALK_TOP = joins.LIP_CLEAR_HALF, joins.LIP_CLEAR_TOP


def open_throats(f):
    """The storey's openings (fields.throats()) whose round crown is the walls': a brow's (brow_cuts()) is its passage's own roof (crowned())."""
    under = [(cut.x, cut.y) for cut in brow_cuts(f)]
    return [(upright, box) for upright, box in fields.throats(f.place, f.storey)
            if not any(np.allclose(((box[0] + box[2]) / 2.0, (box[1] + box[3]) / 2.0), at) for at in under)]


def at_openings(px, py, nx, ny, throats):
    """1 in every one of the `throats` (open_throats(), fields.throats()) on the walls that face each other across it (their normals `nx`, `ny` along the
    side it crosses), falling to 0 at ARCH_PAST from it: where they lean in to a rounded crown and stand ragged (arch_push())."""
    out = np.zeros(np.shape(px))
    for upright, box in throats:
        near = np.clip(1.0 - np.maximum(fields.outline_rect(px, py, *box), 0.0) / ARCH_PAST, 0.0, 1.0)
        out = np.maximum(out, near * near * (3.0 - 2.0 * near) * np.clip(np.abs(ny if upright else nx) * 2.0 - 0.8, 0.0, 1.0))
    return out


def arch_push(px, py, h, fl, tall, half, seed, free=1.0):
    """How far an opening's wall stands in at height `h`: a round crown over its upper part (`half` the way to its middle), and a ragged edge
    that never narrows the way under WALK_HALF and WALK_TOP. `free` 0: the wall of a room of worked stone, none of the two."""
    half = np.minimum(half, LEAN_SCAN)
    high = np.minimum(tall * ARCH_SPRING, half * 1.4)
    up = np.clip((h - fl - (tall - high)) / np.maximum(high, 0.1), 0.0, 1.0)
    crown = half * ARCH_SHARE * round_arch(up)
    rough = 0.6 * value_noise(px / 1.3 + py / 1.7 + seed, h / 1.1 + 3.7) + 0.4 * value_noise(px / 0.6 - py / 0.5, h / 0.5 + seed)
    ragged = RAGGED * np.clip(rough * 1.5 - 0.3, 0.0, 1.0)
    crown, ragged = crown * free, ragged * free
    clear = np.where(h - fl < WALK_TOP, np.maximum(half - WALK_HALF, 0.0), half * ARCH_SHARE)
    return np.minimum(crown + ragged, clear)


FRAME_NEAR, FRAME_FADE = 0.4, 1.0


def at_necks(f, px, py):
    """1 round the openings of a neck's band (fields.necks()), falling to 0 at END_NEAR from the band and FRAME_FADE along it past FRAME_NEAR
    from the opening: the wall there stands upright, never leaning over the window its frame fills; farther along it is rough rock as any
    wall. Its rim stays, the band's top."""
    out = np.zeros(np.shape(px))
    for side, windows, half in getattr(f, "necks", []):
        on = np.clip(1.0 - (f.near_lines(px, py, [side]) - half) / END_NEAR, 0.0, 1.0)
        off = np.min([fields.outline_rect(px, py, *box) for box in windows], axis=0) if windows else np.full(np.shape(px), np.inf)
        out = np.maximum(out, on * np.clip(1.0 - (off - FRAME_NEAR) / FRAME_FADE, 0.0, 1.0))
    return out


def lean_off_arrows(f, px, py):
    """How far each wall point may be pushed into the cave and keep off every way's arrow of the storey (ways.arrow_points()): its plan
    distance to the nearest arrow less ways.ARROW_HALF, so no wall, and no rim on its head, stands over an arrow (fact shell.way_clear)."""
    from bake.cave_shell import ways
    arrows = ways.arrow_points(f.place, f.storey)
    if not len(arrows):
        return np.full(np.shape(px), np.inf)
    d = np.min(np.hypot(px[:, None] - arrows[None, :, 0], py[:, None] - arrows[None, :, 1]), axis=1)
    return np.maximum(d - ways.ARROW_HALF, 0.0)


COLLAR_KEEP = 1.5
LEAN_MOST = 10.0


def lean_off_collars(f, px, py):
    """How far each wall point may be pushed into the cave and keep COLLAR_KEEP off every way's opening up or down of the storey (fields.collars()):
    no wall, and no rim on its head, leans over an opening (MAPEDIT.1400: "caves cover exits almost completely"). A found way's patch eases into the tiles' own at its edges."""
    if getattr(f, "tiles", None) is not None:
        own, theirs = (np.minimum(off_collars(g, px, py), LEAN_MOST) for g in (f, f.tiles))
        return theirs + (own - theirs) * f.cut_share(px, py)
    return off_collars(f, px, py)


def off_collars(f, px, py):
    boxes = getattr(f, "collars", [])
    if not boxes:
        return np.full(np.shape(px), np.inf)
    grow = fields.COLLAR
    openings = fields.rects([fields.collar_row((x0 + grow, y0 + grow, x1 - grow, y1 - grow)) for x0, y0, x1, y1 in boxes])
    near = fields.in_blocks(lambda x, y: fields.nearest(fields.rect_rows, openings, x, y), px, py)
    return np.maximum(near - COLLAR_KEEP, 0.0)


def upright_by_opening(f, px, py):
    """1 on a side a way crosses into a built room (fields.openings()), as far as the wall is cut (OPEN_NEAR), falling to 0 END_NEAR past that: the wall's cut end there stands
    upright on the side, where the jamb (jambs()) goes on from it; leaning back into the cave it left the void showing between the two
    (MAPEDIT.1218: black holes either side of the way into the Hewn Halls 109770)."""
    lines = getattr(f, "openings", [])
    return np.clip(1.0 - (f.near_lines(px, py, lines) - OPEN_NEAR) / END_NEAR, 0.0, 1.0) if lines else np.zeros(np.shape(px))


def at_mouth_lines(f, px, py):
    """1 on the side and the back of a water's mouth under a bridge (fields.mouth_back()), falling to 0 END_NEAR past OPEN_NEAR from them: the
    wall there stands upright, or its head would lean out over the bridge's side, and past the end of the rock that closes it (deck_faces())."""
    lines = getattr(f, "mouth_lines", [])
    return np.clip(1.0 - (f.near_lines(px, py, lines) - OPEN_NEAR) / END_NEAR, 0.0, 1.0) if lines else np.zeros(np.shape(px))


def rim_off_built(f, px, py, nx, ny, width):
    """`width` of the rim out from the wall's top, narrowed so that its outer edge stays out of a built room of the storey (in_built()):
    whole triangles left out there (off_built()) left it jagged over the side, the void showing through its teeth."""
    if not f.built:
        return width
    out = width.copy()
    for share in (1.0, 0.75, 0.5, 0.25, 0.0):
        inside = in_built(f, px + nx * out, py + ny * out)
        if not inside.any():
            break
        out = np.where(inside, width * share, out)
    return out


def rim_unfolded(px, py, nx, ny, width):
    """`width` of the rim narrowed where its outer edge would run back on itself: round a sharp corner of the rock the normals of two points
    side by side cross within the rim's width, the quad between them folds over and a hole opens to the floor beside the wall's top."""
    out = width.copy()
    for share in (0.75, 0.5, 0.25, 0.0):
        ox, oy = px + nx * out, py + ny * out
        ahead = ((np.roll(ox, -1) - ox) * (np.roll(px, -1) - px) + (np.roll(oy, -1) - oy) * (np.roll(py, -1) - py)) <= 0.0
        if not ahead.any():
            break
        both = ahead | np.roll(ahead, 1)
        out = np.where(both, np.minimum(out, width * share), out)
    return out


RIDGE_STEP = 0.2


def rim_to_ridge(f, px, py, nx, ny, width, before):
    """`width` of the rim out from the wall's top, narrowed so that it ends on the ridge of the rock it covers (where the field stops
    rising along its normal): over rock thinner than twice the rim (a rib, a neck's band) the rims of its two faces meet on its middle
    line and close its top, neither standing out over the hollow past it."""
    out = width.copy()
    live = np.ones(np.shape(px), bool)
    for t in np.arange(RIDGE_STEP, RIM + 1e-9, RIDGE_STEP):
        here = f(px + nx * t, py + ny * t)
        falls = live & (here < before - 0.02)
        out = np.where(falls, np.minimum(out, t - RIDGE_STEP / 2.0), out)
        live &= ~falls
        before = here
    return out


def rim_in_rock(f, px, py, nx, ny, width):
    """`width` of the rim out from the wall's top, narrowed so that its outer edge stays on the rock (rock_edge() under EDGE_OUT): past the
    rock's edge it stood out into the void beside the cap's own edge."""
    out = width.copy()
    for share in (0.75, 0.5, 0.25, 0.0):
        past = rock_edge(f, px + nx * out, py + ny * out) > EDGE_OUT
        if not past.any():
            break
        out = np.where(past, width * share, out)
    return out


def rim_edge(f, px, py, nx, ny, width):
    """The rim's outer edge (x, y), `width` out at most. Where it is wider so, the rim goes out along the loop's normals evened out: the
    outline's points stand on the grid's edges (outline.cells()), close together round a corner, where the normals of points side by side
    turned so far that the rim folded and was narrowed to nothing. Each direction's width is measured once: every measure is a point's own."""
    before = f(px, py)

    def raw_width(dx, dy):
        ridge = rim_to_ridge(f, px, py, dx, dy, width, before)
        clear = rim_off_built(f, px, py, dx, dy, ridge)
        return rim_in_rock(f, px, py, dx, dy, clear)

    sx, sy = outline.smooth(np.stack([nx, ny], axis=1), RIM_EVEN).T
    size = np.maximum(np.hypot(sx, sy), 1e-6)
    sx, sy = sx / size, sy / size
    smoothed = raw_width(sx, sy)
    original = raw_width(nx, ny)
    even = rim_unfolded(px, py, sx, sy, smoothed) > rim_unfolded(px, py, nx, ny, original) + 1e-6
    nx, ny = np.where(even, sx, nx), np.where(even, sy, ny)
    wide = rim_unfolded(px, py, nx, ny, np.where(even, smoothed, original))
    return px + nx * wide, py + ny * wide


def rock_top(f, X, Y, CF, seed, floor=None, CE=None):
    """(the rock's cap height, the massif, the floor, the ceiling) at plan points: the cap's own surface, read the same by the cap (build())
    and the jambs that rise to it."""
    if floor is None:
        floor, CE = heights(f, X, Y)
    M = massif(f, X, Y)
    M = np.minimum(M, CF + RIM + MASSIF_GROW) if any(r.reach for r in f.members) else M
    ledge = open_plane(f, X, Y)
    top = np.minimum(floor + f.place.top, CE)
    top = np.where(np.isfinite(ledge), np.maximum(top, ledge), top) + CAP_OVER + value_noise(X / 3.1 + 2.2, Y / 3.1 + seed) * 0.5
    edge = np.clip((M + EDGE_IN) / (EDGE_IN + EDGE_OUT), 0.0, 1.0)
    top = top + (floor - SINK - top) * edge * edge * (3 - 2 * edge)
    return np.maximum(np.minimum(np.minimum(top, ledge), under_passed(f, X, Y)), over_passed(f, X, Y)), M, floor, CE


def rock_edge(f, X, Y):
    """The massif as rock_top() reads it (negative inside): the rock ends at EDGE_OUT, its cap rolled down to its foot there."""
    M = massif(f, X, Y)
    return np.minimum(M, f(X, Y) + RIM + MASSIF_GROW) if any(r.reach for r in f.members) else M


RIM_EVEN = 4         # passes of outline.smooth() over the normals the rim goes out along (walls())
CAP_IN = 0.4
BELOW = -1e4


def onto_line(read, level, px, py, out_is_above):
    """Plan points on the wrong side of the line `read`(x, y) = `level` drawn back onto it along its gradient, so that an edge of the cap
    follows the line, not the steps of its grid (FIX.655: cells kept whole or not at all left the outer rim saw-toothed against the void
    and the inner edge stepped over the rim). `out_is_above`: the wrong side is where `read` is over `level`."""
    px, py = px.copy(), py.copy()
    sign = 1.0 if out_is_above else -1.0
    for _ in range(4):
        d = (read(px, py) - level) * sign
        out = d > 1e-3
        if not out.any():
            break
        e = 0.05
        x, y = px[out], py[out]
        gx = (read(x + e, y) - read(x - e, y)) / (2 * e) * sign
        gy = (read(x, y + e) - read(x, y - e)) / (2 * e) * sign
        size = np.maximum(np.hypot(gx, gy), 0.3)
        step = np.minimum(d[out] / size, GRID * 1.5)
        px[out] = x - gx / size * step
        py[out] = y - gy / size * step
    return px, py


def cap_mesh(f, CX, CY, CF, top, M, read):
    """(points, triangles) of the rock's cap: its own surface (`top` and `M`, rock_top()'s or hill_top()'s, `read`(x, y) at a point moved) from CAP_IN out from the
    wall's line to the rock's edge (rock_edge() = EDGE_OUT), not over a built room: it ends on that room's side, cut there exactly. Both edges follow their lines
    (onto_line()): a cell with a corner between them is kept, its corners past either line drawn back onto it."""
    inside = (M < EDGE_OUT) & (CF > CAP_IN)
    some = inside[:-1, :-1] | inside[1:, :-1] | inside[:-1, 1:] | inside[1:, 1:]
    sides = [overhead.Slab(o.west * fields.CELL, o.south * fields.CELL, (o.west + o.width) * fields.CELL, (o.south + o.height) * fields.CELL, BELOW, True)
             for o, _level, passing in f.beside_built if not passing]
    own = np.zeros(CX.shape, bool)
    for slab in sides:
        own |= (slab.x0 <= CX) & (slab.x1 >= CX) & (slab.y0 <= CY) & (slab.y1 >= CY)
    near = (M < EDGE_OUT + GRID * 1.5) & (CF > CAP_IN - GRID * 1.5) & (~in_built(f, CX, CY) | own | np.isfinite(open_plane(f, CX, CY)))
    some &= ~(own[:-1, :-1] & own[1:, :-1] & own[:-1, 1:] & own[1:, 1:])
    v, tri = grid_mesh(CX, CY, top, near, True, some)
    if not len(tri):
        return v, tri
    px, py = v[:, 0].copy(), -v[:, 2]
    moved = np.zeros(len(px), bool)
    free = ~in_built(f, px, py) | np.isfinite(open_plane(f, px, py))
    past = free & (rock_edge(f, px, py) > EDGE_OUT)
    if past.any():
        px[past], py[past] = onto_line(lambda x, y: rock_edge(f, x, y), EDGE_OUT, px[past], py[past], True)
        moved |= past
    short = free & (f(px, py) < CAP_IN)
    if short.any():
        px[short], py[short] = onto_line(f, CAP_IN, px[short], py[short], False)
        moved |= short
    if moved.any():
        v = v.copy()
        v[moved, 0], v[moved, 2] = px[moved], -py[moved]
        v[moved, 1] = read(px[moved], py[moved])
    return overhead.pressed({"cap": (v, tri)}, sides)["cap"]


HILL_LEVEL, HILL_FALL = 1.2, 3.5
HILL_UNDER = 0.35
HILL_REACH = 48.0
KNOLL_OVER, KNOLL_PAST, KNOLL_FALL = 1.2, 0.75, 3.0


def open_rooms(f):
    """The storey's rooms under the open sky: one stands there outside the rock and looks at it."""
    return [r for r in f.place.rooms.values() if r.storey == f.storey and not r.shell and not r.covered and r not in f.place.voids]


def seen_from(outside, part):
    """`part` ((points, triangles)) as far as HILL_REACH from the open rooms `outside`: past that the hill nearer by hides it."""
    v, tri = part
    mid = v[tri].mean(axis=1)
    return v, tri[past_rooms(outside, mid[:, 0], -mid[:, 2]) < HILL_REACH]


def knolls(f, px, py):
    """How much higher the hill stands over each opening up through the roof, whose lining (ways.lining()) rises past it. A found way's patch
    eases into the tiles' own at its edges."""
    if getattr(f, "tiles", None) is not None:
        own, theirs = knolled(f, px, py), knolled(f.tiles, px, py)
        return theirs + (own - theirs) * f.cut_share(px, py)
    return knolled(f, px, py)


def knolled(f, px, py):
    from bake.cave_shell import ways
    boxes = [box for _k, box in ways.up_boxes(f.place, f.storey)] + [d.hole_box() for d in f.place.domes if d.storey == f.storey and d.hole]
    out = np.zeros(np.shape(px))
    for box in boxes:
        t = np.clip((past_box(box, px, py) - KNOLL_PAST) / KNOLL_FALL, 0.0, 1.0)
        out = np.maximum(out, (ways.LINING_UP + KNOLL_OVER) * (1.0 - t * t * (3.0 - 2.0 * t)))
    return out


def under_rooms_above(f, px, py, h):
    """`h` kept under the floor of every room of a storey above in a place seen with the storeys under it (rooms.open_shafts()); any other storey is
    drawn without those over it."""
    if not f.place.voids:
        return h
    for o in f.place.rooms.values():
        if o.storey > f.storey and o not in f.place.voids:
            (cx, cy), (hx, hy) = o.centre, o.half
            over = (np.abs(px - cx) < hx + 0.5) & (np.abs(py - cy) < hy + 0.5)
            h = np.where(over, np.minimum(h, (o.storey - f.storey) * LEVEL + min(o.floor, 0.0) - HILL_UNDER), h)
    return h


def past_rooms(rooms_, px, py):
    """How far each plan point lies out of the nearest of `rooms_`: negative inside one, the depth into it."""
    out = np.full(np.shape(px), np.inf)
    for o in rooms_:
        (cx, cy), (hx, hy) = o.centre, o.half
        out = np.minimum(out, fields.outline_rect(px, py, cx - hx, cy - hy, cx + hx, cy + hy))
    return out


def past_mouths(f, px, py):
    """past_rooms() of the open rooms the storey's mouths lead into."""
    return past_rooms([o for _r, _d, o in getattr(f, "mouths", [])], px, py)


def hill_top(f, px, py, seed):
    """The height of the rock over the hollows as one sees it from outside: over the cave's roof as far as HILL_LEVEL past the walls' line, falling to the
    rock's cap (rock_top()) over HILL_FALL, at the rock's edge and past a mouth into an open room."""
    CF = f(px, py)
    low, M, _fl, ce = rock_top(f, px, py, CF, seed)
    bare = vaulted(f, px, py, ramped(f, px, py, *graded(f, px, py, *blended(f, px, py)))[1])
    roof = np.max([roof_field(f, px, py, CF, ce, seed), ce, bare], axis=0) + CAP_OVER + knolls(f, px, py)
    t = np.clip((CF - HILL_LEVEL) / HILL_FALL, 0.0, 1.0)
    share = (1.0 - t * t * (3.0 - 2.0 * t)) * np.clip(EDGE_OUT - M, 0.0, 1.0) * np.clip(1.0 + past_mouths(f, px, py), 0.0, 1.0)
    return under_rooms_above(f, px, py, low + np.maximum(roof - low, 0.0) * share)


FACE_STEP = 0.25


def mouth_face(f, over, step, hollows, read, seed):
    """(points, triangles) of the rock face where a cave opens onto the open room `over` across `step`: along that room's side from the hollow's own
    outline (`hollows`), or the rock's cap beside it, up to the hill's top (`read`), looking out."""
    axis = 0 if step[0] else 1
    line = over.centre[axis] - step[axis] * over.half[axis]
    along = np.arange(over.centre[1 - axis] - over.half[1 - axis], over.centre[1 - axis] + over.half[1 - axis] + 1e-6, FACE_STEP)
    at = np.full(len(along), line)
    x, y = (at, along) if axis == 0 else (along, at)
    CF = f(x, y)
    crossed = np.max([open_mouths.crossing_heights(v, tri, axis, line, along) for v, tri in hollows], axis=0)
    low = rock_top(f, x, y, CF, seed)[0] - CAP_OVER
    foot = np.where(np.isfinite(crossed), crossed, low)
    top = np.maximum(read(x, y), foot)
    v = np.concatenate([np.stack([x, foot, -y], axis=1), np.stack([x, top, -y], axis=1)])
    tri = without_open(open_quads(0, 1, len(along)), 0, len(along), ~np.isfinite(crossed) & ((CF < 0.0) | (CF > 2.0 * HILL_LEVEL)))
    front = -np.cross(v[tri[:, 1]] - v[tri[:, 0]], v[tri[:, 2]] - v[tri[:, 0]])
    return v, tri[:, ::-1] if float((front[:, 0] * step[0] - front[:, 2] * step[1]).sum()) < 0.0 else tri


def turned_up(v, tri):
    """`tri` with every triangle's front upward."""
    corners = v[tri]
    e, g = corners[:, 1] - corners[:, 0], corners[:, 2] - corners[:, 0]
    return np.where((e[:, 2] * g[:, 0] - e[:, 0] * g[:, 2] > 0.0)[:, None], tri[:, ::-1], tri)


def hill(f, CX, CY, CF, hollows, loops, heads, seed):
    """(points, triangles) of the rock over the storey's hollows, seen from outside: the roof's own mesh CAP_OVER higher and turned upward, a
    skirt from its edge (`heads`, the walls' heads along `loops`) out past the walls, and the ground beside it down to the rock's cap (hill_top()). At a mouth into an open
    room it ends in a rock face round the opening (mouth_face()). `hollows`: the meshes round the hollow, the roof first. The cap itself lies too low there: the map looks down into the hollow over it."""
    v, tri = hollows[0]
    if not len(tri):
        return np.zeros((0, 3)), np.zeros((0, 3), int)

    def read(px, py):
        return hill_top(f, px, py, seed)

    def over(points):
        x, y = points[:, 0], -points[:, 2]
        raised = under_rooms_above(f, x, y, points[:, 1] + knolls(f, x, y) + CAP_OVER)
        return np.stack([x, np.maximum(raised, read(x, y)), -y], axis=1)

    vs, ts, at = [over(v)], [tri[:, ::-1]], len(v)
    for line, head in zip(loops, heads, strict=True):
        px, py, nx, ny, _mine, _ids, order = faced(f, line, np.ones(len(line), bool), np.arange(len(line)))
        n = len(px)
        ox, oy = px + nx * HILL_LEVEL, py + ny * HILL_LEVEL
        skirt = np.concatenate([over(head[order]), np.stack([ox, read(ox, oy), -oy], axis=1)])
        vs.append(skirt)
        ts.append(turned_up(skirt, without_open(quads(0, 1, n), 0, n, open_at(f, px, py) | in_open(f, px, py))) + at)
        at += 2 * n
    for _room, step, over in open_mouths.flat(f):
        face, cells = mouth_face(f, over, step, hollows, read, seed)
        vs.append(face)
        ts.append(cells + at)
        at += len(face)
    M = rock_edge(f, CX, CY)
    ground, cells = cap_mesh(f, CX, CY, CF, read(CX, CY), M, read)
    vs.append(ground)
    ts.append(cells + at)
    return off_built(f, (np.concatenate(vs), np.concatenate(ts)))


def jamb_runs(f, side, step, wall=None, ways=()):
    """([(a, b)] the stretches (distances along `side` from its start) where the shell stands its jamb, [(a, b)] the way's hollows it leaves
    open): the whole side but the hollows its ways cross (`ways`, fields.crossings(); none, the whole side: rock behind a ruined kit). The
    hollow is where the field is open on the side; a hollow no way crosses is rock too (cut only by the way's opening). A run's end that meets
    the way's hollow goes on as far as the wall's cut end reaches along the side (`wall`: plan points of the wall band, [(x, y)]; the outline's
    corner there is smoothed and resampled, and its bumps stand out, so the wall's end is not where the field's rock ends), and JAMB_LAP past
    that, so that no sight line from the room passes between the two to the wall's back. A side whose ways cross no hollow keeps its
    hollows open as the field has them. What a room of worked stone opens there is cut to size (StoreyField.built_spans()): its runs end at the cut."""
    x0, y0, x1, y1 = side
    length = float(np.hypot(x1 - x0, y1 - y0))
    if not ways:
        return [(0.0, length)], []
    spans = f.built_spans(side)
    if spans:
        ends = [0.0, *(v for span in spans for v in span), length]
        return [(a, b) for a, b in zip(ends[::2], ends[1::2], strict=True) if b - a > 1e-3], spans
    ux, uy = (x1 - x0) / max(length, 1e-9), (y1 - y0) / max(length, 1e-9)
    t, holes, crossed = fields.hollows(f, side, step, ways)
    kept = crossed or holes
    rock = np.ones(len(t), bool)
    for i, j in kept:
        rock[i:j] = False
    along = deep = np.zeros(0)
    if wall is not None and len(wall):
        along = (wall[:, 0] - x0) * ux + (wall[:, 1] - y0) * uy
        deep = (wall[:, 0] - x0) * step[0] + (wall[:, 1] - y0) * step[1]
    near = (deep > -0.1) & (deep < OPEN_NEAR + CUT_PAST)

    def reach(edge, sign):        # how far the wall's points by the side go past `edge`, towards the hollow (sign +1 on, -1 back)
        past = (along - edge) * sign
        mine = near & (past > -OPEN_NEAR) & (past < WALL_REACH)
        return max(0.0, float(past[mine].max())) if mine.any() else 0.0

    runs, start = [], None
    for i, solid in enumerate(list(rock) + [False]):
        if solid and start is None:
            start = i
        elif not solid and start is not None:
            a, b = float(t[start]), float(t[i - 1])
            if start > 0:
                a -= reach(a, -1.0) + JAMB_LAP
            if i < len(rock):
                b += reach(b, 1.0) + JAMB_LAP
            runs.append((max(0.0, a), min(length, b)))
            start = None
    gaps, at = [], 0.0
    for a, b in runs:
        if a > at + 1e-3:
            gaps.append((at, a))
        at = max(at, b)
    if at < length - 1e-3:
        gaps.append((at, length))
    return runs, gaps


def side_window(f, side, built):
    """(the framed window of the shell's way across `side` into room `built` or None, the shell's room where that room's own wall and arch stand on it, else None)."""
    framed = f.kept("framed_sides", lambda: fields.framed_by_side(f.place))
    for k, other, line in fields.opening_rows(f.place, f.storey):
        if line == side and other == built.id:
            word = rooms.step_to(f.place.rooms[k], side)
            return fields.window_of(framed, k, word, built), f.place.rooms[k] if frozenset((str(k), str(other))) in f.place.walled else None
    return None, None


def framed_side(f, side, built):
    return side_window(f, side, built)[0] is not None


def worked_side(f, side, step, built):
    """Whether the shell room behind `side` (`step` the way into it) is worked stone (f.worked) opening onto a room floored by a drawn model (place.model_floors):
    its mouth stays straight and takes no natural cave lip."""
    if not f.worked or built.id not in f.place.model_floors:
        return False
    x = ((side[0] + side[2]) / 2.0 + step[0] * GRID) / fields.CELL
    y = ((side[1] + side[3]) / 2.0 + step[1] * GRID) / fields.CELL
    return any(r.west <= x <= r.west + r.width and r.south <= y <= r.south + r.height for r in f.worked)


def arch_of(f, side, built):
    """(half its width, the height of its head) in plan units of the built room's arch in the middle of `side`, which the rock closes round (rock_round_arch()); None
    where the built room keeps no wall of its own there or nothing stands in its way. The head is measured from the cave's floor, where the way is walked
    (side_kits.way_piece(): the arch stands on the lower floor, or on the way's own walk where the cave's is the higher)."""
    window, cave = side_window(f, side, built)
    if window is None or cave is None or not window.get("height"):
        return None
    return built.way_frame.shape(float(window["width"])) / 2.0, cave.floor + built.way_frame.shape(float(window["height"]))


def rock_round_arch(line, gap, arch, foot, crown, seed):
    """[(points, triangles)] the rock that closes the cave's hollow `gap` along the built room's side `line` round its arch (arch_of()), from `foot` to `crown`,
    ARCH_LAP past the hollow: a flat face to the built wall and, just past it, an uneven one to the cave, even with it at the arch's edge
    and up to ARCH_SWELL out from ARCH_FADE units away."""
    middle, (half, arch_top) = line.length / 2.0, arch
    left, right, head = middle - half, middle + half, min(arch_top, crown)
    start, end = max(gap[0] - ARCH_LAP, 0.0), min(gap[1] + ARCH_LAP, line.length)
    out = []
    for a, b, low in ((start, min(left, end), foot), (max(right, start), end, foot), (max(left, start), min(right, end), head)):
        if b - a < 1e-3 or crown - low < 1e-3:
            continue
        along = face_columns(a, b)
        bottom, top = np.full(len(along), low), np.full(len(along), crown)
        steps = face_rows(bottom, top)

        def swelling(at, h):
            off = np.hypot(np.maximum(np.maximum(left - at, at - right), 0.0), np.maximum(h - head, 0.0))
            x, y = line.at(at, 0.0)
            lump = 0.65 * value_noise((x + y) / 1.6 + seed, h / 1.3) + 0.35 * value_noise((x + y) / 0.6 + 4.1, h / 0.5 + seed)
            return JAMB_OFF + ARCH_SWELL * np.clip(off / ARCH_FADE, 0.0, 1.0) * lump

        out.append(rock_face(line, along, bottom, top, steps, lambda at, _h: np.zeros(np.shape(at))))
        v, tri = rock_face(line, along, bottom, top, steps, swelling)
        out.append((v, tri[:, ::-1]))
    return out


def opened_mouths(f, parts, seed):
    """`parts` with the storey's natural mouths made (mouths.opened())."""
    def ground_at(x, y):
        return floor_field(f, x, y, f(x, y), seed)

    def hill_at(x, y, more):
        return under_rooms_above(f, x, y, hill_top(f, x, y, seed) + more)

    return open_mouths.opened(f, parts, seed, ground_at, hill_at, lambda r: r.floor - (WATER_DEPTH if r.wet else 0.0))


def rock_face(line, along, bottom, top, rows, back, knees=()):
    """(points, triangles) of an upright face of rock along the joins.Side `line`, looking out of the rock, from `bottom` to `top` over each
    distance `along` it, `back`(along, height) deep in the rock, with a row also at each height of `knees` the face passes."""
    n, placed = len(along), []
    levels = [bottom + (top - bottom) * r / rows for r in range(rows + 1)]
    if knees:
        levels = np.sort(np.stack(levels + [np.clip(np.full(n, k), bottom, top) for k in knees]), axis=0)
    for h in levels:
        x, y = line.at(along, JAMB_OFF + back(along, h))
        placed.append(np.stack([x, h, -y], axis=1))
    v, tri = np.concatenate(placed), open_quads(0, rows + len(knees), n)
    front = -np.cross(v[tri[:, 1]] - v[tri[:, 0]], v[tri[:, 2]] - v[tri[:, 0]])
    return v, tri[:, ::-1] if float((front[:, 0] * -line.step[0] + front[:, 2] * line.step[1]).sum()) < 0 else tri


def rock_lid(line, along, height):
    """The lip of rock that goes back from a built room's side over the cave's ceiling edge, at `height` per column, facing down."""
    placed = []
    for deep in (JAMB_OFF, OPEN_NEAR):
        x, y = line.at(along, deep)
        placed.append(np.stack([x, height, -y], axis=1))
    v, tri = np.concatenate(placed), open_quads(0, 1, len(along))
    up = np.cross(v[tri[:, 1]] - v[tri[:, 0]], v[tri[:, 2]] - v[tri[:, 0]])[:, 1]
    return v, tri[:, ::-1] if float(up.sum()) < 0 else tri


def face_columns(a, b):
    return np.linspace(a, b, max(2, int(np.ceil((b - a) / JAMB_ALONG)) + 1))


def face_rows(bottom, top):
    return max(1, int(np.ceil(float((top - bottom).max()) / HIGH_STEP)))


def step_under(line, bottom, floor):
    """(points, triangles) of the rock under the edge of a built room's floor that stands over the cave's way into it, looking into the cave: over
    the whole side, in the rock beside the way."""
    along = face_columns(0.0, line.length)
    foot, top = np.full(len(along), bottom), np.full(len(along), floor)
    v, tri = rock_face(line, along, foot, top, face_rows(foot, top), lambda along, _h: np.full(np.shape(along), -JAMB_OFF))
    return v, tri[:, ::-1]


class Cut(NamedTuple):
    """A column where the cave's wall is left out on one side of it (open_at()): its points from foot to head, how many of its rows stand
    under the rock's top, and whether the wall goes on after it."""
    points: np.ndarray
    low: int
    first: bool


def cut_columns(gap, column):
    after, before = gap & np.roll(gap, -1), gap & np.roll(gap, 1)
    return [Cut(np.array([row[c] for row in column]), LOW_ROWS, bool(before[c])) for c in np.flatnonzero(after != before)]


def turned_to_jamb(line, cut, runs, back, lap):
    """((points, triangles), (points, triangles)) under and over the rock's top: the wall carried on from its cut end `cut` straight to the jamb
    (`back`(along, height) deep) of the side `line`, or None where that end is not at one of its `runs`. The two met only in plan, and a look
    along the side went between them. Its foot goes as deep under the wall's as the jamb's does under the floor: the sill dips towards the side."""
    along = (cut.points[:, 0] - line.x0) * line.ux + (-cut.points[:, 2] - line.y0) * line.uy
    deep = (cut.points[:, 0] - line.x0) * line.step[0] + (-cut.points[:, 2] - line.y0) * line.step[1]
    if not (-OPEN_NEAR < deep[0] < OPEN_NEAR + CUT_PAST and any(a <= along[0] <= b for a, b in runs)):
        return None
    to = JAMB_OFF + np.array([float(back(np.array([a]), h)[0]) for a, h in zip(along, cut.points[:, 1], strict=True)]) - lap
    column = np.concatenate([cut.points[:1] - [0.0, SINK, 0.0], cut.points])
    v = joins.turned_in(line, column, np.concatenate([to[:1], to]), cut.first)
    out = []
    for low, high in ((0, cut.low + 1), (cut.low + 1, len(column) - 1)):
        part = v[2 * low:2 * (high + 1)]
        tri = open_quads(0, high - low, 2)
        out.append((part, tri[np.linalg.norm(np.cross(part[tri[:, 1]] - part[tri[:, 0]], part[tri[:, 2]] - part[tri[:, 0]]), axis=1) > 1e-9]))
    return tuple(out)


def lintel_at(f, x, y, seed):
    return roof_field(f, x, y, f(x, y), heights(f, x, y)[1], seed) - LINTEL_LAP


def sides_of(place, deck):
    """[((dx, dy), (x0, y0, x1, y1), the room beside it or None)] the sides of `deck`, each with the step out of it, in the stretches along which
    one room of its storey, or none, lies."""
    x0, y0, x1, y1 = (deck.west, deck.south, deck.west + deck.width, deck.south + deck.height)
    beside = [(o, (o.west, o.south, o.west + o.width, o.south + o.height)) for o in place.rooms.values()
              if o.storey == deck.storey and o is not deck and o not in place.voids]
    out = []
    for step, band in (((-1, 0), (x0 - 0.1, y0, x0, y1)), ((1, 0), (x1, y0, x1 + 0.1, y1)), ((0, -1), (x0, y0 - 0.1, x1, y0)), ((0, 1), (x0, y1, x1, y1 + 0.1))):
        parts = [(part, None) for part in overhead.without(band, [cell for _o, cell in beside])]
        for o, (a0, b0, a1, b1) in beside:
            part = (max(band[0], a0), max(band[1], b0), min(band[2], a1), min(band[3], b1))
            if part[2] - part[0] > rooms.TOUCH and part[3] - part[1] > rooms.TOUCH:
                parts.append((part, o))
        for (a0, b0, a1, b1), o in parts:
            at = (x0 if step[0] < 0 else x1) if step[0] else (y0 if step[1] < 0 else y1)
            out.append((step, tuple(c * fields.CELL for c in ((at, b0, at, b1) if step[0] else (a0, at, a1, at))), o))
    return out


def roof_along(roof, line, along):
    """The lowest the roof (points, triangles) stands over each stretch between the neighbours of the distances `along` `line`, from where a
    face of rock stands to where it stands at its deepest (joins.relief()), clear of what lies this side of the line; inf where there is no roof."""
    v, tri = roof
    axis = 0 if line.step[0] else 1
    upside = v * (1.0, -1.0, 1.0)
    fine = np.linspace(along[0], along[-1], ROOF_LOOKS * (len(along) - 1) + 1)
    x, y = line.at(fine, 0.0)
    low = np.full(len(fine), np.inf)
    for deep in np.linspace(JAMB_OFF, JAMB_OFF + joins.RELIEF, ROOF_LOOKS):
        at = line.at(0.0, deep)[axis]
        low = np.minimum(low, -open_mouths.crossing_heights(upside, tri, axis, at, y if axis == 0 else x))
    return np.array([low[max(0, (k - 1) * ROOF_LOOKS):(k + 1) * ROOF_LOOKS + 1].min() for k in range(len(along))])


def decks_of(f):
    """The bridges over the storey's water, which deck_faces() stands rock round."""
    return [o for o in f.place.rooms.values() if o.storey > f.storey and rooms.spans_water(f.place, o, f.storey)]


def mouth_feet(f, deck, ledge, seed):
    """[(points, triangles)] the rock under the edge of `deck` where a mouth of its water (fields.mouths_under()) runs in over no water of its own:
    upright, from under the ground of the water beside it to the bridge's `ledge`, on each of its edges that hollow lies past."""
    water = [rooms.overlap(deck, r) for r in f.place.on(f.storey) if rooms.deck_over_water(deck, r)]
    out = []
    for strip in fields.mouths_under(f.place, deck, f.storey):
        for x0, y0, x1, y1 in overhead.without(strip, water):
            for side, step in (((x0, y0, x0, y1), (-1, 0)), ((x1, y0, x1, y1), (1, 0)), ((x0, y0, x1, y0), (0, -1)), ((x0, y1, x1, y1), (0, 1))):
                line = joins.Side(side, step)
                px, py = line.at(face_columns(0.0, line.length), OPEN_NEAR)
                here = f(px, py)
                if (here < 0.0).any():
                    out.append(step_under(line, float(floor_field(f, px, py, here, seed)[here < 0.0].min()) - SINK, ledge))
    return out


def deck_faces(f, seed, wall, roof):
    """[(points, triangles)] the rock round the room of each bridge over the storey's water, over its ledge (slabs_of()): upright faces up to a
    built room's ceiling, which they come forward to meet at the side, where no room of its storey lies beside it, open where the cave's hollow goes on past the side, down to the
    `roof` built there; and up to the floor of a room beside it."""
    out = []
    for deck in decks_of(f):
        ledge, over = under(deck, f.storey), rooms.over_base(deck, f.storey) + BUILT_CEILING
        out += mouth_feet(f, deck, ledge, seed)
        for step, side, beside in sides_of(f.place, deck):
            line = joins.Side(side, step)

            def back(along, h, line=line, over=over, flat=beside is not None):
                if flat:
                    return np.full(np.shape(along), -JAMB_OFF)
                deep = np.maximum(joins.relief(line, along, h, seed, joins.solid_depth(f, line, along)), 0.0)
                return (JAMB_OFF + deep) * np.clip((over - h) / HIGH_STEP, 0.0, 1.0) - JAMB_OFF

            if beside is not None:
                stretches, top = [((0.0, line.length), True)], rooms.over_base(beside, f.storey)
            else:
                t, holes, _crossed = fields.hollows(f, side, step, ())
                runs, gaps = jamb_runs(f, side, step, wall, tuple(float(t[i] + t[j - 1]) / 2.0 for i, j in holes))
                stretches, top = [(run, True) for run in runs] + [(gap, False) for gap in gaps], over
            for (a, b), solid in stretches:
                if b - a < 1e-3 or top <= ledge:
                    continue
                along = face_columns(a - (JAMB_OFF if a <= 0.0 else 0.0), b + (JAMB_OFF if b >= line.length else 0.0))
                high = np.full(len(along), top)
                px, py = line.at(along, JAMB_OFF)
                here = f(px, py)
                if solid:
                    deep_x, deep_y = line.at(along, joins.RELIEF)
                    rock = np.minimum(rock_top(f, px, py, here, seed)[0], rock_top(f, deep_x, deep_y, f(deep_x, deep_y), seed)[0])
                    low = np.where(here < 0.0, ledge, np.minimum(rock, ledge) - SINK)
                else:
                    met = roof_along(roof, line, along) - LINTEL_LAP
                    low = np.where(np.isfinite(met), np.clip(met, ledge, top), ledge)
                out.append(rock_face(line, along, low, high, face_rows(low, high), back))
    return out


def hollow_behind(f, line, runs):
    """[(a, b)] the parts of the jamb's `runs` along a built room's side that the cave's hollow lies against: the cave's wall is left out
    there (open_at()), and the jamb faces the built room alone."""
    out = []
    for a, b in runs:
        t = np.linspace(a, b, max(2, int(np.ceil((b - a) / JAMB_STEP)) + 1))
        open_ = f(*line.at(t, OPEN_NEAR)) < OPEN_NEAR
        edges = np.flatnonzero(np.diff(np.concatenate([[False], open_, [False]]).astype(int)))
        out += [(max(a, float(t[i]) - OPEN_NEAR), min(b, float(t[j - 1]) + OPEN_NEAR)) for i, j in zip(edges[::2], edges[1::2], strict=True)]
    return out


def jambs(f, seed=SEED, wall=None, cuts=(), rows=None):
    from bake.cave_shell.ways import shaft_boxes
    low, high, sills = ([], [], 0), ([], [], 0), ([], [], 0)

    def added(part, v, tri):
        vs, ts, at = part
        return vs + [v], ts + [tri + at], at + len(v)

    def strip(part, *face):
        return added(part, *rock_face(*face))

    columns, rows_to, roof_at = face_columns, face_rows, functools.partial(lintel_at, f, seed=seed)

    def ground_at(x, y):
        return floor_field(f, x, y, f(x, y), seed)

    def headed(part, line, along, bottom):
        """`part` with the face over a built room's side from `bottom` to the cave's roof behind it, and the lip over its ceiling's edge."""
        looks = [line.at(along, deep) for deep in (JAMB_OFF, OPEN_NEAR)]
        roof = np.max([roof_at(*at) for at in looks] + [heights(f, *at)[1] for at in looks], axis=0) + LINTEL_LAP
        arched = np.max([roof_at(*line.at(along, deep)) for deep in ARCH_LOOKS], axis=0) + 2.0 * LINTEL_LAP
        vault = np.maximum(np.maximum(roof, arched), bottom)
        if (vault > bottom + 1e-3).any():
            v, tri = rock_face(line, along, bottom, vault, rows_to(bottom, vault), lambda along, _h: np.full(np.shape(along), JAMB_OFF))
            part = added(part, v, tri[:, ::-1])
        return added(part, *rock_lid(line, along, roof))

    shafts = [box for _k, box in shaft_boxes(f.place, f.storey)]
    if rows is None:
        rows = [(step, side, built.floor, ways, framed_side(f, side, built) or worked_side(f, side, step, built), bool(ways), along_a_deck(f, side, step),
                 0.0 if built.id in f.place.banks else joins.PROUD, True, arch_of(f, side, built)) for step, side, built, ways in fields.closing_rows(f.place, f.storey)]
    for step, side, ground, ways, framed, rough, thin, proud, lined, arch in rows:
        if f.window is not None and not (side[0] <= f.window[2] and side[2] >= f.window[0] and side[1] <= f.window[3] and side[3] >= f.window[1]):
            continue
        line = joins.Side(side, step)
        runs, gaps = jamb_runs(f, side, step, wall, ways)
        gaps, feet = [(a, b) for a, b in gaps if b - a >= 1e-3], []
        over = ground + BUILT_CEILING
        crest = isles.crest(f, side)

        knees = (ground, ground + joins.FOOT_RISE) if lined else ()

        def back(along, h, framed=framed, rough=rough, line=line, thin=thin, proud=proud, ground=ground, lined=lined):
            if framed or not rough:
                return np.full(np.shape(along), -JAMB_OFF if thin else 0.0)
            deep = joins.relief(line, along, h, seed, joins.solid_depth(f, line, along), proud) * openings.calm(isles.of(f), *line.at(along, 0.0))
            if thin:
                return np.minimum(deep, 0.0) - JAMB_OFF
            return joins.footed(deep, h - ground) if lined else deep

        hollow = hollow_behind(f, line, runs) if lined else []

        def backed(part, face, line=line, step=step, hollow=hollow):
            v, tri = face
            part = added(part, v, tri)
            mid = ((v[:, 0] - line.x0) * line.ux + (-v[:, 2] - line.y0) * line.uy)[tri].mean(axis=1)
            behind = np.zeros(len(tri), bool)
            for a, b in hollow:
                behind |= (mid > a) & (mid < b)
            if not behind.any():
                return part
            used, corners = np.unique(tri[behind], return_inverse=True)
            return added(part, v[used] + np.array([step[0], 0.0, -step[1]]) * JAMB_OFF, corners.reshape(-1, 3)[:, ::-1])

        stood = []
        for a, b in runs:
            if b - a < 1e-3:
                continue
            along = columns(a, b)
            stood.append(along)
            px, py = line.at(along, JAMB_OFF)
            top, _m, fl, _ce = rock_top(f, px, py, f(px, py), seed)
            fl = np.minimum(water_bed(f, px, py, fl), ground)
            low = backed(low, rock_face(line, along, fl - SINK, top + JAMB_OVER if crest is None else np.full(len(along), over), LOW_ROWS, back, knees))
            crown = np.maximum(over, top + JAMB_OVER)
            if crest is None and (crown > top + JAMB_OVER + 1e-3).any():
                high = backed(high, rock_face(line, along, top + JAMB_OVER, crown, LOW_ROWS if framed else rows_to(top, crown), back))
        for a, b in hollow if crest is None else []:
            along = columns(a, b)
            px, py = line.at(along, JAMB_OFF)
            high = headed(high, line, along, np.maximum(over, rock_top(f, px, py, f(px, py), seed)[0] + JAMB_OVER))
        for a, b in gaps:
            along = columns(a, b)
            stood.append(along)
            px, py = line.at(along, JAMB_OFF)
            roof = np.minimum(roof_at(px, py), over)
            closed = arch is not None and crest is None
            if closed:
                foot = float(min(ground, ground_at(px, py).min(), heights(f, px, py)[0].min())) - SINK
                crown = max([over] + [float(roof_at(*line.at(along, deep)).max()) + 2.0 * LINTEL_LAP for deep in ARCH_LOOKS])
                for v, tri in rock_round_arch(line, (a, b), arch, foot, crown, seed):
                    cap = rock_top(f, v[:, 0], -v[:, 2], f(v[:, 0], -v[:, 2]), seed)[0] + JAMB_OVER
                    covered = (v[tri, 1] <= cap[tri]).all(axis=1)
                    low, high = added(low, v, tri[covered]), added(high, v, tri[~covered])
            elif (over > roof).any():
                high = strip(high, line, along, roof, np.full(len(along), over), LOW_ROWS if framed else rows_to(roof, over), back)
            if crest is None:
                high = headed(high, line, along, np.full(len(along), crown if closed else over))
            sills = added(sills, *joins.sill(line, (a, b), ground_at, ground, joins.sill_reach(line, (a, b), shafts)))
            for span, reach in joins.corners(f, line, (a, b), shafts):
                sills = added(sills, *joins.sill(line, span, ground_at, ground, reach, 0.0))
            if (np.maximum(ground_at(px, py), heights(f, px, py)[0]) < ground - joins.SILL_LEVEL).all():
                feet.append(float(ground_at(*line.at(columns(max(a - WALL_REACH, 0.0), min(b + WALL_REACH, line.length)), JAMB_OFF)).min()) - SINK)
            if framed:
                continue
            foot = float(min(ground, heights(f, px, py)[0].min())) - joins.LIP_FOOT
            made = joins.lip(f, line, (a, b), [w for w in ways if a <= w <= b], foot, ground, lambda x, y, over=over: np.minimum(roof_at(x, y), over), seed, JAMB_OFF, over, proud)
            if made is None:
                continue
            v, tri = made
            cap = rock_top(f, v[:, 0], -v[:, 2], f(v[:, 0], -v[:, 2]), seed)[0] + JAMB_OVER
            covered = (v[tri, 1] <= cap[tri]).all(axis=1)
            low, high = added(low, v, tri[covered]), added(high, v, tri[~covered])
        if crest is not None and crest > over and stood:
            along = np.unique(np.concatenate(stood))
            sill, up = np.full(len(along), over), np.full(len(along), crest)

            def hooded(at, h, back=back, line=line, over=over, crest=crest):
                return back(at, h) + joins.hood(line, at, h, over, crest, seed) * openings.calm(isles.of(f), *line.at(at, 0.0))

            v, tri = strip(([], [], 0), line, along, sill, up, rows_to(sill, up), hooded)[:2]
            v, tri = v[0], tri[0]
            cap = rock_top(f, v[:, 0], -v[:, 2], f(v[:, 0], -v[:, 2]), seed)[0] + JAMB_OVER
            covered = (v[tri, 1] <= cap[tri]).all(axis=1)
            low, high = added(low, v, tri[covered]), added(high, v, tri[~covered])
        for cut in cuts if ways else ():
            turned = turned_to_jamb(line, cut, runs, back, 0.0 if framed else joins.CUT_LAP)
            if turned is not None:
                low, high = added(low, *turned[0]), added(high, *turned[1])
        if feet:
            low = added(low, *step_under(line, min(feet), ground))
    empty = (np.zeros((0, 3)), np.zeros((0, 3), int))
    return tuple((np.concatenate(vs), np.concatenate(ts)) if vs else empty for vs, ts, _at in (low, high, sills))


def fronts(f):
    return openings.fronts(isles.of(f), [side for _step, side, _built, _ways in fields.closing_rows(f.place, f.storey)])


def outward_faces(f, seed=SEED):
    level = isles.floor_of(f)
    rows = [(step, side, level, (), False, True, False, joins.PROUD, False, None) for step, side in fronts(f)]
    low, high, _sills = jambs(f, seed, None, rows=rows)
    return low, high


def joined_part(part, more):
    return (np.concatenate([part[0], more[0]]), np.concatenate([part[1], more[1] + len(part[0])])) if len(more[1]) else part


def seam_roofs(f):
    """{built room id: {side index (rooms.SIDES): [units over its floor the shell's jambs and lintel rise to (jambs()), the highest the cave's
    roof stands over the hollow along that side]}} of the storey's closing rows: between the two the built room's own ceiling closes its side
    (room_ceiling.gd plan_for())."""
    out = {}
    for step, (x0, y0, x1, y1), built, _ways in fields.closing_rows(f.place, f.storey):
        t = np.linspace(0.0, 1.0, int(np.ceil(np.hypot(x1 - x0, y1 - y0) / JAMB_STEP)) + 1)
        px, py = x0 + (x1 - x0) * t + step[0] * JAMB_OFF, y0 + (y1 - y0) * t + step[1] * JAMB_OFF
        F = f(px, py)
        if not (F < 0.0).any():
            continue
        roof = roof_field(f, px, py, F, heights(f, px, py)[1], seed_of(f))
        side = str(next(i for i, name in enumerate(rooms.SIDES) if rooms.STEP[name] == (int(step[0]), int(step[1]))))
        sides = out.setdefault(str(built.id), {})
        high = max(float(roof[F < 0.0].max()) - built.floor, sides.get(side, [0.0, 0.0])[1])
        sides[side] = [BUILT_CEILING, round(high, 2)]
    return out


def open_quads(first, rows, n):
    """quads() of a strip that does not close on itself: no quad from its last column back to its first."""
    tri = quads(first, rows, n)
    column = np.tile(np.repeat(np.arange(n), 2), rows)      # the column each quad (two triangles, quads()' order) starts at
    return tri[column != n - 1]     # (read off the corners, a strip of two columns lost its only quad too: FIX.796's world dry run)


def without_open(tri, first, n, gap):
    """A loop's band triangles without those between two of its points on an opening (a triangle of a band touches points k and k + 1)."""
    if not gap.any() or not len(tri):
        return tri
    return tri[~gap[(tri - first) % n].all(axis=1)]


def hollow_beyond(f, side, step, end=fields.STUB_PAST):
    past = np.arange(end - CAP_SHORT, end + CAP_WANDER, GRID / 2)
    return bool((f(side[0] + step[0] * past, side[1] + step[1] * past) < 0).all())


def past_blind_end(f, px, py):
    on = np.zeros(np.shape(px), bool)
    for (bx, by), (dx, dy), wide, end in getattr(f, "blind_ends", []):
        if hollow_beyond(f, (bx, by), (dx, dy), end):
            continue
        past = (px - bx) * dx + (py - by) * dy - end
        aside = np.abs((px - bx) * dy - (py - by) * dx)
        short, far = (CAP_SHORT, CAP_WANDER) if end > 0.0 else (CAP_ROUND, -end)
        on |= (past > -short) & (past < far) & (aside < wide + CAP_ASIDE)
    return on


def at_cap(tri, first, on):
    end = on[(tri - first) % len(on)].all(axis=1) if len(tri) else np.zeros(0, bool)
    return tri[~end], tri[end]


LEAN_SCAN, LEAN_STEP, LEAN_SHARE = 6.0, 0.25, 0.8   # units in from a wall its lean's room is looked for, between the looks, share of it taken


def lean_room(f, px, py, nx, ny):
    """How far a wall may lean in at each outline point: LEAN_SHARE of the way in to where the hollow is deepest along it (the middle between
    two walls). Two walls leaning in past it crossed, and the ceiling between their heads turned over (FIX.796 step 3, a tall room's passage)."""
    t = np.arange(0.0, LEAN_SCAN + 1e-9, LEAN_STEP)
    depth = -f(px[:, None] - nx[:, None] * t[None, :], py[:, None] - ny[:, None] * t[None, :])
    deepest = np.argmax(depth, axis=1)
    return np.where(deepest == len(t) - 1, np.inf, t[deepest] * LEAN_SHARE)


def evened(px, py, room):
    """`room` to lean along a wall's points, growing from each point to the next by no more than the wall runs between them: past the end of a
    narrow way it leapt from the way's half to none at all, and the wall's head swung across the corner of the rock opposite."""
    room = np.array(room, float)
    if len(room) < 2 or not np.isfinite(room).any():
        return room
    step = np.hypot(np.roll(px, -1) - px, np.roll(py, -1) - py)
    along = np.concatenate([[0.0], np.cumsum(np.tile(step, 3))[:-1]])
    thrice = np.tile(room, 3)
    onward = np.minimum.accumulate(thrice - along) + along
    back = np.minimum.accumulate((thrice + along)[::-1])[::-1] - along
    return np.minimum(onward, back)[len(room):2 * len(room)]


def off_built_push(f, px, py, nx, ny, push):
    """`push` held so that no wall point stands inside a built room of the storey (its kit walls and floor stay there): a bump of the rock
    pushed back to the outline, which keeps out of the room (fields: a built room is rock last)."""
    if not f.built:
        return push
    inside = in_built(f, px - nx * push, py - ny * push)
    push = np.where(inside, np.maximum(push, 0.0), push)
    inside = in_built(f, px - nx * push, py - ny * push)
    return np.where(inside, 0.0, push)


def drawn_in(push, to, weight):
    """`push` led in as far as `to` by `weight`: a wall that stands in further stays, and where the weight is 0 so does one standing back."""
    return push + weight * np.maximum(to - push, 0.0)


def column_bounds(px, py, nx, ny, apart=0.0):
    """(low, high) of each loop point's push along its normal: the half-planes through the middle of the edges either side of it, squared
    to the loop's outward normal there, and the bisectors to the nearest other point not its neighbours, so each point stays on its own
    side and the loop's columns keep their order and stay apart at every height: those of two walls by `apart`, where their feet stand so
    far apart."""
    nx_next, ny_next = np.roll(nx, -1), np.roll(ny, -1)
    wx, wy = -(ny + ny_next), nx + nx_next
    size = np.maximum(np.hypot(wx, wy), 1e-6)
    wx, wy = wx / size, wy / size
    ex, ey = np.roll(px, -1) - px, np.roll(py, -1) - py
    if len(px) > 1 and not np.all(ex * ex + ey * ey > 0.0):
        raise ValueError("a cave wall's loop holds one point twice at (%.3f, %.3f)" % (px[np.argmin(ex * ex + ey * ey)], py[np.argmin(ex * ex + ey * ey)]))
    along, span = wx * nx + wy * ny, wx * ex + wy * ey
    low, high = np.full(len(px), -np.inf), np.full(len(px), np.inf)
    forward, backward = along > 0, along < 0
    low[forward] = -span[forward] / (2.0 * along[forward])
    high[backward] = span[backward] / (-2.0 * along[backward])
    wx, wy = np.roll(wx, 1), np.roll(wy, 1)
    back_x, back_y = px - np.roll(px, 1), py - np.roll(py, 1)
    along, span = wx * nx + wy * ny, wx * back_x + wy * back_y
    forward, backward = along > 0, along < 0
    high[forward] = np.minimum(high[forward], span[forward] / (2.0 * along[forward]))
    low[backward] = np.maximum(low[backward], span[backward] / (2.0 * along[backward]))
    count = len(px)
    if count > 3:
        nearest = np.zeros(count, np.int64)
        for start in range(0, count, 512):
            rows = np.arange(start, min(count, start + 512))
            dx = px[None, :] - px[rows, None]
            dy = py[None, :] - py[rows, None]
            d2 = dx * dx + dy * dy
            for offset in (-1, 0, 1):
                d2[np.arange(len(rows)), (rows + offset) % count] = np.inf
            nearest[rows] = np.argmin(d2, axis=1)
        ex, ey = px[nearest] - px, py[nearest] - py
        sq = ex * ex + ey * ey
        if not np.all(sq > 0.0):
            raise ValueError("a cave wall's loop touches itself at (%.3f, %.3f)" % (px[np.argmin(sq)], py[np.argmin(sq)]))
        far = np.sqrt(sq)
        sq = far * np.where(far > apart, far - apart, far)
        along = nx * ex + ny * ey
        forward, backward = along > 0, along < 0
        low[forward] = np.maximum(low[forward], -sq[forward] / (2.0 * along[forward]))
        high[backward] = np.minimum(high[backward], sq[backward] / (-2.0 * along[backward]))
        along = nx[nearest] * ex + ny[nearest] * ey
        forward, backward = along > 0, along < 0
        np.minimum.at(high, nearest[forward], sq[forward] / (2.0 * along[forward]))
        np.maximum.at(low, nearest[backward], sq[backward] / (2.0 * along[backward]))
    return low, high


def leaning(t, tall, natural):
    """How far a wall leans into the cave at the share `t` of its height: its foot and its head, and the dome of a tall natural cave."""
    lean = natural * (FOOT_LEAN * (1 - t) ** 3 + HEAD_LEAN * t ** 2.5) + (1 - natural) * (0.1 * (1 - t) ** 3 + 0.3 * t ** 3)
    return lean + natural * DOME * np.maximum(tall - 5.0, 0.0) * t ** 2


def in_bounds(push, low, high):
    """`push` led smoothly towards column_bounds()' `low` and `high`, which it never reaches."""
    bound = np.where(push > 0, high, low)
    finite = np.isfinite(bound)
    safe = np.where(finite, bound, 1.0)
    return np.where(finite, safe * np.tanh(push / safe), push)


class WallLine(NamedTuple):
    """What a loop's points know of their wall: place and normal, floor and height, finish, tunnel and opening, room to lean, bounds."""
    px: np.ndarray
    py: np.ndarray
    nx: np.ndarray
    ny: np.ndarray
    floor: np.ndarray
    tall: np.ndarray
    natural: np.ndarray
    rough: np.ndarray
    notch: np.ndarray
    half: np.ndarray
    tunnel: np.ndarray
    arch: np.ndarray
    kept: np.ndarray
    clear: np.ndarray
    room: np.ndarray
    low: np.ndarray
    high: np.ndarray
    free: np.ndarray


def wall_row(f, line, seed, h):
    """The points of the wall along `line` at the heights `h`, leaned and roughened."""
    px, py, nx, ny, fl, tall = line[:6]
    t = np.clip((h - fl + SINK) / np.maximum(tall + SINK, 0.1), 0.0, 1.0)
    lean = leaning(t, tall, line.natural) * line.free
    bump = (value_noise(px / 2.9 + h * 0.21 + seed, py / 2.9 - h * 0.17) - 0.5) * 1.6 \
        + (value_noise(px / 1.1 + 5.3, py / 1.1 + h * 0.6) - 0.5) * 0.5
    push = (lean + line.rough * (bump + shelf(px, py, h) * SHELF_DEPTH) * (0.4 + 0.6 * np.sin(np.pi * t)) - line.notch * water_lines(h - fl)) * line.kept
    up = np.clip((t - TUNNEL_SPRING) / (1.0 - TUNNEL_SPRING), 0.0, 1.0)
    push = drawn_in(push, line.half * TUNNEL_CURVE * round_arch(up), line.tunnel * line.kept)
    push = drawn_in(push, arch_push(px, py, h, fl, tall, line.room / LEAN_SHARE, seed, line.free), line.arch)
    push = push + isles.upper(f, px, py, h - fl) * line.kept * openings.calm(isles.of(f), px, py)
    push = np.minimum(np.minimum(push, line.room), line.clear)
    push = off_built_push(f, px, py, nx, ny, push)
    push = in_bounds(push, line.low, line.high)
    return np.stack([px - nx * push, h, -(py - ny * push)], axis=1)


def wall_line(f, px, py, nx, ny, fl, tall, throats, bounds, room=np.inf):
    """The WallLine of a loop's points, its openings `throats` rounded by the wall itself."""
    natural, fine, notch = f.blends(px, py, ("soft", "fine", "notch"))
    arched = (1.0 - by_void(f, px, py)) * (1.0 - at_way_ends(f, px, py)) * (1.0 - upright_by_opening(f, px, py)) \
        * (1.0 - at_mouth_lines(f, px, py))
    clear = np.minimum(lean_off_arrows(f, px, py), lean_off_collars(f, px, py))
    tunnel, half, _bowl = f.tunnelled(px, py)
    arch = at_openings(px, py, nx, ny, throats) * arched
    return WallLine(px, py, nx, ny, fl, tall, natural, fine / fields.FINISHES["natural"].fine, notch, half, tunnel, arch,
                    arched * (1.0 - at_necks(f, px, py)), clear, evened(px, py, np.minimum(lean_room(f, px, py, nx, ny), room)), *bounds,
                    1.0 - worked.straight(f.worked_off(px, py)) if f.worked else np.ones(np.shape(px)))


def unparted_line(f, px, py, nx, ny):
    """The wall_line() of the rooms alone, no brow parting two ceilings (unparted())."""
    fl, ce = unparted(f, px, py)
    fl = water_bed(f, px, py, fl)
    return wall_line(f, px, py, nx, ny, fl, ce - fl, f.kept("throats", lambda: fields.throats(f.place, f.storey)), column_bounds(px, py, nx, ny))


def standing(f, line, seed):
    """(`line` on the ground it comes to stand on, how much higher that lies than at its outline, the wall's foot there): a wall leaning in over a
    ramp (ramped(), graded()) stands on the ground it reaches, and its head as high over that ground as the roof beside it (roof_over()). Read
    at the outline alone, a steep side passage's ground stood over the roof there."""
    level = unparted(f, line.px, line.py)[0]

    def ground_at(row):
        return floor_field(f, row[:, 0], -row[:, 2], f(row[:, 0], -row[:, 2]), seed)

    def raised(row):
        return unparted(f, row[:, 0], -row[:, 2])[0] - level

    near = line._replace(floor=line.floor + raised(wall_row(f, line, seed, line.floor - SINK)))
    sunk = near.floor - SINK
    foot = wall_row(f, near, seed, np.maximum(ground_at(wall_row(f, near, seed, sunk)), sunk))
    rise = raised(foot)
    foot[:, 1] = np.maximum(ground_at(foot), line.floor + rise - SINK)
    return line._replace(floor=line.floor + rise), rise, foot


class Mouths(NamedTuple):
    """The brows of a storey's plan mesh (brows.laid()): the cuts, the brows, the cut in whose passage each plan point's roof lies (-1: none),
    the outline's loops by plan point, every plan point where the outline's softened line or the brow's own has it, the cut at each point a brow ends on, and
    the roof's own plan mesh, cut along the brows: points, triangles, the plan mesh's triangle each was cut from."""
    cuts: list
    laid: list
    way: np.ndarray
    rings: list
    soft: np.ndarray
    ends: dict
    pts: np.ndarray
    tri: np.ndarray
    parents: np.ndarray


def mouths_of(f, pts, tri, rings, loops):
    """The Mouths of a plan mesh whose outline's loops `rings` run softened along `loops`. Every cut has its brow, since heights() lowers the
    roof by the same cuts: one that cannot be laid stops the bake and is named."""
    laid, way, pts, tri, parents = brows.laid(brow_cuts(f), pts, tri, rings, bool(f.worked))
    bare = sorted(set(range(len(brow_cuts(f)))) - {brow.cut for brow in laid})
    if bare:
        raise ValueError("no brow over the mouth of %s: its roof would hang without a wall" % ", ".join(
            "%s to %s at %s, %s" % (f.members[cut.room].id, f.members[cut.other].id if cut.other >= 0 else "a way out", cut.x, cut.y)
            for cut in (brow_cuts(f)[k] for k in bare)))
    soft = pts.copy()
    for ring, line in zip(rings, loops, strict=True):
        soft[ring] = line
    for brow in laid:
        a, b = soft[brow.chain[0]], soft[brow.chain[-1]]
        along = np.hypot(*(pts[brow.chain] - pts[brow.chain[0]]).T)
        soft[brow.chain] = a + (b - a) * (along / along[-1])[:, None]
    return Mouths(brow_cuts(f), laid, way, rings, soft, {int(p): brow.cut for brow in laid for p in brow.chain[[0, -1]]}, pts, tri,
                  parents)


class Faces(NamedTuple):
    """How the wall faces along the rooms' own outlines, which run over their brows: by plan point, the way out into the rock at a brow's
    points, and how far a point there may be pushed either way (column_bounds()), without end away from them; `room`, how
    far a point may lean before it meets the wall across a brow's end, without end where there is none."""
    normal: np.ndarray
    bounds: np.ndarray
    room: np.ndarray


def room_outlines(mouths, rings):
    """[(points, which of them stand on the room's own brows, which on one of a higher room beside it)] of the rooms whose roof has a brow, the
    room on the left: along `rings`, the loops with the cave on their left, and straight over each mouth between a brow's two ends."""
    after = {}
    for ring in rings:
        after.update(zip(ring.tolist(), np.roll(ring, -1).tolist(), strict=True))
    own = {int(brow.chain[0]): brow.chain for brow in mouths.laid}
    higher = {int(brow.chain[-1]): brow.chain[::-1] for brow in mouths.laid}
    out, met = [], set()
    for start in [*own, *higher]:
        if start in met:
            continue
        runs, at = [], start
        while not runs or at != start:
            side = 1 if at in own else 2 if at in higher else 0
            run = own.get(at, higher.get(at, np.array([at])))
            met.add(at)
            runs.append(np.stack([run, np.full(len(run), side)], axis=1))
            at = after[int(run[-1])]
        loop = np.concatenate(runs)
        first = np.unique(loop[np.argsort(loop[:, 1] == 2, kind="stable"), 0], return_index=True)[1]
        loop = loop[np.sort(np.argsort(loop[:, 1] == 2, kind="stable")[first])]
        out.append((loop[:, 0], loop[:, 1] == 1, loop[:, 1] == 2))
    return out


def faces_of(mouths, rings, normals):
    """The Faces of a storey whose walls run along `rings`, facing `normals` (a row a point, for each ring): over a mouth the wall faces square
    to the line between its two ends, and round each end it turns evenly into the wall beside it."""
    normal, bounds = np.zeros((len(mouths.pts), 2)), np.full((len(mouths.pts), 2), [-np.inf, np.inf])
    room = np.full(len(mouths.pts), np.inf)
    for ring, facing in zip(rings, normals, strict=True):
        normal[ring] = facing
    for loop, own, higher in room_outlines(mouths, rings):
        step = np.roll(mouths.soft[loop], -1, axis=0) - mouths.soft[loop]
        side = np.stack([step[:, 1], -step[:, 0]], axis=1) / np.hypot(*step.T)[:, None]
        over = own | higher
        out, square = normal[loop], (side + np.roll(side, 1, axis=0))[over]
        out[over] = square / np.hypot(*square.T)[:, None]
        even = outline.smooth(out, RIM_EVEN)
        near = outline.smooth(own.astype(float), RIM_EVEN) > 0.0
        out[near] = even[near] / np.hypot(*even[near].T)[:, None]
        normal[loop[~higher]] = out[~higher]
        bounds[loop[~higher]] = np.stack(column_bounds(*mouths.soft[loop].T, *out.T), axis=1)[~higher]
        for side, other in ((over, ~over), (~over, over)):
            mine = side & ~higher
            away = mouths.soft[loop[mine]][:, None] - mouths.soft[loop[other]][None, :]
            facing = (away * out[mine][:, None]).sum(axis=2)
            apart = np.abs(np.flatnonzero(mine)[:, None] - np.flatnonzero(other)[None, :])
            facing[((apart == 1) | (apart == len(loop) - 1)) & over[mine][:, None]] = 0.0
            middle = np.where(facing > 0.0, (away ** 2).sum(axis=2) / (2.0 * np.maximum(facing, 1e-12)), np.inf).min(axis=1)
            room[loop[mine]] = np.minimum(room[loop[mine]], LEAN_SHARE * middle)
    return Faces(normal, bounds, room)


class Stood(NamedTuple):
    """The wall's column at a brow's end: its points from foot to head, the row that meets the passage's roof, its line and place there."""
    points: np.ndarray
    meets: int
    line: WallLine
    column: int


def mouth_edges(mouths, ids, meets):
    """[(column at a brow's end, the column beside it in the passage, whether that one is the next, the row the passage's roof meets)] of a
    loop `ids`, the cave on its left."""
    out = []
    starts = {int(brow.chain[0]) for brow in mouths.laid}
    for c, rung in meets.items():
        onward = int(ids[c]) in starts
        out.append((c, (c + 1 if onward else c - 1) % len(ids), onward, rung))
    return out


def parted_at_mouths(low, high, low_n, high_n, n, rows, edges):
    """A loop's band triangles, `low` and `high`, with those between a brow's end and the wall beside it in the passage laid anew: the
    passage's whole wall against the end's column up to the passage's roof."""
    for c, beside, onward, rung in edges:
        low = low[~np.isin((low - low_n) % n, (c, beside)).all(axis=1)]
        high = high[~np.isin((high - high_n) % n, (c, beside)).all(axis=1)]

        def between(first, upto, whole):
            end = [(first + r * n + c, r / max(upto, 1)) for r in range(upto + 1)]
            wall = [(first + r * n + beside, r / whole) for r in range(whole + 1)]
            return np.array(brows.seam(*((end, wall) if onward else (wall, end))), dtype=int).reshape(-1, 3)

        low = np.concatenate([low, between(low_n, LOW_ROWS, LOW_ROWS)])
        high = np.concatenate([high, between(high_n, rung - LOW_ROWS, rows)])
    return low, high


def brow_wall(f, mouths, brow, stood, faces, seed):
    """(points, triangles, ([its foot on the passage's roof], [its head at the room's], a row a point of the brow's chain)) of the wall over
    a mouth: wall_row()'s, column by column along the straight line between the two ends' columns, sharing their points."""
    first, last = stood[int(brow.chain[0])], stood[int(brow.chain[-1])]
    chain = brow.chain[1:-1]
    n = len(chain)
    (px, py), (nx, ny), (low, high) = mouths.soft[chain].T, faces.normal[chain].T, faces.bounds[chain].T
    none, way, room = np.zeros(n), np.full(n, brow.cut), np.full(n, brows.before(brow.cut))
    fl, ce = heights(f, px, py, room)
    line = wall_line(f, px, py, nx, ny, water_bed(f, px, py, fl), ce - fl, [], (low, high), faces.room[chain])._replace(half=none, tunnel=none)

    def edge(level, passage):
        at = wall_row(f, line, seed, level)
        x, y = at[:, 0], -at[:, 2]
        at[:, 1] = roof_field(f, x, y, f(x, y), heights(f, x, y, passage)[1], seed)
        return at

    foot, head = edge(heights(f, px, py, way)[1], way), edge(ce, room)
    rows = max(int(np.ceil(float(np.max(head[:, 1] - foot[:, 1])) / HIGH_STEP)), 1)
    middle = [wall_row(f, line, seed, foot[:, 1] + (head[:, 1] - foot[:, 1]) * r / rows) for r in range(1, rows)]
    grid = np.stack([foot, *middle, head])
    ends = [end.points[end.meets:] for end in (first, last)]
    points = np.concatenate([grid.reshape(-1, 3), *ends])

    def column(k):
        return [(r * n + k, r / rows) for r in range(rows + 1)]

    def end_column(start, points):
        size = np.maximum(points[-1, 1] - points[0, 1], 1e-9)
        return [(start + r, float((points[r, 1] - points[0, 1]) / size)) for r in range(len(points))]

    left = end_column((rows + 1) * n, ends[0])
    right = end_column((rows + 1) * n + len(ends[0]), ends[1])
    tri = np.concatenate([open_quads(0, rows, n).reshape(-1, 3), brows.seam(left, column(0)), brows.seam(column(n - 1), right)])
    return points, tri.astype(int), (np.stack([ends[0][0], *foot, ends[1][0]]), np.stack([ends[0][-1], *head, ends[1][-1]]))


def faced(f, line, mine, ids):
    """(x, y, the way out into the rock (x, y), `mine`, `ids`, each one's place in `line`) of a loop's points, run with the cave on its left."""
    px, py = line[:, 0], line[:, 1]
    e = 0.05
    gx = (f(px + e, py) - f(px - e, py)) / (2 * e)
    gy = (f(px, py + e) - f(px, py - e)) / (2 * e)
    size = np.maximum(np.hypot(gx, gy), 1e-6)
    nx, ny = gx / size, gy / size
    tx, ty = np.roll(px, -1) - np.roll(px, 1), np.roll(py, -1) - np.roll(py, 1)
    turn = slice(None, None, -1 if float(np.sum(tx * -ny + ty * nx)) < 0 else 1)
    return tuple(row[turn] for row in (px, py, nx, ny, mine, ids, np.arange(len(px))))


def walls(f, loops, own, seed, mouths, cuts=None):
    """(the wall up to the rock's top), (the wall above it, seen only from inside), (the rim from the top out to the cap), [each loop's foot],
    [each loop's head]. No wall stands
    across a way leaving the shell: along a built room's side it crosses the band is left out (open_at()) and its cut ends stand upright
    on the side (upright_by_opening(), the jamb going on from there), at a way out's flat end it stands upright (at_way_ends()); and no
    wall point stands inside a built room (off_built_push()), nor its rim (rim_off_built()).
    `own`: [bool] per loop, its points outline.cells() gave it. The rim's outer edge goes out from those alone, the points finer() put
    between them lying on it: how far the rim reaches does not turn on how finely the line is cut (rim_unfolded() narrowed it to nothing
    round a neck's end, a slot open to the floor).
    FIX.796 step 3: a loop's foot (its first row) stands on the cave's ground and its head (its last row) is the ceiling's edge: each a point
    of the loop's, in the loop's own order, that the floor and the ceiling take as their outer edge (hollow()). Lean and bump move them for
    both; column_bounds() keeps a point within its neighbours' half-planes, led by a smooth bound that never reaches them, so neighbouring
    columns never cross.
    At a brow (`mouths`, Mouths) the wall goes on over the mouth from the column at its one end to the column at the other (brow_wall());
    where the passage's roof meets an end's column under the rock's top, the lower wall ends there, as it does beside it in the passage."""
    from bake.tiles import pack
    low_v, low_i, high_v, high_i, rim_v, rim_i, feet, heads = [], [], [], [], [], [], [], []
    low_end, high_end = [], []
    low_n = high_n = rim_n = 0
    stood = {}
    lines = [faced(f, lp, mine, ids) for lp, mine, ids in zip(loops, own, mouths.rings, strict=True)]
    faces = faces_of(mouths, [line[5] for line in lines], [np.stack(line[2:4], axis=1) for line in lines])
    for px, py, nx, ny, mine, ids, order in lines:
        n = len(px)
        ends = [(int(c), mouths.ends[int(ids[c])]) for c in np.flatnonzero(np.isin(ids, list(mouths.ends)))]
        way = mouths.way[ids]
        way[[c for c, _k in ends]] = [brows.before(k) for _c, k in ends]
        under_brows, rise, foot = standing(f, unparted_line(f, px, py, nx, ny), seed)
        line = under_brows
        fl, ce = (level + rise for level in heights(f, px, py, way))
        # the wall rises to the rock's top, never past its cap (rock_top()): where the rock rolls down at its edge (a way leaving the shell
        # near it, a hidden way's patch at its far end) the wall and its rim stood at full height over nothing (FIX.655: flaps at 110035)
        top = np.minimum(np.minimum(fl + f.place.top, ce), rock_top(f, px, py, f(px, py), seed, fl, ce)[0])
        under = {c: float(heights(f, px[[c]], py[[c]], np.array([k]))[1][0] + rise[c]) for c, k in ends}
        for c, roof in under.items():
            top[c] = min(top[c], roof)
        fl = water_bed(f, px, py, fl)     # by a room of water the wall goes down to its bed, so the water's face meets its rough middle, not its foot
        top = np.maximum(top, fl - SINK + 0.05)
        rim_kept = (1.0 - by_void(f, px, py)) * (1.0 - at_way_ends(f, px, py, bare_ends(f)))
        gap = open_at(f, px, py)
        if mouths.laid:
            nx, ny = faces.normal[ids].T
            bounds = column_bounds(px, py, nx, ny, np.sqrt(3.0) / pack.QUANTUM)
            line = wall_line(f, px, py, nx, ny, fl, ce - fl, f.kept("open_throats", lambda: open_throats(f)),
                             (np.maximum(bounds[0], faces.bounds[ids, 0]), np.minimum(bounds[1], faces.bounds[ids, 1])), faces.room[ids])
            line.arch[[c for c, _k in ends]] = 0.0
        row, base = functools.partial(wall_row, f, line, seed), functools.partial(wall_row, f, under_brows, seed)

        def lower(level, share):
            """A row of the wall under the rock's top, turning from the foot's own line into the brows' over its height (`share` of it)."""
            at = row(level)
            return at if line is under_brows else at + (base(level) - at) * (1.0 - share)

        # where the rock's top rolled down under the ground, the wall is a sliver on it, the floor's edge, its rows a step of the file's grid
        # apart: closer ones fell together there and the sliver folded
        top = np.maximum(top, foot[:, 1] + (LOW_ROWS + 1) / pack.QUANTUM)
        bottom = foot[:, 1]
        low = [foot] + [lower(bottom + (top - bottom) * r / LOW_ROWS, r / LOW_ROWS) for r in range(1, LOW_ROWS + 1)]
        low_v.append(np.concatenate(low))
        cap = past_blind_end(f, px, py)
        low_i.append(without_open(quads(low_n, LOW_ROWS, n), low_n, n, gap))
        low_n += (LOW_ROWS + 1) * n
        rows = int(np.ceil(float(np.max(ce - top)) / HIGH_STEP))
        rows = max(rows, ARCH_ROWS) if rows > 0 and ((line.arch > 0.0) | (line.tunnel > 0.0)).any() else rows
        rows = max(rows, 2) if ends else rows
        column = low
        if rows > 0:
            high = [row(top + (ce - top) * r / rows) for r in range(rows + 1)]
            column = low + high[1:]
            meets = {}
            for c, _k in ends:
                meets[c] = LOW_ROWS
                if under[c] > top[c]:
                    rungs = np.arange(LOW_ROWS + 1, LOW_ROWS + rows)
                    meets[c] = rung = int(rungs[np.argmin(np.abs([column[r][c, 1] - under[c] for r in rungs]))])
                    column[rung][c] = row(np.where(np.arange(n) == c, under[c], column[rung][:, 1]))[c]
            for c, _k in ends:
                stood[int(ids[c])] = Stood(np.array([level[c] for level in column]), meets[c], line, c)
            low_v[-1] = np.concatenate(low)
            high_v.append(np.concatenate(high))
            tri = without_open(quads(high_n, rows, n), high_n, n, gap | in_open(f, px, py, open_mouths.flat(f)))
            low_i[-1], tri = parted_at_mouths(low_i[-1], tri, low_n - (LOW_ROWS + 1) * n, high_n, n, rows, mouth_edges(mouths, ids, meets))
            lit, end = at_cap(tri, high_n, cap)
            high_i.append(lit)
            high_end.append(end)
            high_n += (rows + 1) * n
        low_i[-1], end = at_cap(low_i[-1], low_n - (LOW_ROWS + 1) * n, cap)
        low_end.append(end)
        back = np.empty(n, np.int64)
        back[order] = np.arange(n)
        feet.append(low[0][back])
        if cuts is not None:
            cuts += cut_columns(gap, column)
        heads.append(column[-1][back])
        along = np.concatenate([[0.0], np.cumsum(np.hypot(np.diff(px), np.diff(py)))])
        around = along[-1] + np.hypot(px[0] - px[-1], py[0] - py[-1])
        at = np.flatnonzero(mine)
        rx, ry = rim_edge(f, px[at], py[at], nx[at], ny[at], RIM * rim_kept[at])
        ox = np.interp(along, along[at], rx, period=around)
        oy = np.interp(along, along[at], ry, period=around)
        out = np.stack([ox, np.minimum(top + 0.2, rock_top(f, ox, oy, f(ox, oy), seed)[0]), -oy], axis=1)
        rim_v.append(np.concatenate([low[-1], out]))
        rim_i.append(without_open(quads(rim_n, 1, n), rim_n, n, gap))
        rim_n += 2 * n
    empty = (np.zeros((0, 3)), np.zeros((0, 3), int))
    if not low_v:
        return empty, empty, empty, empty, empty, feet, heads, []
    lines = []
    for brow in mouths.laid:
        points, tri, line = brow_wall(f, mouths, brow, stood, faces, seed)
        high_v.append(points)
        high_i.append(tri + high_n)
        high_n += len(points)
        lines.append(line)
    low = (np.concatenate(low_v), np.concatenate(low_i))
    high = (np.concatenate(high_v), np.concatenate(high_i)) if high_v else empty
    end = (low[0], np.concatenate(low_end))
    end_high = (high[0], np.concatenate(high_end)) if high_end else empty
    return low, high, (np.concatenate(rim_v), np.concatenate(rim_i)), end, end_high, feet, heads, lines


def open_voids(parts, f):
    """`parts` with the column of an open shaft left open: the ground and the roof drawn onto its edge (shaft_edge.ShaftEdge), every other part's triangles
    gone where their middles stand well inside it."""
    from bake.cave_shell import ways
    shaft = f.shaft
    if not shaft:
        return parts

    def past(px, py):
        return shaft(px, py) + SHAFT_CUT
    out, pulled = {}, set()
    for name, (v, n, tri) in parts.items():
        tri = np.asarray(tri).reshape(-1, 3)
        if name in SHAFT_PULLED and len(tri):
            inside = past(v[:, 0], -v[:, 2]) < 0
            kept = tri[~inside[tri].any(axis=1)]
            edge = np.intersect1d(np.unique(tri[inside[tri].any(axis=1)]), np.unique(kept))
            pulled |= ways.point_keys(v[edge])
            tri = kept
        elif len(tri):
            mid = v[tri].mean(axis=1)
            tri = tri[past(mid[:, 0], -mid[:, 2]) > -SHAFT_KEEP]
        if len(tri):
            out[name] = (v, n, tri)
    return without_lips(ways.drawn_onto(out, pulled, past), f)


def without_lips(parts, f):
    """`parts` without the strips of the hollow that only the shaft opened, past the rock's top over the rooms: they hung in the air round it."""
    rooms = f.without_shaft()
    kept = {}
    for name, (v, n, tri) in parts.items():
        tri = np.asarray(tri).reshape(-1, 3)
        if name in SHAFT_LIPS and len(tri):
            mid = v[tri].mean(axis=1)
            px, py = mid[:, 0], -mid[:, 2]
            near = np.flatnonzero(f.shaft(px, py) < SHAFT_LIP)
            tri = np.delete(tri, near[rooms(px[near], py[near]) > SHAFT_LIP], axis=0)
        if len(tri):
            kept[name] = (v, n, tri)
    return kept


def drawn_back(px, py, tri, go, qx, qy, rx, ry):
    """Which of the corners `go` of the plan triangles `tri` may move to (`qx`, `qy`) without baring a point (`rx`, `ry`) they covered."""
    order = np.argsort(rx)
    ordered = rx[order]

    def within(x, y, t):
        i = order[np.searchsorted(ordered, x[t].min()):np.searchsorted(ordered, x[t].max(), side="right")]
        side = np.array([(x[b] - x[a]) * (ry[i] - y[a]) - (y[b] - y[a]) * (rx[i] - x[a]) for a, b in zip(t, np.roll(t, -1))])
        return i[(side >= -1e-6).all(0) | (side <= 1e-6).all(0)]

    before = [within(px, py, t) for t in tri]
    while True:
        x, y = np.where(go, qx, px), np.where(go, qy, py)
        seen = np.zeros(len(rx), bool)
        for t in tri:
            seen[within(x, y, t)] = True
        stay = np.zeros(len(px), bool)
        for t, held in zip(tri, before):
            stay[t] |= not seen[held].all()
        if not (go & stay).any():
            return go
        go = go & ~stay


def bed_mesh(f, CX, CY, CF, M, top, floor, built, rim):
    """(points, triangles) of the bed under the solid rock: what shows where the rock's top is cut away to keep the figure in sight. Coarse, flat
    and dark, under `floor` (under a room of water's bank it lies under the water's bed (water_bed()), not over it inside the hollow) and under
    the rock's top `top` wherever that rolls down. It lies under the massif (`M` under -GRID) as far as BED_INTO into the hollow, and under every
    coarse cell with any point of rock out to where the cap ends (`M` under EDGE_OUT) or of the rim `rim` (points, triangles; FIX.1932: without
    these it stopped short of them, and a cut there looked into nothing). The rim leans out over the hollow past the floor's edge. A coarse
    corner more than BED_PAST past the cap's end is drawn back to there (onto_line()), as the cap's are: kept where the grid has it, the bed
    stood out in steps over the void. It stays where drawing it back would bare the rim (drawn_back()). Over a built room the cave passes over
    it keeps to that room's ceiling (over_passed()), one cell of the grid further than the rest of the rock: its own cells are two wide.
    Where a chasm's joins opened the rock beside a room it lies on as under that rock: it stopped short there, and a look on the slant passed.
    Under a pit or a chasm it is one basin closed all round (pits.under()): with an open edge down there, a look on the slant ran out under it."""
    deep, floor = pits.under(f, CX, CY, CF, floor)
    jx, ix = (np.unique(np.append(np.arange(0, n, 2), n - 1)) for n in CF.shape)
    at = np.ix_(jx, ix)
    rock = CF > 0.0
    for x0, y0, x1, y1 in chasms.joins(f):
        rock |= (x0 <= CX) & (x1 >= CX) & (y0 <= CY) & (y1 >= CY)
    rock &= M < EDGE_OUT
    rock = rock[:-1, :-1] | rock[1:, :-1] | rock[:-1, 1:] | rock[1:, 1:]
    under = ((CF > -BED_INTO) & (M < -GRID))[at]
    need = np.logical_or.reduceat(np.logical_or.reduceat(rock, jx[:-1], axis=0), ix[:-1], axis=1)
    need |= under[:-1, :-1] & under[1:, :-1] & under[:-1, 1:] & under[1:, 1:]
    k = 4
    weights = np.array([(i / k, j / k, 1.0 - (i + j) / k) for i in range(k + 1) for j in range(k + 1 - i)])
    over = np.einsum("sc,tcd->tsd", weights, rim[0][rim[1]]).reshape(-1, 3)
    col = np.clip(np.searchsorted(CX[0, ix], over[:, 0], side="right") - 1, 0, len(ix) - 2)
    row = np.clip(np.searchsorted(CY[jx, 0], -over[:, 2], side="right") - 1, 0, len(jx) - 2)
    need[row, col] = True
    low = np.minimum(floor, top)
    for _ in range(2):
        p = np.pad(low, 1, mode="edge")
        low = np.minimum.reduce([p[j:j + low.shape[0], i:i + low.shape[1]] for j in range(3) for i in range(3)])
        p = np.pad(deep, 1, mode="edge")
        deep = np.logical_or.reduce([p[j:j + low.shape[0], i:i + low.shape[1]] for j in range(3) for i in range(3)])
    deep = deep[at]
    need |= deep[:-1, :-1] | deep[1:, :-1] | deep[:-1, 1:] | deep[1:, 1:]
    low = low - BED_UNDER
    if f.passed:
        p = np.pad(over_passed(f, CX, CY), 1, mode="edge")
        foot = np.maximum.reduce([p[j:j + low.shape[0], i:i + low.shape[1]] for j in range(3) for i in range(3)])
        low = np.maximum(low, np.minimum(foot, floor - BED_UNDER))
    v, tri = grid_mesh(CX[at], CY[at], low[at], ~built[at], True, need)
    px, py = v[:, 0].copy(), -v[:, 2]
    end = EDGE_OUT + BED_PAST
    past = rock_edge(f, px, py) > end
    if past.any():
        qx, qy = px.copy(), py.copy()
        qx[past], qy[past] = onto_line(lambda x, y: rock_edge(f, x, y), end, px[past], py[past], True)
        past &= rock_edge(f, qx, qy) <= end + BED_PAST
        go = drawn_back(px, py, tri, past, qx, qy, over[:, 0], -over[:, 2])
        v[go, 0], v[go, 2] = qx[go], -qy[go]
    return v, tri


def plan_of(f):
    """(the storey's grid X, Y and its hollow there, its plan mesh's points, triangles, their cells and the outline's loops (outline.cells(),
    finer()), the loops softened, how many points the grid itself gave), made once a field. A window's outline (a hidden way's patch)
    closes along its border, cropped off after; every grid is read as rock along it."""
    def make():
        xs, ys = f.grid()
        cx = np.arange(xs[0], xs[-1] + GRID, GRID)
        cy = np.arange(ys[0], ys[-1] + GRID, GRID)
        CX, CY = np.meshgrid(cx, cy)
        CF = f(CX, CY)
        pts, tri, cell, rings = outline.cells(cx, cy, CF)
        if f.worked:
            pts, tri, cell, rings = worked.cornered(f, pts, tri, cell, rings, cx, cy)
        return CX, CY, CF, *finer(f, pts, tri, cell, rings, [f.soften(pts[ids]) for ids in rings]), len(pts)

    return f.kept("plan", make)


def without_past(part, axis, at, sign, lo, hi):
    v, tri = part
    v, kept, past, _value = open_mouths.split(v, tri, (at - (-v[:, 2] if axis else v[:, 0])) * sign)
    v, past, below, _value = open_mouths.split(v, past, (v[:, 0] if axis else -v[:, 2]) - lo)
    v, _inside, above, _value = open_mouths.split(v, past, hi - (v[:, 0] if axis else -v[:, 2]))
    used, local = np.unique(np.concatenate([kept, below, above]), return_inverse=True)
    return v[used], local.reshape(-1, 3)


def mouth_across(parts, axis, at, sign, lo, hi):
    v = np.concatenate([parts[name][0][np.unique(parts[name][1])] for name in ("walls", "walls_high")])
    along, across = ((-v[:, 2] if axis else v[:, 0]) - at) * sign, v[:, 0] if axis else -v[:, 2]
    found = across[(along > 0.0) & (across >= lo) & (across <= hi)]
    return (found.min(), found.max()) if len(found) else None


def cut_at_lips(f, parts):
    for axis, at, sign, lo, hi in getattr(f, "lips", ()):
        mouth = mouth_across(parts, axis, at, sign, lo, hi)
        if mouth is None:
            continue
        for names, across in ((HOLLOW, (lo, hi)), (("rim", "cap", "bed"), mouth)):
            for name in names:
                if name in parts and len(parts[name][1]):
                    parts[name] = without_past(parts[name], axis, at, sign, *across)
    return parts


def build(f, seed=SEED):
    """{part: (points, normals, triangles)} of a storey. From above: floor, walls, rim, cap. From inside also: walls_high, ceiling, dark, and beside an open room
    the hill over them. Under the rock: bed.
    A chasm's black bed lies with the ends of the walls (`end`), black from above and from inside alike.
    The hollow (floor, walls, walls_high, ceiling, dark) is closed (FIX.796 step 3, loose_edges()): the walls stand on the zero line of the
    ceiling's grid (outline.cells()), and the floor, the ceiling and the dark sheet are that grid's cells cut to the same line, their outer
    edge the walls' foot and head (hollow())."""
    CX, CY, CF, plan_pts, plan_tri, plan_cell, plan_loops, loops, coarse = plan_of(f)
    mouths = mouths_of(f, plan_pts, plan_tri, plan_loops, loops)
    cuts = []
    wall, high, rim, end, end_high, feet, heads, over = walls(f, loops, [ids < coarse for ids in plan_loops], seed, mouths, cuts=cuts)
    rim = off_built(f, rim)
    used = np.unique(wall[1]) if len(wall[1]) else np.zeros(0, int)
    band = np.stack([wall[0][used, 0], -wall[0][used, 2]], axis=1) if len(used) else None
    (jv, jt), (hv, ht), (sv, st) = jambs(f, seed, band, cuts)
    level = isles.floor_of(f)
    (wall, high, (jv, jt), (hv, ht)), taken = openings.cut(isles.of(f), level, [(wall, None), (high, None), ((jv, jt), BUILT_CEILING),
                                                                              ((hv, ht), BUILT_CEILING)])
    front, _ = openings.cut(isles.of(f), level, [(part, None) for part in outward_faces(f, seed)])
    wall, high = (joined_part(part, more) for part, more in zip((wall, high), front, strict=True))
    if len(jt):        # the jambs are the rock's face too: drawn with the wall, what stands over the cap with the wall above it
        wall = (np.concatenate([wall[0], jv]), np.concatenate([wall[1], jt + len(wall[0])]))
    if len(ht):
        high = (np.concatenate([high[0], hv]), np.concatenate([high[1], ht + len(high[0])]))
    floor, CE = heights(f, CX, CY)
    ground, roof = hollow(f, plan_pts, plan_tri, mouths, feet, heads, over, seed)
    if len(st):
        ground = (np.concatenate([ground[0], sv]), np.concatenate([ground[1], st + len(ground[0])]))
    share = unseen_share(f, CX, CY)      # by cell, so that every cell is either rock or darkness and no gap runs between the two
    dark = (share[:-1, :-1] + share[1:, :-1] + share[:-1, 1:] + share[1:, 1:]) / 4 > 0.5
    in_dark = dark[plan_cell[:, 0], plan_cell[:, 1]][mouths.parents] if len(plan_cell) else np.zeros(0, bool)
    for brow in mouths.laid:
        mid = mouths.pts[mouths.tri[brow.behind]].mean(axis=1)
        x, y = brows.across(mouths.cuts, mid[:, 0], mid[:, 1], np.full(len(mid), brow.cut))
        in_dark[brow.behind] = mouths.cuts[brow.cut].crown is None and unseen_share(f, x, y) > 0.5
    if len(roof[1]):
        outdoors = in_open(f, roof[0][:, 0], -roof[0][:, 2], open_mouths.flat(f))[roof[1]].all(axis=1)
        roof, in_dark = (roof[0], roof[1][~outdoors]), in_dark[~outdoors]
    for face in deck_faces(f, seed, band, roof):
        v, tri = overhead.pressed({"face": face}, [slab._replace(open=True) for slab in bank_slabs(f)])["face"]
        high = (np.concatenate([high[0], v]), np.concatenate([high[1], tri + len(high[0])]))
    ceiling, sheet = (roof[0], roof[1][~in_dark]), (roof[0], roof[1][in_dark])
    black = pits.in_black(f, *ground)
    if black.any():
        end = (np.concatenate([end[0], ground[0]]), np.concatenate([end[1], ground[1][black] + len(end[0])]))
        ground = (ground[0], ground[1][~black])
    top, M, _floor, _ce = rock_top(f, CX, CY, CF, seed, floor, CE)
    built = in_built(f, CX, CY)
    cap = cap_mesh(f, CX, CY, CF, top, M, lambda x, y: rock_top(f, x, y, f(x, y), seed)[0])
    (rim, cap), _ = openings.cut(isles.of(f), level, [(rim, None), (cap, None)])
    bed = bed_mesh(f, CX, CY, CF, M, top, water_bed(f, CX, CY, floor), built, rim)
    parts = {"floor": ground, "walls": wall, "walls_high": high, "rim": rim, "ceiling": ceiling, "dark": sheet, "cap": cap, "bed": bed,
             "end": end, "end_high": end_high}
    parts = under_built_above(f, cut_at_lips(f, parts))
    for o, gone in taken:
        parts["floor"] = openings.stitch(parts["floor"], gone)
        for name, (v, tri) in zip(("floor", "walls"), openings.lined(o, level, gone), strict=True):
            if len(tri):
                parts[name] = (np.concatenate([parts[name][0], v]), np.concatenate([parts[name][1], tri + len(parts[name][0])]))
    outside = open_rooms(f)
    if outside:
        parts["hill"] = seen_from(outside, clear_of_decks(f, hill(f, CX, CY, CF, (roof, wall, high, end, end_high), loops, heads, seed)))
    parts = shaded(opened_mouths(f, parts, seed))
    return worked.creased(f, worked_walls.cut(f, parts)) if f.worked else parts


FINE_NEAR, FINE_EDGE, FINE_PASSES = 1.2, 0.4, 3


def finer(f, pts, tri, cell, ids, loops):
    """The storey's plan mesh cut finer along the edges of each pit and chasm (pits.py) and round each framed opening (fields.crowns()): the
    rock over it rises within LINTEL_IN, which the grid of GRID alone smeared over a whole cell, a slanting edge either side of every
    opening. The line's own points, already softened (`loops`), are cut with it."""
    boxes = [box for box, _height in getattr(f, "crowns", [])]
    if not (boxes or pits.on(f)) or not len(tri):
        return pts, tri, cell, ids, loops
    soft = pts.copy()
    for ring, line in zip(ids, loops, strict=True):
        soft[ring] = line

    def wanted(x, y, length):
        near = [fields.outline_rect(x, y, *box) < FINE_NEAR for box in boxes]
        return (length > FINE_EDGE) & np.logical_or.reduce([*near, pits.edges(f, x, y)])

    for _ in range(FINE_PASSES):
        pts, tri, cell, ids, parents = outline.split(pts, tri, cell, ids, wanted)
        if not len(parents):
            break
        soft = np.concatenate([soft, (soft[parents[:, 0]] + soft[parents[:, 1]]) / 2.0])
    return pts, tri, cell, ids, [soft[ring] for ring in ids]


DRAG = 1.0     # units past a wall's lean over which the floor's and the ceiling's points near it follow its foot and head


def in_neck(f, x, y):
    """Whether each plan point lies in the neck of a framed opening: within LINTEL_IN of its crown's plan (fields.crowns())."""
    near = np.zeros(len(x), bool)
    for box, _height in getattr(f, "crowns", []):
        near |= fields.outline_rect(x, y, *box) <= fields.LINTEL_IN
    return near


def hollow(f, pts, tri, mouths, feet, heads, over, seed):
    """((points, triangles) of the floor, (points, triangles) of the roof: ceiling and dark sheet) on outline.cells()' triangles: the grid's
    points inside at the ground's and the roof's height, the outline's points where the walls' foot and head stand (walls()), shared with
    them. A grid point near a wall follows its lean and bump (drag()), and the cells that turns over are turned back in plan (untangle.py). A floor
    point keeps the height of the place the walls moved it to, a roof point that place's height over the floor (roof_over()), so that the rock
    over an opening stays over it, however untangling spreads it through the neck; one turned into an opening's crown comes down under it
    (crowned()), and one carried out of the neck (in_neck()) takes the height of where it lands. Along a brow (`mouths`) the roof is cut: the
    room's meets the brow's head, the passage's its foot (`over`)."""
    if not len(tri):
        empty = (np.zeros((0, 3)), np.zeros((0, 3), int))
        return empty, empty
    rings = np.concatenate(mouths.rings) if mouths.rings else np.zeros(0, np.int64)
    flat = np.full(len(pts), -1)
    foot, head = (np.concatenate(edge) if edge else np.zeros((0, 3)) for edge in (feet, heads))
    ground = spread(f, pts, tri, rings, foot, flat, len(pts), lambda *at: ground_over(f, *at, seed), lambda *at: pits.edged(f, tri, *at))
    if not mouths.cuts:
        roof = spread(f, pts, tri, rings, head, flat, len(pts), lambda *at: roof_over(f, *at, None, seed))
        return (ground, tri[:, ::-1]), (roof, tri)
    apart, cells, line, to, way = parted_roof(mouths, rings, head, over)
    roof = spread(f, apart, cells, line, to, way, len(pts), lambda *at: roof_over(f, *at, way, seed))
    return (ground, tri[:, ::-1]), (roof, cells)


def ground_over(f, hx, hy, x, y, seed):
    """The ground of the floor's points: of the place the walls moved each to (hx, hy), over a pit (pits.py) of where it stands (x, y): a pit's
    sides are too steep for the few centimetres between the two."""
    over = pits.off(f, x, y) < 0.0
    hx, hy = np.where(over, x, hx), np.where(over, y, hy)
    return floor_field(f, hx, hy, f(hx, hy), seed)


def spread(f, pts, tri, line, to, way, first, height, settle=lambda x, y, free: (x, y)):
    """The points of a floor's or a roof's plan mesh where they stand between the walls, its outline's (`line`) at `to`: drawn after the walls
    (drag()), turned cells back (untangle.py; `first`: the points the storey's plan mesh had before a brow cut it), `settle`d there (its `free`
    points are those off the outline), at the `height` of (the place the walls moved each to, where it stands)."""
    inner = np.ones(len(pts), bool)
    inner[line] = False
    px, py = drag(pts, inner, line, to, way)
    x, y = settle(*untangle.untangled(pts, tri, inner, px, py, first), inner)
    left = in_neck(f, px, py) & ~in_neck(f, x, y)
    v = np.stack([x, height(np.where(left, x, px), np.where(left, y, py), x, y), -y], axis=1)
    v[line] = to
    return v


def roof_over(f, hx, hy, x, y, way, seed):
    """The roof's height at the points (x, y): as high over the floor there as the roof stands over the floor at (hx, hy)."""
    fl, ce = unparted(f, hx, hy) if way is None else heights(f, hx, hy, way)
    gone = (x != hx) | (y != hy)
    if gone.any():
        there = (unparted(f, x[gone], y[gone]) if way is None else heights(f, x[gone], y[gone], way[gone]))[0]
        ce[gone] += there - fl[gone]
        fl[gone] = there
    return roof_field(f, hx, hy, f(hx, hy), crowned(f, x, y, fl, ce, way), seed)


def parted_roof(mouths, line, to, over):
    """The roof's plan mesh and its outline (`line`, where its points stand: `to`) cut open along the brows for the roof: the passage's triangles
    get the brow's points a second time, at its foot, where the room's stand at its head; and the cut each point's roof lies behind."""
    pts, tri, way = mouths.pts, mouths.tri.copy(), mouths.way
    held = {int(p): k for k, p in enumerate(line)}
    for brow, (foot, head) in zip(mouths.laid, over, strict=True):
        copy = np.arange(len(pts), len(pts) + len(brow.chain))
        moved = np.arange(len(pts))
        moved[brow.chain] = copy
        tri[brow.behind] = moved[tri[brow.behind]]
        pts, way = np.concatenate([pts, pts[brow.chain]]), np.concatenate([way, np.full(len(copy), brow.cut)])
        inside = [k for k, p in enumerate(brow.chain) if int(p) not in held]
        line, to = np.concatenate([line, brow.chain[inside], copy]), np.concatenate([to, head[inside], foot])
    return pts, tri, line, to, way


def drag(pts, inner, line, to, way):
    """drawn_along() of the room's roof or ground, and of each passage's behind a brow (`way`), whose points follow its own walls alone."""
    px, py = pts[:, 0].copy(), pts[:, 1].copy()
    px[line], py[line] = to[:, 0], -to[:, 2]
    for k in np.unique(way):
        mine = (way == k)
        sides = mine[line]
        x, y = drawn_along(pts, inner & mine, line[sides], to[sides])
        px[inner & mine], py[inner & mine] = x[inner & mine], y[inner & mine]
    return px, py


def drawn_along(pts, inner, line, to, chunk=4096):
    """(x, y) of `pts` with the outline's points where the walls stand (`to`), and each inner point near the outline moved as its nearest
    outline point moved (from its plan point to `to`, the
    wall's), by a share that falls to 0 at twice that move and DRAG: monotonic along the way in, and a point next to the
    outline keeps at least half its way off it. Where the nearest outline point changes the move jumps, and cells there turn over."""
    px, py = pts[:, 0].copy(), pts[:, 1].copy()
    if not len(line):
        return px, py
    lx, ly = pts[line, 0], pts[line, 1]
    mx, my = to[:, 0] - lx, -to[:, 2] - ly
    size = np.hypot(mx, my)
    idx = np.flatnonzero(inner)
    reach = 2.0 * float(size.max()) + DRAG
    squares = np.floor(np.stack([px[idx], py[idx]], axis=1) / reach).astype(np.int64)
    _, own = np.unique(squares, axis=0, return_inverse=True)
    order = np.argsort(own.ravel(), kind="stable")
    wide = reach + 1e-6
    for group in np.split(idx[order], np.flatnonzero(np.diff(own.ravel()[order])) + 1):
        if not len(group):
            continue
        close = np.flatnonzero((lx >= px[group].min() - wide) & (lx <= px[group].max() + wide)
                               & (ly >= py[group].min() - wide) & (ly <= py[group].max() + wide))
        if not len(close):
            continue
        for s in range(0, len(group), chunk):
            k = group[s:s + chunk]
            d = np.hypot(px[k, None] - lx[None, close], py[k, None] - ly[None, close])
            least = np.argmin(d, axis=1)
            near, dist = close[least], d[np.arange(len(k)), least]
            share = np.clip(1.0 - dist / (2.0 * size[near] + DRAG), 0.0, 1.0) * (dist < reach)
            px[k] += mx[near] * share
            py[k] += my[near] * share
    px[line], py[line] = to[:, 0], -to[:, 2]
    return px, py


# Parts that are one face of the rock, cut in two only for drawing (packing.BATCHES: the wall seen from above and the wall above its top,
# seen only from inside): their normals are taken together, so the cut is not lit as a crease. Each part's own normals had the seam's
# points 52 degrees apart in 6858 (FIX.778): a straight bright band along the whole wall at the rock's top height.
ONE_FACE = (("walls", "walls_high"),)


def shaded(parts):
    """{name: (points, normals, triangles)} of {name: (points, triangles)}: each part's normals, but where the parts of one face (ONE_FACE)
    meet, the points they share take one normal, from the triangles of both."""
    out = {name: (v, normals(v, tri), tri) for name, (v, tri) in parts.items() if len(tri)}
    for names in ONE_FACE:
        held = [name for name in names if name in out]
        if len(held) < 2:
            continue
        v = np.concatenate([out[name][0] for name in held])
        tri = np.concatenate([out[name][2] + sum(len(out[m][0]) for m in held[:k]) for k, name in enumerate(held)])
        _, first = np.unique(np.round(v, 4), axis=0, return_inverse=True)
        first = first.reshape(-1)
        n = np.zeros(v.shape)
        face = np.cross(v[tri[:, 1]] - v[tri[:, 0]], v[tri[:, 2]] - v[tri[:, 0]])
        for k in range(3):
            np.add.at(n, first[tri[:, k]], -face)      # summed at each welded point, then handed back to each copy of it
        n = n[first]
        n = n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
        # only a point the parts share takes the welded normal: a corner within one part (a jamb's upright edge) keeps its own
        which = np.concatenate([np.full(len(out[name][0]), k) for k, name in enumerate(held)])
        lo = np.full(first.max() + 1, len(held))
        hi = np.full(first.max() + 1, -1)
        np.minimum.at(lo, first, which)
        np.maximum.at(hi, first, which)
        shared = lo[first] != hi[first]
        at = 0
        for name in held:
            pv, pn, pt = out[name]
            take = shared[at:at + len(pv)]
            out[name] = (pv, np.where(take[:, None], n[at:at + len(pv)], pn), pt)
            at += len(pv)
    return out


def clear_of_decks(f, part):
    """The hill (hill()) where the storey above is seen together with this one: from a bridge over its water or from a bank a level way joins
    (rooms.seen_from()). There it stands in no built room, and over no part of a bridge's cell. Elsewhere the storeys above are not drawn with it."""
    slabs, lids = over_rock(f)
    if not lids and not f.place.banks and not any(slab.open for slab in slabs):
        return part
    slabs = [slab._replace(open=slab.open or slab in lids) for slab in slabs] + bank_slabs(f)
    return overhead.pressed({"hill": part}, slabs)["hill"]


TOPS = ("cap", "rim", "bed")


def off_halls(f, slabs):
    kept = [(x0 - isles.SIDE_KEPT, y0 - isles.SIDE_KEPT, x1 + isles.SIDE_KEPT, y1 + isles.SIDE_KEPT) for x0, y0, x1, y1 in isles.boxes(f)]
    return [slab._replace(x0=x0, y0=y0, x1=x1, y1=y1) for slab in slabs for x0, y0, x1, y1 in overhead.without(slab[:4], kept)]


def under_built_above(f, parts):
    """{name: (points, triangles)} of a storey's parts with no rock in a built room of a storey above (overhead.pressed()), whether it stands
    over the cave or beside it as a bank (bank_slabs(): the ground's lap under its floor stays, joins.sill()), and the rock's top laid over
    the dry part of a bridge's cell."""
    slabs, lids = (off_halls(f, held) for held in over_rock(f))
    parts = overhead.pressed(parts, [slab._replace(under=slab.under + LEVEL - UNDER_ROOM, open=True) for slab in off_halls(f, bank_slabs(f))])
    hollows = overhead.pressed({name: part for name, part in parts.items() if name not in TOPS}, slabs)
    tops = overhead.pressed({name: part for name, part in parts.items() if name in TOPS}, slabs, opens=False)
    parts = {name: (hollows if name in hollows else tops)[name] for name in parts}
    for lid in lids:
        for name in ("cap", "rim"):
            v, tri = parts[name]
            x, y = v[tri].mean(axis=1)[:, [0, 2]].T if len(tri) else np.zeros((2, 0))
            parts[name] = v, tri[~((x > lid.x0) & (x < lid.x1) & (-y > lid.y0) & (-y < lid.y1))]
        X, Y = np.meshgrid(*(np.linspace(a, b, max(1, int(np.ceil((b - a) / GRID))) + 1) for a, b in ((lid.x0, lid.x1), (lid.y0, lid.y1))))
        v, tri = grid_mesh(X, Y, np.full(X.shape, lid.under), np.ones(X.shape, bool), True)
        parts["cap"] = np.concatenate([parts["cap"][0], v]), np.concatenate([parts["cap"][1], tri + len(parts["cap"][0])])
    return parts


HOLLOW = ("floor", "walls", "walls_high", "ceiling", "dark", "lid", "sky", "end", "end_high")
DECLARED_NEAR = 1.6    # units round a declared opening (a way's side into a built room, a void's column, a built room) an edge may end
FACE_REACH = JAMB_OFF + joins.RELIEF + 0.05


def loose_edges(f, parts, names=HOLLOW):
    """(holes, folds): [(x, height, -y)] the middles of the edges of the storey's welded hollow (`names` of `parts`, {name: (points, normals,
    triangles)}) used by one triangle, and of those used by more than two, past every declared opening (declared()) and off the rock that stands
    free round a bridge (apart()): a hole the eye sees
    through, or a fold (two loops whose walls touch within the file's grid share an edge four times: closed, but no longer two). A way's
    opening up or down is no declared opening: its lining stands on the cut edge's own points (ways.lining()), so the hollow is closed
    round it too."""
    from bake.tiles import pack
    vs, ts, at = [], [], 0
    for name in names:
        if name in parts and len(parts[name][-1]):
            v, tri = parts[name][0], np.asarray(parts[name][-1]).reshape(-1, 3)
            vs.append(v)
            ts.append(tri + at)
            at += len(v)
    if not vs:
        return np.zeros((0, 3)), np.zeros((0, 3))
    v, tri = np.vstack(vs), np.vstack(ts)
    _key, _at, first, _count = distinct(np.rint(v * pack.QUANTUM).astype(np.int64))
    tri = first[tri]
    tri = tri[(tri[:, 0] != tri[:, 1]) & (tri[:, 1] != tri[:, 2]) & (tri[:, 2] != tri[:, 0])]
    e = np.sort(np.concatenate([tri[:, [0, 1]], tri[:, [1, 2]], tri[:, [2, 0]]]), axis=1)
    uniq, _first, _which, count = distinct(e)
    loose, once = uniq[count != 2], count[count != 2] == 1
    pos = np.zeros((first.max() + 1, 3))
    pos[first] = v
    mid = (pos[loose[:, 0]] + pos[loose[:, 1]]) / 2.0
    past = ~(declared(f, mid[:, 0], -mid[:, 2]) | openings.ends(isles.of(f), isles.floor_of(f), mid[:, 0], -mid[:, 2], mid[:, 1]))
    past &= ~apart(f, pos, tri)[loose].all(axis=1)
    return mid[past & once], mid[past & ~once]


def apart(f, points, tri):
    """Which of a welded mesh's `points` belong to the rock round a bridge that stands free of the hollow (deck_faces()): to a piece of its own,
    joined to nothing that leaves the lines those faces stand on. A hole in the cave's rock beside them lies in no such piece."""
    lines = [side for deck in decks_of(f) for _step, side, _beside in sides_of(f.place, deck)]
    for deck in decks_of(f):
        for x0, y0, x1, y1 in fields.mouths_under(f.place, deck, f.storey):
            lines += [(x0, y0, x0, y1), (x1, y0, x1, y1), (x0, y0, x1, y0), (x0, y1, x1, y1)]
    if not lines:
        return np.zeros(len(points), bool)
    free = f.near_lines(points[:, 0], -points[:, 2], lines) < FACE_REACH
    tri = tri[free[tri].any(axis=1)]
    while True:
        joined = tri[free[tri].any(axis=1) & ~free[tri].all(axis=1)]
        if not len(joined):
            return free
        free[joined] = False


def stacked(a, b):
    """Whether two rooms' rectangles share ground in plan, more than a side."""
    return all(abs(a.centre[i] - b.centre[i]) < a.half[i] + b.half[i] for i in (0, 1))


def declared(f, px, py):
    """Whether plan points lie on a declared opening of the storey, within DECLARED_NEAR: a side a way crosses into a built room
    (fields.openings()) and the jambs along it (fields.closing_rows()), a void's column (rooms.Place.open_over()), a built room of the storey
    (in_built()), a built room of a storey above that stands over no cave room of it (the wall beside it ends on its column, under_built_above()),
    the open part of a bridge over its water (slabs_of()), an open room a mouth opens into (in_open()), a window's border (a hidden way's patch, cropped there)."""
    out = np.zeros(np.shape(px), bool)
    lines = list(getattr(f, "openings", []))
    lines += [side for _step, side, _built, _ways in fields.closing_rows(f.place, f.storey)]
    lines += open_mouths.lines(f)
    lines += [(at, lo, at, hi) if axis == 0 else (lo, at, hi, at) for axis, at, _sign, lo, hi in getattr(f, "lips", ())]
    if lines:
        out |= f.near_lines(px, py, lines) < DECLARED_NEAR
    from bake.cave_shell import ways
    wide = ways.OPENING_WOBBLE + 3.0 * GRID - DECLARED_NEAR
    opened = [(o.centre[0] - o.half[0], o.centre[1] - o.half[1], o.centre[0] + o.half[0], o.centre[1] + o.half[1])
              for _r, _d, o in getattr(f, "mouths", [])]
    out |= f.shaft(px, py) < DECLARED_NEAR
    rects = [(x0 - wide, y0 - wide, x1 + wide, y1 + wide) for x0, y0, x1, y1 in opened]
    cave = [o for o in f.place.rooms.values() if o.storey == f.storey and o.shell]
    rects += [(o.centre[0] - o.half[0], o.centre[1] - o.half[1], o.centre[0] + o.half[0], o.centre[1] + o.half[1]) for o in f.place.rooms.values()
              if not o.shell and o not in f.place.voids
              and (o.storey == f.storey or (o.storey > f.storey and not any(stacked(o, c) for c in cave)))]
    rects += [(slab.x0, slab.y0, slab.x1, slab.y1) for slab in over_rock(f)[0] if slab.open]
    for x0, y0, x1, y1 in rects:
        out |= (px > min(x0, x1) - DECLARED_NEAR) & (px < max(x0, x1) + DECLARED_NEAR) \
            & (py > min(y0, y1) - DECLARED_NEAR) & (py < max(y0, y1) + DECLARED_NEAR)
    window = getattr(f, "window", None)
    if window is not None:
        x0, y0, x1, y1 = window
        out |= np.minimum(np.minimum(np.abs(px - x0), np.abs(px - x1)), np.minimum(np.abs(py - y0), np.abs(py - y1))) < DECLARED_NEAR
    return out
