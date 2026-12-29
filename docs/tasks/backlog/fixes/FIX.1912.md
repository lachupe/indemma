---
id: "FIX.1912"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
user_word: {"quote": "If the ticket is old, before the cave reshaping or during it - close.", "day": "2026-12-29", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.1912 — Cave walls, floor and rim lean up to 0.24 units into built rooms at the cave's height
## Goal and scope

Request: none from the user; found by the independent review of FIX.1892 (2026-12-26, 9ed1ac80c1).
What happens: wall, floor and rim faces of the cave shell lean into built rooms that stand at the cave's height. 17 rooms found, mostly up to 0.24 units; the same before FIX.1892. Rooms that no cave passes over or under were not all counted.
Outcome: no shell face stands inside a built room, cured where the wall is made, for the whole map.
Depends on: FIX.1892 (`shut_by()`, `passed_reach()`).
Fact and owner: `cave.built_footprint` (bake/cave_shell/field.py).

## Acceptance

- Every built room beside a cave is counted over the whole map: how many hold a shell face, and how deep.
- No shell face stands inside a built room at the cave's height, or the lean that stays is hidden by the room's own wall and that is shown.

## Validation

Named checks: a map test in tests/test_cave_shell_shipped.py, red before and green after. Pictures of the deepest three after a 7k bake.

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

## Closed as old 2026-12-29

Closed by the user's rule for faults reported before or during the cave reshaping (up to 26 Dec), not because a cure was proven. Not done: 17 rooms, up to 0.24 units.. A fault seen again becomes a new ticket.

## Closed by the user, 2026-12-29

> If the ticket is old, before the cave reshaping or during it - close.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
