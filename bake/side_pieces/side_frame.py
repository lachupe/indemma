"""An entrance's pieces on the land (bake/side_pieces/side_pieces.py calls them with itself as `sp`): the enclosure run either side and the frame;
and the colours of the frame pieces (FEAT.67 P2.2 S2): posts and lintel are timber or stone, never the enclosure's foliage.

The user's entrance rules (2026-11-08; side_compose.entrance_rule() types the entrance):
  R1  a gap (a way through a hedge, a fence or into a wood, or any gap outside a wall) is a break in the course (the worn path is painted on the land, a ticket):
      no posts, no lintel, unless the way has a real door leaf (closed or locked), which gets field-gate posts to hang on; a gate or stile the words name is posts set in the course (a field gate: no lintel), and the path through it
  C3  a full frame (posts and a lintel) only in a built wall (BUILT_WALLS); a doorway in a hedge, a fence, a wood or a low stone wall is a field
      gate (posts, no lintel: square stones of the wall's stone in a low wall, tall logs in a palisade), in a rock face its mouth, never a lintel
      on a low wall or a hedge (the user's D5 answers 1, 5, 6; FEAT.67 S4c C3); a secret is never framed (D4)
  R2  an archway or gateway with a `flank` has a short wall run either side of its gap and the family's course beyond; the arch itself is the
      client's piece (FEAT.144 T10's, or the way's doorway prop), so the bake frames no archway and no flanked gateway

The frame took the enclosure's colour, so a doorway in a hedge had flat green posts and a green lintel (pale from above). The rule:
  posts   a green-dominant enclosure colour (hedge, bramble, reed) gives TIMBER; any other colour (stone, timber) is kept
  lintel  always darker than the posts: a green enclosure gives BEAM; any other colour is darkened by BEAM_SHADE
"""
from __future__ import annotations

import math

import numpy as np

from bake.side_pieces import piece_footing
from bake.side_pieces.leaf_frame import FIELD_GATE_H, FRAME_POST_H, UNFRAMED_LEAVES
from bake.side_pieces.yard_kinds import YARD_KINDS

TIMBER = 0x8b6b45
BEAM = 0x4a3a28
BEAM_SHADE = 0.6


def is_green(col):
    r, g, b = (col >> 16) & 255, (col >> 8) & 255, col & 255
    return g > r and g >= b


def darken(col, k):
    return (int(((col >> 16) & 255) * k) << 16) | (int(((col >> 8) & 255) * k) << 8) | int((col & 255) * k)


def frame_colours(enclosure_col):
    """(post colour, lintel colour) for an enclosure of this colour."""
    if is_green(enclosure_col):
        return TIMBER, BEAM
    return enclosure_col, darken(enclosure_col, BEAM_SHADE)


WALL_DARKEN = 0.62
WALL_VALUE = 8
WALL_LEAN = 5
WALL_MAX = 0x6e


def wall_tint(col, rng):
    """The colour of one box of a stone wall run (rng seeded per piece by the caller)."""
    shade, lean = rng.randint(-WALL_VALUE, WALL_VALUE), rng.randint(-WALL_LEAN, WALL_LEAN)
    base = [int(((col >> s) & 255) * WALL_DARKEN) for s in (16, 8, 0)]
    chans = [base[0] + shade + lean, base[1] + shade, base[2] + shade - lean]
    chans = [max(0, min(WALL_MAX, c)) for c in chans]
    return (chans[0] << 16) | (chans[1] << 8) | chans[2]


FRAMED = ("doorway", "gate", "gateway", "portcullis", "breach", "postern")
FIELD_GATE = ("hedge", "fence", "wood", "wall", "ruin")
STONE_GATE = ("wall", "ruin")
BUILT_WALLS = ("front",)
OPEN_GAP = ("wall", "ruin", "front")
HUNG_LEAVES = ("closed", "locked")
PALISADE = "palisade"
PALISADE_POST_H = 3.0


def free_arch(rec):
    """Whether way record `rec` is an arch standing free between two open squares (side_compose: `free`, MAPEDIT.807): no run either side
    of its gap and nothing to close; the one test (lay_enclosure(), side_pieces.run()'s close_side, side_stretches.plan()'s reason to lay)."""
    return ((rec.get("enclosure") or {}).get("run") or {}).get("to_corner") is False


