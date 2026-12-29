---
id: "PERF.303"
kind: "perf"
status: "open"
priority: "P3"
area: "perf"
renamed_from: []
owner: "Hardening"
track: "Hardening"
verification: {"measurement": "GroundChoice.records() over the whole map before and after, every key of every room compared"}
topic_plan: "self"
fast_check: "found_equivalence_smoke"
deep_check: "layout_pipeline_smoke"
review: {"reviewer": "indemma-reviewer (fresh agent)", "day": "2026-12-29", "sha": "da693e8c4020", "verdict": "land", "check": ["found_equivalence_smoke", "layout_pipeline_smoke"], "measured": "GroundChoice.records() 69.5 s before, 46.7 s after", "source": "storage/tmp/hardening/review-303.md", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40"}
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "Hardening"]
stage: "baking"
branch: "perf/303-ground-choice-1229@da693e8c4020c28b0df1782b5f4269ee6c2ea624"
worktree: "mume3d-h303"
stage_note: "package nb14"
assignment: {"session": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "name": "Hardening", "machine": "archalpha", "worktree": "mume3d-h303", "branch": "perf/303-ground-choice-1229@da693e8c4020c28b0df1782b5f4269ee6c2ea624", "started": "2026-12-29T03:40:59Z"}
---

# PERF.303 — The choice of grounds takes about 60 s on every load that lays the map out anew (bake and layout tests)
## Goal and scope

Measured for FIX.2111 (storage/topics/bugfixing-1224b/2111-findings.md): GroundChoice, called from LayoutPipeline.commit(), takes about 60 s a load on the rented machine; layout_pipeline_smoke took 450 s. The bake pays it too, a player's start does not (it reads the baked records; to be confirmed). It touches bake input, so it goes with a planned bake. Also split commit() into seating and filling, so that found_equivalence_smoke calls the first part instead of its own copy (review 118).

## Acceptance

- Where the 60 s go is measured before anything is changed.
- The chosen grounds are the same for every room, compared over the whole map.
- found_equivalence_smoke uses the pipeline's own seating step; its 56 checks stay.

## Validation

layout_pipeline_smoke and found_equivalence_smoke with their times before and after; a comparison of all grounds.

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

## Note 2026-12-29

Measured: records() 69.5 s before, 46.7 s after over 30057 rooms; the largest steps were cell_grounds 19.0 s and ground_shape 17.1 s. Accepted exception to 'the same for every room': 112394 now has the shallows' ground it lacked, as the shipped bake has it; every other key of every room is the same to the byte. The cause is the order dependence of SkyRule.sunless_water(), its own ticket. No bake: bake/layout_py/ground_records.py makes the bake's grounds and has the same memory. Evidence: storage/tmp/hardening/303-measured.md.

## Independent review 2026-12-29 · da693e8c4020 · indemma-reviewer (fresh agent)

- reviewer: indemma-reviewer (fresh agent)
- day: 2026-12-29
- sha: da693e8c4020
- verdict: land
- check: found_equivalence_smoke, layout_pipeline_smoke
- measured: GroundChoice.records() 69.5 s before, 46.7 s after
- source: storage/tmp/hardening/review-303.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40
