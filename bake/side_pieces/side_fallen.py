"""FEAT.318: fallen fences and the people of a ruin course (split from bake/side_pieces/side_pieces.py). The functions take the `side_pieces` module as `sp`."""

from bake.surface import desolation
from bake.side_pieces import gap_rule

# FEAT.318: a fence of a room the desolation record calls overgrown or worse has this share of its panels down, each a fallen run (the model, lying,
# no closer) with a bramble mound grown over it that closes the side where the panel stood (gap_rule.CLOSE_H); the side stays closed
FALLEN_SHARE = {"overgrown": 0.34, "ruined": 0.67, "razed": 0.8}
FENCE_KINDS = ("fence", "field_fence")
FALLEN_H = (0.45, 0.7)
BRAMBLE_BEHIND = 0.85         # a fallen panel's bramble mound stands this far off the fence line (behind it)


def load(sp, world, edges):
    """Set the pass's tables: the desolation record of its world and the people of each ruin course."""
    sp.DESOLATION.clear()
    sp.DESOLATION.update(world.get("desolation") or {})
    sp.RUIN_MAKE.clear()
    sp.RUIN_MAKE.update(ruin_makes(edges))


def ruin_makes(edges):
    """{edge key: "numenorean" | "elven"} where a face of the edge wears that people's wall kit (KitFace's `face_kit` or `kit`): a ruin course there
    stands in their ruined wall (side_stones.ruin_mesh()); every other edge's is the Mannish one."""
    out = {}
    for e in edges:
        kits = [str((e.get(f) or {}).get("face_kit") or (e.get(f) or {}).get("kit") or "") for f in ("kit_a", "kit_b")]
        for make in ("numenorean", "elven"):
            if any(k.startswith(make) for k in kits):
                out[e["key"]] = make
                break
    return out


def desolation_of(sp, key):
    """The worst desolation state (bake/surface/desolation.py STATES) of the rooms of edge `key` ("room:dir|room:dir") in sp.DESOLATION; "kept" for none."""
    from bake.surface import desolation as dz
    worst = "kept"
    for half in str(key).split("|"):
        state = (sp.DESOLATION.get(half.split(":")[0]) or ("kept", ()))[0]
        if state in dz.STATES and dz.STATES.index(state) > dz.STATES.index(worst):
            worst = state
    return worst


def fallen_fences(sp, g, rng, kind, ps):
    """FEAT.318: a fence course of an overgrown, ruined or razed room (FALLEN_SHARE of its panels): each fallen panel is the fallen-fence model lying
    on the line (low, closes nothing) under a bramble mound that closes the side in its place, so a closed side stays closed."""
    share = FALLEN_SHARE.get(desolation_of(sp, g.key), 0.0)
    if share <= 0.0:
        return ps
    out = []
    behind = 1.0 if rng.random() < 0.5 else -1.0
    for p in ps:
        if p.mesh != "fence" or p.role in ("small", "cover") or rng.random() >= share:
            out.append(p)
            continue
        out.append(sp.Piece(g, "fence_fallen", "small", p.u, p.v + rng.uniform(-0.25, 0.25), p.r, p.ar, rng.uniform(*FALLEN_H), g.dir + rng.uniform(-0.15, 0.15),
                         p.tint, 0.02, 0.1, kind, wr=p.wr))
        # the mound stands BEHIND the fallen panel (BRAMBLE_BEHIND off the line, one side for the whole course), no wider than the panel, as low as
        # a closer may be: the fence lies in front of a low bramble line and reads from play height (the user, 2026-11-19, 18760-type pictures)
        grown = sp.make(g, rng, "bramble", p.role, p.u, max(0.9, 2.0 * p.ar / gap_rule.HEAP_CREST.get("thicket", 1.0)),     # its silhouette as wide as the panel
                        max(g.lo + 0.3, min(g.hi - 0.3, p.v + behind * BRAMBLE_BEHIND)))
        grown.h = sp.FILL_H
        out.append(grown)
    return out


def ruined_kind(sc, world, e, kind, avail, drop, plate):
    """The kind a side of a ruined or razed room (the desolation record, FEAT.318) is laid as: a dry-stone field wall is the broken one (broken_wall:
    the broken dry-stone model, its fallen stones beside it), where it fits. Any other kind is the same (a fence falls as it is laid:
    side_pieces.fallen_fences())."""
    if kind == "drystone_wall" and any(desolation.ruined(world.get("desolation"), rid) for rid, _r, _s in sc.faces_of(world, e)) \
            and sc.fits("broken_wall", avail, drop, plate):
        return "broken_wall"
    return kind
