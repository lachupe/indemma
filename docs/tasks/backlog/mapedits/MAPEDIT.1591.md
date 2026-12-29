---
id: "MAPEDIT.1591"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "Tharbad reshaping"
verification: {"visual": "Use the free space north of the Grocery without blocking the roof descent. Fit the inn cellar entrance north of the bar and retain both directions, the grate, and all doors."}
topic_plan: "self"
fast_check: "Offline map and geometry checks"
deep_check: "Inspect whole rooms and approaches after bake"
implementers: ["01a2bf6d-8c74-79d2-83a6-f602c358202f", "Tharbad reshaping"]
stage: "in-progress"
branch: "mapedit/tharbad-shops-29"
worktree: "mume3d-tharbad-shops-29"
assignment: {"session": "01a2bf6d-8c74-79d2-83a6-f602c358202f", "name": "Tharbad reshaping", "machine": "archalpha", "worktree": "mume3d-tharbad-shops-29", "branch": "mapedit/tharbad-shops-29", "started": "2026-12-29T02:49:03Z"}
---

# MAPEDIT.1591 — Tharbad — Grocery north wall and inn staircase to the cellars

## Request

2026-12-29, Tharbad reshaping. “So, start reshaping Tharbad. Start with Chapman's Lane and work through the plan.”
e0bdb73e4dd2807844e528144244ba40
  rooms: The Grocery (11537)
>   this room could take all space to the north too

e2d39e29085570c6dbf9795c5b7db869
  rooms: The Thirsty Ranger's Inn (11532)
>   actually northern room, which is in the sewers instance already may be placed to the north. This will solve some issues i guess. sewers then starts N D

## Acceptance

- Use the free space north of the Grocery without blocking the roof descent. Fit the inn cellar entrance north of the bar and retain both directions, the grate, and all doors.

## Validation

Capture rooms: 11537, 11541, 11581, 11532, 11533, 116474, 116475
Inspect the whole rooms and approaches after bake.

## Edit and acceptance

11537 half-depth to deeper shop, preserving the 11581 drop to 11541. Check 11532 to 116474 to 116475 against the dungeon boundary before editing. The older MAPEDIT.426 placed the staircase in the sewer instance.
Undo by reverting the ticket change.

## Note 2026-12-29

Full-depth Grocery and integrated lane in b8c610ba1c. Roof/door checks passed. The prior 61 unused stored plots fail identically before and after the shop. Do not close the inn staircase part until the user resolves MAPEDIT.426 versus the December report. Staircase 116474 remains in the dungeon.
