---
id: "PERF.255"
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
review: {"reviewer": "review255", "model": "gpt-6.3-astra", "day": "2026-12-27", "sha": "cea2fae40a2e", "verdict": "land", "check": ["room_card_smoke"], "measured": "Paired run on Arch, roster rebuilds per mapped move 4 to 1, same-room reconfirmation 1 to 1, during peek 3 to 1. Immediate rows and visibility match.", "remaining": "Online laptop effect unmeasured.", "source": "<storage>/topics/runtime-review-1227/review255.md", "topic": {}, "recorded_by": "01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d"}
implementers: ["01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "Performance neighbours"]
stage: "handed-over"
branch: "perf/255-roster-1227@cea2fae40a"
worktree: "mume3d-perf255-1227"
stage_note: "Standalone pre-nb2 per f66680a0ca8c. If PERF.253 lands too keep its deferred mob_db.changed listener, retain PERF.255 UI context dispatch elsewhere. Room card fixture shows same 5 synthetic map errors on both sides. Landing checks green. Laptop frame-time effect unmeasured."
assignment: {"session": "01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "name": "Performance neighbours", "machine": "archalpha", "worktree": "mume3d-perf255-1227", "branch": "perf/255-roster-1227@cea2fae40a", "started": "2026-12-27T06:05:37Z"}
---

# PERF.255 — Batch redundant roster rebuilds during a single room transition
## Goal and scope

The user, 2026-12-27, after the runtime review, “Oh, continue with all of that. looks like you found some of the problems.
Keep the C++ option in mind.”

Navigator and MapExplorer owns this work. Coalesce roster rebuilds within one synchronous position transition. Keep final rows, visibility, standalone refreshes and immediate reads correct. Coordinate with PERF.253 for creature notifications.

## Acceptance

- Compare outputs before and after the change, including invalidation cases.
- Demonstrate a reduction in repeated work. Consider native code for remaining measured computation.

## Validation

room_card_smoke and transition counts including peek and same-room paths. Check whole-frame timing on a subsequent laptop walk.

## Decisions and evidence

The ordinary movement path requests at least four refreshes. See the online room entry section of docs/plan/performance-track.md.

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Independent review 2026-12-27 · cea2fae40a2e · review255

- reviewer: review255
- model: gpt-6.3-astra
- day: 2026-12-27
- sha: cea2fae40a2e
- verdict: land
- check: room_card_smoke
- measured: Paired run on Arch, roster rebuilds per mapped move 4 to 1, same-room reconfirmation 1 to 1, during peek 3 to 1. Immediate rows and visibility match.
- remaining: Online laptop effect unmeasured.
- source: <storage>/topics/runtime-review-1227/review255.md
- recorded_by: 01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d
