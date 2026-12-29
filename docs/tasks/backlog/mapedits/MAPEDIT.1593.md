---
id: "MAPEDIT.1593"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Show the Greyflood below the wooden docks, keep both playable directions and the east wall, and check the west edge against the November instruction."}
topic_plan: "self"
fast_check: "Offline map and geometry checks"
deep_check: "Inspect whole rooms and approaches after bake"
---

# MAPEDIT.1593 — Tharbad — Greyflood water around the wooden docks

## Request

2026-12-29, Tharbad reshaping. “So, start reshaping Tharbad. Start with Chapman's Lane and work through the plan.”
11895a6dc8bf3b50b3ea5513ab4ebd7e
  rooms: On the Docks (119659)
>   the river to the west and south is missing

## Acceptance

- Show the Greyflood below the wooden docks, keep both playable directions and the east wall, and check the west edge against the November instruction.

## Validation

Capture rooms: 119659, 11553, 11597, 11598, 11599, 11596, 11595
Inspect the whole rooms and approaches after bake.

## Edit and acceptance

119659 stays north of the water approach and south of 11553. The south open_water side has no adjoining reach today. Investigate the lower river and keep the west gate between inside and outside water. MAPEDIT.480 asked for a wall to the west, check decision before replacing it.
Undo by reverting the ticket change.
