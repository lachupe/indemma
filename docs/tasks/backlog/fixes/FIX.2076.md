---
id: "FIX.2076"
kind: "fix"
status: "done"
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
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.2076 — A tell you send stands twice: the typed line and `You tell ...`
## Goal and scope

Request (the user, in game, 2026-12-27): "no need to duplicate tell kwadir and You tell kwadir ... this doubles. Not sure if Log output needs the second line, comms panel for sure does"
Outcome: a sent tell stands once in the Transcript; Communications keeps `You tell ...`.

## Acceptance

- `> tell Kwarin hello` followed by `You tell Kwarin 'hello'` shows one line in the Transcript. A group tell shows `> tell group hello` and MUME's `Ok.`: MUME sends no `You tell the group`, so its words stand once already.
- A tell the game refuses still shows what was typed.
- Communications shows `You tell Kwarin 'hello'` as before.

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

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
