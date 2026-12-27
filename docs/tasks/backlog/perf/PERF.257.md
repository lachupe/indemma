---
id: "PERF.257"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "Performance neighbours"
verification: {"measurement": "Measure work before and after the change with identical outputs and no stale state."}
topic_plan: "docs/plan/performance-track.md"
fast_check: "Focused regression tests comparing results and work counts."
deep_check: "Compare the same online route and exclusive frame timings on the laptop."
review: {"reviewer": "review257", "model": "gpt-6.3-astra", "day": "2026-12-27", "sha": "82cd15e08d16", "verdict": "land", "check": ["containers_smoke"], "measured": "Over 120 frames each, unlisted 0 refreshes, unmatched 0 and lost view 1. Previously 120 by control flow per case. Empty and fixture footprint scans 0. All 152 checks passed.", "remaining": "Online laptop effect unmeasured.", "source": "<storage>/topics/runtime-review-1227/review257.md", "topic": {}, "recorded_by": "01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d"}
implementers: ["01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "Performance neighbours"]
stage: "handed-over"
branch: "perf/257-listing-1227@82cd15e08d"
worktree: "mume3d-perf257-1227"
stage_note: "Standalone before FIX.1967 stable chest placement. Pre-nb2 per f66680a0ca8c. If both land use reviewed local perf/257-ground-1227 @407a8b1a15 for conflict resolution only, keep placing_order and fixed AHEAD, lazy footprints. Landing checks green. Laptop frame-time effect unmeasured."
assignment: {"session": "01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "name": "Performance neighbours", "machine": "archalpha", "worktree": "mume3d-perf257-1227", "branch": "perf/257-listing-1227@82cd15e08d", "started": "2026-12-27T03:45:32Z"}
---

# PERF.257 — Avoid repeated container refreshes and unused placement scans
## Goal and scope

The user, 2026-12-27, after the runtime review, “Oh, continue with all of that. looks like you found some of the problems.
Keep the C++ option in mind.”

ContainerView owns this work. Skip refresh and unused footprint scans for unchanged views. Preserve late mapping, view replacement, fixture ties and placement under ADR 0566.

## Acceptance

- Compare outputs before and after the change, including invalidation cases.
- Demonstrate a reduction in repeated work. Consider native code for remaining measured computation.

## Validation

containers_smoke with repeated empty frames and changes to contents and room. Check whole-frame timing on a subsequent laptop walk.

## Decisions and evidence

ContainerView took 0.99 ms median. A valid view and mismatched contents can refresh every frame. See the online room entry section of docs/plan/performance-track.md.

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Independent review 2026-12-27 · 82cd15e08d16 · review257

- reviewer: review257
- model: gpt-6.3-astra
- day: 2026-12-27
- sha: 82cd15e08d16
- verdict: land
- check: containers_smoke
- measured: Over 120 frames each, unlisted 0 refreshes, unmatched 0 and lost view 1. Previously 120 by control flow per case. Empty and fixture footprint scans 0. All 152 checks passed.
- remaining: Online laptop effect unmeasured.
- source: <storage>/topics/runtime-review-1227/review257.md
- recorded_by: 01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d
