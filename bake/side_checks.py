"""The rule checks of the side pieces (borders design §10: T0, T1, T3, T7, T8), pure functions over numpy columns and plain lists.

bake/side_pieces/side_pieces.py places the pieces and calls these; tests/test_side_pieces.py calls them on synthetic land and sides. Nothing here reads a file.

  gaps()        the free spans along a side's line (T0, T8): what no piece of height >= CLOSE_H covers and the land does not close
  footing()     T1: the base height of a piece on the ground and whether it stands inside [-bury, +FLOAT] of the land
  check_footing T1 as an independent re-check of the placed columns
  corridor_hits T3: the pieces taller than CLEAR_H inside an exit's corridor (and the land steeper than the walk rule along it)
  entrance_off  T7: an entrance's gap off the stretch its edge stands on, or a face's `along` not measured from its own side's middle
  T9 (the same call, a bridge's corridor, BRIDGE_CLEAR_H): nothing taller than 0.05 on a bridge's deck or in its approach at both ends (the user, 2026-11-05);
     and no piece in water (side_pieces.in_water: a ford's stones and reeds excepted)

Ground is a Ground (bake/side_pieces/side_pieces.py) or anything with `.at(X, Y)` over numpy arrays of world east and north.
"""
from __future__ import annotations

import math

import numpy as np

from bake.side_pieces.walk_step import WALK_STEP

GAP_MOST = 0.9          # T0: the widest walkable gap along a closed side stays under this
HEAP_CREST = {"scree": 0.6, "rubble": 0.6, "rapids": 0.7, "rock": 0.75, "thicket": 0.75}   # rock, thicket: round models, drawn by their longest axis at a random yaw (MAPEDIT.407, 690)   # a heap closes over this share of its base only, its slopes are walked over (the user at 5245, 117226, 5806, 117141, 118019:
                               # a scree course of cones touching at their feet read walkable): its span along the side (side_pieces.make() ar)
CLOSE_H = 1.0           # FIX.496: a closed side is closed where a piece this tall or more stands (a wall's stone with the courses stacked on it, Piece.cap):
                        # waist high, nobody steps over it. At WALL_H a knee-high line of scree, a low mound of a bank or a ditch counted as closed, and the
                        # user saw those sides as open with no exit (MAPEDIT.622-703, the ranch's ridge sides of scree 0.6-0.9 tall)
WALL_H = 0.5            # a piece this tall or more shuts a corridor (§4 top rule: "every piece in the corridor is under 0.5 tall")
CLEAR_H = 0.4           # T3: pieces taller than this count in an exit's way
CLEAR_WAY = 2.6         # T3: an exit's clear way
BRIDGE_CLEAR_H = 0.05   # T9: nothing taller than this stands in a bridge's way (the deck and the approach on both banks): no blocks on the way to and from it
BRIDGE_HALF_W = 6.0     # T9: the approach's half width (the deck's 3.5, WayShape.DECK_WIDTH 7, and two and a half units each side; the user, 2026-11-05)
BRIDGE_HALF_LEN = 16.0  # T9: from the deck's middle: the whole bridge room (half a cell, 8 each way) and the near half of each bank room (8 more)
FLOAT = 0.05            # T1: a piece stands at most this far over the ground
HERO_BURY = 0.15        # T1: a hero rock is buried by at least this share of its height
OVERHANG_MOST = 0.1     # T1: nothing hangs over a drop by more than this share of its width
HEAD_ROOM = 2.0         # a piece whose base is this far over the ground does not stand in a way (a lintel)
RING = np.arange(8) * (math.pi / 4.0)
RING_X = np.concatenate([[0.0], np.cos(RING)])
RING_Y = np.concatenate([[0.0], np.sin(RING)])


def merge(spans):
    """Sorted, merged (a, b) spans."""
    out = []
    for a, b in sorted(spans):
        if out and a <= out[-1][1]:
            if b > out[-1][1]:
                out[-1][1] = b
        else:
            out.append([a, b])
    return out


def gaps(blocking, lo, hi, closed_by_land=(), exempt=()):
    """The free spans [(a, b)] of [lo, hi] that no blocking span (a, b) covers, no `closed_by_land` span covers, and no `exempt` span (an exit's own
    way, an entrance) covers. The ends count: a free span touching lo or hi is a gap (the neighbouring side may be open)."""
    cover = merge([(max(a, lo), min(b, hi)) for a, b in list(blocking) + list(closed_by_land) + list(exempt) if b > lo and a < hi])
    out, at = [], lo
    for a, b in cover:
        if a - at > 1e-6:
            out.append((at, a))
        at = max(at, b)
    if hi - at > 1e-6:
        out.append((at, hi))
    return out


