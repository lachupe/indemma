"""An entrance's pieces on the land (bake/side_pieces.py calls them with itself as `sp`): the enclosure run either side and the frame;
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

import numpy as np

TIMBER = 0x8b6b45            # the fence's timber
BEAM = 0x4a3a28              # a dark beam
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


# FIX.394: a dry-stone or ruin wall run is a chain of low boxes. In the stone tint (#9a9486 and near) their sunlit tops read as pale slabs, brighter
# than the land; and every box was one grey. A wall stone is weathered: darker than the palette stone, a value of its own, a warm or cool lean.
WALL_DARKEN = 0.62           # the palette stone x this: a top face in sun still sits at or below the land's ground (regions.json ground colours are ~0x62-0x6b)
WALL_VALUE = 8               # per-piece brightness shift, +/-
WALL_LEAN = 5                # per-piece warm (red up, blue down) or cool (the reverse) lean, +/-
WALL_MAX = 0x6e              # no channel of a wall stone may exceed this (the bound the rule test holds)


def wall_tint(col, rng):
    """The colour of one box of a stone wall run (rng seeded per piece by the caller)."""
    shade, lean = rng.randint(-WALL_VALUE, WALL_VALUE), rng.randint(-WALL_LEAN, WALL_LEAN)
    base = [int(((col >> s) & 255) * WALL_DARKEN) for s in (16, 8, 0)]
    chans = [base[0] + shade + lean, base[1] + shade, base[2] + shade - lean]
    chans = [max(0, min(WALL_MAX, c)) for c in chans]
    return (chans[0] << 16) | (chans[1] << 8) | chans[2]


# =================================================================================================================================
# an entrance's pieces (moved from side_pieces.py, FEAT.67 R1/R2/R7)
# =================================================================================================================================
FRAMED = ("doorway", "gate", "gateway", "portcullis", "breach", "postern")     # posts and a lintel (an archway is the client's arch, R2)
# A "portal" (a way into a space) lays no frame: the place's front comes from its words (FEAT.144 T14, the user's D5 answer 6:
# no bare door frame), so the bake leaves the gap to it.
FIELD_GATE = ("hedge", "fence", "wood", "wall", "ruin")    # a gate in these is a field gate: posts in the course, no lintel (R1; the low stone walls, S4c C3)
STONE_GATE = ("wall", "ruin")                # ... whose posts are square stones of the wall's own stone (the wall's tint), not timber
BUILT_WALLS = ("front",)                     # the only families a FRAMED entrance gets posts and a lintel in: a built wall (S4c C3; a low wall or hedge never)
OPEN_GAP = ("wall", "ruin", "front")         # a gap in these keeps its low posts; anywhere else a gap is a break with a worn path (R1)
HUNG_LEAVES = ("closed", "locked")                  # the leaves the client hangs in a door
# FIX.793 S3 (the user, 2026-12-02: "The cover of the secret should go away as soon as its discovered"): no wall or course runs whole over a
# secret way any more (whole_of(), runs_whole(), WALL_LEAVES, DOOR_LEAVES deleted). The bake keeps every way's window open like any door; the
# game's one drawer (WayObject, FIX.794) draws the cover in it until found, then the leaf, from the way's side row.
FIELD_GATE_H = 1.4                           # a field gate's posts
PALISADE = "palisade"                        # a gate in a palisade hangs on log posts taller than the palisade's stakes
PALISADE_POST_H = 3.0


def free_arch(rec):
    """Whether way record `rec` is an arch standing free between two open squares (side_compose: `free`, MAPEDIT.807): no run either side
    of its gap and nothing to close; the one test (lay_enclosure(), side_pieces.run()'s close_side, side_stretches.plan()'s reason to lay)."""
    return ((rec.get("enclosure") or {}).get("run") or {}).get("to_corner") is False


FRAME_ROLES = ("frame", "lintel", "mouth")      # the pieces frame_pieces() lays: a way's frame, never its side's course


def frame_stands(rec, ps, land_closed=False):
    """Whether way record `rec`'s frame stands (FIX.833, Cities 2026-12-04: a way's frame stands only where its side closes): a piece of the
    side's own course stands (`ps`, the side's pieces laid so far, none of FRAME_ROLES), the land itself closes the side (`land_closed`: a
    cliff's mouth), the arch stands free by the words (free_arch(), MAPEDIT.807), or the way is a ford (its stones are the way's floor, no
    frame). A side with no course of its own beside the way (given up to the facing room's way, or every piece fallen) lays no frame and its
    entrance row names none (unframed()): the way is open, never a lone arch or post pair in the open street. The one rule both frame_pieces()
    callers ask (side_pieces.candidates(), side_small.lay()); a kit wall's doorway stands with its modules or not at all (side_kits.layout())."""
    ent = rec.get("entrance") or {}
    return bool(land_closed) or free_arch(rec) or ent.get("type") == "ford" or any(p.role not in FRAME_ROLES for p in ps)


def unframed(rec):
    """Way record `rec` with no frame (frame_stands() False): a copy whose entrance's look names frame none, so the client draws no arch and fits
    the leaf to no opening (the entrance row reads the side's record: side_bodies.entrances_of())."""
    ent = dict(rec.get("entrance") or {})
    if not ent or ent.get("frame", "none") == "none":
        return rec
    ent["frame"] = "none"
    ent.pop("opening", None)
    if ent.get("leaf_size"):
        ent["leaf_size"] = []
    return dict(rec, entrance=ent)


def lay_enclosure(sp, g, rng, rec):
    """The enclosure run of an opening: the whole side but the entrance's gap (a secret's side is whole), one kind; an arch's `flank` (R2) a wall
    run of its own kind either side of the gap, the course beyond it."""
    enc = rec["enclosure"]
    if free_arch(rec):
        return []           # an arch standing free between two open squares (side_compose: `free`, MAPEDIT.807): no run either side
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


# =================================================================================================================================
# the entrance's look (FEAT.217 step B): the frame, the leaf hung in it and the leaf's size, fitted to the opening the frame leaves
# =================================================================================================================================
FRAMES = ("none", "posts", "posts_lintel", "arch", "arch_open", "recess", "flush", "kit_doorway")
ARCH_TYPES = ("archway", "gateway")          # the arches (side_compose's R2)
ARCH_IN_COURSE = ("wall", "ruin", "front", "rock", "water")   # R2: an arch in one of these stands in its own course (water: no wall in a ford)
LOW_POST_H = 1.2                             # a gap's low posts in a wall, a stile's
FRAME_POST_H = 2.6                           # a built wall's door posts ...
LINTEL_LIFT = 2.4                            # ... and the lintel's foot over them: the doorway's clear height
MOUTH_H = 2.2                                # a rock face's mouth
LEAF_UNDER = 0.1                             # a leaf stands this far under the top of its posts, its lintel or its mouth (FEAT.217)
LEAF_SIDES = 0.06                            # ... and this much narrower than its gap (the client took 0.03 off each side: FenceDoors, RoomHedges)
GATE_LEAVES = ("field_gate", "palisade_gate", "iron_gate", "portcullis")      # leaves that are gates already: kept on field-gate posts
NATURAL_LEAVES = ("thicket", "branches", "log", "boulder", "heap", "plug", "burrow", "cloth")    # a leaf of the place, not a door: kept (D4)
GROWN_FAMILIES = ("hedge", "fence", "wood", "plant")      # courses of growth or rails: a natural leaf stands in them with no posts (doors track R1 / D5 answer 1 / D4)
UNFRAMED_LEAVES = ("thicket", "branches", "log", "boulder", "heap", "plug", "burrow", "rockdoor")    # natural leaves (cloth is hung: it keeps its frame)
HEDGE_GATE_OF = ("timber_gate",)            # a gate's leaf that, standing with no frame in a hedge, fence or wood (GROWN_FAMILIES), hangs as the plain
                                             # wooden field gate in the course's line, no posts (MAPEDIT.1128, decided by Fable 2026-11-26: Beorn's
                                             # hidden gate 9697 west, a tall planked gate in the hedge; the user: "just a door, without walls around")
FOUND_OF = {"rock": "rock", "bank": "rock", "hedge": "branches", "wood": "branches", "fence": "branches", "plant": "branches"}     # D4 where the door says none
FOUND_MATERIAL = {"rock": "rock", "branches": "growth", "boulder": "rock", "stonedoor": "stone"}


def field_gate(etype, family, state, flank=None, kind=""):
    """Whether the entrance hangs on a field gate's posts (R1, S4c C3): a door's leaf in a gap, a gate, a doorway or gateway in a hedge, a fence,
    a wood, a low stone wall or a palisade; never a flanked gateway (R2: the arch)."""
    if not (family in FIELD_GATE or kind == PALISADE):
        return False
    if etype == "gap":
        return state in HUNG_LEAVES
    if etype in FRAMED and (family in BUILT_WALLS or family == "rock"):
        return False                          # a built wall's door frame, a rock face's mouth (frame_of())
    return etype == "gate" or etype in FRAMED and not (etype in ARCH_TYPES and flank)


def frame_of(etype, family, state, flank=None, kind="", leaf=""):
    """The frame of an entrance (FRAMES), pure: `etype` side_compose's type, `family` the enclosure's, `state` what hangs (HUNG_LEAVES, "secret",
    "none"), `flank` R2's wall run, `kind` the course kind laid (a palisade), `leaf` the baked leaf hung (a natural one in a hedge, fence or
    wood stands in a plain break with no posts). What frame_pieces() lays:
      none          a secret (D4), a portal (D5 answer 6: the place's front), a ford's stones, a cleft's rocks, a plain break in the course
      posts         field-gate posts (R1, C3), a wall gap's low posts, a stile's
      posts_lintel  a door frame, only in a built wall (BUILT_WALLS)
      arch          the client's arch standing in its course or with R2's flank; arch_open an archway standing free in a hedge, fence or wood
      recess        a doorway cut into a rock face (D5 answer 5)
    `flush` (a plank door set in a plain wall, side_frames) and `kit_doorway` (a kit's doorway piece, side_kits) are the kit passes'."""
    if state == "secret" or etype in ("secret", "portal", "ford", "cleft"):
        return "none"
    if etype in ARCH_TYPES and (etype == "archway" or flank):
        return "arch" if flank or family in ARCH_IN_COURSE else "arch_open"
    if leaf in UNFRAMED_LEAVES and family in GROWN_FAMILIES and kind != PALISADE and state in HUNG_LEAVES and etype != "stile":
        return "none"                         # a thicket, branches... grow in the course: a plain break with the growth leaf
    if field_gate(etype, family, state, flank, kind) or etype == "stile" or etype == "gap" and family in OPEN_GAP:
        return "posts"
    if etype in FRAMED and family in BUILT_WALLS:
        return "posts_lintel"
    if etype in FRAMED and family == "rock":
        return "recess"
    return "none"


def post_h(etype, family, state, flank=None, kind=""):
    """The height of an entrance's posts (frame "posts"): a field gate's FIELD_GATE_H (a palisade's PALISADE_POST_H), else the low posts."""
    if field_gate(etype, family, state, flank, kind):
        return PALISADE_POST_H if kind == PALISADE else FIELD_GATE_H
    return LOW_POST_H


def opening_of(frame, etype, family, state, width, flank=None, kind=""):
    """[w, h] the frame leaves a leaf: the gap between the posts and their height, the lintel's foot, the mouth's; None where the frame sets no
    height (none, an arch: the client's piece, the leaf at its own size)."""
    h = {"posts": post_h(etype, family, state, flank, kind), "posts_lintel": LINTEL_LIFT, "recess": MOUTH_H}.get(frame)
    return None if h is None else [round(float(width), 3), h]


def fitted(opening, exact=False):
    """leaf_size [w, h] of a leaf hung in `opening` ([w, h]): LEAF_SIDES narrower and LEAF_UNDER lower (a leaf between posts or under a lintel),
    the opening itself where the leaf fills it (`exact`: a kit's doorway, a plank set flush); [] for none (the leaf's own size)."""
    if not opening:
        return []
    if exact:
        return [round(opening[0], 3), round(opening[1], 3)]
    return [round(opening[0] - LEAF_SIDES, 3), round(opening[1] - LEAF_UNDER, 3)]


def leaf_of(door, frame, etype, family, state, flank=None, kind=""):
    """(leaf, material) the entrance hangs: the edge bake's look of the door (DoorLook, edges.json.gz `door`), but a built door's leaf on a field
    gate's posts is the field gate (R1/R7; a palisade's gate in a palisade; a gate's or a natural leaf kept, and a gate the words name with no
    door of its own); ("none", "") where nothing hangs (no door, or a way R1 opens to a break). A secret keeps its door's look (D4: unseen)."""
    door = door or {}
    leaf, material = str(door.get("leaf") or "none"), str(door.get("material") or "")
    if leaf in HEDGE_GATE_OF and frame == "none" and family in GROWN_FAMILIES and kind != PALISADE:
        return "field_gate", "timber"         # decision 8 (batch D4b): a gate in a hedge's line is its plain wooden gate, secret or not
    if state == "secret":
        return leaf, material
    if state not in HUNG_LEAVES:
        return "none", ""
    gate = frame == "posts" and field_gate(etype, family, state, flank, kind)
    if gate and (not door or leaf not in GATE_LEAVES + NATURAL_LEAVES):
        return ("palisade_gate" if kind == PALISADE else "field_gate"), "timber"
    return (leaf, material) if door and leaf != "none" else ("none", "")


def entrance_look(door, ent, family, flank=None, kind="", secret=False):
    """The look fields of a land entrance (side_compose.plan_openings, FEAT.217): frame, leaf, material, leaf_size ([] for the leaf's own size),
    `opening` (the frame's [w, h], for a refit), and for a secret its found_leaf and found_material (D4: natural, unseen until found; no frame)."""
    etype, state = ent["type"], "secret" if secret else ent.get("state", "none")
    frame = frame_of(etype, family, state, flank, kind, str((door or {}).get("leaf") or ""))
    leaf, material = leaf_of(door, frame, etype, family, state, flank, kind)
    opening = opening_of(frame, etype, family, state, ent["width"], flank, kind)
    out = {"frame": frame, "leaf": leaf, "material": material, "leaf_size": fitted(opening) if leaf != "none" and state != "secret" else []}
    if opening:
        out["opening"] = opening
    if state == "secret" and (door or {}).get("found_leaf"):     # FIX.512: a door's own found leaf only (DoorLook)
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
    """The header row's 5th element (side_pieces.bin `entrances[key][4]`): {frame, leaf, material, leaf_size} of an entrance with its look, and
    `secret_faces` where its door is hidden from one face only (FIX.434, side_portals.shared(): {"room:dir": {room, secret, cover, found_leaf,
    found_material}}; the client shows the cover toward the hidden face until found)."""
    out = {"frame": ent.get("frame", "none"), "leaf": ent.get("leaf", "none"), "material": ent.get("material", ""), "leaf_size": list(ent.get("leaf_size") or [])}
    if ent.get("secret_faces"):
        out["secret_faces"] = ent["secret_faces"]
    return out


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
        # A field gate's two posts (FIELD_GATE_H, no lintel): square stones in the wall's own stone for a low stone wall, tall logs in a
        # palisade, timber elsewhere.
        if fam_kind == PALISADE:
            for s in (-1, 1):
                add("post", "frame", uc + s * (w / 2 + 0.3), v0, 0.28, PALISADE_POST_H)
        elif family in STONE_GATE:
            stone = sp.SPEC.get(fam_kind, sp.SPEC["drystone_wall"])[6]
            for s in (-1, 1):
                out.append(sp.Piece(g, "block", "frame", uc + s * (w / 2 + 0.3), v0, 0.3, 0.3, FIELD_GATE_H, g.dir, wall_tint(stone, rng), 0.1, 0.3, fam_kind))
        else:
            posts(FIELD_GATE_H)
        tags.append("field_gate")
    elif frame == "posts":
        posts(LOW_POST_H)
        if et == "stile":
            add("step", "frame", uc, v0, 0.4, 0.35)
            tags.append("stile")
    elif frame in ("arch", "arch_open"):
        tags.append("arch")                                            # R2: the arch is the client's piece; its walls are the enclosure's flank
    elif frame == "posts_lintel":
        posts(FRAME_POST_H)
        out.append(sp.Piece(g, "lintel", "lintel", uc, v0, w / 2 + 0.5, w / 2 + 0.5, 0.35, g.dir, sp.tint(beam, rng), 0.0, 0.0, fam_kind, LINTEL_LIFT))
        tags.append("frame")
    elif frame == "recess":                                            # D5 answer 5: an opening cut into the face, never a doorway stuck on it
        out.append(sp.Piece(g, "recess", "mouth", uc, g.hi - 0.2, w / 2, w / 2, MOUTH_H, g.dir, 0x101010, 0.0, 0.5, fam_kind))
        tags.append("mouth")
    elif et in ("gap",) + FRAMED:
        tags.append("gap")                                             # a plain break in the course; the worn path is painted on the land (a ticket)
    # A portal (a way into a space) lays nothing: no guessed frame, the place's front is the client's (FEAT.144 T14; the user, D5 answer 6:
    # "no bare door frame"). A catch-all of posts here laid two short posts at 58 portal ways.
    return out, tags
