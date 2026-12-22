---
id: "FIX.398"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.398 — Tree-room platforms: realistic deck texture and leaves/greenery from our nature kits
## Goal and scope

A room up a tree (72 rooms on the land, more in instances) reads as a flat painted deck under green blobs. The user
(2026-11-08): "redo the up the tree platform piece ... change the texture of the platform to a more realistic one (if
needed, render) and most importantly change the tree leaves and green stuff to fit our kits".
- Deck: RoomTrees.build_deck() boards are flat colour (DECK_WOOD, Palette DETAIL_NONE). Wanted: a realistic weathered
  plank texture (an existing wood texture of the project's kits if one fits; else render one, model process).
- Leaves and greenery: the canopy's "crown" clumps (SideDraw: TerrainDressing.crown_mesh(), a low-poly sphere blob, FIX.395
  tones) and the tree's own crown (RoomTrees.build_tree_crown()), plus the leaf ring kept for rooms the bake cannot frame
  (RoomTrees.build_canopy_boundary(), FIX.397). Wanted: the nature kit's own foliage (the forest kit's broadleaf crowns /
  leafy bush and branch pieces, NatureKit, Trees 2k/high; classic low-poly on the low setting, as the forest does) so a
  tree house matches the surrounding wood.
Owned: room_trees.gd (deck, tree crown, leaf ring), side_draw.gd (crown, limb), bake/side_canopy.py (clump size/placement
if the kit pieces need other footprints).

## Acceptance

- The deck shows wood grain/planks at walking distance and from the orbit view; no flat colour.
- Every leaf mass of a tree room (the canopy ring, the tree's crown) is a nature-kit piece of the current tree setting,
  matching the forest beside it; no sphere blobs on Trees 2k/high.
- One drawer per side stays (S3.1/FIX.397 rules); the canopy keeps its varied muted tones.

## Validation

Captures before/after of 17826, 17221, 106098 (land) and 17163 (instance), orbit and eyes; side_draw_smoke,
terrain_smoke --map, side_one_drawer_smoke; a rule test that crown pieces resolve to kit meshes on the kit settings.

## Decisions and evidence

- Asked by the user 2026-11-08 (arch session). Scheduled after FEAT.67 S3.3 B1 (which edits side_draw.gd).
- A new texture or model goes through docs/current/model-process.md (a docs/model-requests.md row); Meshy credits only on
  the user's word.

## Handoff / resume

Updated: 2026-11-08 (Europe/Berlin)
Commit: branch fix/398-tree-room-kit (not landed)
Implemented: step 1, leaves: TreeLeaves (src/runtime/rooms/tree_leaves.gd) gives the nature kit's broadleaf crown of the Trees setting (Nature Kit oaks on
classic; the grove trees' leaves, trunk cut away, on 2k/high), fitted to the old blob's box; used by SideDraw's crown clumps, RoomTrees' leaf ring and tree crown.
No bake change. Step 2, deck: NOT done, no fitting texture in the kits (the wood images in assets are UV atlases of models, none tiles as planks).
Validation: tests/tree_leaves_smoke.gd, side_draw_smoke, side_one_drawer_smoke, terrain_smoke --map, architecture_smoke; captures in storage/p22-fix398.
Next action: the user decides on a plank texture (docs/current/model-process.md; Meshy spend only on his word), then RoomTrees.build_deck()
Blockers / unverified: the deck texture

Step 2 (2026-11-08, arch P2.2): the deck is one plank floor at the texture's real size (ambientCG Planks029L, CC0, 4.8 m tile,
boards north-south), cut round a way down, tinted DECK_TINT. Captures: storage/p22-fix398/deck2/. Needs the user's look.

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Deck and leaves are done (plank texture, kit foliage round the deck at 17826 and 17163), but the tree reads badly: two or three long straight brown poles run diagonally out over and past the deck like bare beams, ending in lone leaf blobs, and the canopy edges are dithered; it does not match the surrounding wood.

Look at: 17826 close, 17163 play-north/close: the straight limb poles across the platform

Pictures:
- <storage>/ticket-shots/2026-11-22-b3a/FIX.398/17826-play-north.png
- <storage>/ticket-shots/2026-11-22-b3a/FIX.398/17826-play-south.png
- <storage>/ticket-shots/2026-11-22-b3a/FIX.398/17826-overview.png
- <storage>/ticket-shots/2026-11-22-b3a/FIX.398/17826-close.png
- <storage>/ticket-shots/2026-11-22-b3a/FIX.398/17163-play-north.png
- <storage>/ticket-shots/2026-11-22-b3a/FIX.398/17163-play-south.png
- <storage>/ticket-shots/2026-11-22-b3a/FIX.398/17163-overview.png
- <storage>/ticket-shots/2026-11-22-b3a/FIX.398/17163-close.png

## Triage 2026-11-30

Verdict c (failed verification, still open): Leaves and plank deck landed (f473b769f, fe93ab584, 2e09dcb7a); verified 2026-11-22 failed: two or three long straight brown limb poles run over the deck ending in leaf blobs, canopy edges dithered, does not match the wood. Owner: other: tree rooms (limbs, canopy). Table: docs/tasks/triage-stale-1130.md.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: f473b769f, fe93ab584, 2e09dcb7a landed deck+leaves; verify 11-22 failed on limb poles
