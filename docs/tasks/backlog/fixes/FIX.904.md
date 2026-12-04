---
id: "FIX.904"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.904 — A mouth under a bridge or behind water: a dark opening in the abutment (the user: "Dark opening in the abutment")
## Goal and scope

A mouth under a bridge or behind water (the night plan's Tharbad 11595 N, the crack into A Dark Tunnel). The user, 2026-12-04 (taste calls of the 12-03 night plan, relayed by the coordinator; storage/coordinator/DECISIONS.md): "Dark opening in the abutment". This overturns Fable's water_rock default: a dark opening is cut into the bridge's stone abutment.

Fact and owner: wayin.drawn (bake/mouth_choice.py drawn_table) and the mouth's seat (wayin.seat, bake/mouth_land.py)

## Acceptance

- A way in under a bridge or behind water draws a dark opening in the abutment, not water_rock.
- The decisions record says the user overturned Fable's water_rock default.

## Validation

test_wayin_drawn; one look at 11595 N after the bake.

## Decisions and evidence

Night plan 12-03 Q4; the user's words above.

## Handoff / resume

Updated: 2026-12-04 (Europe)
Commit: none
Implemented: nothing yet
Validation: none
Next action: find the ways drawn water_rock under a bridge, and the abutment's mesh owner
Blockers / unverified: none
