---
id: "FIX.2165"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Room card"
verification: {"scenario": "The room card's sentence follows the fight field"}
topic_plan: "self"
fast_check: "room_rows_smoke, room_card_smoke"
deep_check: "landing gate"
implementers: ["45f2d195-5477-5db1-b3c6-75aed81989e2", "Room card"]
stage: "handed-over"
branch: "feat/room-rows-1228"
worktree: "mume3d-roomcard"
stage_note: "PLEASE LAND e49bab88fb021883e93de875c0186fe5e9a58371; reviewed 2026-12-28 (LAND at 6131372fb2, small follow-ups after)"
assignment: {"session": "45f2d195-5477-5db1-b3c6-75aed81989e2", "name": "Room card", "machine": "archalpha", "worktree": "mume3d-roomcard", "branch": "feat/room-rows-1228", "started": "2026-12-28T10:49:56Z"}
---

# FIX.2165 — The room card says fighting YOU after the fight ended, or misses one that began
## Goal and scope

Request: Found while reviewing the modern room view (Codex review, <storage>/room-card-modern-1226/CODEX-REVIEW.md); the user, 2026-12-28: "start with the fixes, changes and build the thing."
Outcome: the room card's sentence for a figure agrees with whom it fights now. `Room.Chars.Update` can change `fighting` without
a new `desc`: 5 of the 26 updates with `fighting` in the recorded sessions had none. Classic and modern view alike.
Constraints: MUME's words stay otherwise as they are (HUD v1 section 4).

Fact and owner: RoomRows.live_sentence(), read by InfoBar.person_sentence().

## Acceptance

- `fighting: null` after "A big orc is here, fighting YOU." shows "A big orc is here."
- `fighting: "you"` after "A big orc is standing here (glowing)." shows "A big orc is standing here, fighting YOU (glowing)."
- "A dog is here, fighting for scraps." is no fight and stays. A sentence without a `fighting` field stays.

## Validation

room_rows_smoke (sentences), room_card_smoke.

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
