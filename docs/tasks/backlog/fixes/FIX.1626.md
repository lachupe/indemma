---
id: "FIX.1626"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "From 109989 looking north a doorway stands in the hollow trunk at platform height and zoom scaling keeps it seated"}
topic_plan: "self"
fast_check: "building_fronts_smoke"
deep_check: "picture of 109989 north near and zoomed out"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "fixer-1626"]
user_word: {"quote": "If the ticket is old, before the cave reshaping or during it - close.", "day": "2026-12-29", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.1626 — The hollow trunk beside On a Branch has no doorway at the platform
## Goal and scope

Request: none from the user. Found by the review of FIX.1367, 2026-12-24.
Outcome: from the platform 109989 one sees a doorway in the trunk that leads into the hideout 109988. Since FIX.1367 the trunk stands on the ground and the way in is at the platform's height, but the model's own opening is at its foot, so the player walks into bark.
Depends on: FIX.1367
Constraints: the trunk model is a hand's pick, do not swap it. Look at the picture after the bake with the user first.

## Acceptance

- From 109989 looking north a doorway stands in the trunk at the platform's height, and the way in goes through it.

## Validation

- building_fronts_smoke; picture of 109989 north, near and zoomed out.

## Decisions and evidence

The reviewer's proposal: stand the existing timber gate doorway (wallkits/timber/gate) on the bark at the deck, by one rule for every front with a way in above its model's own opening.
Seen in the same review: BuildingFront.sized() shrinks a far building about its base, so a way in at a deck drops below it when zoomed out.

## Closed as old 2026-12-29

Closed by the user's rule for faults reported before or during the cave reshaping (up to 26 Dec), not because a cure was proven. Not done: Doorway on the bark at the deck.. A fault seen again becomes a new ticket.

## Closed by the user, 2026-12-29

> If the ticket is old, before the cave reshaping or during it - close.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
