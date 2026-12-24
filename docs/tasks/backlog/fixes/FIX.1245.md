---
id: "FIX.1245"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "No green sheet appears beside the stair at The Great Gates (17903)"}
topic_plan: "self"
fast_check: "Focused stair/land/green-sheet smoke test"
deep_check: "quick_gate --landing + visual check"
implementers: ["agy-ca702afd"]
landed: "8a0d7eb5ef5d 2026-12-19"
requests: ["f0a14e9202c065148853bf92ec2593f6"]
user_word: {"quote": "close", "day": "2026-12-24", "source": "the verification session: the user's answer to whether to close the 15 passes the tool refused", "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
closed: "2026-12-24"
---

# FIX.1245 — The green sheet next to the stair at The Great Gates (17903) is back
## Goal and scope

Request: the user, 2026-12-17 evening, in play on the user's install: 17903 The Great Gates: "The green shit next to the stair is back again" (request f0a14e9202c065148853bf92ec2593f6, picture <keep>/finds/request-pictures/f0a14e9202c065148853bf92ec2593f6.webp: a translucent green blob or sheet beside the white stone stair at the gates).
Outcome: Nothing green stands beside The Great Gates' stair. A regression: the user says it is "back again"; the earlier ticket was not found in the records (searched 17903, Great Gates, green near stairs). Find what the green piece is (a land sheet, a water sheet, a plant or a placeholder material), why it came back and the change that brought it, and fix at its writer with a rule test so it cannot return.
Depends on: FIX.315 (the Threshold stair, done); MAPEDIT.84 (the Great Gates' south face).
Constraints: ADR 0212; tests guard rules, not map state.

Fact and owner: to look up when the piece is known.

## Acceptance

- 17903: no green sheet or blob beside the stair.
- A rule test for the class found (not a pin of 17903).

Capture rooms: 17903

## Validation

The rule test; picture of 17903 after the bake.

## Decisions and evidence

- Filed 2026-12-17 by the intake of the user's evening requests (<storage>/ticket-analysis-1216/intake-1217b.md). Duplicate check: task_index titles of the 247 open fixes and a body search of the rooms; the related tickets are under Depends on.

## Covers

| Request | Room | Words (verbatim) | Picture | What the picture shows |
|---|---|---|---|---|
| f0a14e9202c065148853bf92ec2593f6 (2026-12-17 21:49, the user's install) | 17903 The Great Gates | "The green shit next to the stair is back again" | <keep>/finds/request-pictures/f0a14e9202c065148853bf92ec2593f6.webp | a translucent green blob or sheet beside the white stone stair at the gates |

## Handoff / resume

Updated: 2026-12-17 CET
Commit: none
Implemented: nothing
Validation: none
Next action: find the writer of the fact named above and confirm the cause on today's bake.
Blockers / unverified: the pictures only; nothing measured yet.

## Request link 2026-12-22

the request's words, room and day are this ticket's own; the intake held it for this ticket (requests f0a14e9202c065148853bf92ec2593f6)

## Closed by the user, 2026-12-24

> close

Source: the verification session: the user's answer to whether to close the 15 passes the tool refused. Recorded by 98eadd96-ad25-5797-8023-ee0843e66119.
