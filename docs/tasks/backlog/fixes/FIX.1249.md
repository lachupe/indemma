---
id: "FIX.1249"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Deathtrap exit west of On the Edge (8548) does not render as a floating dark monolith"}
topic_plan: "self"
fast_check: "Focused deathtrap exit presentation smoke test"
deep_check: "quick_gate --landing + visual check"
implementers: ["agy-ca702afd"]
landed: "e3e982dfa9ff 2026-12-19"
stage: "shots"
branch: "fix/1249-deathtrap-monolith-1219@2ba25bb87eb4a31d34f796234b3fc7a0db9bb05a"
stage_note: "Verifier \u00b7 visual \u00b7 Deathtrap exit west of On the Edge (8548) does not render as a floating dark monolith \u00b7 capture --queue"
requests: ["0e605525d4a720dd79e71ae260b91305"]
---

# FIX.1249 — A deathtrap exit is drawn as a floating dark monolith beside the room (8548 On the Edge, west)
## Goal and scope

Request: the user, 2026-12-17 evening, in play on the user's install: 8548 On the Edge: "What is this floating monolith west of me? Deathtrap mark? WHY?" (request 0e605525d4a720dd79e71ae260b91305, picture <keep>/finds/request-pictures/0e605525d4a720dd79e71ae260b91305.webp: a dark framed stone slab labelled DEATH standing to the west, floating).
Outcome: A deathtrap exit is not drawn as a floating slab or monolith: it is marked the way ADR 0081 says, at the room's side, standing on the ground or not at all. Find the piece (a way frame or door leaf for a deathtrap exit, or the mark's own model) and fix its writer.
Depends on: ADR 0081 (deathtrap hard override).
Constraints: ADR 0081; ADR 0212.

Fact and owner: to look up (`tools/facts.py who deathtrap`) when work starts.

## Acceptance

- 8548: no floating slab west.
- A rule test: no exit leading to a deathtrap draws a solid piece off the ground or across open land.

Capture rooms: 8548

## Validation

The rule test; picture of 8548 after the bake.

## Decisions and evidence

- Filed 2026-12-17 by the intake of the user's evening requests (<storage>/ticket-analysis-1216/intake-1217b.md). Duplicate check: task_index titles of the 247 open fixes and a body search of the rooms; the related tickets are under Depends on.

## Covers

| Request | Room | Words (verbatim) | Picture | What the picture shows |
|---|---|---|---|---|
| 0e605525d4a720dd79e71ae260b91305 (2026-12-17 21:59, the user's install) | 8548 On the Edge | "What is this floating monolith west of me? Deathtrap mark? WHY?" | <keep>/finds/request-pictures/0e605525d4a720dd79e71ae260b91305.webp | a dark framed stone slab labelled DEATH standing to the west, floating |

## Handoff / resume

Updated: 2026-12-17 CET
Commit: none
Implemented: nothing
Validation: none
Next action: find the writer of the fact named above and confirm the cause on today's bake.
Blockers / unverified: the pictures only; nothing measured yet.

## Left open by the review 2026-12-22

The code is right by reading and today's bake has 8548 down as arrow-only with no opening. Missing: the picture of 8548 from the camera stored in request 0e605525. (Orga reviewer subsession; <storage>/orga-audit-1221/review-30.md)

## Request link 2026-12-22

the request's words, room and day are this ticket's own; the intake held it for this ticket (requests 0e605525d4a720dd79e71ae260b91305)
