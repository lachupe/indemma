---
id: "PERF.318"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "Performance tickets"
verification: {"measurement": "side_draw.shell on a step in Moria costs a few ms"}
topic_plan: "docs/plan/performance-track.md"
fast_check: "cave_shell_cells_smoke"
deep_check: "tools/long_frames_probe.gd with --live --discovery, before and after"
implementers: ["Performance tickets", "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb"]
stage: "in-progress"
branch: "perf/318-known-cells-1231"
worktree: "mume3d-under-body"
assignment: {"session": "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb", "name": "Performance tickets", "machine": "archalpha", "worktree": "mume3d-under-body", "branch": "perf/318-known-cells-1231", "started": "2026-12-31T07:26:36Z"}
---

# PERF.318 — With Discovery on, every room found in a cave paints the picture of all its cells again
## Goal and scope

Request: the Performance track (the user, 2026-12-30: "pick the most important and work on them one by one"); found by the Discovery walk of 2026-12-31
Outcome: The cave shell's picture of the known rooms is painted from the known rooms instead of asked cell by cell. The picture itself does not change.
Depends on: none
Constraints: no bake input is touched

Fact and owner: fact unchanged: CaveShellCells owns the picture

## Acceptance

- The picture of known cells is the same as before for any set of known rooms.
- side_draw.shell on a step in Moria with Discovery on costs a few ms instead of about 45.

## Validation

cave_shell_cells_smoke; tools/long_frames_probe.gd --live --discovery before and after.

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

Main 2081f0838b, rented machine, headless walk with Discovery on: side_draw.shell 45 ms in the median and up to 146 on 89 steps in Moria, nothing in Bree. Cause: CaveShellCells.make() asked nine cells for each cell of the whole grid on every storey at every room found. Branch perf/318-known-cells-1231 @ 0e70f6c5b6 paints outward from the known rooms.

## Note 2026-12-31

Handed over: perf/318-known-cells-1231 @ 0e70f6c5b6. Review: accept. Gate passed. Measured only together with PERF.316 and 317 (Moria steps: side_draw.shell median 45 ms before, no longer among the listed spans after); not measured alone.

## Note 2026-12-31

Merged with integration/bake-1231 at the coordinator's request: perf/318-known-cells-1231 @ a8e77b4fc1ead2e008b11f4c1915f519a8d0b40d replaces 0e70f6c5b6. The first merged tip fa1bf6689b was wrong (with Discovery on, the call failed on an untyped empty list and the old picture stayed); open_rock_sights_smoke found it, fixed in the next commit. 6 of 6 tests pass on the merged code with main's store list; the landing gate on the merged tip is left to the landing.
