---
id: "FIX.1246"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "No trees stand inside Animal Pen (8343) or fenced enclosures"}
topic_plan: "self"
fast_check: "Focused foliage/tree clearance smoke test"
deep_check: "quick_gate --landing + visual check"
implementers: ["agy-ca702afd"]
landed: "b4e26aec7bac 2026-12-19"
stage: "shots"
branch: "fix/1246-trees-in-animal-pen-1219@6fd4e4c115acde7ef7f6a783beb1d543a7938d53"
stage_note: "Verifier \u00b7 visual \u00b7 No trees stand inside Animal Pen (8343) or fenced enclosures \u00b7 capture --queue"
requests: ["4e198dc3f702d9722f7f5a0d24384d49"]
---

# FIX.1246 — Trees stand inside Animal Pen (8343)
## Goal and scope

Request: the user, 2026-12-17 evening, in play on the user's install: 8343 Animal Pen: "Where do the trees come from here??" (request 4e198dc3f702d9722f7f5a0d24384d49, picture <keep>/finds/request-pictures/4e198dc3f702d9722f7f5a0d24384d49.webp: trees growing inside the animal pen).
Outcome: Trees and other growth stand in a room only when its words or its land ask for them. Root class: find why growth is placed in 8343 (land growth spilling in from neighbours, a growth class read from the area, or a pen read as open land) and fix the writer that decides growth for a room.
Depends on: FIX.798 (land and growth follow the room's words); FIX.1123 (automatic props from the room's sky, terrain and reading).
Constraints: ADR 0212.

Fact and owner: to look up (`tools/facts.py who growth`) when work starts.

## Acceptance

- 8343: no trees inside the pen unless its words name them.
- A rule test: a room whose words name no trees and whose land class has none draws no tree.

Capture rooms: 8343

## Validation

The rule test; picture of 8343 after the bake.

## Decisions and evidence

- Filed 2026-12-17 by the intake of the user's evening requests (<storage>/ticket-analysis-1216/intake-1217b.md). Duplicate check: task_index titles of the 247 open fixes and a body search of the rooms; the related tickets are under Depends on.

## Covers

| Request | Room | Words (verbatim) | Picture | What the picture shows |
|---|---|---|---|---|
| 4e198dc3f702d9722f7f5a0d24384d49 (2026-12-17 21:50, the user's install) | 8343 Animal Pen | "Where do the trees come from here??" | <keep>/finds/request-pictures/4e198dc3f702d9722f7f5a0d24384d49.webp | trees growing inside the animal pen |

## Handoff / resume

Updated: 2026-12-17 CET
Commit: none
Implemented: nothing
Validation: none
Next action: find the writer of the fact named above and confirm the cause on today's bake.
Blockers / unverified: the pictures only; nothing measured yet.

## Left open by the review 2026-12-22

The code is right by reading. Missing: the picture of 8343 from the camera stored in request 4e198dc3 (keep/finds records), showing no tree in the pen; no test yet for the second acceptance line as worded. (Orga reviewer subsession; <storage>/orga-audit-1221/review-30.md)

## Request link 2026-12-22

the request's words, room and day are this ticket's own; the intake held it for this ticket (requests 4e198dc3f702d9722f7f5a0d24384d49)
