"""The canopy of a room up a tree (FEAT.67 P2.2 S3.1): what closes its sides is the tree's leaves and a limb at the platform, laid by the bake
like any side so that SideDraw is its one drawer (the client's old per-room leaves are gone).

Which rooms the bake draws up a tree is the one rule shared with the client (RoomFacts.canopy_of() CANOPY_BAKE, FIX.411), exported by `found bake-input` as found.json `bake.aloft`
(tools/found_gd/steps/bake_answer.gd); the platform's height is the room's floor in heights.json. A side with an aloft face is composed as CANOPY
(side_compose) and laid here: two layers of leaf clumps ("crown") inset into the aloft room a clump's reach, every CLUMP_EVERY units, and
a limb ("limb") along the side, with WAY_GAP clear round an opening's middle. The pieces are lifted to the platform (Piece.lift), never
stood on the ground under it; the drop to the ground closes the side (T0 is the drop's, as a raised land's).
"""
from __future__ import annotations

import colorsys
import json
import os
import random
from bake.room_rules import aloft_tree
from bake.side_pieces import tree_heights

CANOPY = "canopy"
CLUMP_EVERY = 2.0
CLUMP_SIZE = (1.15, 1.6)
LAYERS = (0.8, 2.7)
INSET = (0.25, 0.7)
LIMB = (0.19, 2.0)
LIMB_INTO = 1.6
MIN_LIFT = 0.05
WAY_GAP = 2.2
DECK_UNDER = 0.5
LEAF = 0x4b5e33
BARK = 0x4a3f33
TONE_HUE = (-0.045, 0.035)
TONE_SAT = (0.20, 0.40)
TONE_VAL = (0.27, 0.44)
LOWER_DARKER = 0.88
MALLORN_LAYERS = (5.3, 7.1)
MALLORN_LIMB = 5.3
MALLORN_LEAF = 0xc2a347
MALLORN_BARK = 0xb4b2a8
MALLORN_HUE = (-0.012, 0.015)
MALLORN_SAT = (0.55, 0.66)
MALLORN_VAL = (0.62, 0.81)

def aloft_rooms(path=None):
    """{room id} of the rooms drawn up a tree: found.json `bake.aloft` (RoomFacts.canopy_of() CANOPY_BAKE, exported by found bake-input),
    read once by bake/room_rules/aloft_tree.py for the side stage and the room facts. Empty for a found.json written before the export."""
    return aloft_tree.found_aloft(path)


def leaf_tone(x, y, layer, mallorn=False):
    """The 0xRRGGBB tone of the leaf clump of `layer` at (x, y): HSV spread round LEAF seeded by the clump's place (to 1/8 unit), so a rebake draws
    the same and neighbours differ; the lower layer (0) a shade darker. Always inside TONE_SAT and TONE_VAL (the lower layer's value scaled).
    A mallorn's clump takes the gold of its MALLORN_ ranges instead."""
    seed = (int(round(x * 8.0)) * 73856093) ^ (int(round(y * 8.0)) * 19349663) ^ (layer * 83492791)
    rng = random.Random(seed)
    leaf, hue, sat, value = (MALLORN_LEAF, MALLORN_HUE, MALLORN_SAT, MALLORN_VAL) if mallorn else (LEAF, TONE_HUE, TONE_SAT, TONE_VAL)
    h0, _, _ = colorsys.rgb_to_hsv(*(((leaf >> s) & 255) / 255.0 for s in (16, 8, 0)))
    val = rng.uniform(*value) * (LOWER_DARKER if layer == 0 else 1.0)
    r, g, b = colorsys.hsv_to_rgb((h0 + rng.uniform(*hue)) % 1.0, rng.uniform(*sat), val)
    return (int(round(r * 255)) << 16) | (int(round(g * 255)) << 8) | int(round(b * 255))


def platform_of(world, faces):
    """(face index 0 for face a / 1 for face b, the platform's floor) of the first aloft face of `faces` (side_compose.faces_of()), else None."""
    aloft = world.get("aloft")
    aloft = aloft_rooms() if aloft is None else aloft
    for i, (rid, room, _) in enumerate(faces):
        if rid in aloft and room.get("floor") is not None:
            return i, float(room["floor"])
    return None


def tree_of(world, faces, model=None):
    at = platform_of(world, faces)
    if at and str(faces[at[0]][0]) in aloft_tree.kit_flets():
        return aloft_tree.FLET
    if world.get("framed") or not at:
        return ""
    aloft = world.get("aloft")
    aloft = aloft_rooms() if aloft is None else aloft
    rooms = world["rooms"]
    return aloft_tree.tree_model(faces[at[0]][0], aloft, lambda r: (rooms[r]["x"], rooms[r]["y"], rooms[r]["z"]) if r in rooms else None,
                                 lambda r: (rooms.get(r) or {}).get("area", ""), model)


def drawn_by_city(world, faces):
    return tree_of(world, faces) == aloft_tree.FLET


def mallorn(world, faces):
    """Whether the flet of `faces` is up a mallorn (a room of aloft_tree.kept_areas()): its crown hangs high over the deck, clear of whoever stands on it."""
    at = platform_of(world, faces)
    return bool(at) and str(faces[at[0]][1].get("area") or "") in aloft_tree.kept_areas()


