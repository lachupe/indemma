---
id: "FIX.2166"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "A death trap exit asks before a left click walks it"}
topic_plan: "self"
fast_check: "room_rows_smoke, room_card_smoke"
deep_check: "landing gate"
implementers: ["45f2d195-5477-5db1-b3c6-75aed81989e2", "Room card"]
landed: "0bfb582c071f 2026-12-28"
landed_work: "e49bab88fb02"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.2166 — One click on an exit marked as a death trap walks straight in
## Goal and scope

Request: Found while reviewing the modern room view (Codex review, <storage>/room-card-modern-1226/CODEX-REVIEW.md); the user, 2026-12-28: "start with the fixes, changes and build the thing." Told to the user on 2026-12-27: "One left click on that exit sends the move, and I saw no guard in the click code."
Outcome: a left click on a room card exit marked `deathtrap` asks first; a second click within 3 s goes.
Constraints: only an exit the card itself marks asks, so Discovery mode gives nothing away. Keys and typed moves are unchanged.

Fact and owner: InfoBar.confirm_way().

## Acceptance

- The first click sends nothing and says "Down is a death trap. Click again to go."; the second within 3 s sends the move.
- A later second click asks again; a plain exit goes at once.

## Validation

room_rows_smoke (card).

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

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
