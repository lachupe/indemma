---
id: "FIX.1584"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Tickets Verification"
verification: {"scenario": "The solved floors and the baked rooms named under Acceptance meet every line there"}
topic_plan: "self"
fast_check: "hand-built case in tests/test_landform_field.py for the rule that changes"
deep_check: "step 5h floors of all rooms compared, then the baked rooms in pictures"
implementers: ["98eadd96-ad25-5797-8023-ee0843e66119", "Tickets Verification"]
stage: "in-progress"
branch: "fix/1584-refix-1224"
worktree: "mume3d-refix-e"
assignment: {"session": "98eadd96-ad25-5797-8023-ee0843e66119", "name": "Tickets Verification", "machine": "archalpha", "worktree": "mume3d-refix-e", "branch": "fix/1584-refix-1224", "started": "2026-12-24T18:40:08Z"}
---

# FIX.1584 — Lifted hills leave a few odd steps beside valley floors and paths
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Suggested by the review of FIX.1385, not the user's words: in the solved floors 101725 and 101726 stand within a walked step of each other.
- 101728 and 101729 stand within a walked step of each other, and 101729 stands clearly over 101736.
- 21636 is not below 21637 by more than a walked step.
- 120609 does not stand over 120608, and 120824 keeps no lift.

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

## Found by the review of FIX.1385, 2026-12-23

Seen in the solved floors of all rooms (step 5h alone, 240a21927b against 5c5d819a15, not in a bake or picture): with FIX.1385 hills stand over the valley floors beside them, and in a few places the lift of single hill rooms leaves an odd step. 101725/101726 Among the Hills: the walk between two valley floors goes from 0.0 to 4.5. 101729/101736: the bare and steep slope between hilltop and forest goes from 5.2 to 0.5. 21636 Lightly Forested Clearing, high up the southern slope, stands 4.9 below 21637 Switchbacks on the path up to it, before 1.1 above. 14283/14284: the hill room's stand over its low neighbour gets worse by 3.1. Cause not traced: likely hill_lifts() and the clamps in bake/land/landform_field.py, which lift each face to the cap room by room. Tables on the test machine: storage/topics/stabilize-1223/hills-1385/. Look at them again in the bake that holds FIX.1385 before changing anything.

## Solved again on the cured base, 2026-12-23

Same steps on ede953d5e6 (before 4350ccc8f3): 101725/101726 0.0 to 4.5; hilltop 101729 over 101736 5.2 to 0.5; 21636 from 1.1 above 21637 to 4.9 below. The review adds: 101728/101729, two similar mounds, 0.1 to 4.3; 120609 Mossy Valley rises to 19.0, 2.1 over the open downs 120608 (was 1.0). To look at in the bake, the words do not clearly forbid them: 118464/118631 Dusty Inlet 2.4 to 6.0 on an open way; 120610/120614 Bushy Cliff 0.1 to 3.9. Suggested acceptance: in the solved floors 101725 and 101726 stand within a walked step of each other, 101728 and 101729 too, 101729 stands clearly over 101736, 21636 is not below 21637 by more than a walked step, and 120609 does not stand over 120608; 120824 keeps no lift.
