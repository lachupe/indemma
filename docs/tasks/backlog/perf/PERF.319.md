---
id: "PERF.319"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "Performance tickets"
verification: {"measurement": "a found room's surroundings are up within 0.4 s in Moria"}
topic_plan: "docs/plan/performance-track.md"
fast_check: "frame_land_made_up_smoke"
deep_check: "tools/long_frames_probe.gd with --live --discovery, before and after"
track: "Performance"
implementers: ["Performance tickets", "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb"]
stage: "in-progress"
branch: "perf/319-land-parts-1231"
worktree: "mume3d-under-body"
assignment: {"session": "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb", "name": "Performance tickets", "machine": "archalpha", "worktree": "mume3d-under-body", "branch": "perf/319-land-parts-1231", "started": "2026-12-31T07:56:07Z"}
---

# PERF.319 — Every room found makes the whole land of the frame anew: 0.4 s in Bree, 2 s in Moria on a worker
## Goal and scope

Request: the Performance track (the user, 2026-12-30: "pick the most important and work on them one by one"); found by the Discovery walk of 2026-12-31
Outcome: A room found makes only the part of the frame's land that it changes, so that the surroundings follow a find within a few frames. The land's look does not change; runtime only, no bake.
Depends on: none
Constraints: no bake input is touched

Fact and owner: fact unchanged: FrameLand draws the land, FrameLandFile owns its heights

## Acceptance

- On the Discovery walk in Moria the new surroundings are up within 0.4 s of a found room (now about 2 s; Bree 0.6 s).
- The land's mesh is the one made whole today, point for point, whatever the order of finds.

## Validation

frame_land_made_up_smoke (a land patched after a find equals the land made whole); tools/long_frames_probe.gd --live --discovery before and after.

## Decisions and evidence

2026-12-31, rented machine, worker time of one job after one found room: Bree 0.2-0.45 s for the rock and 0.35-0.7 s for the
land; Moria 0.08-0.25 s for the rock and 1.5-2.8 s for the land. SurroundMesh.land_key() holds the floors of the known rooms,
so each find misses the kept land and FrameLand.make() goes over every point of the frame. Proposal: keep the heights and the
mesh in blocks and make only the blocks a new floor touches.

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

The land's soil colours are worked out once for each corner within one making, and level or equal ground is passed over early. FrameLand.make, headless on the rented machine: Moria 1.3 to 1.7 s before, 0.76 to 0.86 s now; Bree about 0.50 s before, 0.40 s now. The made points, normals, colours, water and trees are the same (equal hashes over Bree and three storeys of Moria). Keeping the colours between makings saved only another 0.1 s and was taken out. Review: ACCEPT WITH FIXES, no fault in the code. The acceptance of 0.4 s after a find in Moria is not met: next is making the land in blocks, so that a find makes only the blocks it touches.

## Note 2026-12-31

Sent to land after the bake: perf/319-land-parts-1231 @ aff8c7c03756406ecddb0b04b4028b05be195b13, merged with integration/bake-1231; 13 of 13 tests pass on the merged code with main's store list. The landing gate on this tip is left to the landing.

## Note 2026-12-31

Measured on the same walk with PERF.316 and this together (finds-6.log): the surroundings are gone for a median of 0.87 s and at most 3.8 s; with PERF.316 alone 3.5 s and 15.0 s; on main 1.6 s and 17.4 s. Nothing standing after 50 of 106 changes (56 with PERF.316 alone, 100 on main). Finished jobs are at most 0.9 s old, 3.2 s before. What is left: at a step each 0.4 s a new room is often found under the rock or land of the job just finished, so it is not shown. Making the land in blocks is a large change for that rest and is put behind the other hitches.
