---
id: "FEAT.612"
kind: "feature"
status: "open"
priority: "P2"
area: "presentation/towns"
renamed_from: []
owner: "unassigned"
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

## Handoff / resume

Updated: 2026-12-13
Commit: feat/visuals-poc
Implemented: Ticket filed.
Validation: none yet
Next action: Plan hero Bree facade/prop set after lighting and material slices land.
Blockers / unverified: none
