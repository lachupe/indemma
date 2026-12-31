---
id: "PERF.317"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "Performance tickets"
verification: {"measurement": "no neighbour of a found room is built in the step's own frame"}
topic_plan: "docs/plan/performance-track.md"
fast_check: "found_doors_smoke"
deep_check: "tools/long_frames_probe.gd with --live --discovery, before and after"
implementers: ["Performance tickets", "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb"]
stage: "in-progress"
branch: "perf/317-renew-beside-1231"
worktree: "mume3d-under-body"
assignment: {"session": "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb", "name": "Performance tickets", "machine": "archalpha", "worktree": "mume3d-under-body", "branch": "perf/317-renew-beside-1231", "started": "2026-12-31T07:26:30Z"}
---

# PERF.317 — With Discovery on, the rooms beside a room found are built again whole in the step's frame
## Goal and scope

Request: the Performance track (the user, 2026-12-30: "pick the most important and work on them one by one"); found by the Discovery walk of 2026-12-31
Outcome: With Discovery on, a room that a find changes is built in pieces beside the one that stands and replaces it furnished, its doors as they stand, instead of being built whole within the step. Not in it: what else a step does.
Depends on: none
Constraints: no bake input is touched

Fact and owner: fact unchanged: MapWindow owns the rooms drawn

## Acceptance

- No room beside a room found, a secret way learnt or a road sign earned is built in the frame of the step.
- The old room stands until the new one is ready; one already being built is begun again.

## Validation

found_doors_smoke; tools/long_frames_probe.gd --live --discovery before and after.

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Note 2026-12-31

2026-12-31, main 2081f0838b, rented machine, headless, a walk of 83 steps in Bree and 90 in Moria with Discovery on (tools/long_frames_probe.gd --live --discovery): MapWindow.rebuild_rooms() ran on 76 steps, median 16 to 21 ms, p90 41, most 92 ms, all in the step's frame; the laptop is several times slower. Branch perf/317-renew-beside-1231: the rooms are marked stale and built in steps by the ladder, the old ones stand meanwhile. Logs: storage/topics/discovery-rebuild-1231/.

## Note 2026-12-31

Handed over: perf/317-renew-beside-1231 @ 4629001e17, landing gate passed (5 of 5), handover_check ok. The review's findings are fixed: an open hatch or gem gate keeps its state when its room is renewed (the doors dress a room when its new view is shown), a renewed room replaces the standing one only once it is furnished, and a room being built when more is found is begun again. The tests found one more fault, fixed in the last commit: door news before a map is loaded sorted rooms by a layout that is not there. The fixes had no second review. rebuild_rooms stays: tools/bake_probe.gd and the smokes of the synchronous build use it. gate_unknown_beyond_smoke (FIX.2460) and reach_preload_smoke fail on main 2081f0838b with the same lines. Owed: a play log from the laptop.
