---
id: "FIX.2060"
kind: "fix"
status: "needs-verification"
priority: "P1"
track: "Hardening"
area: "fix"
renamed_from: []
owner: "unassigned"
requests: ["863c7b25194d179738760dade5428d5b"]
verification: {"scenario": "The group card shows no gtell word"}
topic_plan: "self"
fast_check: "group and comms smokes"
deep_check: "landing gate"
implementers: ["Group and comms colours", "a8358f32-4336-57b9-99e6-a54794557bfe"]
landed: "3186be9ba90d 2026-12-27"
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-27", "sha": "b8e0dd219b3d", "verdict": "land", "check": ["group_asks_smoke"], "source": "<storage>/reviews-1227/review-group-comms.md", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780", "landed": "3186be9ba90d 2026-12-27"}
stage: "shots"
stage_note: "landed 2026-12-27; next: python3 tools/verify_tickets.py capture --queue, a verifier's verdicts, apply \u00b7 Missing to close: a review of what landed (it judged b8e0dd219b3d, the work is 3186be9ba90d); the picture check (the request stores a camera) \u00b7 planned: scenario \u00b7 The group card shows no gtell word"
---

# FIX.2060 — Remove the gtell words from under a group member's card
## Goal and scope

Request (the user, in game, 2026-12-27): "remove gtell from under group member avatar"
Outcome: the `gtell` words under the group cards go; the group tell stays on its key and command.

## Acceptance

- Nothing stands under the group cards with a group.
- The group tell key and `#prompt gtell:` still work.

## Validation

The group smokes; no `gtell` button node is made.

## Decisions and evidence

Picture: `<keep>/finds/request-pictures/863c7b25194d179738760dade5428d5b.webp`. Made by `src/runtime/hud/group_asks.gd` (`gtell`).

## Handoff / resume

Updated: 2026-12-27 CET
Commit: none
Implemented: nothing
Validation: none
Next action: fix
Blockers / unverified: none

## Independent review 2026-12-27 · b8e0dd219b3d · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-27
- sha: b8e0dd219b3d
- verdict: land
- check: group_asks_smoke
- source: <storage>/reviews-1227/review-group-comms.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780