def widest(free):
    return max([b - a for a, b in free] or [0.0])


def land_closed(ground, E_points, steps_u, steps_v):
    """Spans along the side where the land across the band is not walkable (a step over WALK_STEP between two samples 0.5 apart), or where the whole
    band is a face too steep to stand on along the side (a cliff's end running into the side). `E_points(u, v)` maps arrays to world (X, Y).
    Returns [(a, b)] merged in u."""
    U, V = np.meshgrid(steps_u, steps_v, indexing="ij")
    X, Y = E_points(U, V)
    H = ground.at(X, Y)
    bad = (np.abs(np.diff(H, axis=1)) > WALK_STEP).any(axis=1) if H.shape[1] > 1 else np.zeros(len(steps_u), bool)
    along = np.abs(np.diff(H, axis=0)) > WALK_STEP if H.shape[0] > 1 else np.zeros((0, H.shape[1]), bool)
    bad |= (np.pad(along, ((0, 1), (0, 0))) | np.pad(along, ((1, 0), (0, 0)))).all(axis=1) if len(along) else False
    bad |= ground.cut_at(X, Y).any(axis=1) if hasattr(ground, "cut_at") else False      # a cliff face (cuts.bin) shuts the way
    half = (steps_u[1] - steps_u[0]) / 2.0 if len(steps_u) > 1 else 0.25
    return merge([(float(u - half), float(u + half)) for u, b in zip(steps_u, bad) if b])


def footing(ground, X, Y, R, H, BLO, BHI, LIFT, GROW=None, rounds=5):
    """T1 placement for columns of pieces: the base z of each, shrinking a piece that cannot stand (its hull spans more ground than it may bury) up to
    `rounds` times by 0.8 in size, then dropping it. On a slope a piece first grows taller (up to GROW times) and sinks deeper, as a rock embedded in
    a hillside does, before it shrinks. A lifted piece (LIFT > 0, a lintel) stands that far over the highest ground under it.
    Returns (z, R, H, ok); the z of a not-ok piece is meaningless."""
    n = len(X)
    z = np.zeros(n)
    ok = np.zeros(n, bool)
    R, H = np.array(R, float), np.array(H, float)
    todo = np.arange(n)
    for _ in range(rounds):
        if not len(todo):
            break
        px = X[todo, None] + R[todo, None] * RING_X[None, :]
        py = Y[todo, None] + R[todo, None] * RING_Y[None, :]
        G = ground.at(px, py)
        gc, gmin, gmax = G[:, 0], G.min(axis=1), G.max(axis=1)
        h = H[todo]
        zz = np.minimum(gc - BLO[todo] * h, gmin + 0.03)
        zz = np.where(LIFT[todo] > 0, gmax + LIFT[todo], zz)
        zz = np.round(zz, 2)
        good = (LIFT[todo] > 0) | (zz >= gmax - BHI[todo] * h + 0.01)
        if GROW is not None:
            need = np.nonzero(~good & (GROW[todo] > 1.0))[0]
            if len(need):
                t = todo[need]
                h2 = np.minimum(H[t] * GROW[t], (gmax[need] - (gmin[need] + 0.03)) / BHI[t] + 0.02)
                z2 = np.round(np.minimum(gc[need] - BLO[t] * h2, gmin[need] + 0.03), 2)
                fit = (z2 >= gmax[need] - BHI[t] * h2 + 0.01) & (h2 >= H[t])
                H[t[fit]] = h2[fit]
                zz[need[fit]] = z2[fit]
                good[need[fit]] = True
        z[todo[good]] = zz[good]
        ok[todo[good]] = True
        todo = todo[~good]
        R[todo] *= 0.8
        H[todo] *= 0.9
    return z, R, H, ok


