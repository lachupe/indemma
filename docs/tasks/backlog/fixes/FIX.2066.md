---
id: "FIX.2066"
kind: "fix"
status: "done"
priority: "P1"
track: "Hardening"
area: "fix"
renamed_from: []
owner: "unassigned"
requests: ["75d0677a9447930c73b9113955fe8018"]
verification: {"scenario": "As the acceptance says, by smoke"}
topic_plan: "self"
fast_check: "group card smokes"
deep_check: "landing gate"
implementers: ["Group card, moves, assist", "a8358f32-4336-57b9-99e6-a54794557bfe"]
landed: "bfc4e1c62817 2026-12-27"
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-27", "sha": "1c007a485297", "verdict": "land", "check": ["unit_frame_smoke", "architecture_smoke"], "remaining": "Re-confirm unit_frame_smoke and architecture_smoke on the joint branch run including 8a725108a6 / 1c007a4852", "source": "<storage>/reviews-1227/review-console-merge-1227.md", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780", "landed": "bfc4e1c62817 2026-12-27"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.2066 — Moves do not update: your own bar and the group member's card
## Goal and scope

Request (the user, in game, 2026-12-27): "moves of me and khadir do not seem to be updating. Not on my screen"
Outcome: the moves bars follow the game, for the player and for group members.

## Acceptance

- A change of moves the game sends is shown at once on the player's bar and on the member's card.
- What the game does not send by itself is named here with its source.

## Validation

A smoke that feeds the packages and checks both bars.

## Decisions and evidence

Picture: `<keep>/finds/request-pictures/75d0677a9447930c73b9113955fe8018.webp`. After walking, `stat` in the Transcript said 39/39 hits, 79/79 mana and 101/129 moves; the user told the group that the moves did not update.

Session log, 2026-12-27 (Live session bugs): Cause for the own bar: MUME did not send it. Char.Vitals carried mp 128 at 13:05:48 (line 1025) and next 101 at 13:14:33 (line 6024), brought by the typed stat; in between came none. It sends mp when its word changes (unwearied, steadfast) or on stat. The same holds for the member: Group.Update sends mp 132 to 135 only around the word change. So the bar shows an old number as if it were current; the choice is to estimate, to ask quietly, or to show the word. Log: `<storage>/perf/live-1227-position/all-2026-12-27-125105.log` (both machines).

## Handoff / resume

Updated: 2026-12-27 CET
Commit: none
Implemented: nothing
Validation: none
Next action: fix
Blockers / unverified: none

## Independent review 2026-12-27 · 7c6642a6b54f · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-27
- sha: 7c6642a6b54f
- verdict: hold
- check: unit_frame_smoke, architecture_smoke
- remaining: 7 new private_reach hits in tests/unit_frame_smoke.gd (own._process x4, group._process x3) fail architecture_smoke (allowance 0); call a public helper instead
- source: <storage>/reviews-1227/review-group-card.md
- holders: Reviews (Antigravity)
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Independent review 2026-12-27 · e77236116c34 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-27
- sha: e77236116c34
- verdict: land
- check: unit_frame_smoke, architecture_smoke
- remaining: Re-confirm unit_frame_smoke and architecture_smoke on the joint branch run after e77236116c is pushed
- source: <storage>/reviews-1227/review-group-card-2066.md
- held_by: Reviews (Antigravity)
- answers: e77236116c adds public expire_stale_moves() on CharVitals and GroupState and replaces all 7 ._process(0.0) calls in tests/unit_frame_smoke.gd; private_reach scan clean
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Independent review 2026-12-27 · 1c007a485297 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-27
- sha: 1c007a485297
- verdict: land
- check: unit_frame_smoke, architecture_smoke
- remaining: Re-confirm unit_frame_smoke and architecture_smoke on the joint branch run including 8a725108a6 / 1c007a4852
- source: <storage>/reviews-1227/review-console-merge-1227.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Note 2026-12-27

User approved the recommended quiet marked info refresh after 10s stale outside combat, with idle stop, “Please, get on this recommented topics. Ths seems critical”. Follow-up FIX.2091/2092/2095 includes joint branch 1c007a4852 and extends count expiry to full.

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
