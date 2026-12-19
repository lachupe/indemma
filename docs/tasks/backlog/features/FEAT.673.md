---
id: "FEAT.673"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FEAT.673 — Crowds on a small playable area: scale or tighten the figures instead of overflow rows off the floor (narrow bridges first)
## Goal and scope

Request: the user, 2026-12-19, during the bridge model batch (2026-12-19-bridges):
> Do mind, narrow bridge requires playable area adjustment. Do we have to tools for that done?
> Do we have players scaling if too many land in a small playable area?
> If not - add both as tickets, mentioning narrow bridges. But keep going and adding

Outcome: when more people are in a room than its playable area holds, they still stand on it. Today RoomOccupants
(src/runtime/world/room_occupants.gd) lays out the crowd on floor spots and puts those the floor has no place for in "rows ahead"
(_overflow); figures are scaled only by the room's drawn size (room_scale, miniatures), never by the crowd. On a narrow bridge deck
(Walker.floor_rect() = ObjectBridges.deck_rect()) the overflow rows can stand off the deck, in the air or the water. Wanted: a rule
for a small playable area: tighter spacing first, then smaller figures (scaled together, the player too, readable), never anyone off
the floor. Narrow bridges first (the 2026-12-19 batch: weathered stone footbridge, fallen trunk, elven and web bridges), then any
small floor (ledges, platforms, miniature rooms).

Depends on: FEAT.672 (the narrow deck's real width); ADR on everyone in plain view (indemma-everyone-in-plain-view).

## Acceptance

- A full group plus mobs in a narrow bridge room: every figure on the deck, none overlapping, none behind the camera.
- The scale-down is gradual and shared, and returns to normal when the crowd leaves.

## Validation

A smoke with 10+ occupants on a narrow deck and on a small platform; off-screen picture for the user.

## Decisions and evidence

- 2026-12-19, the user (quoted above). Checked the same day: overflow rows, no crowd scaling.

## Handoff / resume

Updated: 2026-12-19 (CET)
Commit: none
Implemented: ticket only.
Validation: none.
Next action: the user's call on spacing versus scaling when the ticket is refined.
Blockers / unverified: none

## The user's answer 2026-12-19 (shrinking a crowd)

Asked whether, once a small floor cannot hold the crowd even shoulder to shoulder, everyone in the room (the player too) should shrink together, gradually, to a lower limit of about 0.75 of their size and grow back as the crowd leaves (the other option: keep sizes and let the last few stand off camera), the user answered: "Yes, shrink to 0.75". Shrinking starts only after tight spacing has run out.