def check_footing(ground, X, Y, Z, R, H, BHI, HERO, LIFT, YAW=None, ALONG=None):
    """T1 over placed columns. Returns the indices that fail: (off the ground band, hero under-buried, hanging). `ground`: the support surface
    (bake/side_pieces/support.py: the drawn land), built from the folder's files, never a level the laying chose: a
    check handed the laying's own level passed every piece laid on a wrong one (FIX.792: 45,000 hung while every land.log said "T1 failures: 0").
    `ALONG` (with `YAW`): the pieces that are a thin wall module facing YAW (side_kits.lay(): its length across the facing), whose foot is the line
    along its length, not a disc: a disc of half its length reached both rooms' ground across a step it stands on (FIX.792, 4782|18047)."""
    px = X[:, None] + R[:, None] * RING_X[None, :]
    py = Y[:, None] + R[:, None] * RING_Y[None, :]
    if ALONG is not None and np.any(ALONG):
        t = R[ALONG, None] * RING_X[None, :]          # the ring's points projected on the module's length
        px[ALONG] = X[ALONG, None] + t * np.cos(YAW[ALONG])[:, None]
        py[ALONG] = Y[ALONG, None] + t * np.sin(YAW[ALONG])[:, None]
    G = ground.at(px, py)
    d = Z[:, None] - G
    plain = LIFT <= 0
    off = plain & (((d > FLOAT + 1e-6).any(axis=1)) | ((d < -(BHI * H)[:, None] - 1e-6).any(axis=1)))
    hero = plain & HERO & ((G[:, 0] - Z) < HERO_BURY * H - 1e-6)
    hang = plain & (((d[:, 1:] > FLOAT + 1e-6).sum(axis=1)) > OVERHANG_MOST * 8)
    return np.nonzero(off)[0], np.nonzero(hero)[0], np.nonzero(hang)[0]


def ANY_GROUND(x, y):
    """corridor_hits()'s ground under every piece at any height: every piece counts whatever its base (the drawn file's view: it keeps no ground;
    side_pieces.verify() names the keys whose pieces stand over the way's head room in the header, bake/tools/place_walls_census.py reads them)."""
    return np.full(len(x), np.inf)


def corridor_hits(X, Y, R, H, Z, ground_at_xy, cx, cy, ax, ay, half_w, half_len, clear_h=CLEAR_H):
    """Indices of the pieces that stand in an exit's corridor: a rectangle centred (cx, cy), long axis (ax, ay) (the way through), `half_w` each side
    of the way, `half_len` along it. A piece counts when taller than CLEAR_H, with its base under HEAD_ROOM over the ground, and its footprint
    reaches into the way by more than 0.05."""
    dx, dy = X - cx, Y - cy
    along = dx * ax + dy * ay
    across = dx * (-ay) + dy * ax
    near = (np.abs(along) < half_len + R) & (np.abs(across) < half_w + R - 0.05)
    idx = np.nonzero(near & (H > clear_h))[0]
    if len(idx):
        g = ground_at_xy(X[idx], Y[idx])
        idx = idx[(Z[idx] - g) < HEAD_ROOM]
    return idx


def way_land_bad(ground, cx, cy, ax, ay, half_len):
    """Whether the land along an exit's way (centre line, 0.5 apart) has a step over WALK_STEP. Where the way walks into water the walker stands
    on the water's sheet, not its bed: side_land.Fine.level(), the one reading of the walker's surface (a Ground with a `sheet`)."""
    t = np.arange(-half_len, half_len + 0.01, 0.5)
    X, Y = cx + ax * t, cy + ay * t
    H = ground.at(X, Y)
    if getattr(ground, "sheet", None) is not None:
        from bake.side_pieces import side_land
        H = np.fmax(H, side_land.Fine(ground.fine, ground.west, ground.north, ground.per, sheet=ground.sheet).level(X, Y))
    return bool((np.abs(np.diff(H)) > WALK_STEP).any())


def listing(closed, named, twins=None):
    """T0's listing (FEAT.67 S4 K2): the reason each closed side has, {key: reason}. `named` is [(reason, keys)] in order of precedence (its
    pieces first, then the lists the file carries -- land, held -- then the reasons a side is left to another drawer); a side in none
    is "unlisted": nothing draws it and nothing says why. A side in none whose line another edge owns (`twins`: {key: twin}, side_compose's
    `same_as`) has its twin's reason. Nothing may drop silently: the count of each reason only falls (tests/side_unlisted_ratchet.json)."""
    def why(key):
        return next((w for w, keys in named if key in keys), "unlisted")
    out = {key: why(key) for key in closed}
    for key, twin in (twins or {}).items():
        if out.get(key) == "unlisted":
            out[key] = out.get(twin) or why(twin)
    return out


