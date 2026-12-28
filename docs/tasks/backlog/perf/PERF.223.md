---
id: "PERF.223"
kind: "perf"
status: "done"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Laptop drawn walk, 20 steps, probe scopes: far_ways time per step down, and before.other split into before.flush and the rest"}
worker_size: "small"
topic_plan: "self"
fast_check: "tests/far_ways_smoke.gd: a rebuild with no changed way keeps the nodes and reads no room again"
deep_check: "Unchanged laptop tour walk leg before and after, not swapping"
implementers: ["91bb110c-fcef-45a8-9cb3-db0f5e0a5701", "Perf B: walk stalls", "Walking stalls (PERF.50 / PERF.205)"]
landed: "b702bc522453 2026-12-26"
landed_work: "b7f07445d8e7"
review: {"reviewer": "indemma-reviewer (fresh agent); first two commits: review-223.md", "model": "claude-sonnet-5-6", "day": "2026-12-26", "sha": "4a41baaf5255", "verdict": "land", "check": ["far_ways_smoke"], "measured": "far_ways + far_ways.nodes, median ms a step: 9.72 and 10.22 before, 0.65 and 0.74 after (four paired warm laptop runs, 2026-12-26; measured before the nb1226 merge)", "remaining": "Steps still hold over 100 ms (median 143-154 ms after); before.flush is 82-85 percent of before.other and its cause is not named; opened_door cost per rebuild after the nb1226 merge not measured; PERF.50 stays open", "source": "<storage>/topics/performance-check-1226/review-223-fix.md", "topic": {}, "recorded_by": "91bb110c-fcef-45a8-9cb3-db0f5e0a5701", "landed": "b702bc522453 2026-12-26"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# PERF.223 — An ordinary walking step holds the main thread over 100 ms on the laptop
## Goal and scope

Request: the user, 2026-12-22: "I am more interested in runtime speed, ram usually is ok". Laptop run of 2026-12-26.
Outcome: the causes of an ordinary walking step holding the main thread are named and the largest removed. Child of PERF.50.
Constraints: ADR 0463: commands and text first; what is drawn, heard and said stays the same. No limit or ratchet rises.

## Acceptance

- A step that changes no way of the far ways keeps their nodes and reads no room's exits again.
- A probed laptop walk says how much of before.other is the deferred flush after the step.
- The same ways, words and tooltips are drawn as before.

## Validation

Fast: tests/far_ways_smoke.gd. Deep: the laptop tour's walk leg before and after, probe scopes, not swapping.
Not yet run.

## Decisions and evidence

<storage>/topics/performance-check-1226/walk-worker.md

## Handoff / resume

Updated: 2026-12-26
Next action: Performance session reviews, then the smoke and a probed walk.
Blockers / unverified: no Godot run.

## Note 2026-12-26

Child of PERF.50. From the laptop run of 2026-12-26 at 7f443584cd: all 20 walk steps held the main thread over 100 ms (median 156 ms); before.other 981 of 3455 ms is unattributed. Findings: <storage>/topics/performance-check-1226/walk-worker.md.

## Note 2026-12-26

Branch claude/perf-walk-stalls-1226-6a5891@ec7d737a5f pushed, no Godot run; awaits Performance review.

## Note 2026-12-26

5588ccafae: review findings F1 and F2 fixed; far_ways_smoke and frame_budget_smoke green on the test machine; new cases red on ec7d737a5f. Timing not measured.

## Independent review 2026-12-26 · b702bc522453 · indemma-reviewer (fresh agent); first two commits: review-223.md

- reviewer: indemma-reviewer (fresh agent); first two commits: review-223.md
- model: claude-sonnet-5-6
- day: 2026-12-26
- sha: b702bc522453
- verdict: land
- check: far_ways_smoke
- measured: far_ways + far_ways.nodes, median ms a step: 9.72 and 10.22 before, 0.65 and 0.74 after (four paired warm laptop runs, 2026-12-26)
- remaining: Steps still hold over 100 ms (median 143-154 ms after, within noise of before); before.flush is 82-85 percent of before.other and its cause is not named; PERF.50 stays open
- source: <storage>/topics/performance-check-1226/review-223-fix.md
- recorded_by: 91bb110c-fcef-45a8-9cb3-db0f5e0a5701

## Independent review 2026-12-26 · 4a41baaf5255 · indemma-reviewer (fresh agent); first two commits: review-223.md

- reviewer: indemma-reviewer (fresh agent); first two commits: review-223.md
- model: claude-sonnet-5-6
- day: 2026-12-26
- sha: 4a41baaf5255
- verdict: land
- check: far_ways_smoke
- measured: far_ways + far_ways.nodes, median ms a step: 9.72 and 10.22 before, 0.65 and 0.74 after (four paired warm laptop runs, 2026-12-26; measured before the nb1226 merge)
- remaining: Steps still hold over 100 ms (median 143-154 ms after); before.flush is 82-85 percent of before.other and its cause is not named; opened_door cost per rebuild after the nb1226 merge not measured; PERF.50 stays open
- source: <storage>/topics/performance-check-1226/review-223-fix.md
- recorded_by: 91bb110c-fcef-45a8-9cb3-db0f5e0a5701

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