FRAME_ROLES = ("frame", "lintel", "mouth")
GATE_REACH = 2.5


WALLED_FRAMES = ("arch", "arch_open", "posts_lintel")


OPENING_ROLES = FRAME_ROLES + ("ford", "kit_door", "kit_mouth")


def walled_both_sides(ps, uc):
    """Whether pieces `ps` of a side hold wall course on both sides of `uc` along it (ADR 0427): the one test an arch's wall passes."""
    course = [p.u for p in ps if p.role not in OPENING_ROLES]
    return any(u < uc for u in course) and any(u > uc for u in course)


BUILT_MESHES = ("wall", "field_wall", "field_wall_short", "wall_broken", "ruin_run", "ruin_breach", "ruin_run_numenorean")


def built(piece):
    """Whether a side's piece is masonry: a wall kit's piece or a stretch of stone wall, whole or ruined. A bush, a tree, a fence, a boulder
    or loose rubble is no wall an arch can stand in (FIX.1610)."""
    return str(piece.mesh).startswith("kit:") or piece.mesh in BUILT_MESHES


def built_both_sides(ps, uc):
    """walled_both_sides() of the side's masonry alone: the wall the client's arch stands in."""
    return walled_both_sides([p for p in ps if built(p)], uc)


def frame_stands(rec, ps, uc, land_closed=False):
    """Whether way record `rec`'s frame stands (FIX.833): a piece of the side's own course stands (`ps`, none of FRAME_ROLES), the land closes
    the side (`land_closed`), or the way is a ford. An arch or a doorway frame (WALLED_FRAMES, an archway or gateway) stands only with course on
    both sides of its gap's middle `uc` (walled_both_sides(), ADR 0427). The one rule both frame_pieces() callers ask."""
    ent = rec.get("entrance") or {}
    if land_closed or ent.get("type") == "ford":
        return True
    if ent.get("frame") in WALLED_FRAMES or ent.get("type") in ARCH_TYPES:
        return walled_both_sides(ps, uc)
    return any(p.role not in FRAME_ROLES for p in ps)


def arch_stands(edge, ps, uc, rec=None):
    """Whether the edge's arch (`edge["arch"]`, bake/edges/doors.py) stands on its side: the side's pieces `ps` hold built wall on both sides of
    `uc`, the gap's middle (built_both_sides(), ADR 0427), and its way record `rec` is no gap whose arch nothing names (side_compose.unnamed_arch(), FIX.1600).
    The one decider of the client's edge arch (side_pieces.run()'s `arches`, RoomArches reads it)."""
    return bool(edge.get("arch")) and not (rec or {}).get("unnamed_arch") and built_both_sides(ps, uc)


def unframed(rec):
    """Way record `rec` with no frame (frame_stands() False): a copy whose entrance's look names frame none, so the client draws no arch and fits
    the leaf to no opening (the entrance row reads the side's record: side_bodies.entrances_of())."""
    ent = dict(rec.get("entrance") or {})
    if not ent or ent.get("frame", "none") == "none":
        return rec
    ent["frame"] = "none"
    ent.pop("opening", None)
    return dict(rec, entrance=ent)


def lay_enclosure(sp, g, rng, rec):
    """The enclosure run of an opening: the whole side but the entrance's gap (a secret's side is whole), one kind; an arch's `flank` (R2) a wall
    run of its own kind either side of the gap, the course beyond it."""
    enc = rec["enclosure"]
    if free_arch(rec):
        return []
    kind = enc["kind"] if enc["kind"] in sp.SPEC else sp.DEFAULT_KIND
    ent = rec["entrance"]
    uc, w = sp.entrance_gap(g, rec)
    a, b = max(0.0, uc - w / 2.0), min(g.L, uc + w / 2.0)
    flank = enc.get("flank")
    if not flank:
        return sp.lay_course(g, rng, kind, 0.0, a, "enclosure") + sp.lay_course(g, rng, kind, b, g.L, "enclosure")
    fk = flank["kind"] if flank["kind"] in sp.SPEC else "town_wall"
    fa, fb = max(0.0, a - flank["units"]), min(g.L, b + flank["units"])
    return (sp.lay_course(g, rng, kind, 0.0, fa, "enclosure") + sp.lay_course(g, rng, fk, fa, a, "enclosure")
            + sp.lay_course(g, rng, fk, b, fb, "enclosure") + sp.lay_course(g, rng, kind, fb, g.L, "enclosure"))