def entrance_off(uc, width, length, ent, rooms, cell):
    """T7's place rules for an entrance (FIX.417): its gap [uc - width/2, uc + width/2] lies on its edge's stretch [0, length] (side_pieces.geo_of():
    the stretch the two rooms share, never a wider room's whole side), and each face's `along` (side_compose.along_of(), the leaf's place in that
    room) is the entrance's plan point from the middle of that room's own side. `rooms` {id: room} (a cell's x, y or a frame's `rect`), `cell` the
    units of a cell. Returns the reasons it fails, [] where it stands right."""
    from bake.coarse_plan import plan_world as pw
    out = []
    if uc - width / 2 < -1e-6 or uc + width / 2 > length + 1e-6:
        out.append("entrance off the stretch")
    for face in (ent.get("faces") or {}).values():
        room = rooms.get(face.get("room"))
        if room is None or "along" not in face or face.get("side") not in pw.SIDES:
            continue
        p, q = pw.corners_of(room, face["side"])
        k = 0 if face["side"] in ("north", "south") else 1
        if abs(ent["at"][k] - (p[k] + q[k]) / 2.0 * cell - face["along"]) > 0.01:
            out.append("along off its room's side")
    return out


# --- B5: a side another drawer holds (the header's `held`) is held only where that drawer stands for a body in the room ------------------------------
# The user, 2026-11-28 (block B5; design decided by Fable, storage notes B5-design): inside towns, houses and local spaces a side with no exit was
# held "model" or "twin" and drawn as nothing where that drawer was not there for the player. One rule, read by the stage (side_pieces.run(),
# side_frames.lay_storey()), its verify (T0) and the detector (tools/side_closers_census.py): a side may be held only by a closer that stands on
# its line, in the room's frame and storey, at the room's floor, and is shown to a body in that room; an unproven hold is laid instead.

HOLDERS = ("model", "twin")     # the held reasons that name another drawer of the side (all other reasons state why nothing stands: a fall, open)
SPAN_HOLDERS = ("icon", "gem", "mouth")  # T4: the held reasons whose drawer is a model or a cave mouth's land, proven by the spans it stands on (holds_cover(); bake/side_pieces/side_takers.py; FIX.799 side_small.mouth_hold())
TAKEN_OFF = ("building", "storey", "portal")    # side_small.model_rooms() kinds whose model the client takes off with the body inside (MapRoof.take_off())
# FIX.799 E4 (night plan 2026-12-03, Fable): every held reason has its proof, or it is no hold. The proof kinds:
#   SPANS a model, a cave mouth's land or a bridge's deck on the line, by the spans it stands on (holds_cover(); side_pieces.run()); MODEL/TWIN the drawer seen by the body
#   (holder_stands()); COVERED another key's pieces cover the line (side_stretches.covered()); WAY the face is a way's (an exit on it:
#   nothing closes a way's face, FIX.833 exit.record); OPEN_BY the edge says why the face stays open (its closure's `open_by`, or its
#   decider's: a fall, a drop); DRAWER a game-side drawer named by its reason (a miniature's own sides), proven after
#   the bake by tools/side_closers_census.py on the drawn files (its `held` cause: a DRAWER hold on a side it finds open). A reason not in
#   HOLD_PROOFS proves nothing.
SPANS, MODEL, TWIN, COVERED, WAY, OPEN_BY, DRAWER, HAND = "spans", "model", "twin", "covered", "way", "open_by", "drawer", "hand"
HOLD_PROOFS = {"icon": SPANS, "gem": SPANS, "mouth": SPANS, "model": MODEL, "twin": TWIN, "stretch": COVERED,
               "open": WAY, "knob": WAY, "aloft": WAY, "ring": WAY, "over_wall": WAY, "small_room": WAY,
               "unstated": OPEN_BY, "sea_cliff": OPEN_BY, "fall_air": OPEN_BY, "drop": OPEN_BY,
               "bridge": SPANS, "miniature": DRAWER, "hand_unlaid": HAND}
HOLD_TICKETS = {"hand_unlaid": "FIX.843"}      # a hold that waits on a ticket: a hand line whose family nothing fits (its fate "not", side_hand.refused():
                                               # Fable's call C, its family or nothing), held until FIX.843 seats its family
OPEN_HELD = "open"              # a way the bake lays nothing for: open ground, proven by the way (WAY); side_pieces.run() and side_frames hold it
ROOM_DRAWN = ("sea_cliff",)     # the held reasons the room's own builder draws (a cliff top's side onto the sea: its SeaCliffs face, FIX.597); every
                                # other hold names a drawer that is not the room's, so the client stands down for it. Written into the header
                                # (`room_drawn`) and read by the client (SidePieces): the one list (FIX.799 E4: the client keeps no copy)


