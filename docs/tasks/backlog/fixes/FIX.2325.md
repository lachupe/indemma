---
id: "FIX.2325"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Bugfixing"
track: "Bugfixing"
verification: {"scenario": "found leaf in the tone of the walls, no slit at its top corners; rock leaves with the fault counted"}
topic_plan: "self"
fast_check: "count over the baked edge table"
deep_check: "pictures found and unfound"
stage: "in-progress"
branch: "fix/hidden-looks-1231"
worktree: "mume3d-bf-1784"
assignment: {"session": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1784", "branch": "fix/hidden-looks-1231", "started": "2026-12-31T08:51:57Z"}
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-31", "sha": "0846ac50c1", "verdict": "land", "check": ["test_cave_shell_blocks.py"], "source": "<storage>/topics/bugfixing-1230/review-353.md", "held_by": ["Reviews (Antigravity)"], "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780"}
---

# FIX.2325 — The found crack at 60185 west is a brown slab that does not match the rock, with dark slits above it
## Goal and scope

Request: found 2026-12-29 on pictures for FIX.2243 (storage/rented/results/probe-1229m-look-1229-123957-2143025, A-found-eyes.png); the same on main 146bda4fbd.
Outcome: the leaf of a hidden rock way has the tone of the rock it closes and fills its opening.
Depends on: none
Constraints: a hidden way gives nothing away before it is found; the bake decides the look of a door. See FIX.2312 (other rock doors) first, the cause may be shared.

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- A picture of 60185 west, found: slab in the tone of the walls, no slit at its top corners.
- It is counted how many rock leaves of hidden ways have the same fault.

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

## Note 2026-12-30

Still so on main dd87acf460: a dark slit at each top corner of the found leaf (caves-sheet-1.jpg).

## Cause and state, 2026-12-31

Not done, not to land yet. Cause: a found rock leaf in a cave shell arch wore the nature stone's own tinted texture instead of the wall's rock. Branch fix/hidden-looks-1231 @ 40e048e3eb gives it the wall's material; gate and both smokes passed, but the pictures show the leaf paler than the wall. Likely (not run): the leaf meshes lack the per-vertex tones of the shell. Also open: whether the wall itself draws lighter on this branch, and the dark slits at the top corners (unchanged). Count: 169 hidden ways with a shell arch, plus 15 openly known boulders that change too.

## Independent review 2026-12-31 · 645b97a36b · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: 645b97a36b
- verdict: hold
- check: heap_door_smoke
- source: <storage>/topics/bugfixing-1230/review-351.md
- holders: Reviews (Antigravity)
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Leaf tone built for the next bake

Code on fix/leaf-tone-bake-1231 (from fix/land-bake-b-1231), not run: no test, Godot or bake. The tone check in tests/heap_door_smoke.gd needs a world baked with tones. Still open, a separate proposal not built: the dark slits above the stone lie above the door's clear height (likely the shell's lintel or reveal); proposed cure is an arch lining closed down to the clear height, after measuring the shell's cross-section.

## Independent review 2026-12-31 · 0846ac50c1 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: 0846ac50c1
- verdict: land
- check: test_cave_shell_blocks.py
- source: <storage>/topics/bugfixing-1230/review-353.md
- held_by: Reviews (Antigravity)
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780
