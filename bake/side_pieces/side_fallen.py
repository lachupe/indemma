"""FEAT.318: fallen fences and the people of a ruin course (split from bake/side_pieces/side_pieces.py). The functions take the `side_pieces` module as `sp`."""

from bake.room_rules import wall_kits
from bake.shared import side_key
from bake.surface import desolation
from bake.side_pieces import gap_rule

FALLEN_SHARE = {"overgrown": 0.34, "ruined": 0.67, "razed": 0.8}
FENCE_KINDS = ("fence", "field_fence")
FALLEN_H = (0.45, 0.7)
BRAMBLE_BEHIND = 0.85


def load(sp, world, edges):
    """Set the pass's tables: the desolation record of its world and the people of each ruin course."""
    sp.DESOLATION.clear()
    sp.DESOLATION.update(world.get("desolation") or {})
    sp.PLACES.clear()
    sp.PLACES.update(world.get("places") or {})
    sp.RUIN_MAKE.clear()
    sp.RUIN_MAKE.update(ruin_makes(edges))


def ruin_makes(edges):
    """{edge key: "numenorean" | "elven"} where a face of the edge wears that people's wall kit (KitFace's `face_kit` or `kit`): a ruin course there
    stands in their ruined wall (side_stones.ruin_mesh()); every other edge's is the Mannish one."""
    out, people = {}, {}

    def people_of(face):
        kit = str(face.get("face_kit") or face.get("kit") or "")
        if kit not in people:
            people[kit] = wall_kits.people_of(kit)
        return people[kit]
    for e in edges:
        worn = [people_of(e.get(f) or {}) for f in ("kit_a", "kit_b")]
        for make in ("numenorean", "elven"):
            if any(k.startswith(make) for k in worn):
                out[e["key"]] = make
                break
    return out


def desolation_of(states, key):
    """The worst desolation state (bake/surface/desolation.py STATES) of the rooms whose side `key` is in `states` ({room: (state,
    ...)}, the world's desolation record); "kept" for none."""
    worst = "kept"
    for room, _ in side_key.sides_of(key):
        state = (states.get(room) or ("kept", ()))[0]
        if state in desolation.STATES and desolation.STATES.index(state) > desolation.STATES.index(worst):
            worst = state
    return worst


def fallen_fences(sp, g, rng, kind, ps):
    """FEAT.318: a fence course of an overgrown, ruined or razed room (FALLEN_SHARE of its panels): each fallen panel is the fallen-fence model lying
    on the line (low, closes nothing) under a bramble mound that closes the side in its place, so a closed side stays closed."""
    share = FALLEN_SHARE.get(desolation_of(sp.DESOLATION, g.key), 0.0)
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
        grown = sp.make(g, rng, "bramble", p.role, p.u, max(0.9, 2.0 * p.ar / gap_rule.HEAP_CREST.get("thicket", 1.0)),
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