def top_of(ground, x, y, r):
    """The highest ground under a piece of reach `r` at (x, y): a piece lifted to the platform stands that far over it (footing: gmax + lift), so the lift
    is taken from this, and a canopy beside a cliff or a slope still hangs at the platform's height."""
    r = min(float(r), 3.0)
    pts = [(x, y), (x + r, y), (x - r, y), (x, y + r), (x, y - r)]
    return max(float(ground.at(px, py)) for px, py in pts)


def under_decks(sp, world, pieces, ground, geos=None, shut=frozenset(), ways=()):
    """Keeps a side's trees short of the platform of every room up a tree whose cell their crown reaches: the ground's growth ends under a deck.
    One left no room there for the smallest side tree goes where its side reads as closed without it (a side of `shut`, those without an exit; one
    with an exit needs no closing), else it moves across its side out from under the deck, and goes where no such place takes it."""
    aloft = world.get("aloft")
    aloft = aloft_rooms() if aloft is None else aloft
    decks = []
    for rid in sorted(aloft):
        room = world["rooms"].get(rid)
        if room and room.get("floor") is not None:
            (x0, y0), (x1, y1) = (sp.plan_to_world(c) for c in (sp.pw.corners_of(room, "south")[0], sp.pw.corners_of(room, "north")[1]))
            decks.append((x0, y0, x1, y1, float(room["floor"])))
    if not decks:
        return
    least = float(tree_heights.classes()["side_band_young"]["least"])
    for key in sorted(pieces):
        for p in [p for p in pieces[key] or () if p.mesh == "tree"]:
            most = headroom(sp, decks, ground, p)
            if most >= p.h:
                continue
            if most >= least:
                p.h = most
                if sp.stand(ground.of(key), [p])[0]:
                    continue
            rest = [q for q in pieces[key] if q is not p]
            if key not in shut or not opens(sp, geos[key], pieces[key], rest) or not moved_out(sp, geos[key], decks, ground, ground.of(key), ways, p):
                pieces[key] = rest


def headroom(sp, decks, ground, p):
    """The most a tree at its place may stand under the decks its crown reaches."""
    reach = sp.sm.TREE_REACH * p.h
    near = [floor for x0, y0, x1, y1, floor in decks if max(x0 - p.x, p.x - x1, 0.0) ** 2 + max(y0 - p.y, p.y - y1, 0.0) ** 2 < reach ** 2]
    if not near:
        return float("inf")
    foot = top_of(ground, p.x, p.y, p.wr)
    return min((floor - DECK_UNDER - foot - p.lift for floor in near if foot < floor), default=float("inf"))


def opens(sp, g, with_it, without):
    """Whether side `g` shows a walkable gap without a piece that it does not show with it."""
    had, left = (sp.gap_rule.widest(sp.gap_rule.gaps(sp.blocking_spans(ps), 0.0, g.L, [], [])) for ps in (with_it, without))
    return left >= sp.gap_rule.GAP_MOST and left > had


def moved_out(sp, g, decks, ground, stands, ways, p):
    """Move tree `p` across its side to the nearest place where it stands at its height clear of every deck and way; False where there is none."""
    v0 = p.v
    for step in range(1, int(sp.CELL) + 1):
        for dv in (0.5 * step, -0.5 * step):
            p.v = v0 + dv
            p.x, p.y = g.xy(p.u, p.v)
            if headroom(sp, decks, ground, p) >= p.h and sp.stand(stands, [p])[0] and sp.clear_ways([p], ways, stands)[0]:
                return True
    p.v = v0
    p.x, p.y = g.xy(p.u, v0)
    return False


def lay(sp, g, rng, rec, ground):
    if rec.get("tree"):
        return []
    floor, into = float(rec["platform"]), float(rec.get("into", -1.0))
    opening = "entrance" in rec and not rec.get("secret")
    gold = bool(rec.get("mallorn"))
    layers, limb, bark = (MALLORN_LAYERS, MALLORN_LIMB, MALLORN_BARK) if gold else (LAYERS, LIMB[1], BARK)
    out = []
    steps = max(1, int(round(g.L / CLUMP_EVERY)))
    for i in range(steps + 1):
        u = min(g.L, i * g.L / steps)
        if opening and abs(u - g.L / 2.0) < WAY_GAP:
            continue
        for layer, height in enumerate(layers):
            r = rng.uniform(*CLUMP_SIZE) * (1.0 if layer == 0 else 1.3)
            v = into * (r + rng.uniform(*INSET))
            x, y = g.xy(u, v)
            lift = max(MIN_LIFT, floor + height + rng.uniform(-0.2, 0.35) - top_of(ground, x, y, r))
            out.append(sp.Piece(g, "crown", "cover", u + rng.uniform(-0.45, 0.45), v, r, r, 2.0 * r * rng.uniform(0.7, 0.95), rng.uniform(0, 6.283),
                                leaf_tone(x, y, layer, gold), 0.0, 0.0, CANOPY, lift))
    spans = [(0.0, g.L / 2.0 - WAY_GAP * 0.65), (g.L / 2.0 + WAY_GAP * 0.65, g.L)] if opening else [(0.0, g.L)]
    for a, b in spans:
        if b - a < 0.5:
            continue
        u = (a + b) / 2.0
        x, y = g.xy(u, into * LIMB_INTO)
        lift = max(MIN_LIFT, floor + limb - top_of(ground, x, y, b - a))
        out.append(sp.Piece(g, "limb", "core", u, into * LIMB_INTO, LIMB[0], (b - a) / 2.0, LIMB[0] * 2.0, g.dir, sp.tint(bark, rng), 0.0, 0.0, CANOPY, lift, wr=(b - a) / 2.0))
    return out
