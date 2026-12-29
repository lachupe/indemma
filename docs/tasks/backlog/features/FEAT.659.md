---
id: "FEAT.659"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FEAT.659 — No low-poly models left: every low-poly model the game draws (old kits, trees, bushes, bodies) replaced by a model of today's look, then deleted
## Goal and scope

Request: The user, 2026-12-17, adding to the unfinished topics: "And another ticket - get rid of all lowpoly models".
Outcome: no low-poly model is drawn or shipped: each is replaced by a model of today's look (or by the cave shell or kit that already
draws its place), then deleted with a test that forbids its folder. Umbrella over: FEAT.399 (retire the Kenney and Quaternius kits:
step A landed, steps B-E paused; moved here from the release track), FEAT.113 (bushes), FEAT.321 (smooth, blobby tree kit), FIX.1201
(low-poly trees kept in cached rooms), FIX.1112 and FEAT.110 (old low-poly bodies), FEAT.507 (asset usage audit).
Depends on: FEAT.633 for building pieces (worked-stone walls and doors wait for the house kit's stages, FEAT.399's note of 2026-12-17).
Constraints: reuse first; the release set and catalogues stay true (skill indemma-manage-assets); never drop a hand-chosen model without
a seated replacement.

Fact and owner: the release set (data/release/) and the catalogues; to name in refinement.

## Acceptance

- A census: every model the game can draw, by folder, with its triangle count and source, the low-poly ones marked (FEAT.507's table).
- Each low-poly model has a replacement drawn in its places, or its place is drawn by another owner; then its files are deleted and a
  test forbids the folder.
- data/release/ names no low-poly file.

## Validation

The census before and after; the forbidding test; pictures of the replaced places on the whole room.

## Decisions and evidence

- Found 2026-12-17 by ticket search: FEAT.399, FEAT.113, FEAT.321, FIX.1201, FIX.1112, FEAT.110, FEAT.507.

## Handoff / resume

Updated: 2026-12-17 CET
Commit: none
Implemented: nothing
Validation: none
Next action: the census (FEAT.507's table, low-poly marked)
Blockers / unverified: none

## Green Fields Light kit study, 28 December 2026

User asked to continue improving model quality, LODs and performance and queried the laptop set at Green Fields 3017. Prioritize this illustrative edge within the low-poly work. The current 3017:east|3021:west side rows give six wattle panels, seven dense thickets and two trees (oak, beech). Both trees use Light broadleaf. Compare the fence at near and oblique views and through distance changes, retaining the footprint, contacts, opaque single surface and Light texture budget. Check both kits and actual laptop frame time before changing presets. Scratch in storage/models3017. Related tree work FEAT.794.

## Correction after tracing the Light runtime and rendering the actual meshes

The shared broadleaf is only the catalogue fallback. NatureMeshes.light_from_own_levels and _with_own_levels start at original species LOD1 when installed, bypassing Full leaf crowns. The beech and oak match the sheets at 3017. Offline trials in storage/models3017 reduce beech 1934 to 1296 and oak 1982 to 846 triangles. Two surfaces and leaf cutouts need laptop timings. Wattle trial 132 near and 60 distant, opaque with clearer weave. Check joins and current automatic levels. First look supplied, no changes to game or presets.

## Minimum models, 29 December 2026

User asked “Can you improve the model? Replace if needed. Can you check other min settings models?” Built private evaluation pack storage/models3017/Green_Fields_Minimum.zip, 8 tested GLB containers with near and far pairs for oak, beech, wattle and thicket. See GREEN_FIELDS.md. No in-game install. 52 entries, 44 near models in audit/audit.csv, 56 explicit chains in levels.csv. Follow-up FIX.2242 for heather and clover loss. Check the two-surface crown path, timing, seasonal appearance and joins before use under ADR 0560.
