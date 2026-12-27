---
id: "FIX.2095"
kind: "fix"
status: "needs-verification"
priority: "P0"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "A closed sheet refreshes stale avatar counts through marked info at ten-second intervals or slower. No automated read in combat, after five idle minutes or on legacy cores. Failed background reads wait sixty seconds."}
topic_plan: "self"
fast_check: "character_sheet_smoke, quiet_read_smoke"
deep_check: "combined client landing gate"
implementers: ["01a2b54e-b36a-7660-93ef-dec2dde4b5f0", "Codex"]
landed: "461ae28dc933 2026-12-27"
review: {"reviewer": "secondclient", "model": "Codex high", "day": "2026-12-27", "sha": "2763b6a8bd5d", "verdict": "land", "check": ["character_sheet_smoke", "quiet_read_smoke"], "source": "<storage>/readings/indemma-info/secondclient.md", "topic": {}, "recorded_by": "01a2b54e-b36a-7660-93ef-dec2dde4b5f0", "landed": "461ae28dc933 2026-12-27"}
stage: "live"
stage_note: "Missing to close: a review of what landed (it judged 2763b6a8bd5d, the work is 461ae28dc933); camera unclear: the text of FIX.2095 names FIX.2091; say whose request it is with task_index.py set FIX.2095 --request=ID, or --drop-request=ID --note=WHY where it is only quoted \u00b7 planned: scenario \u00b7 A closed sheet refreshes stale avatar counts through marked info at ten-second intervals or slower. No automated read in combat, after five idle minutes or on legacy cores. Failed background reads wait sixty seconds."
---

# FIX.2095 — Refresh stale avatar vitals with quiet marked info
## Goal and scope

Request from the player on 27 December, quoted below. Related work includes FIX.2091, FEAT.819.

## Acceptance

- A closed sheet refreshes stale avatar counts through marked info at ten-second intervals or slower. No automated read in combat, after five idle minutes or on legacy cores. Failed background reads wait sixty seconds.

## Validation

character_sheet_smoke, quiet_read_smoke

## Decisions and evidence

The FIX.2066 log showed nearly nine minutes between movement counts. The last condition is an estimate when a count expires. Keep the existing automatic command gate and never send a command on behalf of another group member.

## Handoff / resume

fix/avatar-vitals-2091 @ 2763b6a8bd5d. Two reviews LAND. Rented gate 82/82 and 32 Python modules passed. Board request 0a85299acd84. Live verification remains outstanding.

## Note 2026-12-27

User “Ok, i observed stale hp in avatar window and the same actually got my group mate - him moves i think also stays alwas full in his avatar window.” “Please, get on this recommented topics. Ths seems critical” “May be align with laptop sessions!” Follow-up to FIX.2066, confirmed by its owner on board 2e4f98c2fdb8. Client batch includes joint 6bd7f906d4, FEAT.816/817 and its dependency FEAT.819/820 with FIX.2093 in indemma-libs. Cover partial reports, recovery, timing and interruption without a live character.

## Independent review 2026-12-27 · 28c188b11e7b · secondclient

- reviewer: secondclient
- model: Codex high
- day: 2026-12-27
- sha: 28c188b11e7b
- verdict: land
- check: character_sheet_smoke, quiet_read_smoke
- source: <storage>/readings/indemma-info/secondclient.md
- recorded_by: 01a2b54e-b36a-7660-93ef-dec2dde4b5f0

## Independent review 2026-12-27 · 2763b6a8bd5d · secondclient

- reviewer: secondclient
- model: Codex high
- day: 2026-12-27
- sha: 2763b6a8bd5d
- verdict: land
- check: character_sheet_smoke, quiet_read_smoke
- source: <storage>/readings/indemma-info/secondclient.md
- recorded_by: 01a2b54e-b36a-7660-93ef-dec2dde4b5f0
