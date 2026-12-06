---
id: "FEAT.540"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.540 — An earthquake is felt from a nearby room
## Goal and scope

MUME tells players in nearby rooms that the ground shakes when someone casts earthquake; today that line draws nothing
because no indoor fact is at hand where the effect plays. Draw a muted shake (camera and loose dust) where the player
stands, indoors or out, from the line the readers already decode.

Fact and owner: fx.event_look (FxPlayer); the room's indoor fact from its owner (`tools/facts.py who indoor`)

## Acceptance

- The nearby-earthquake line gives a short shake where the player is; dust falls indoors only.
- Nothing hard-coded on the line text in fx: the reader's event names the moment.

## Validation

fx_player_smoke rule check through the feed; quick_gate.

## Decisions and evidence

Left open by FEAT.521 (its Blockers line, 2026-12-05).

## Handoff / resume

Updated: 2026-12-06 (Europe)
Commit: none
Implemented: nothing yet
Validation: none
Next action: find the line's event in the readers and the indoor fact's owner
Blockers / unverified: none
