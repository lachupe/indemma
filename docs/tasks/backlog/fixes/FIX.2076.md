---
id: "FIX.2076"
kind: "fix"
status: "needs-verification"
priority: "P1"
track: "Hardening"
area: "fix"
renamed_from: []
owner: "unassigned"
requests: ["044574c4e01c73f95d9e72c790b62563"]
verification: {"scenario": "A sent tell stands once in the Transcript"}
topic_plan: "self"
fast_check: "tell echo smoke"
deep_check: "landing gate"
implementers: ["1d3cc1f5-008d-4257-be83-b46dd4ebb562", "Sent tells once", "Transcript", "a8358f32-4336-57b9-99e6-a54794557bfe"]
landed: "d84161c8ee35 2026-12-27"
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-27", "sha": "c148b1890e", "verdict": "land", "check": ["tell_echo_smoke"], "source": "<storage>/reviews-1227/review-transcript.md", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780", "landed": "d84161c8ee35 2026-12-27"}
stage: "shots"
stage_note: "landed 2026-12-27; next: python3 tools/verify_tickets.py capture --queue, a verifier's verdicts, apply \u00b7 Missing to close: a review of what landed (it judged c148b1890e, the work is d84161c8ee35); the picture check (the request stores a camera) \u00b7 planned: scenario \u00b7 A sent tell stands once in the Transcript"
---

# FIX.2076 — A tell you send stands twice: the typed line and `You tell ...`
## Goal and scope

Request (the user, in game, 2026-12-27): "no need to duplicate tell kwadir and You tell kwadir ... this doubles. Not sure if Log output needs the second line, comms panel for sure does"
Outcome: a sent tell stands once in the Transcript; Communications keeps `You tell ...`.

## Acceptance

- `> tell Kwadir hello` followed by `You tell Kwadir 'hello'` shows one line in the Transcript. A group tell shows `> tell group hello` and MUME's `Ok.`: MUME sends no `You tell the group`, so its words stand once already.
- A tell the game refuses still shows what was typed.
- Communications shows `You tell Kwadir 'hello'` as before.

## Validation

A smoke on the echo and the reply, and on a refused tell.

## Decisions and evidence

Picture: `<keep>/finds/request-pictures/044574c4e01c73f95d9e72c790b62563.webp`. The picture shows the grey echo above the green line for each tell.

## Handoff / resume

Updated: 2026-12-27 CET
Commit: none
Implemented: nothing
Validation: none
Next action: fix
Blockers / unverified: none

## Independent review 2026-12-27 · c148b1890e · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-27
- sha: c148b1890e
- verdict: land
- check: tell_echo_smoke
- source: <storage>/reviews-1227/review-transcript.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780
