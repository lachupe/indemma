---
id: "FEAT.673"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"test": "a crowd on a small floor stands closer, then shrinks to no less than 0.75, back to full size when it leaves"}
topic_plan: "self"
fast_check: "crowd_smoke"
deep_check: "bridge_deck_crowd_smoke"
implementers: ["49575fe3-9902-4571-8172-26105700b251"]
landed: "df3fdc3b635f 2026-12-20"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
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

Test-only checks: crowd_smoke small_floor (12 on a 4 x 8 floor and 24 on a 3 x 6 floor: closer first, never under
TIGHTEST 0.6, shrinking only once at the tightest and never under 0.75, drawn at the crowd's size, rows only past the
smallest, everyone on the floor and apart, back to full size with two left); bridge_deck_crowd_smoke (14 on narrow decks).
The other crowd tests (group_figures, occupant_spots, combat) hold their spacing against the crowd's person_room().

## Decisions and evidence

- 2026-12-19, the user (quoted above). Checked the same day: overflow rows, no crowd scaling.

## Handoff / resume

Updated: 2026-12-19 (CET)
Commit: claude/feat-673-672-walkable-2c0312 @ df3fdc3b63
Implemented: RoomOccupantsCrowd.fit_pitch tightens the lattice and a person's room to TIGHTEST, then shrinks the crowd
(crowd_scale) to SMALLEST 0.75; every figure and the player drawn at the eased crowd_shown (Walker.fit_figure), the camera
at the room's scale. Facts row crowd.spacing.
Validation: plain quick_gate PASSED on the laptop (crowd_smoke green).
Next action: land.
Blockers / unverified: not seen in play; the shrink's look (0.6 s ease) not inspected.

## Carried over from FEAT.444 (2026-12-21)

The user, 2026-12-01: "scaling of players should be applied when it gets too crowded. Automatically. We dont have it yet", for cities and Moria. Open taste question for the live look: threshold and smallest size (today 0.75); the user answered "haven't seen it yet".

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
