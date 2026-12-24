---
id: "FIX.1456"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Bug fix tickets"
verification: {"scenario": "no prop stands in a side's course on the whole map"}
topic_plan: "self"
fast_check: "a rule test of the prop step"
deep_check: "landing gate"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bug fix tickets"]
stage: "in-progress"
branch: "fix/1456-props-off-side-courses-1224"
worktree: "mume3d-bf-1456"
assignment: {"session": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "name": "Bug fix tickets", "machine": "archalpha", "worktree": "mume3d-bf-1456", "branch": "fix/1456-props-off-side-courses-1224", "started": "2026-12-24T13:26:50Z"}
---

# FIX.1456 — Props are set where a side's hedge, fence or rocks now stand (29 places, deepest 120839 east 1.8)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: The prop step knows what stands on a room's sides: no prop is set where a side's hedge, fence or rocks stand.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- The 29 places are listed with the prop, the side's piece and what happens to each: moved or left out.
- No prop of the map stands in a side piece deeper than a stated small touch; the count before and after over the whole map.
- 98679 south: its words say a grey wall of fine set stones; the hedge there is explained or corrected.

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

## Found 2026-12-22 (Big Stabilization)

From REVIEW-16.md on FIX.1350: the prop step does not read the side courses. All 29 lie 5.0 or more from the room's middle, ten were met before. 98679 south gets a hedge although its words say a grey wall of fine set stones.

## Parked 2026-12-24 (decided by the Bugfixing session)

Built but not run: fix/1456-props-off-side-courses-1224 @ f46a3dacd1. Rule: made things (make built or carved) stand in no hedge, rock or fence piece; natural ones only not through a fence; hangers, trees and hand-placed props are left; a prop with no free place takes the least deep one. 53 props in 51 rooms, 29 deeper than 0.6 (listed in storage/topics/bugfixing-1223/b6-1456-findings.md). Why parked: step 8t would read side_pieces.bin as its 29th file of other steps (bake rule 2.6 holds 28) and be made whole, about 215 s, at each change of a side. Ways: a store piece per room (over 100 lines), closing rows inside frame_land.bin (about 80 lines and every reader), or the bake's lead raises the number. Take it up when the sides reach 8t per room for another reason, or on the bake lead's or the user's word. Open then: the test must fail on old code by a prop in the hedge; the game's own search (prop_slots.gd) does not know the courses when a saved pose is dropped; see review-1456.md.
