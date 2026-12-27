---
id: "PERF.260"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "Performance neighbours"
verification: {"measurement": "Compare identical floor candidates and durations with fresh and reused door lists and transforms."}
topic_plan: "docs/plan/performance-track.md"
fast_check: "Compare crowd_smoke candidates with a reference using the original individual checks."
deep_check: "Check blocked doors, room transforms and crowded placement on the same laptop route."
implementers: ["01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "Performance neighbours"]
stage: "in-progress"
branch: "perf/260-floor-1227"
worktree: "mume3d-perf260-1227"
assignment: {"session": "01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "name": "Performance neighbours", "machine": "archalpha", "worktree": "mume3d-perf260-1227", "branch": "perf/260-floor-1227", "started": "2026-12-27T02:24:50Z"}
---

# PERF.260 — Prepare crowd floor checks once per candidate pass
## Goal and scope

The user, 2026-12-27, after the room entry review, “Oh, continue with all of that. looks like you found some of the problems.
Keep the C++ option in mind.”

RoomOccupantsFloor rebuilds input arrays and inverts the room transform for each candidate. Prepare those values once per pass in the same room.

## Acceptance

- Keep FigureFloor as the authority for legal placement. Preserve candidate order and shared door clearance.
- Keep nothing between passes. The online team retains size search and layout invalidation.

## Validation

Compare identical floor points with and without preparation. Check scale, obstacle, door and view changes. Remeasure crowded frames on the same laptop route.

## Decisions and evidence

Frame 16434 recorded 102 ms in crowd work. The probe does not isolate candidate preparation. Consider native code only for measured computation left after eliminating repeated work.

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>
