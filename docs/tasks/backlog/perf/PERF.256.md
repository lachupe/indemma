---
id: "PERF.256"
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
implementers: ["01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "Performance neighbours"]
stage: "in-progress"
branch: "perf/256-audio-1227"
worktree: "mume3d-perf256-1227"
assignment: {"session": "01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "name": "Performance neighbours", "machine": "archalpha", "worktree": "mume3d-perf256-1227", "branch": "perf/256-audio-1227", "started": "2026-12-27T02:17:35Z"}
---

# PERF.256 — Reuse held audio resources before probing recordings during play
## Goal and scope

The user, 2026-12-27, after the runtime review, “Oh, continue with all of that. looks like you found some of the problems.
Keep the C++ option in mind.”

SoundEngine and KitLoad owns this work. Reuse held recordings before repeating availability checks. Preserve external file checks, missing sound fallback and playback. Keep hearing and graph semantics intact.

## Acceptance

- Compare outputs before and after the change, including invalidation cases.
- Demonstrate a reduction in repeated work. Consider native code for remaining measured computation.

## Validation

Audio smoke tests and a count of availability checks on held recordings. Check whole-frame timing on a subsequent laptop walk.

## Decisions and evidence

Audio beds or points reached 4 ms on 10 of 33 step frames. See the online room entry section of docs/plan/performance-track.md.

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>
