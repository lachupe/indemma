"""The canopy of a room up a tree (FEAT.67 P2.2 S3.1): what closes its sides is the tree's leaves and a limb at the platform, laid by the bake
like any side so that SideDraw is its one drawer (the client's old per-room leaves are gone).

Which rooms the bake draws up a tree is the one rule shared with the client (RoomFacts.canopy_of() CANOPY_BAKE, FIX.411), exported by `found bake-input` as found.json `bake.aloft`
(bake/steps/bake_answer.gd); the platform's height is the room's floor in heights.json. A side with an aloft face is composed as CANOPY
(side_compose) and laid here: two layers of leaf clumps ("crown") inset into the aloft room a clump's reach, every CLUMP_EVERY units, and
a limb ("limb") along the side, with WAY_GAP clear round an opening's middle. The pieces are lifted to the platform (Piece.lift), never
stood on the ground under it; the drop to the ground closes the side (T0 is the drop's, as a raised land's).
"""
from __future__ import annotations

import colorsys
import json
import os
import random

CANOPY = "canopy"
CLUMP_EVERY = 2.0            # units between leaf clumps along the side (the old per-room leaves were 9 steps over 16)
CLUMP_SIZE = (1.15, 1.6)     # a clump's radius, the upper layer 1.3 times larger
LAYERS = (0.8, 2.7)          # the clumps' heights over the platform, lower and upper layer
INSET = (0.25, 0.7)          # how far into the aloft room past its reach a clump stands
LIMB = (0.19, 2.0)           # the limb's radius and its height over the platform
LIMB_INTO = 1.6              # how far into the aloft room the limb runs: inside its clumps (INSET past their reach), not on the side's line,
                             # where it stood bare outside the leaves and framed the room below like scaffolding (MAPEDIT.881, 2733)
MIN_LIFT = 0.05              # a canopy piece is always lifted (never stood on the ground), even where the ground rises past the platform
WAY_GAP = 2.2                # half the way through an opening side's canopy
LEAF = 0x4b5e33              # muted leaf green (the user: muted Tolkien look)
BARK = 0x4a3f33
# A clump's tone is seeded round LEAF in HSV: hue drifts from olive-yellow to a blue-ish green, saturation and value stay in the muted band of the
# forest's leaves (SideDraw's UNDERGROWTH lift holds saturation to 0.32 and value to 0.46; leaves here are a little richer but never bright).
TONE_HUE = (-0.045, 0.035)   # added to LEAF's hue (0.25): olive to cool green
TONE_SAT = (0.20, 0.40)      # muted: never the 0.45 of a flat bright green
TONE_VAL = (0.27, 0.44)      # dark to mid
LOWER_DARKER = 0.88          # the lower layer's value, as a share: it sits in the upper one's shade

ALOFT = {}                   # path -> {room id}, read once


def aloft_rooms(path=None):
    """{room id} of the rooms drawn up a tree: found.json `bake.aloft` (RoomFacts.canopy_of() CANOPY_BAKE, exported by found bake-input).
    Empty for a found.json written before the export: no side is a canopy then, as before."""
    from bake.common import PROJECT
    path = path or os.path.join(PROJECT, "data", "overlays", "found.json")
    if path not in ALOFT:
        try:
            with open(path, encoding="utf-8") as handle:
                ALOFT[path] = {str(r) for r in (json.load(handle).get("bake") or {}).get("aloft") or ()}
        except (OSError, ValueError):
            ALOFT[path] = set()
    return ALOFT[path]


