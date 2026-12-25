---
id: "FIX.1539"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
requests: ["68390e639d1fb94caf5f4d9c131aed4c"]
landed: "18b3b6e49189 2026-12-23"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1539 — Tranquil Grassy Park: the north door and the size of the house are still broken (117087)
## Goal and scope

Request: the user in play, 2026-12-22: "This door north, size of the house both still broken"
Outcome: the house north of 117087 has a believable size and its door sits in its front wall.
Depends on: not analysed yet
Constraints: not analysed yet

Fact and owner: not analysed yet

## Acceptance

- the house north of 117087 has a believable size and its door sits in its front wall.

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

## Request

The user in play, 2026-12-22, version 0.3.0, at Tranquil Grassy Park (117087), verbatim: "This door north, size of the house both still broken"

| Request | Room | Words | Picture |
| --- | --- | --- | --- |
| 68390e639d1fb94caf5f4d9c131aed4c | 117087 | This door north, size of the house both still broken | <keep>/finds/request-pictures/68390e639d1fb94caf5f4d9c131aed4c.webp |

Capture rooms: 117087

Done when: the house north of 117087 has a believable size and its door sits in its front wall.

## Size of the home, decided 2026-12-22

The user, asked whether the home becomes a hill one room wide: "May we, if needed, put a smaller house on a 1 room hill? I dont know the situation too much. Up to you". Decided by Claude, the user left it open: a grassy hill house one room wide, as 117696 and 117697. The full hill fits, so no smaller house. For this home only it replaces the user's words of 2026-10-07 ("some very small very cozy model"), which answered a mound of grey rock; the cap on hobbit houses elsewhere stays. Built on `feat/park-hill-1539-1222`; not baked, not seen in the game.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
