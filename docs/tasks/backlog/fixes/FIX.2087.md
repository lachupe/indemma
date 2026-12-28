---
id: "FIX.2087"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "skill_acts_smoke passes unchanged: the stabbed orc keeps its place, its back turned, then faces the player"}
topic_plan: "self"
fast_check: "skill_acts_smoke"
deep_check: "combat_smoke, crowd_smoke"
implementers: ["1d3cc1f5-008d-4257-be83-b46dd4ebb562", "Live session bugs"]
landed: "2422f4c8dbb1 2026-12-27"
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-27", "sha": "b4ec634d63a8", "verdict": "land", "check": ["skill_acts_smoke", "combat_smoke"], "source": "<storage>/reviews-1227/review-stab-2087.md", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780", "landed": "2422f4c8dbb1 2026-12-27"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.2087 — A backstabbed orc that fights back leaves its place and turns: skill_acts_smoke is red on main
## Goal and scope

Request: found while joining the client fixes of 2026-12-27, no words of the user; the coordinator asked for the fix on the same landing (board, 2026-12-27 14:47).
Outcome: a creature that is backstabbed stays where it was struck, its back turned, and turns on the attacker afterwards.
Constraints: the checks in tests/skill_acts_smoke.gd stay as they are (FEAT.524 states the behaviour).

## Acceptance

- After a backstab, a creature MUME says fights back does not move and keeps its back turned until the blade is in.
- When the act has ended it faces the player, who is back in place.
- A creature that itself stabs still walks behind its victim; the battle lines stand as before.

## Validation

- skill_acts_smoke, combat_smoke, crowd_smoke

## Decisions and evidence

Three checks of fought_checks() fail on plain main (<storage>/rented/results/main-1227-094025-3715830 on arch) and on every branch run on 2026-12-27.
Cause, read from the code: on_backstab() in src/runtime/world/combat_states.gd told the crowd of the fight (engage_hint, since 20ad7e5662 of 2026-12-25) before SkillActs held the victim still, so the battle line walked it off. The hold is now taken first.

## Handoff / resume

Commit: fix/stab-holds-victim-1227 (tests: job joint-smokes-1227e)
Next action: join integration/client-fixes-1227 when the tests pass; independent review by the Reviews session.

## Independent review 2026-12-27 · b4ec634d63a8 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-27
- sha: b4ec634d63a8
- verdict: land
- check: skill_acts_smoke, combat_smoke
- remaining: Re-confirm skill_acts_smoke, combat_smoke, crowd_smoke when joint-smokes-1227e (fix-stab-holds-victim-1227-1227-144924-2290919) finishes
- source: <storage>/reviews-1227/review-stab-2087.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Independent review 2026-12-27 · b4ec634d63a8 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-27
- sha: b4ec634d63a8
- verdict: land
- check: skill_acts_smoke, combat_smoke
- source: <storage>/reviews-1227/review-stab-2087.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
