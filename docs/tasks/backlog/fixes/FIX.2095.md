---
id: "FIX.2095"
kind: "fix"
status: "open"
priority: "P0"
area: "fix"
renamed_from: []
owner: "01a2b54e-b36a-7660-93ef-dec2dde4b5f0"
review: {"reviewer": "secondclient", "model": "Codex high", "day": "2026-12-27", "sha": "2763b6a8bd5d", "verdict": "land", "check": ["character_sheet_smoke", "quiet_read_smoke"], "source": "<storage>/readings/indemma-info/secondclient.md", "topic": {}, "recorded_by": "01a2b54e-b36a-7660-93ef-dec2dde4b5f0"}
verification: {"scenario": "A closed sheet refreshes stale avatar counts through marked info at ten-second intervals or slower. No automated read in combat, after five idle minutes or on legacy cores. Failed background reads wait sixty seconds."}
topic_plan: "self"
fast_check: "character_sheet_smoke, quiet_read_smoke"
deep_check: "combined client landing gate"
implementers: ["01a2b54e-b36a-7660-93ef-dec2dde4b5f0", "Codex"]
stage: "handed-over"
branch: "fix/vitals-joint-1227@e00f9851a7991ba353559db9fd1289f25e414e2f"
worktree: "mume3d-2091"
stage_note: "Supersedes earlier branch, reviewed on 92969b2190 and included in release candidate 09e4f29068. Request 2bbeb3b5cba5. Focused checks green. Final gate 98/100 and Python 32/33, protocol_smoke, warm_kinds_smoke and test_project_audit are outside the delta, reported to coordinator for joint resolution."
assignment: {"session": "01a2b54e-b36a-7660-93ef-dec2dde4b5f0", "name": "01a2b54e-b36a-7660-93ef-dec2dde4b5f0", "machine": "archalpha", "worktree": "mume3d-2091", "branch": "fix/vitals-joint-1227@e00f9851a7991ba353559db9fd1289f25e414e2f", "started": "2026-12-27T18:08:11Z"}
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
