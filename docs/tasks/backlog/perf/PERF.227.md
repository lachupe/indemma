---
id: "PERF.227"
kind: "perf"
status: "done"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "All five source totals reconcile with raw rows or label unrowed work, zero misclassified early surface requests and incomplete traces never pass"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "tests/test_perf_tour_shaders.py and existing tests/test_perf_tour.py"
deep_check: "Reconcile the archived cold and warm Forward+ logs, no new game run"
implementers: ["9088baeb-accc-49f0-ae52-563ebb2b26de", "prclaude fixer PERF.227", "worker-fixer-PERF.227-0912c108"]
landed: "95fe18150f49 2026-12-26"
landed_work: "6bbf58d8b8b2"
review: {"reviewer": "Independent Claude shader evidence review", "model": "Claude Sonnet 5.6 high", "day": "2026-12-26", "sha": "c4997d3a20", "verdict": "land", "check": ["test_perf_tour_shaders.py"], "measured": "Warm 17 early SURFACE and zero later rows, 56 observed specializations and 629 unrowed. Cold 57 of 57. Missing markers and counters fail.", "source": "storage/perf/shader-lead-1226/review-fix-227.md", "topic": {}, "recorded_by": "01a2b226-f4da-7531-bc62-11d9005e6769", "landed": "95fe18150f49 2026-12-26"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# PERF.227 — Separate first-view, loading and playable pipeline requests in tour evidence

## Goal and scope

User on 2026-12-26 · “Ok, go ahead. Write down exact implementation details. Spread the tickets amongst claude sessions. You control, they implement”. The requested outcome is reliable evidence for “the fact that shaders keep compiling on the fly”.

Provide python3 tools/perf_tour_shaders.py LOG and tests/test_perf_tour_shaders.py, sharing the tour parser. The two original target files conflict with PERF.115. Read an individual raw Godot log offline. Keep the existing proof gate and its strict zero rule unchanged. No runtime edits or privileged probes. The five counters measure submitted work. Do not infer driver misses, stalls or CPU wait time from them.

## Acceptance

- Parse ordered SHADER phase rows. Partition play_compile deltas by view_shown, tail and the measured START settlement boundary, preserving row order even when timestamps match. Report before-view, early view, tail, settled tour and unknown as appropriate. Report totals by source with phase and frame context. A leg summary arrives after its leg. Never use it as its beginning.
- Reconcile totals to TOUR_WARM when available, explain possible suppression of explained SURFACE and never report incomplete evidence as clean. Detect missing, malformed, reset, multi-run and truncated input. A missing required source total or a missing tail marker on a known replay must fail closed. Keep observed counts even for partial evidence. No proof from a zero initial pass summary.
- Separate clock time from overlapping activity. Report observed elapsed intervals only with valid same-clock endpoints. Report any available wait markers separately from actual driver cost. Preserve all old commands and exit codes.

## Validation

Use synthetic log fixtures including a late tail, events on the same frame and an incomplete trace. Check the existing 01:28 Forward+ raw log under storage/topics/performance-laptop-1226/2026-12-26-0128-*/godot.log. It contains 17 surface requests before the tail and none later, 8 mesh, 56 specialization and zero DRAW across play_compile rows. The cold 01:13 log has 57 specializations. These are cross-checks, never fixture constants. No new game run.

## Decisions and evidence

Godot 4.7.2 pipeline_hash_map_rd.h:109–152 increments on submission and :179–204 can wait on previously submitted work. This tool cannot measure that wait. Direct tracing is a separate diagnostic step in the shader plan.

## Independent review 2026-12-26 · c4997d3a20 · Independent Claude shader evidence review

- reviewer: Independent Claude shader evidence review
- model: Claude Sonnet 5.6 high
- day: 2026-12-26
- sha: c4997d3a20
- verdict: land
- check: test_perf_tour_shaders.py
- measured: Warm 17 early SURFACE and zero later rows, 56 observed specializations and 629 unrowed. Cold 57 of 57. Missing markers and counters fail.
- remaining: Evidence tool only. Runtime work remains in PERF.224–226 and PERF.228–231.
- source: storage/perf/shader-lead-1226/review-fix-227.md
- recorded_by: 01a2b226-f4da-7531-bc62-11d9005e6769

## Independent review 2026-12-26 · c4997d3a20 · Independent Claude shader evidence review

- reviewer: Independent Claude shader evidence review
- model: Claude Sonnet 5.6 high
- day: 2026-12-26
- sha: c4997d3a20
- verdict: land
- check: test_perf_tour_shaders.py
- measured: Warm 17 early SURFACE and zero later rows, 56 observed specializations and 629 unrowed. Cold 57 of 57. Missing markers and counters fail.
- source: storage/perf/shader-lead-1226/review-fix-227.md
- recorded_by: 01a2b226-f4da-7531-bc62-11d9005e6769

## Note 2026-12-26

PLEASE LAND perf/shader-227-1226 @ 6bbf58d8b8, landing gate passed on current main.

## Note 2026-12-27

2026-12-27 independent Sonnet review (storage/perf/shader-resume-1227/review227.md) verified the pairwise refactor and both archived runs. Lead withheld closure. Replacing the complete SHADER phase=tail row in the 01:28 log with SHADER phase=tail ms=x still prints evidence complete and exits 0 at 7f21d64c93. This violates the malformed-input criterion. Keep valid counts, reject damaged clocks at required phase boundaries and guard a repeated boundary without needing repeated engine headers.

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