FRAMES = ("none", "posts", "posts_lintel", "arch", "arch_open", "recess", "flush", "kit_doorway")
ARCH_TYPES = ("archway", "gateway")
ARCH_IN_COURSE = ("wall", "ruin", "front", "rock", "water")
LOW_POST_H = 1.2
LINTEL_LIFT = 2.4
POST_OVERLAP = 0.05
MOUTH_H = 2.2
GROWN_FAMILIES = ("hedge", "fence", "wood", "plant")
FOUND_OF = {"rock": "rock", "bank": "rock", "hedge": "branches", "wood": "branches", "fence": "branches", "plant": "branches"}
FOUND_MATERIAL = {"rock": "rock", "branches": "growth", "boulder": "rock", "stonedoor": "stone"}


def field_gate(etype, family, state, flank=None, kind=""):
    """Whether the entrance hangs on a field gate's posts (R1, S4c C3): a door's leaf in a gap, a gate, a doorway or gateway in a hedge, a fence,
    a wood, a low stone wall or a palisade; never a flanked gateway (R2: the arch)."""
    if not (family in FIELD_GATE or kind == PALISADE):
        return False
    if etype == "gap":
        return state in HUNG_LEAVES
    if etype in FRAMED and (family in BUILT_WALLS or family == "rock"):
        return False
    return etype == "gate" or etype in FRAMED and not (etype in ARCH_TYPES and flank)


def frame_of(etype, family, state, flank=None, kind="", leaf=""):
    """The frame of an entrance (FRAMES), pure: `etype` side_compose's type, `family` the enclosure's, `state` what hangs (HUNG_LEAVES, "secret",
    "none"), `flank` R2's wall run, `kind` the course kind laid (a palisade), `leaf` the baked leaf hung (a natural one in a hedge, fence or
    wood stands in a plain break with no posts). What frame_pieces() lays:
      none          a secret (D4), a portal (D5 answer 6: the place's front), a ford's stones, a cleft's rocks, a plain break in the course
      posts         field-gate posts (R1, C3), a wall gap's low posts, a stile's
      posts_lintel  a door frame, only in a built wall (BUILT_WALLS)
      arch          the client's arch in its course or with R2's flank; arch_open an archway in a hedge, fence or wood course (both only with
                    course on both sides of the gap: frame_stands())
      recess        a doorway in a rock face's course (D5 answer 5): the gap topped at a mouth's height (MOUTH_H) with the leaf in it; no
                    piece is laid, since a course of rocks has no face a dark recess could be cut into (MAPEDIT.1346: "a flying black square")
    `flush` (a plank door set in a plain wall, side_frames) and `kit_doorway` (a kit's doorway piece, side_kits) are the kit passes'."""
    if state == "secret" or etype in ("secret", "portal", "ford", "cleft"):
        return "none"
    if etype in ARCH_TYPES and (etype == "archway" or flank):
        return "arch" if flank or family in ARCH_IN_COURSE else "arch_open"
    if leaf in UNFRAMED_LEAVES and family in GROWN_FAMILIES and kind != PALISADE and state in HUNG_LEAVES and etype != "stile":
        return "none"
    if field_gate(etype, family, state, flank, kind) or etype == "stile" or etype == "gap" and family in OPEN_GAP:
        return "posts"
    if etype in FRAMED and family in BUILT_WALLS:
        return "posts_lintel"
    if etype in FRAMED and family == "rock":
        return "recess"
    return "none"


def post_h(etype, family, state, flank=None, kind=""):
    """The height of an entrance's posts (frame "posts"): a field gate's FIELD_GATE_H until stand_frame() gives it its course's (a palisade's PALISADE_POST_H), else the low posts."""
    if field_gate(etype, family, state, flank, kind):
        return PALISADE_POST_H if kind == PALISADE else FIELD_GATE_H
    return LOW_POST_H


