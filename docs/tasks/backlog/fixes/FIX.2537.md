---
id: "FIX.2537"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "bugs-lorien"
verification: {"scenario": "no upright brown face on the banks"}
topic_plan: "self"
fast_check: "test_hillside"
deep_check: "pictures at 21959 and 21966 after the bake"
implementers: ["5c235dbf-c890-43d7-a356-d05fe72d88a6", "bugs-lorien"]
stage: "in-progress"
branch: "mapedit/lorien-bake-0102"
worktree: "mume3d-bugs-lorien-0102"
assignment: {"session": "5c235dbf-c890-43d7-a356-d05fe72d88a6", "name": "bugs-lorien", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mume3d-bugs-lorien-0102", "branch": "mapedit/lorien-bake-0102", "started": "2027-01-02T12:24:09Z"}
---

# FIX.2537 — The garden stream of Caras Galadhon has square stepped banks with brown cut faces beside the bridge 21966
## Goal and scope

Request: stepped square banks with brown cut faces at 21959 and 21966; brown planks on the banks (FIX.2531)
Outcome: the banks meet the bridge and the garden as grass that falls to the water, with no square corner and no upright brown face
Depends on: none
Constraints: a room's words decide the look
Cause, as far as read: the land of a town is laid on a lattice and the bridge room keeps its square rectangle; the corners of bank and rectangle stay unrounded and the step between them is closed by an upright face in the soil colour. The code is `bake/side_pieces` (frame_land, frame_course), another session's files.

Fact and owner: the town's land, `bake/side_pieces/frame_land.py`

## Acceptance

- At 21959, 21965 and 21966 no upright brown face stands between the grass and the water.
- The shore runs on under the bridge without a square corner.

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

## Done, 2027-01-02

Cause found: a bank rises to the ground over 3 m, and where the stream swings near its room's edge the next room cut it off, so an upright face of up to 0.57 stood there. The bank now ends at the nearest floor (commit 5ce0c1e0e4). The square corners are the game's side and go with FIX.2542. Whole map: 15 of 617 spaces change, 7 to 54 dry bank points each, no water moved; asked the lead whether the 14 other towns may change. Test: test_frame_course, a bank reaches the floor beside it before its edge. Pictures at 21959 and 21966 are owed after the bake.
