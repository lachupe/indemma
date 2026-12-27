---
id: "FIX.2077"
kind: "fix"
status: "needs-verification"
priority: "P1"
track: "Hardening"
area: "fix"
renamed_from: []
owner: "unassigned"
requests: ["50e9672bfddfb0895a4d62e2439c2210"]
verification: {"scenario": "Saved mob lines stand only in the system log"}
topic_plan: "self"
fast_check: "log route smoke"
deep_check: "landing gate"
implementers: ["1d3cc1f5-008d-4257-be83-b46dd4ebb562", "Mob reports", "Transcript", "a8358f32-4336-57b9-99e6-a54794557bfe"]
landed: "ea499dcd0b9f 2026-12-27"
landed_work: "ea499dcd0b9f"
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-27", "sha": "ea499dcd0b9f", "verdict": "land", "check": ["mob_notes_smoke"], "source": "<storage>/reviews-1227/review-mob-reports.md", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780", "landed": "ea499dcd0b9f 2026-12-27"}
stage: "shots"
stage_note: "landed 2026-12-27; next: python3 tools/verify_tickets.py capture --queue, a verifier's verdicts, apply \u00b7 Missing to close: the picture check (the request stores a camera) \u00b7 planned: scenario \u00b7 Saved mob lines stand only in the system log"
---

# FIX.2077 — Reports about saved mobs go to the system log only
## Goal and scope

Request (the user, in game, 2026-12-27): "in the full transcript reports about mapped mobs are a bit spammy, may be we can put then only in system log"
Outcome: `Updated dwarven sergeant: 1 rooms` and `Mobs saved: 0 new, 1 updated` stand in the system log, not in the Transcript or the Log.

## Acceptance

- Neither line reaches the Transcript or the Log; both stand in the system log.

## Validation

A smoke on where the two lines go.

## Decisions and evidence

Picture: `<keep>/finds/request-pictures/50e9672bfddfb0895a4d62e2439c2210.webp`. Of a kind with FIX.1970 (auto examines), whose branch `claude/fix-log-lines-1544-1546-1550-588deb` waits to land.

## Handoff / resume

Updated: 2026-12-27 CET
Commit: none
Implemented: nothing
Validation: none
Next action: fix
Blockers / unverified: none

## Independent review 2026-12-27 · ea499dcd0b9f · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-27
- sha: ea499dcd0b9f
- verdict: land
- check: mob_notes_smoke
- source: <storage>/reviews-1227/review-mob-reports.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780
