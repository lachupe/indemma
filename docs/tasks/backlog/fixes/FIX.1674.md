---
id: "FIX.1674"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bug fix tickets"
verification: {"measurement": "holes whose opening lies outside their plate, before and after"}
topic_plan: "self"
fast_check: "test_way_stretched_rooms"
deep_check: "landing gate"
review: {"reviewer": "fresh reviewer 906/1674", "day": "2026-12-24", "sha": "19f70baf8051", "verdict": "land", "check": ["test_way_stretched_rooms.py"], "source": "storage/topics/bugfixing-1223/review-1674.md", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5"}
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bug fix tickets", "worker FIX.906"]
stage: "handed-over"
branch: "fix/1674-plate-in-the-rooms-frame-1224@19f70baf805199729f80b504673e95fb754758fa"
worktree: "mume3d-bf-1674"
stage_note: "On top of FIX.906, same bake (the one after tonight's). Written records cured: 3191 and 93651; 105508 113746 5926 stay outside through front_stairs.json (own ticket). Gate red only for test_door_fit (120214) and test_gate_lists (26 of 25), as at its base. Main is 143 commits ahead: merge main and gate again after tonight's bake, before landing."
assignment: {"session": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "name": "Bug fix tickets", "machine": "archalpha", "worktree": "mume3d-bf-1674", "branch": "fix/1674-plate-in-the-rooms-frame-1224@19f70baf805199729f80b504673e95fb754758fa", "started": "2026-12-24T20:15:46Z"}
---

# FIX.1674 — A hole's plate is searched as if every room were one cell: in a 1x2 room the opening lies 3 m outside its plate (3191 Old Forest)
## Goal and scope

Request: found by the review of FIX.906, 2026-12-24 (storage/topics/bugfixing-1223/review-906.md).
Outcome: the plate round a hole, and the place inside a way, are searched in the room's own frame, as FIX.906 does for the ways themselves.
Constraints: one converter, RoomFrame of bake/ways/way_records.py; lands with or after FIX.906, in one bake.

bake/ways/plate_fit.py:52,69 (walled_floor assumes one cell), inside_stand.py:54, room_clear.py:23 and way_encode's arriving search read a way's
spot with the unit frame. 3191 Old Forest (1x2): the hole's opening lies 3.14 m outside its plate after FIX.906, 2.56 m before.

## Acceptance

- In made-up 2x1, 1x2 and scaled rooms the opening lies inside its plate; 3191 too.
- Every way whose plate or arriving place changes is counted and named; no new fault in the bake's checks of ways.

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

## Independent review 2026-12-24 · 19f70baf8051 · fresh reviewer 906/1674

- reviewer: fresh reviewer 906/1674
- day: 2026-12-24
- sha: 19f70baf8051
- verdict: land
- check: test_way_stretched_rooms.py
- source: storage/topics/bugfixing-1223/review-1674.md
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5
