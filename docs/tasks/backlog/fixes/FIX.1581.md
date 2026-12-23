---
id: "FIX.1581"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "fix-1581-instance-cache"
verification: {"scenario": "instance_cache_smoke green on arch and on the rented machine, node count the same after each full drop"}
topic_plan: "self"
fast_check: "instance_cache_smoke"
deep_check: "landing gate"
review: {"reviewer": "fresh Opus reviewer", "model": "opus", "day": "2026-12-23", "sha": "8d5bac9620f4", "verdict": "land", "check": ["side_release_smoke"], "source": "session fix-1581-instance-cache, 2026-12-23", "topic": {}, "recorded_by": "65796ba6-f995-4fdd-8b11-f0c03eff6f91"}
implementers: ["65796ba6-f995-4fdd-8b11-f0c03eff6f91", "fix-1581-instance-cache"]
stage: "handed-over"
branch: "fix/1581-instance-cache-1223@8d5bac9620f426836134ae3acdf227ac60a85e9d"
worktree: "fix-1581-b41af4"
stage_note: "PLEASE LAND sent"
assignment: {"session": "65796ba6-f995-4fdd-8b11-f0c03eff6f91", "name": "fix-1581-instance-cache", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "fix-1581-b41af4", "branch": "fix/1581-instance-cache-1223@8d5bac9620f426836134ae3acdf227ac60a85e9d", "started": "2026-12-23T20:44:43Z"}
---

# FIX.1581 — Instance cache build differs: node count 11366 against 9861, and a null material (instance_cache_smoke red on main)
## Goal and scope

Request: found by the tests, not by the user: instance_cache_smoke red on main c63e3ed04 (rented machine) and 0206afb274 (arch map tier), 2026-12-23.
Outcome: after everything is dropped the same nodes are left every time. PERF.206's own red at room 117616 is not part of it.
Depends on: none
Constraints: PERF.205's rule stays: a release of one storey takes no walls from the frame the body is in.

Fact and owner: side.tiles_kept, src/runtime/world/side_draw.gd:drop_unkept

## Acceptance

- `tests/instance_cache_smoke.gd` is green on arch and on the rented machine, every case: the node count after everything is dropped is the same both times.
- The null material logged beside it on arch is named, and mended or shown to come from another test.
- What the player sees does not change; the cache still keeps frames as before.

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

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

## Red on main 2026-12-23

Test: tests/instance_cache_smoke.gd. Red on main c63e3ed04 (source A: rented machine, session c330392c, board 398f74604f84) and main 0206afb274 (source B: arch map tier). Failing: node count 11366 against 9861. B also logs 'Parameter "material" is null'; FIX.1564 landed at 9035799eb6 to fix ore-vein material nulls, so check whether B's null is another source. Related: PERF.206 (open, its own instance_cache red at room 117616), FIX.1484.

## Cause 2026-12-23

Still red on main 40913fddfe on arch and, in four earlier runs, on the rented machine: 11365 against 9860, only in the case 'bounded', cached == fresh green everywhere. A census of the window's children at both counts: the 1505 nodes are all SideDraw's (1205 against 2710), every other child is the same. Since PERF.205 (1439a2b100) a released frame is judged at SideDraw's next turn by FrameCache.keeps(), which also counted an entry only built ahead; the reach puts one in between, so the walls of the visit let go stayed or went by which came first. Cure: only an entry the body has been in holds walls (keeps_visited). side_release_smoke has the case, red without the cure. Null material: not in the arch run of 40913fddfe; in warm_kinds_smoke it comes from tools/warm_kinds_census.gd:182, piece.free() of a piece that alone holds its material.

## Null material 2026-12-23

Cured already by FIX.1564 (19d63b797c). Two old logs of this test on arch hold five nulls each, all from props_ahead.gd:50, a prop made ahead and freed: the five ore veins of that commit. The arch red 0206afb274 is older than it; the run on main 40913fddfe, which has it, logs none. The null in warm_kinds_smoke is another one, in the test tool only.

## Independent review 2026-12-23 · 8d5bac9620f4 · fresh Opus reviewer

- reviewer: fresh Opus reviewer
- model: opus
- day: 2026-12-23
- sha: 8d5bac9620f4
- verdict: land
- check: side_release_smoke
- source: session fix-1581-instance-cache, 2026-12-23
- recorded_by: 65796ba6-f995-4fdd-8b11-f0c03eff6f91

## Both machines 2026-12-23

instance_cache_smoke on 8d5bac9620: green on arch and on the rented machine, 53 checks each, 9860 against 9860, no null material.