def is_way(e, face=None):
    """Whether edge `e` is a way at face `face` ("a", "b"; None either): an exit on that face, or an opening or drawn way (WAY's proof)."""
    if e is None:
        return False
    if face is not None:
        return bool(e.get("exit_" + face)) or bool(e.get("exit_across")) and e.get("kind") in ("opening", "drawn")
    return bool(e.get("exit_a") or e.get("exit_b") or e.get("exit_across")) or e.get("kind") in ("opening", "drawn")


def open_by(e):
    """The stated reason edge `e` leaves a face open (a closure's `open_by`: waterfront, sea, bridge, bank, hand, palisade...), or ""."""
    return next((str((e.get(c) or {}).get("open_by")) for c in ("closure_a", "closure_b") if (e or {}).get(c) and (e.get(c) or {}).get("open_by")), "")


def header_proof(reason, e):
    """Whether held reason `reason` of edge `e` is proven by the facts the header has (WAY, OPEN_BY); None for a proof made elsewhere
    (SPANS, MODEL, TWIN, COVERED by the stage, DRAWER by the census after the bake); False for a reason HOLD_PROOFS does not name."""
    kind = HOLD_PROOFS.get(reason)
    if kind is None:
        return False
    if kind == WAY:
        return is_way(e)
    if kind == OPEN_BY:
        return bool(open_by(e))
    return None         # SPANS, MODEL, TWIN, COVERED: the stage's (side_pieces.run(), unproven_holds()); DRAWER: the census's, after the bake


COVER_MOST = 0.6            # share of a side's length its closers cover, at least, for the side to read closed
ACROSS = 2.5                # units off the side's line a closing piece may stand (a course set in, a wall's thickness)
ACROSS_SHARE = 0.25         # ... and at most this share of the room's depth across the line (a small room's own walls stay its own)
BELOW, OVER = 1.5, 0.5      # a piece closes a floor it stands at most BELOW over and whose top is at least OVER above it (times the room's scale)
ALONG = 0.7                 # a long piece (a wall, a kit's module) closes a side only laid along it: |cos| of its yaw to the line, at least
BUILT_TERRAIN = ("INDOORS", "CITY", "TUNNEL", "CAVERN")     # a room of these is built or roofed; any other under the open sky is the land's


def open_air(terrain, sky=None):
    """Whether a room of `terrain` (and frame row `sky`, where known; else built terrain is roofed) is under the open sky in natural terrain: its
    side with no exit is the land's (the frame's land, the open world; the user's rule: no kit walls on the open world grid)."""
    return (sky if sky is not None else "roofed" if terrain in BUILT_TERRAIN else "open") == "open" and terrain not in BUILT_TERRAIN


def model_shown(kind, beside=False):
    """Whether a model is shown to a body in a room of side_small.model_rooms() kind `kind`: a model that is the room's inside ("inside", ADR
    0093: Durin's Tower) stays; one that is the room's outside is taken off with the body inside (TAKEN_OFF); a room under no model (None)
    sees one only standing across its side (`beside`: the street before a house)."""
    return kind == "inside" or kind is None and bool(beside)


def storey_drawn(body, other):
    """Whether a miniature's room on storey `other` is drawn with the body on storey `body` of the same miniature (storeys off the entrance's:
    -1 a cellar, 1 a loft; Storeys.shown_storeys()): with the body on the entrance's storey or over it, from the entrance's up to the body's (a
    building cut open at the body's storey); with it in a cellar, the cellar's storey alone. A storey not known (None) is drawn. The miniature's
    `below` "seen" (the wreck under the Shallow Gulf) is not read: no twin wall stands under a sea."""
    if body is None or other is None:
        return True
    return other == body if body < 0 else 0 <= other <= body


