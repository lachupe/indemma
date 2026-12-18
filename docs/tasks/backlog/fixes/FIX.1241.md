---
id: "FIX.1241"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.1241 — Never a single archway: a lone archway frame stands free in a room, on no wall (5621 Dark Hallway; the user's hard rule)
## Goal and scope

Request: the user, 2026-12-17 evening, in play on the user's install: 5621 Dark Hallway: "I am astonished how lively this stupid archways are. Just put a rule, hard rule. Never put a single archway anywhere. Never" (request 0093f4e6a524eeb6219f54fd97c0b2bd, picture <keep>/finds/request-pictures/0093f4e6a524eeb6219f54fd97c0b2bd.webp: a lone archway frame standing free in the vaulted hall, attached to no wall).
Outcome: ADR 0427 (the user, 2026-12-17): never a single archway anywhere. An arch or doorway frame piece is drawn only inside a wall standing on both its sides; where none stands, no arch piece is placed. Root class: find every writer that places an arch piece (way frames, doorway pieces of the kits, entrance pieces) and make the wall on both sides a condition of the one placer; a census over the drawn world forbids any lone arch.
Depends on: FIX.896 (a lone stone arch at Bree 117667 north: one case); FIX.1195 (a doorway's arch centred on one wall); FIX.1221 (a doorway piece several kits lay).
Constraints: ADR 0427 (decided here), revising ADR 0038 in part; ADR 0083 (caves: no arch objects).

Fact and owner: to look up (`tools/facts.py who arch`) when work starts; a row "way.arch" if none.

## Acceptance

- 5621: no free-standing archway in the hall.
- A census test over the release world: 0 arch or doorway frame pieces without wall on both sides (ratchet to 0).

## Validation

The census test; picture of 5621 after the bake.

## Decisions and evidence

- Filed 2026-12-17 by the intake of the user's evening requests (<storage>/ticket-analysis-1216/intake-1217b.md). Duplicate check: task_index titles of the 247 open fixes and a body search of the rooms; the related tickets are under Depends on.

## Covers

| Request | Room | Words (verbatim) | Picture | What the picture shows |
|---|---|---|---|---|
| 0093f4e6a524eeb6219f54fd97c0b2bd (2026-12-17 21:07, the user's install) | 5621 Dark Hallway | "I am astonished how lively this stupid archways are. Just put a rule, hard rule. Never put a single archway anywhere. Never" | <keep>/finds/request-pictures/0093f4e6a524eeb6219f54fd97c0b2bd.webp | a lone archway frame standing free in the vaulted hall, attached to no wall |

## Handoff / resume

Updated: 2026-12-17 CET
Commit: none
Implemented: nothing
Validation: none
Next action: find the writer of the fact named above and confirm the cause on today's bake.
Blockers / unverified: the pictures only; nothing measured yet.

## Reconciled 2026-12-18 (Stabilize)

Waiting (stage package). fix/1241-no-single-arch-1217 @ adae4caec0f76259c8373d973e739f87427df60d, not on origin/main,
handed over 2026-12-18 01:07 for the 13:00 bake window (needs bake props, 3 .. 8t). Review: <storage>/ticket-analysis-1216/review-1241.md,
re-review LAND on condition the follow-ups are filed (FIX.1255, FIX.1256, on this branch) and the bake follows. After the bake:
LONE_MOST 90 -> 0 and pictures of 5621 and 5622 south.
