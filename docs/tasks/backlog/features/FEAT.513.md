---
id: "FEAT.513"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.513 — Corpse models: most creatures have no corpse model
## Goal and scope

The user, 2026-12-03, from their install on a second Windows machine (a development build; request 8fedfda8, room Cockfighting Grounds (3930)):
"corpse models are still missing! we need some for most creatures?"

A corpse in the room is drawn as a generic object or not at all for most creatures. Decide the corpse look by rule (the creature's own body lying down where it has a rig, a per-archetype corpse model otherwise), so every corpse line has a body; model requests only for the archetypes a rule cannot cover.

Picture: keep/finds/request-pictures/8fedfda870c5f69bf0cdce734dda007f.webp

## Acceptance

- Every "The corpse of X is lying here" line draws a corpse fitting X's kind.
- A check lists corpse lines with no corpse body (fails above zero).

## Validation

quick_gate; the related smoke.

## Decisions and evidence

Filed 2026-12-05 by hand from the Worker request (not a map edit, so not through finds.py accept).

## Handoff / resume

Updated: 2026-12-05 CET
Commit: none
Implemented: nothing
Validation: none
Next action: look at the picture and reproduce
Blockers / unverified: none

## Carried over from FEAT.270 (2026-12-21)

The user, 2026-11-13: "fresh corpses should be just simply 'dead' models of the actually killed mobs or players. We have the death animation." Acceptance: a mob killed in sight lies on in its death pose as its corpse; no swap to a generic shape when the corpse line arrives; players too.
