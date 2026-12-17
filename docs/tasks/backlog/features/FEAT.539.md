---
id: "FEAT.539"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.539 — One owner for a spell's wash over a body (chill touch tint, harm dark wash)
## Goal and scope

Chill touch's cold "less lively" tint and harm's / black breath's dark wash over the struck body are not drawn: a body
wash from the fx layer would race CombatGroup.friend_wash's pulse. Decide and build one owner of a body's wash (group
friend pulse and spell washes as layers of one writer), then draw the two spell washes through it.

Fact and owner: body.overlay (BodyMarks, ADR 0268) or a new body.wash row; decide before writing (`tools/facts.py who`)

## Acceptance

- One writer of a body's wash; friend_wash and spell washes never race.
- Chill touch and harm/black breath washes visible on the struck body for their effect's time, none with effects off.

## Validation

A rule smoke: two washes on one body resolve by the owner's order; quick_gate; close pictures.

## Decisions and evidence

Left open by FEAT.521 (its Blockers line, 2026-12-05).

## Handoff / resume

Updated: 2026-12-06 (Europe)
Commit: none
Implemented: nothing yet
Validation: none
Next action: decide the owner (BodyMarks layer vs a new row)
Blockers / unverified: none
