---
id: "PERF.258"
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
review: {"reviewer": "review258", "model": "gpt-6.3-astra", "day": "2026-12-27", "sha": "4271b01551fd", "verdict": "land", "check": ["live_capture_smoke"], "measured": "Shipped wishlist rows visited per automatic packet match fell from 105 to 0. Custom list ordered matches, redaction, windows, limits and logging passed.", "remaining": "Online laptop effect unmeasured.", "source": "<storage>/topics/runtime-review-1227/review258.md", "topic": {}, "recorded_by": "01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d"}
implementers: ["01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "Performance neighbours"]
stage: "handed-over"
branch: "perf/258-capture-1227@4271b01551"
worktree: "mume3d-perf258-1227"
stage_note: "Independent capture dispatch. Merge in any order. Pre-nb2 per f66680a0ca8c. Landing checks green. Laptop frame-time effect unmeasured."
assignment: {"session": "01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "name": "Performance neighbours", "machine": "archalpha", "worktree": "mume3d-perf258-1227", "branch": "perf/258-capture-1227@4271b01551", "started": "2026-12-27T03:13:49Z"}
---

# PERF.258 — Index capture triggers once instead of scanning the wishlist per packet
## Goal and scope

The user, 2026-12-27, after the runtime review, “Oh, continue with all of that. looks like you found some of the problems.
Keep the C++ option in mind.”

LiveCapture owns this work. Partition compiled triggers on load. Preserve order, reloads, family matching, command redaction, windows, limits and complete logs.

## Acceptance

- Compare outputs before and after the change, including invalidation cases.
- Demonstrate a reduction in repeated work. Consider native code for remaining measured computation.

## Validation

live_capture_smoke comparing candidate lists and work on the shipped wishlist. Check whole-frame timing on a subsequent laptop walk.

## Decisions and evidence

The old probe recorded 2.13 ms median per step in link.read.live_capture including other processing. See the online room entry section of docs/plan/performance-track.md.

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Independent review 2026-12-27 · 4271b01551fd · review258

- reviewer: review258
- model: gpt-6.3-astra
- day: 2026-12-27
- sha: 4271b01551fd
- verdict: land
- check: live_capture_smoke
- measured: Shipped wishlist rows visited per automatic packet match fell from 105 to 0. Custom list ordered matches, redaction, windows, limits and logging passed.
- remaining: Online laptop effect unmeasured.
- source: <storage>/topics/runtime-review-1227/review258.md
- recorded_by: 01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d

## Audit against git 2026-12-27

Checked against git: 4271b01551 (perf/258-capture-1227) is part of origin/main da3e28cd31, so the stage handed-over was out of date and is cleared. The landing left it because it settles only `Fixes:` trailers. The ticket stays open: its acceptance is still to be judged. It was with Performance neighbours, who can pick it up again for what is left. Its last stage note was: Independent capture dispatch. Merge in any order. Pre-nb2 per f66680a0ca8c. Landing checks green. Laptop frame-time effect unmeasured.
