---
id: "MAPEDIT.1591"
kind: "mapedit"
status: "needs-verification"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Use the free space north of the Grocery without blocking the roof descent. Fit the inn cellar entrance north of the bar and retain both directions, the grate, and all doors."}
topic_plan: "self"
fast_check: "Offline map and geometry checks"
deep_check: "Inspect whole rooms and approaches after bake"
implementers: ["01a2bf6d-8c74-79d2-83a6-f602c358202f", "Tharbad reshaping"]
landed: "ae4b7761c9 2027-01-02"
review: {"reviewer": "secondtown29-codex", "model": "gpt-6.3-astra", "day": "2026-12-29", "sha": "9ac244c13505", "verdict": "land", "check": ["test_roof_walk.py", "test_tharbad_small_baked.py", "test_specs_apply.py"], "remaining": "Post-bake inspection. Grocery and inn entrances, cellar transition, grate, regeneration of the miniature on baked inputs.", "source": "storage/topics/tharbad-29/second-town29.md", "topic": {}, "recorded_by": "01a2bf6d-8c74-79d2-83a6-f602c358202f", "landed": "ae4b7761c9 2027-01-02"}
stage: "live"
stage_note: "Missing to close: the rest of the work: Post-bake inspection. Grocery and inn entrances, cellar transition, grate, regeneration of the miniature on baked inputs.; a review of what landed (258 commit(s) with changes after the judged 9ac244c13505); camera unclear: the text of MAPEDIT.1591 names request e0bdb73e4dd2807844e528144244ba40, request e2d39e29085570c6dbf9795c5b7db869; say whose request it is with task_index.py set MAPEDIT.1591 --request=ID, or --drop-request=ID --note=WHY where it is only quoted"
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

## Independent review 2026-12-29 · 332b5a844ae5 · secondtown-codex

- reviewer: secondtown-codex
- model: gpt-6.3-astra
- day: 2026-12-29
- sha: 332b5a844ae5
- verdict: land
- check: test_roof_walk.py, test_plots_today.py
- remaining: Inspect the shop after bake. Inn staircase move pending user decision. Unused-design check reports 61 unused plots both before and after.
- source: <storage>/topics/tharbad-29/town-review2.md
- recorded_by: 01a2bf6d-8c74-79d2-83a6-f602c358202f

## Note 2026-12-29

User decision 2026-12-29 “Yes, move the staircase into the city. Sewers start N D. Keep going through the plan.” Supersedes MAPEDIT.426 for 116474. Place it directly north of 11532, with the transition down to 116475. Keep other sewer rooms in their frame.

## Independent review 2026-12-29 · 44c1d04bd576 · innreview-codex

- reviewer: innreview-codex
- model: gpt-6.3-astra
- day: 2026-12-29
- sha: 44c1d04bd576
- verdict: land
- check: test_roof_walk.py, test_tharbad_small_baked.py
- remaining: After bake regenerate the miniature and inspect the Grocery, inn, stair, alley, cellar and north approach.
- source: storage/topics/tharbad-29/inn-review1.md
- recorded_by: 01a2bf6d-8c74-79d2-83a6-f602c358202f

## Independent review 2026-12-29 · 9ac244c13505 · secondtown29-codex

- reviewer: secondtown29-codex
- model: gpt-6.3-astra
- day: 2026-12-29
- sha: 9ac244c13505
- verdict: land
- check: test_roof_walk.py, test_tharbad_small_baked.py, test_specs_apply.py
- remaining: Post-bake inspection. Grocery and inn entrances, cellar transition, grate, regeneration of the miniature on baked inputs.
- source: storage/topics/tharbad-29/second-town29.md
- recorded_by: 01a2bf6d-8c74-79d2-83a6-f602c358202f

## Note 2026-12-30

30 Dec, Bugfixing: test_sites is red on main since this edit's 6577154abb. The entrance row 11532 n of space:the-dungeons-of-tharbad in data/overlays/instances_hand.json still names the inn's stair, but 116474 stands in the city since the user's decision, so the sewers begin at 116474 d. The row should move there (room 116474, side d); it needs a bake. Best done with this ticket or MAPEDIT.1811; Bugfixing does not take it.
