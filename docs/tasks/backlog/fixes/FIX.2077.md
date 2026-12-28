---
id: "FIX.2077"
kind: "fix"
status: "done"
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
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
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

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
