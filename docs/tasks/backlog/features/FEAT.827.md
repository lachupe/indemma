---
id: "FEAT.827"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
requests: ["5015c014c1521aeaed9b78d79735e494"]
---

# FEAT.827 — Group member cards are moved and arranged with the mouse
## Goal and scope

Request (the user, in game, 2026-12-27): "Allow moving and arranging group memeber bz mouse move"
Outcome: the player drags the group cards where they want them and changes their order.

## Acceptance

- Dragging moves the block of cards, and a card dropped on another place in the block changes the order; both are kept between starts, with a reset.

## Validation

A smoke that drags, reorders and restarts.

## Decisions and evidence

Picture: `<keep>/finds/request-pictures/5015c014c1521aeaed9b78d79735e494.webp`. FEAT.492 has the Group window's own settings for the place and size of the cards.

## Handoff / resume

Updated: 2026-12-27 CET
Commit: none
Implemented: nothing
Validation: none
Next action: fix
Blockers / unverified: none
