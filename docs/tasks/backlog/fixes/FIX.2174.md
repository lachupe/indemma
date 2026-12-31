---
id: "FIX.2174"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "the patch of a hidden level way has the tiles' own ceiling at its edges"}
worker_size: "small"
topic_plan: "self"
fast_check: "test_cave_shell_ways.py"
deep_check: "compare the ceilings along every patch's edge over the whole map"
requests: ["FIX.1938"]
track: "Bugfixing"
---

# FIX.2174 — The patch of a hidden level cave way meets the tiles' ceiling at its edge
## Goal and scope

Request: from the second review of FIX.1938 (the ticket FIX.1938 came from the user's "Cave exits that leave outdoor should show outdoor"): in a patch
with only level hidden ways the ceiling differs from the tiles' at the patch's edge.
Outcome: the patch of a hidden level way has the tiles' own ceiling at its edges. Not in it: patches with a way up or down (FIX.1938).
Depends on: FIX.1938 (landed).
Constraints: ADR 0504 (an unfound way shows nothing).

Fact and owner: cave.hidden_way_rock, bake/cave_shell/secrets.py

## Acceptance

- Along every patch's edge the patch's ceiling and the tiles' ceiling agree, counted over the whole map before and after.
- The tiles themselves and patches with a way up or down stay as they are.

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

## Decisions and evidence

Found by the second review of FIX.1938, older than that branch (same numbers at 328b36a925). In a patch with only level ways the ceiling differs from the tiles' at the patch's edge: Moria 102738 south by 4.22, Moria 34282 north by 1.35, the-old-orc-caves 15286 east by 0.44. Causes: lofts are not eased at the edge (bake/cave_shell/mesh.py lofted()) and the brows are worked out again on the patch's own grid (brow_cuts()). Patches with a way up or down read the tiles' brows since FIX.1938; build on that branch. Not seen in a picture.
