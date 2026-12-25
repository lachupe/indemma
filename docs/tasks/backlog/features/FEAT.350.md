---
id: "FEAT.350"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted land, water, doors list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.350 — Catacomb entrances as gems: all 11 seated on a level sunk bed, one drawer (sockets S10 pack, after S3)
## Goal and scope

Decided by Fable, 2026-11-21 (the user may overturn), out of FIX.596. catacomb_entrance_smoke is red at 101155: the flat
catacomb model, drawn from the room's `way_models`, leans with ModelFooting on a tilted plate on a hill crown and leaves
its dome's curve uncovered. No bake stage levels land under such a model; a level seat for way models would be a second
land-levelling system beside `bake/socket_bed.py`. So all 11 catacomb entrance rooms become gems, as one class:
- `object_model` gems, place `on`, base `sunk` (the kind exists in gem_schema.gd and bake/hand_layers.py);
- rows drafted by `tools/gem_draft.py`, the worker's row in FIX.596's Handoff as the template;
- the piece gets its `gem` block in `tools/meshy_kit/install.py`;
- ONE drawer: GemStand draws, the gem row marks the way as handed, and the catacomb `way_models` entries and the
  WayHead/ModelFooting ground-line path for them are deleted in the same package;
- stair way models (Moria's marble stair) are no land objects and stay way models.
Also the separate red at 4574 ("cellar-of-a-citadel has the catacomb": the hand's stairwell lost) goes here.
After sockets S3 (the cut-only bed level a hill crown needs). Design: docs/tasks/sockets/design.md (S10 packs).

## Acceptance

- catacomb_entrance_smoke green; every catacomb entrance on a level bed, no uncovered curve, no lean.
- No catacomb in `way_models`; one drawer (rule smoke).
- `tools/gem_fit.py` passes all 11 rows before the landing bake.

## Validation

catacomb_entrance_smoke, gem_stand_smoke, `tools/gem_fit.py`; pictures of 101155 and two other entrances; one land bake.

## Decisions and evidence

Fable's decision and the worker's findings: FIX.596 Handoff (2026-11-21).

## Handoff / resume

Updated: 2026-11-21 CET
Commit: none
Implemented: none
Validation: none
Next action: after S3 lands
Blockers / unverified: S3

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted land, water, doors list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
