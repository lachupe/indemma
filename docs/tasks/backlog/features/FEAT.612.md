---
id: "FEAT.612"
kind: "feature"
status: "needs-verification"
priority: "P2"
area: "presentation/towns"
renamed_from: []
owner: "unassigned"
landed: "0c6dbdc05709 2026-12-14"
asked_user: "2026-12-16 0c6dbdc05709 07739294fc08fae1 the user decided 2026-12-16: \"Yes, do as you said, close and put stuff on acceptance tab.\" (features and the board fixes to the acceptance page)"
stage: "user"
branch: "feat/visuals-612-4c-props"
---

# FEAT.612 — Visuals 4: Bree architectural silhouettes, hero props, curbs and wall-base grounding
## Goal and scope

Fourth slice of the [Improving visuals track](../../../plan/visuals-track.md). Upgrade town architectural fidelity and grounding, starting with Bree Market Square / Prancing Pony Square as the vertical slice:

- Modular 2-storey half-timbered Bree facades with fieldstone plinth bases, overhanging/jettied upper storeys, pitched gable roofs with dormers, chimneys, and recessed multi-pane windows (replacing bare flat walls where facades face streets).
- Raised stone curbs/sidewalks separating building plinths from streets.
- Layered wall-hugging prop clusters: canvas market stalls/awnings, barrels, crates, sacks, wooden carts, hitching rails, and wrought-iron hanging lamp posts.
- Textured hero centerpiece fountain/well replacing smooth geometric primitives.

Owned paths: `src/runtime/rooms/town_kit.gd`, `src/runtime/rooms/town_model.gd`, town facades/props data and assets.

Fact and owner: `rooms.town_kit` (`src/runtime/rooms/town_kit.gd`).

## Acceptance

- Bree's main square shows coherent, grounded medieval facades, curbs, street clutter, and a textured hero fountain with consistent asset fidelity.

## Validation

- Off-screen Bree captures (`117078`, `117089`) and `tools/quick_gate.sh`.

## Decisions and evidence

- 2026-12-13: Filed as slice 4 of `docs/plan/visuals-track.md`.

## TownFacades removed (2026-12-16, branch fix/793-no-facade-layer-1216, ADR 0402)

The user on MAPEDIT.1453 (5584): "Wtf is with this bree addition to the walls everywhere now? This does not work!" TownFacades laid a
second course (plinth, plaster, timber, gable, slate, chimney) on 420 sides of 269 rooms map-wide by runtime word tests, never by the
side's owner (cause study <storage>/ticket-analysis-1216/double-walls-causes.md). Deleted with its upper and gable windows in RoomWindows
and its facts row; RoomWindows keeps its ground-floor windows. The Bree upper storey comes back as FEAT.633's finish of the owning wall.

## Handoff / resume

Updated: 2026-12-13
Commit: feat/visuals-612-4c-props
Implemented: Replaced Kenney `fountain_basin` + procedural `fountain_jet` default in `data/props/rules.json` `kinds.fountain` with existing released Meshy model `ks2_fountain_grey_stone_town` (keeping `ulmo` and `white_carved` intact), added global outdoor `CITY` street wall-base clutter rules (`town-square-clutter`, `town-street-clutter`, `town-inn-cart` using installed Meshy barrels, crates, benches, carts), marked `prop:fountain-grey-stone-town` `placed` in `docs/model-requests.md`, and added 26 missing untextured procedural prop replacement & town street prop rows (`prop:market-stall-canvas`, `prop:hitching-rail-timber`, `prop:woven-rug-floor`, etc.) naming each exact `data/props/rules.json` target to replace.
Validation: Running `tools/quick_gate.sh` and `tools/handover_check.sh`.
Next action: Land `feat/visuals-612-4c-props` with `--defer-bake` via Coordinator (runtime zero-bake facades & Meshy glowing windows live on `feat/visuals-612-runtime`).
Blockers / unverified: none
