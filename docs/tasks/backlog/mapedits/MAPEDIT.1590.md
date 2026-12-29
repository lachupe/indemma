---
id: "MAPEDIT.1590"
kind: "mapedit"
status: "needs-verification"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Show rotten planks sunk in the muddy street, tracks east to an open stone Back Alley landing at the city wall, a full house block south of Black Moon Street, and no spurious eastern building. Preserve every exit and clearance below."}
topic_plan: "self"
fast_check: "Offline map and geometry checks"
deep_check: "Inspect whole rooms and approaches after bake"
implementers: ["01a2bf6d-8c74-79d2-83a6-f602c358202f", "Tharbad reshaping"]
landed: "312faa99b0b7 2026-12-29"
landed_work: "0b2085230250"
review: {"reviewer": "secondtown-codex", "model": "gpt-6.3-astra", "day": "2026-12-29", "sha": "332b5a844ae5", "verdict": "land", "check": ["test_tharbad_details.py", "test_vacated_cells.py"], "remaining": "Inspect boards, stone landing, lower stairs and south market house in package. Refresh town miniature on new baked world.", "source": "<storage>/topics/tharbad-29/town-review2.md", "topic": {}, "recorded_by": "01a2bf6d-8c74-79d2-83a6-f602c358202f", "landed": "312faa99b0b7 2026-12-29"}
stage: "live"
stage_note: "Missing to close: the rest of the work: Inspect boards, stone landing, lower stairs and south market house in package. Refresh town miniature on new baked world.; a review of what landed (17 commit(s) with changes after the judged 332b5a844ae5); camera unclear: the text of MAPEDIT.1590 names request 34cc3d97c707dbd900a190b754ecca91, request 1fa8a09ec1ba391578bcd754aa71bfea, request ac74b0cd83a29ae325160c650a886966, request 000daaf2e1d759eb1894044cfa954e9f; say whose request it is with task_index.py set MAPEDIT.1590 --request=ID, or --drop-request=ID --note=WHY where it is only quoted"
---

# MAPEDIT.1590 — Tharbad — rotten planks over mud and Black Moon Street’s missing southern block

## Request

2026-12-29, Tharbad reshaping. “So, start reshaping Tharbad. Start with Chapman's Lane and work through the plan.”
34cc3d97c707dbd900a190b754ecca91
  rooms: A Small Bridge (11526)
>   This silly building just appearing out of nowhere to the east. Makes little to no sense. Its is also the reminder of the OLD WALL KIT.

1fa8a09ec1ba391578bcd754aa71bfea
  rooms: The Black Moon Street (11525)
>   the block to the south is just missing

ac74b0cd83a29ae325160c650a886966
  rooms: A Small Bridge (11526)
>   i just realized, that this is not a bridge over the river. Its planks on the mud, crossing muddy street section. And I have no idea where the river goes

000daaf2e1d759eb1894044cfa954e9f
  rooms: Back Alley (11573)
>   there is states that the river is below though and the gate is below. THis must be a section ofthe wall?

## Acceptance

- Show rotten planks sunk in the muddy street, tracks east to an open stone Back Alley landing at the city wall, a full house block south of Black Moon Street, and no spurious eastern building. Preserve every exit and clearance below.

## Validation

Capture rooms: 11525, 11526, 11573, 11574, 11575, 11498
Inspect the whole rooms and approaches after bake.

## Edit and acceptance

11526 stays 1×2 over lower rooms, bridge drawing to muddy street with boards. 11525 south empty to continuous house. 11573 east end of plank path to wall stair landing, keep 11574 and river below.
Undo by reverting the ticket change.

## Independent review 2026-12-29 · 332b5a844ae5 · secondtown-codex

- reviewer: secondtown-codex
- model: gpt-6.3-astra
- day: 2026-12-29
- sha: 332b5a844ae5
- verdict: land
- check: test_tharbad_details.py, test_vacated_cells.py
- remaining: Inspect boards, stone landing, lower stairs and south market house in package. Refresh town miniature on new baked world.
- source: <storage>/topics/tharbad-29/town-review2.md
- recorded_by: 01a2bf6d-8c74-79d2-83a6-f602c358202f
