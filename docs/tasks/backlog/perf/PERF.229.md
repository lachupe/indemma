---
id: "PERF.229"
kind: "perf"
status: "done"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Reduce quiet and total held time against the same cold input with zero new misses, premature releases, invalid stamps or renderer errors. Report peak memory and first-frame cost."}
topic_plan: "docs/plan/shader-track.md"
fast_check: "shader_warmup_smoke, no_early_open_smoke, worker clock fixtures with unrelated long jobs and late compiler jobs"
deep_check: "Compare matched cold and changed-include starts, count each barrier and the first visible and playable waits. Include PERF.159 Mobile error checks."
implementers: ["Performance", "Performance worker, ed1e9ec8", "ed1e9ec8-f2bc-44b0-bf56-9871be2bb1d8"]
landed: "8186c5ea6ae4 2026-12-27"
landed_work: "8186c5ea6ae4"
review: {"reviewer": "fresh Opus reviewer", "model": "opus", "day": "2026-12-27", "sha": "8186c5ea6ae4", "verdict": "land", "check": ["shader_warmup_smoke", "no_early_open_smoke"], "remaining": "The laptop measurement with INDEMMA_COLD_ROUNDS=1 (night of 2026-12-27); a test that hangs in the second round, before the default changes", "source": "<storage>/topics/perf-229-1227/review-landing.md", "topic": {}, "recorded_by": "ed1e9ec8-f2bc-44b0-bf56-9871be2bb1d8", "landed": "8186c5ea6ae4 2026-12-27"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# PERF.229 — Reduce repeated quiet waits on cold and changed shader batches without early release

## Goal and scope

User on 2026-12-26 · “Ok, go ahead. Write down exact implementation details. Spread the tickets amongst claude sessions. You control, they implement”. Shader lead controls integration. Intended session · Performance Claude after incremental stamps. Queued pending preceding evidence and file ownership.

Depends on: PERF.226, PERF.228

**3. Remove repeated cold waits without releasing cold work early.** PERF.159 covers the Mobile error regression. Use a separate follow-up for wait scheduling after PERF.226 and the first-frame trace. One measurement and one implementation session. On one update 293 of 380.7 s were counted as quiet and 33 s as marker time. These are upper bounds for investigation. In shader_warmup.gd:1525–1560 classify each wait by target and mode. compile_wait.gd:87–109,147 and worker_clock.gd:58–97 use different rules for cold and trusted work. Cold resets the 1.5 s quiet interval on repeated rounds and can observe unrelated workers.

- Group only independent submissions within the measured memory budget. Keep dependency barriers before binding, required first draw, heavy groups and final release. Replace repeated quiet checks only where readiness of the exact required general pipelines can be demonstrated. A pool marker, a fixed delay or a zero counter is insufficient. Preserve timeout, interrupted start, GL plain pass, land rounds and the no-early-open tests. Do not copy the warm shortcut into cold work.
- Compare cold and single-include updates, total and per-barrier wait, first playable frame, errors and later misses. Reject any new blocking wait, renderer error, memory regression or hidden early release. Changing 0478's cold barrier rule needs its decision recorded with evidence.

## Acceptance

- Reduce quiet and total held time against the same cold input with zero new misses, premature releases, invalid stamps or renderer errors. Report peak memory and first-frame cost.
- Preserve the launcher, connection and graphics rules in ADRs 0478, 0536 and 0539. Missing measurements stay unknown.

## Validation

Fast check · shader_warmup_smoke, no_early_open_smoke, worker clock fixtures with unrelated long jobs and late compiler jobs

Deep check · Compare matched cold and changed-include starts, count each barrier and the first visible and playable waits. Include PERF.159 Mobile error checks.

## Decisions and evidence

[Shader implementation order](../../../plan/shader-track.md#implementation-order--2026-12-26). Performance board 36b7e34ddc42 and 95b681834b07. These are implementation instructions and baselines, not a result.

## Independent review 2026-12-27 · e4aae068eb3d · Independent Claude reviewer, fresh context

- reviewer: Independent Claude reviewer, fresh context
- model: Claude Opus
- day: 2026-12-27
- sha: e4aae068eb3d
- verdict: land
- check: shader_warmup_smoke, no_early_open_smoke
- remaining: Paired cold and warm laptop measurement and the ADR before the default changes; low findings being closed
- source: <storage>/topics/perf-229-1227/review.md
- recorded_by: ed1e9ec8-f2bc-44b0-bf56-9871be2bb1d8

## Note 2026-12-27

Trial built, off by default (INDEMMA_COLD_ROUNDS=1): perf/cold-waits-229 @ 7b0d3c1448f2517a361e2b696a26847f29e31e0f. Independent review LAND at e4aae068eb; since then only tests and one guide line. Rented: shader_warmup_smoke 256 checks and architecture_smoke 76 ok at the tip; the other six ok at b8900c0c10, game code unchanged since. Not in the release of 2026-12-27. Next: paired cold laptop start on the user's word (gain, peak memory, Mobile errors, hang), then the ADR.

## Independent review 2026-12-27 · 8186c5ea6ae4 · fresh Opus reviewer

- reviewer: fresh Opus reviewer
- model: opus
- day: 2026-12-27
- sha: 8186c5ea6ae4
- verdict: land
- check: shader_warmup_smoke, no_early_open_smoke
- remaining: The laptop measurement with INDEMMA_COLD_ROUNDS=1 (night of 2026-12-27); a test that hangs in the second round, before the default changes
- source: <storage>/topics/perf-229-1227/review-landing.md
- recorded_by: ed1e9ec8-f2bc-44b0-bf56-9871be2bb1d8

## Note 2026-12-28

Laptop 2026-12-28, main ed06893ce5, one cold pair: set 388.2 to 214.9 s, loading 432.6 to 257.3 s with INDEMMA_COLD_ROUNDS=1; same peak memory, 12 play_compile in both, no DRAW request, error or hang; warm restart matched its stamp. Caveat: the quiet arm began with less free memory. Still open: the second-round hang test and the ADR before the default changes. storage/topics/laptop-1228/RESULTS.md

## Note 2026-12-28

2026-12-28: the shader lead (01a2b4c5) owns the follow-up: second-round hang test, ADR, then the default. Performance started no code.

## Note 2026-12-28

Trial evaluated by PERF.298 on 2026-12-28. One Intel Mobile pair saw 388.2 to 214.9 s held, +33 MiB peak RSS, unequal free memory. Matched restart and zero DRAW requests. ADR 0576 accepts hidden Intel Mobile only. Independent review of 6623b22fb0 passed subject to gate.

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
