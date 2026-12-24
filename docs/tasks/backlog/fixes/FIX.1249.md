---
id: "FIX.1249"
kind: "fix"
status: "done"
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
requests: ["0e605525d4a720dd79e71ae260b91305"]
visual_proof: {"landed": "e3e982dfa9ff 2026-12-19", "scope": "e81c97928003fcaad8e812e83184555e2d3d0cf3f1667e13747c4588f17d7132", "cameras": ["8548|6862.32:108.58:198.82:3.4:31.4"], "pictures": ["<keep>/finds/after-pictures/FIX.1249/619cbf2bfff431494f68600667dd3725e305d58bd2bb5eb6be4aa033c7e05756-2026-12-24-8548-player.png", "<keep>/finds/after-pictures/FIX.1249/77541fc8bab277a7b90c3752228df521ab3ed02a2d176ec50d2bd1272c4dea59-2026-12-24-8548-side-west.png", "<keep>/finds/after-pictures/FIX.1249/5503ba17214da4609664c3200498c45fe58e7513806b6fd280a402e67c9b171f-2026-12-24-8548-overview.png"], "condition": "Deathtrap exit west of On the Edge (8548) does not render as a floating dark monolith", "head": "8cbc59f499b7aeb78846c4bc0c247c001f502750", "reason": "yes: 8548-side-west and 8548-player show only the DEATH mark label on the west side with no dark framed slab/monolith; the floating slab from the request picture is gone (8548-overview shows no monolith either)"}
user_word: {"quote": "Close the tickets that passed verification.", "day": "2026-12-24", "source": "the user to the verification session, after its report of the tickets that passed the screenshot check", "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
closed: "2026-12-24"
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

## Verification 2026-12-24: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/FIX.1249/619cbf2bfff431494f68600667dd3725e305d58bd2bb5eb6be4aa033c7e05756-2026-12-24-8548-player.png
- <keep>/finds/after-pictures/FIX.1249/77541fc8bab277a7b90c3752228df521ab3ed02a2d176ec50d2bd1272c4dea59-2026-12-24-8548-side-west.png
- <keep>/finds/after-pictures/FIX.1249/5503ba17214da4609664c3200498c45fe58e7513806b6fd280a402e67c9b171f-2026-12-24-8548-overview.png

## Closed by the user, 2026-12-24

> Close the tickets that passed verification.

Source: the user to the verification session, after its report of the tickets that passed the screenshot check. Recorded by 98eadd96-ad25-5797-8023-ee0843e66119.