def leaf_tone(x, y, layer):
    """The 0xRRGGBB tone of the leaf clump of `layer` at (x, y): HSV spread round LEAF seeded by the clump's place (to 1/8 unit), so a rebake draws
    the same and neighbours differ; the lower layer (0) a shade darker. Always inside TONE_SAT and TONE_VAL (the lower layer's value scaled)."""
    seed = (int(round(x * 8.0)) * 73856093) ^ (int(round(y * 8.0)) * 19349663) ^ (layer * 83492791)
    rng = random.Random(seed)
    h0, _, _ = colorsys.rgb_to_hsv(*(((LEAF >> s) & 255) / 255.0 for s in (16, 8, 0)))
    val = rng.uniform(*TONE_VAL) * (LOWER_DARKER if layer == 0 else 1.0)
    r, g, b = colorsys.hsv_to_rgb((h0 + rng.uniform(*TONE_HUE)) % 1.0, rng.uniform(*TONE_SAT), val)
    return (int(round(r * 255)) << 16) | (int(round(g * 255)) << 8) | int(round(b * 255))


def platform_of(world, faces):
    """(face index 0 for face a / 1 for face b, the platform's floor) of the first aloft face of `faces` (side_compose.faces_of()), else None."""
    aloft = world.get("aloft")
    aloft = aloft_rooms() if aloft is None else aloft
    for i, (rid, room, _) in enumerate(faces):
        if rid in aloft and room.get("floor") is not None:
            return i, float(room["floor"])
    return None


def top_of(ground, x, y, r):
    """The highest ground under a piece of reach `r` at (x, y): a piece lifted to the platform stands that far over it (footing: gmax + lift), so the lift
    is taken from this, and a canopy beside a cliff or a slope still hangs at the platform's height."""
    r = min(float(r), 3.0)
    pts = [(x, y), (x + r, y), (x - r, y), (x, y + r), (x, y - r)]
    return max(float(ground.at(px, py)) for px, py in pts)


def lay(sp, g, rng, rec, ground):
    """The canopy pieces of a CANOPY side `rec` (side_compose's record: `platform` the floor, `into` -1 into face a, +1 into face b) on
    geometry `g` of side_pieces (`sp`): leaf clumps in two layers and a limb, lifted to the platform over the ground under each. A piece's z is
    its middle. A clump is 2r across and 2r times its squash high (the old leaves scaled a two-high ball so); the limb's file width is its
    LENGTH (SideDraw.LINEAR), its height its thickness."""
    floor, into = float(rec["platform"]), float(rec.get("into", -1.0))
    opening = "entrance" in rec and not rec.get("secret")       # a secret way is found, not seen: its canopy runs whole
    out = []
    steps = max(1, int(round(g.L / CLUMP_EVERY)))
    for i in range(steps + 1):
        u = min(g.L, i * g.L / steps)
        if opening and abs(u - g.L / 2.0) < WAY_GAP:
            continue
        for layer, height in enumerate(LAYERS):
            r = rng.uniform(*CLUMP_SIZE) * (1.0 if layer == 0 else 1.3)
            v = into * (r + rng.uniform(*INSET))
            x, y = g.xy(u, v)
            lift = max(MIN_LIFT, floor + height + rng.uniform(-0.2, 0.35) - top_of(ground, x, y, r))
            out.append(sp.Piece(g, "crown", "cover", u + rng.uniform(-0.45, 0.45), v, r, r, 2.0 * r * rng.uniform(0.7, 0.95), rng.uniform(0, 6.283),
                                leaf_tone(x, y, layer), 0.0, 0.0, CANOPY, lift))
    spans = [(0.0, g.L / 2.0 - WAY_GAP * 0.65), (g.L / 2.0 + WAY_GAP * 0.65, g.L)] if opening else [(0.0, g.L)]
    for a, b in spans:
        if b - a < 0.5:
            continue
        u = (a + b) / 2.0
        x, y = g.xy(u, into * LIMB_INTO)
        lift = max(MIN_LIFT, floor + LIMB[1] - top_of(ground, x, y, b - a))
        out.append(sp.Piece(g, "limb", "core", u, into * LIMB_INTO, LIMB[0], (b - a) / 2.0, LIMB[0] * 2.0, g.dir, sp.tint(BARK, rng), 0.0, 0.0, CANOPY, lift, wr=(b - a) / 2.0))
    return out