def opening_of(frame, etype, family, state, width, flank=None, kind=""):
    """[w, h] the frame leaves a leaf: the gap between the posts and their height, the lintel's foot, the mouth's; None where the frame sets no
    height (none, an arch: the client's piece, the leaf at its own size)."""
    h = {"posts": post_h(etype, family, state, flank, kind), "posts_lintel": LINTEL_LIFT, "recess": MOUTH_H}.get(frame)
    return None if h is None else [round(float(width), 3), h]


def entrance_look(door, ent, family, flank=None, kind="", secret=False):
    """The frame of a land entrance (side_compose.plan_openings, FEAT.217): `frame`, `leaf` the edge step's leaf it frames (DoorLook, never
    chosen here: the way record's leaf is the one, way_records.set_walls() fits it to the course), `opening` (the frame's [w, h], for a refit),
    and for a secret its found_leaf and found_material (D4: natural, unseen until found; no frame)."""
    etype, state = ent["type"], "secret" if secret else ent.get("state", "none")
    leaf = str((door or {}).get("leaf") or "none")
    frame = frame_of(etype, family, state, flank, kind, leaf)
    opening = opening_of(frame, etype, family, state, ent["width"], flank, kind)
    out = {"frame": frame, "leaf": leaf}
    if opening:
        out["opening"] = opening
    if state == "secret" and (door or {}).get("found_leaf"):
        found = (door or {}).get("found_leaf") or FOUND_OF.get(family, "stonedoor")
        out.update(found_leaf=found, found_material=(door or {}).get("found_material") or FOUND_MATERIAL.get(found, "stone"))
    return out


def as_laid(rec, door, kind):
    """Opening `rec` with its entrance's look for the course kind side_pieces lays (a town wall's palisade, side_bodies.WALL_MAIN, hangs its
    palisade gate on log posts: frame_of()'s `kind`); `rec` itself, changed in place."""
    if kind == PALISADE and "enclosure" in rec:
        enc = rec["enclosure"]
        rec["entrance"].update(entrance_look(door, rec["entrance"], enc.get("family", ""), enc.get("flank"), kind, bool(rec.get("secret"))))
    return rec


def header_look(ent):
    """The header row's 5th element (side_pieces.bin `entrances[key][4]`): {frame, opening (the cut the frame leaves, where it sets one: the way's opening, FIX.922)} of an entrance with its look, and
    `secret_faces` where its door is hidden from one face only (FIX.434, side_portals.shared(): {"room:dir": {room, secret, cover, found_leaf,
    found_material}}; the client shows the cover toward the hidden face until found)."""
    out = {"frame": ent.get("frame", "none")}
    if ent.get("opening"):
        out["opening"] = [round(float(v), 3) for v in ent["opening"]]
    if ent.get("secret_faces"):
        out["secret_faces"] = ent["secret_faces"]
    return out


def over_ground(p):
    return p.h + p.lift if p.under is None else p.z + p.h - p.under


def stands_in_course(p):
    return p.kind in YARD_KINDS and p.role not in FRAME_ROLES + ("small",) and p.mesh != "tree"


def top_beside(pieces, uc, w, along=lambda p: p.u, scale=1.0):
    reach = max(w, GATE_REACH * scale)
    sides = ([p for p in pieces if along(p) <= uc - w / 2.0 and along(p) + p.ar >= uc - w / 2.0 - reach],
             [p for p in pieces if along(p) >= uc + w / 2.0 and along(p) - p.ar <= uc + w / 2.0 + reach])
    tops = [max(over_ground(p) for p in side) for side in sides if side]
    return min(tops) if tops else None


def gate_course(pieces, uc, w, tags):
    return top_beside([p for p in pieces if stands_in_course(p)], uc, w) if "field_gate" in tags else None


def topped(sp, ground, post, top):
    """Gives a standing `post` its `top` and keeps its foot within the ground band (piece_footing.check_footing()): a lower post may bury less of
    itself, so it rises to where its share of the highest ground under it still fits, or stays as tall as that share needs."""
    feet = ground.at(post.x + post.r * piece_footing.RING_X, post.y + post.r * piece_footing.RING_Y)
    low, high, share = float(feet.min()), float(feet.max()), min(post.bhi, sp.SINK_MOST.get(post.mesh, post.bhi))
    fits = (high - share * top) / (1.0 - share)
    if fits > post.z:
        post.z = min(math.ceil(fits * 100.0) / 100.0, max(post.z, math.floor((low + piece_footing.FLOAT) * 100.0) / 100.0))
    post.h = max(top - post.z, (high - post.z) / share)


