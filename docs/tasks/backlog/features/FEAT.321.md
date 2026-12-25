---
id: "FEAT.321"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted land, water, doors list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.321 — Tree kit looks smoothed and blobby: improve or replace the forest tree models
## Goal and scope

The user, 2026-11-19, alongside FEAT.320 (forest rooms read badly): "the trees kit has a very smoothed look. We used
polygon reshaper and the trees do look bad indeed. We probably need new tree model kit or improved models at least".

The forest trees look over-smoothed: soft blobby crowns and trunks, no crisp silhouette, so a wood reads as a green
mass and room edges and ways through (FEAT.320) are hard to see. Goal: forest trees with clear shapes: readable
trunks, distinct crown masses, varied species (oak, beech, pine/fir, dark Mirkwood trees, dead trees), at play
height and from the landscape view.

Steps:
1. Inventory: which tree models the forest uses today (ForestStand / DialRanks / TerrainDressing kinds, the Meshy
   tree kits under assets/props, e.g. meshy-evolution-of-a-tree, meshy-singles), how each was finished (the
   smoothing/reshaping step: tools/blender/meshy_finish.py and what the user calls the polygon reshaper), poly counts,
   distant levels.
2. Pictures: the current trees side by side at play height and wide; check first whether the smooth look comes from
   the finishing step (re-finish from keep/meshy sources without it) before ordering new models. keep/meshy holds the
   raw generations (reuse first, never cut, decimate or remesh).
3. If new models are needed: a picture batch file (docs/image-batches/) for a tree kit (species x size x a dead/old
   variant), rows in docs/model-requests.md, the user makes the images, then generate, look, install, place. Caps per
   the model process (the user can raise them; distant levels make it cheaper).

Related: FEAT.320 (forest rooms read), FEAT.306 (forest edge falloff), FIX.552 (trees vanish when zooming out).

## Acceptance

- The user's look at a dense wood (Mirkwood) and an open wood: trees have crisp, varied shapes, no blobby smoothing.
- Frame time in a dense wood not worse than today (distant levels).

## Validation

Off-screen captures of the same rooms before and after; the GPU ms of a dense wood (laptop measurement).

## Decisions and evidence

- 2026-11-19: filed from the user's words; the inventory (step 1) not yet done.

## Handoff / resume

Updated: 2026-11-20
Commit: branch feat/trees-321b (round-2 kit wired into the trial)
Implemented: the ten round-2 Meshy trees installed (data/props/meshy_kits/trees-1119.json, pieces trees_1119_*, 6,894-11,745
triangles, never decimated; new installer class `tree`, 12k cap; holly `building`, 8k), store props pack pushed (store f356c8ee,
0 deletions). The tree trial (data/props/tree_trial.json, still off by default: Graphics > Trees / INDEMMA_TREE_TRIAL=1) draws them:
looks 0/1/2/3 (2 now the kit's pine and fir; classic firs swap to it), per-region mixes from the readings' tree counts
(`regions`), a room naming a tree leans on it first with the batch fallbacks (`species`, TreeSpecies), Mirkwood/Dol Guldur a
dark blue-green tone, Lorien a little more saturated; dead trees still the old pack's; no `far_copy`.
Validation: client captures storage/trees321/r2-game (115169, 117901, 16570, 524), r2-game-lorien2 (21514), r2-game-off
(trial off); quick_gate green but for the uid, then committed.
Next action: the user looks (trial on); the laptop measures a dense wood; then make it the default and retire the old
pack's living trees; retune the far ring copy before `far_copy`.
Blockers / unverified: room species read from the room's own words at runtime, not the readings (the client has none); the
crowns read more faceted at eye level than on the contact sheet (lighting on angle-35 normals?); the bake reads
imported_pieces.json, so landing needs the package bake.

## Verification 2026-11-25: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> needs a room to check: no forest room was captured for this ticket, so the new trees' shapes cannot be judged

Look at: a forest room at play height and from the landscape view with the tree trial on (e.g. 3162, a Mirkwood room, a Lorien room): readable trunks, distinct crowns, no blobby green mass

Pictures:

Pipeline 2026-12-01 (ticket cleanup): branch feat/trees-321b gone (2026-12-01); back to the open pool.

## Note 2026-12-22

2026-12-22 (the user: 'The call - yes, lets try this way'): keep our Meshy trees up close, hand-made middle and far levels. Oak first on feat/321-oak-levels-1222 @ 1ef8f5f3cc (11,459 / 1,382 / 298 triangles), measured offline (<storage>/topics/vegetation-1221/blender-trees/oak-levels.md); import job oak-install-321 queued; store push, pictures and forest FPS before and after still open. Cause found on the way: every tree row is centred, centred_by() rebuilds the mesh and drops Godot's import levels, FarLevels then switches a 12 m oak at about 633 m.

## The oak measured first 2026-12-22

The broad oak has its middle and far levels (1,982 and 295 triangles) on feat/321-oak-levels-1222. Full preset, room 8778, on top of PERF.178, two separate starts: GPU 13.75 to 13.1 ms at zoom 110, about 12.2 to 11.5 ms at zoom 300; triangles 13 to 16 % fewer; no visible difference. The other trees follow with the same generator. Logs and pictures: <storage>/topics/vegetation-1221/oak-measure.

## Middle and far levels, 2026-12-23

All 19 trees have middle and far levels on feat/321-plants-next-bake-1223 @ cb1609414a, handed over for the next bake together with FIX.1413. Models are in the store (props 8e317ed19450). Only the oak has been seen in the game so far; look at the other trees after the bake. The ticket stays open.

## Note 2026-12-24

From House kit (12-24): eight installed broadleaf trees compared in the game's light (elm, broad oak, beech, ancient giant, Mirkwood oak, common oak, light broadleaf, orchard apple): all show big flat leaf plates or balls; regions.json draws trees at saturation about 0.2, which turns the elm grey-olive; the mallorn near a platform has the same plates. Suggestion: one fine-leaved crown for the whole game. Pictures on arch: storage/topics/feat-633/review-43/claude-1221/vale-pics/sample2-trees-a.png, sample2-trees-b.png, sample2-road-out.png.

## Question for the user

How the trees look in general (smooth, blobby crowns): what is wrong with them as you see them now? Check rooms 8778 (Old Forest Road, dense wood), 115169 (Web of Tendrils) and 21514 (Golden Forest). Try one fine-leaved crown on a single tree first and compare it in the game (recommended), or keep today's trees.

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted land, water, doors list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
