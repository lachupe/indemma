---
id: "FEAT.319"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
closed: "2026-11-27"
---

# FEAT.319 — Single props on the dial: named trees, wells, signposts stay counted and keep their size
## Goal and scope

Owed since 2026-11-17 (split out of FEAT.297). The user: "trees mentioned as single prop tree should indeed stay single -
actually following the props rule exactly." On the distance dial, AREA pieces (forest trees, undergrowth, stones) get
smaller and more numerous far away. Single props named by a room's words (a lone named tree, a well, a signpost, a
statue, a milestone) are COUNTED: never multiplied, never dropped by the dial's thinning, and they hold more of their
size far off (like FEAT.299's readable figures, a smaller floor), so a landmark tree or a well stays one recognisable
thing.

## Acceptance

- Rule: a counted prop's count is the same at every dial value; it is never thinned out.
- Rule: its drawn size far off never falls below its floor; near, nothing changes.
- One dial class for counted props (DistanceDial), no per-prop constants.

## Handoff / resume

Updated: 2026-11-20 CET
Commit: feat/319-single-props (this commit; earlier 26354dbb2, e79758fb7)
Implemented: DistanceDial.COUNTED (class 8, classes.counted: size_far 0.75, count_far 1); a room's one named tree
(CanopyWood.stand_named(), its foot on the floor, NAMED_DROP) and the crowns hung from it are counted and sized about the
trunk's foot (dial_pivot()/dial_anchor()); counted pieces open from above only near the figure (palette_canopy.gdshader).
Far-off fix (the named tree drawn as a crown over a thin stick): (1) the room's dressing batches and the hung crowns take
`lod_bias = FarLevels.bias_of(poses)` (TerrainDressing.lay_groups(), WoodCrowns.hang()): a tree stood ~8x its model's size
switched to its far copy (FarTree rings / FarLevels) 8x too near, since Godot sees only the batch's scale; this also mends
the dark stick fragments of other stood-tall trees in woods. (2) The named tree takes only its trunk (TerrainDressing.
TRUNK_SHARE) in PropSlots.occupied()/clear_scatter(): in 4925 a crowded-out prop cleared it for its crown's reach, leaving its
crowns hung over nothing. Rule checks in tests/ground_canopy_smoke.gd (tree batches' lod_bias, a prop under the named tree's
crown leaves it standing).
Validation: storage/feat319/after8 (2492/4925/117539-play near; 2994-from, 4751-from, 118037-from far, size 140): 2492 and
4925 read as one standing tree far off; 117539's stands inside its ring of trees (crowns show over the ring, trunk hidden by
it). Diagnosis pictures: storage/feat319/instr (debug colours), nolod and lod01 (LOD off / threshold 0.1 restore the tree).
Near, the named tree still opens from above round the figure, as on main. ground_canopy_smoke green.
Next action: the user looks (near and far at 2492, 4925, 117539).