def stand_frame(sp, ground, pieces, course=None):
    held, _ = sp.stand(ground, pieces)
    if course is not None:
        for post in held:
            if post.role == "frame":
                topped(sp, ground, post, post.under + course)
    beam = next((p for p in held if p.role == "lintel"), None)
    if beam is not None:
        for post in held:
            if post.mesh == "post" and post.role == "frame":
                post.h = max(post.h, beam.z + POST_OVERLAP - post.z)
    return held


def frame_pieces(sp, g, rng, rec, fam_kind):
    """Posts, lintel, cleft flanks, ford stones, a mouth: the entrance's pieces at the plan point, laid from frame_of(). Returns (pieces, kinds
    counted)."""
    ent = rec["entrance"]
    uc, w = sp.entrance_gap(g, rec)
    et = ent["type"]
    family = rec["enclosure"].get("family")
    flank = rec["enclosure"].get("flank")
    out, tags = [], []
    if rec.get("secret") or ent.get("state") == "secret":
        return out, ["secret"]
    state = ent.get("state", "none")
    frame = frame_of(et, family, state, flank, fam_kind, str(ent.get("leaf") or ""))
    col, beam = frame_colours(sp.SPEC.get(fam_kind, sp.SPEC[sp.DEFAULT_KIND])[6])
    v0 = 0.0

    def add(mesh, role, u, v, r, h, blo=0.1, bhi=0.4, lift=0.0, yaw=None):
        out.append(sp.Piece(g, mesh, role, u, v, r, r, h, g.dir if yaw is None else yaw, sp.tint(col, rng), blo, bhi, fam_kind, lift))

    def posts(h):
        for s in (-1, 1):
            add("post", "frame", uc + s * (w / 2 + 0.25), v0, 0.2, h)

    if et == "ford":
        for v in np.arange(g.lo, g.hi + 0.01, 0.8):
            add("step", "ford", uc + rng.uniform(-0.8, 0.8) * w / 2, float(v), 0.3, 0.15, 0.0, 0.1)
        add("cobble", "ford", uc, v0, w / 2, 0.08, 0.0, 0.1)
        return out, ["ford"]
    if et == "cleft":
        for s in (-1, 1):
            add("rock", "frame", uc + s * (w / 2 + 0.8), v0, 0.8, 2.2, 0.15, 0.5, yaw=rng.uniform(0, 6.28))
        return out, ["cleft"]
    if frame == "posts" and field_gate(et, family, state, flank, fam_kind):
        if fam_kind == PALISADE:
            for s in (-1, 1):
                add("post", "frame", uc + s * (w / 2 + 0.3), v0, 0.28, PALISADE_POST_H)
        elif family in STONE_GATE:
            for s in (-1, 1):
                stone = sp.SPEC.get(fam_kind, sp.SPEC["drystone_wall"])[6]
                out.append(sp.Piece(g, "rock", "frame", uc + s * (w / 2 + 0.5), v0, 0.5, 0.5, FIELD_GATE_H, rng.uniform(0, 6.28), wall_tint(stone, rng), 0.1, 0.3, fam_kind))
        else:
            posts(FIELD_GATE_H)
        tags.append("field_gate")
    elif frame == "posts":
        posts(LOW_POST_H)
        if et == "stile":
            add("step", "frame", uc, v0, 0.4, 0.35)
            tags.append("stile")
    elif frame in ("arch", "arch_open"):
        tags.append("arch")
    elif frame == "posts_lintel":
        posts(FRAME_POST_H)
        out.append(sp.Piece(g, "lintel", "lintel", uc, v0, w / 2 + 0.5, w / 2 + 0.5, 0.35, g.dir, sp.tint(beam, rng), 0.0, 0.0, fam_kind, LINTEL_LIFT))
        tags.append("frame")
    elif frame == "recess":
        tags.append("mouth")
    elif et in ("gap",) + FRAMED:
        tags.append("gap")
    return out, tags