def holder_stands(reason, room, kind=None, twin_laid=False, shown_to=None, share=None, air=False, beside=False, drawn=True, spans=None, length=None):
    """Whether side hold `reason` (the header's `held`) is proven for a body in room `room`:
    - for a room in the open air (`air`, open_air(): a battlement, a yard, a ledge by a kiln) any hold: its side is the land's, no wall of its own;
    - "model": the model is shown to that body (model_shown(`kind`, the room's model_rooms() kind, `beside`));
    - "twin": the twin's pieces are laid (`twin_laid`), shown to that body (`shown_to`: the twin's `inside_only` rooms, None for every body),
      their room is drawn with that body (`drawn`, storey_drawn(): a cellar drawn on its house's rectangle, 6169 under 6168, shows none of the
      house's walls) and, where measured (`share`, on_line()'s cover of the room's own line at its floor), cover COVER_MOST of the side;
    - "icon", "gem" (SPAN_HOLDERS): a model on the land, proven by the `spans` (u0, u1) it stands on along the line of `length` units
      (holds_cover()); open air proves nothing for them (T4, FIX.793);
    - any other reason: header_proof() (WAY, OPEN_BY, DRAWER: HOLD_PROOFS); a reason HOLD_PROOFS does not name is no hold (FIX.799 E4).
    An unproven hold is no closer: the stage lays the side (side_small.under_model(), side_pieces.run()), T0 fails one left unlaid."""
    if reason in SPAN_HOLDERS:
        return spans is not None and length is not None and holds_cover(spans, length)
    if reason == "model":
        return model_shown(kind, beside) or bool(air)
    if reason == "twin":
        return bool(air) or bool(twin_laid) and bool(drawn) and (shown_to is None or room in shown_to) and (share is None or share >= COVER_MOST)
    return reason in HOLD_PROOFS


def on_line(cols, idx, line, floor, scale=1.0, open_air=False, level=True):
    """The pieces among `idx` (indices into numpy columns `cols`: x, y, z, h, w, yaw, closes, linear) that close a room's side where the game
    draws it: on its line, ACROSS (or ACROSS_SHARE of the room's depth) off it, laid along it, inside its stretch, and at the room's floor
    (BELOW, OVER at the room's `scale`; not asked with `level` False, nor for a room in the `open_air`: a course on the land follows the land).
    `line` (axis, at, lo, hi, depth) in units: axis "x" a west/east side at x = at, along y lo..hi; "y" a north/south one; depth the room's
    across it. `cols["z"]` is the height each piece stands at, as `floor` is given. Returns (indices, [(a, b)] their spans along the side)."""
    axis, at, lo, hi, depth = line
    across = min(ACROSS, ACROSS_SHARE * depth)
    if not len(idx):
        return [], []
    pos = cols["x"][idx] if axis == "x" else cols["y"][idx]
    along = cols["y"][idx] if axis == "x" else cols["x"][idx]
    z, h = cols["z"][idx], cols["h"][idx]
    yaw = cols["yaw"][idx]
    lined = np.abs(np.sin(yaw) if axis == "x" else np.cos(yaw)) >= ALONG
    at_floor = stands_at(z, h, floor, scale) if level and not open_air else True
    keep = cols["closes"][idx] & (np.abs(pos - at) <= across) & at_floor & (along >= lo) & (along <= hi) & (lined | ~cols["linear"][idx])
    sel = idx[keep]
    half = np.maximum(cols["w"][sel], 0.5) / 2.0
    al = along[keep]
    return sel.tolist(), list(zip((al - half).tolist(), (al + half).tolist()))


def stands_at(z, h, floor, scale=1.0):
    """Whether a piece standing at height `z`, `h` tall (numbers or numpy columns) closes a room at `floor`: it stands at most BELOW over that floor
    and its top is at least OVER above it, times the room's `scale` (a room drawn small has its walls laid at its scale, bake/side_pieces/side_small.py). The
    one band of B5's "at the room's floor": on_line() (the census, the share a side's closers cover) and T0's twin (side_pieces.unproven_holds())."""
    k = min(1.0, max(scale, 0.05))
    return (z <= floor + BELOW * k) & (z + h >= floor + OVER * k)


def holds_cover(spans, length, ways=()):
    """T4 (FIX.793, "a hold names its taker"; Fable's houses review, 2026-12-02): whether the spans (u0, u1) its taker stands on along a held
    line of `length` units, with its `ways` (u0, u1: the corridors that cross it), leave no open stretch longer than GAP_MOST: the line reads
    closed where no way passes. The one check of a hold that names a drawer: a frame's icon and a gem (bake/side_pieces/side_takers.py) now, the mouths'
    and the bridge's deck. Open air proves nothing here: a model on a field covers what it covers. Pure."""
    if length <= 0.0:
        return True
    at = 0.0
    for a, b in merge([(max(a, 0.0), min(b, length)) for a, b in list(spans) + list(ways) if b > 0.0 and a < length]):
        if a - at > GAP_MOST:
            return False
        at = max(at, b)
    return length - at <= GAP_MOST


def covered(spans, lo, hi):
    """Share of lo..hi the union of intervals `spans` covers."""
    if hi <= lo:
        return 0.0
    got = sum(b - a for a, b in merge([(max(a, lo), min(b, hi)) for a, b in spans if b > lo and a < hi]))
    return got / (hi - lo)
