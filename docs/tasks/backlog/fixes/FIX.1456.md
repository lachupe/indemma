---
id: "FIX.1456"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "no prop stands in a side's course on the whole map"}
topic_plan: "self"
fast_check: "a rule test of the prop step"
deep_check: "landing gate"
track: "Bugfixing"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bug fix tickets", "Bugfixing"]
landed: "cd99a093ac2f 2027-01-01"
landed_work: "e50f09d85b82"
user_word: {"quote": "Close all tickets in the verify category.", "day": "2027-01-01", "source": "chat 2027-01-01", "recorded_by": "unregistered"}
closed: "2027-01-01"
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

## Note 2026-12-31

31 Dec: main 2081f0838b, 120839 east: no prop stands in the hedge in this view (v1456.png, same run). A recount over all places is with D2.

## Recount 2026-12-31 (D2)

Counted on main 2081f0838b over all 30057 rooms (tests/side_course_probe.gd on fix/loose-things-1231-sides @ 69304e5d64, run on the rented machine; circles of the closing hedge, rock, fence and stone rows, touch 0.3). Made things (built or carved) deeper than the touch: 59 in 56 rooms, 17 deeper than 0.6, all from the words (14 in thicket, 3 in rock). Parked count: 53 in 51 rooms, 29 deeper than 0.6; the probe is new, so the two methods are not proven alike. Natural, grown and unstated things also stand in thickets and rocks (1525 places), which the parked rule allows. 120839 east: only a grown bush (1.57). 98679: nothing standing deeper than the touch. Not few enough to close. The cure lies in bake code (parked branch above), so nothing was built; the parked choice stands. FIX.2449 untouched.

## Note 2026-12-31

31 Dec: the old branch works on today's main (one trivial conflict) and does not fight FIX.2071, but step 8t would then read 29 files of other steps and the limit is 28 (bake rule 2.6, only falls). Not raised without the user's word. Ways that keep the limit: closing rows inside frame_land.bin, which 8t reads already (about 80 lines), or first find one of the 28 that 8t no longer reads. Left for a later bake. Detail: storage/topics/bugfixing-1230/w-old/findings.md

## Closed by the user, 2027-01-01

> Close all tickets in the verify category.

Source: chat 2027-01-01. Recorded by unregistered.
