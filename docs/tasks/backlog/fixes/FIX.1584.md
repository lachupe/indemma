---
id: "FIX.1584"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "The solved floors and the baked rooms named under Acceptance meet every line there"}
topic_plan: "self"
fast_check: "hand-built case in tests/test_landform_field.py for the rule that changes"
deep_check: "step 5h floors of all rooms compared, then the baked rooms in pictures"
implementers: ["98eadd96-ad25-5797-8023-ee0843e66119", "Tickets Verification"]
user_word: {"quote": "Yes", "day": "2026-12-30", "source": "Bugfixing session chat, answering: May I accept the hills as they are and close FIX.1584? (pictures 101725, 101728, 21637 sent before)", "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a"}
closed: "2026-12-30"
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

## Diagnosis from the shipped data, 2026-12-24 (no code change)

Read from data/world in the bake that holds FIX.1385 (heights.json floors are step 5's, not the step 5h solve; hill_lift is the recorded lift). Nothing was run: no Godot, tests, gate, bake or pictures. No code changed. - 101725/101726, 10.50 and 13.86 (3.35). FIX.1385 took both out of the hill. 101727 is lifted 9.2 to 18.44 (its face over 101736 at 13.82); the step clamp pulls 101726 up to 4.6 under 101727 (13.86), because a walk between two HILLS rooms may be rough_step_max 4.6. 101725 may stand up to 4.6 under 101726, so nothing moves it. - 101728/101729, 18.53 and 15.33 (3.19). Level summits; 101729 has had the whole lift allowed (FACE_LIFT_MOST 9.2), so hill_lifts cannot raise it further. The walk between them allows 4.6. - 101729/101736, 15.33 and 13.82 (1.51). Their exit is flagged climb (limit 6.9), so no face stands between them. 101729 is at the 9.2 cap (its summit minimum over 101751 is recorded unmet). 101736 is held up by the forest walks round 101735, a hill member lifted 9.2. - 21636/21637, 11.98 and 16.14 (4.16). 21636 has a way up to 21946, so it is in the vertical-exit pair that takes no hill lift (room_heights.py, no_lift). The walk 21636-21637 is flagged climb, so the clamp allows 6.9. 21637 is lifted 6.18 as a face over 21624. - 120609/120608, 18.33 and 16.90 (1.43). 120609 (FIELD, not a hill member) walks to 120610, lifted 9.2, with a limit of 2.4, and follows it up. Shown only in part: the shipped step 120610-120609 is 2.65, changed after the solve, and the 5h value 18.96 was not reproduced. - 120824 keeps no lift: holds. Conclusion: the steps come from the walk limits (4.6 between rough rooms, 6.9 on climb exits), the 9.2 lift cap and the vertical-pair exclusion, each working as written; no defect in hill_lifts was shown. By each exit's own limit 101725/101726, 101728/101729 and 21636/21637 are already legal, so the Acceptance lines (the review's suggestion) hold only if 'a walked step' means step_max 2.4. Open question, after the rooms are looked at in pictures: should walks beside a lifted hill be held to 2.4 (a change to the clamp limits or the hill rules, moving many rooms), or are these steps acceptable as hillside?

## Note 2026-12-24

The user to the verification session, 2026-12-24, answering "a": leave this until they can see pictures after a bake, then decide (cap steps beside lifted hills, or accept as hillside). Rooms to picture: 101725/101726, 21636/21637.

## Closed by the user, 2026-12-30

> Yes

Source: Bugfixing session chat, answering: May I accept the hills as they are and close FIX.1584? (pictures 101725, 101728, 21637 sent before). Recorded by 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a.
