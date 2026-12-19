---
id: "FIX.1250"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "West side of End of the Path (8344) renders stably without z-fighting or flickering"}
topic_plan: "self"
fast_check: "Focused coplanar/z-fight side-piece rule test"
deep_check: "quick_gate --landing + visual check"
implementers: ["agy-ca702afd"]
landed: "c6bf362d3b42 2026-12-19"
stage: "shots"
branch: "fix/1250-end-of-path-flicker-1219@c6bf362d3b4209926fc3463653111e3e00600472"
stage_note: "Verifier \u00b7 visual \u00b7 West side of End of the Path (8344) renders stably without z-fighting or flickering \u00b7 capture --queue"
---

# FIX.1250 — End of the Path (8344): the west side flickers
## Goal and scope

Request: the user, 2026-12-17 evening, in play on the user's install: 8344 End of the Path: "West flickers" (request cb052f8805159900282258f4cb780567, picture <keep>/finds/request-pictures/cb052f8805159900282258f4cb780567.webp: a still top view of mixed land and rock; the flicker cannot be seen in a still).
Outcome: Nothing flickers on the west side of 8344. Likely two surfaces at the same height (land and a rock or room floor) fighting; find which pieces and why they coincide, and fix the writer of one of them so no two surfaces share a plane.
Depends on: none known.
Constraints: ADR 0212.

Fact and owner: to look up when the pieces are known.

## Acceptance

- 8344: no flicker to the west, seen live while turning the camera.
- A rule test for the class found (coplanar surfaces of different pieces).

Capture rooms: 8344

## Validation

The rule test; a short live check or a pair of frames at 8344 after the bake.

## Decisions and evidence

- Filed 2026-12-17 by the intake of the user's evening requests (<storage>/ticket-analysis-1216/intake-1217b.md). Duplicate check: task_index titles of the 247 open fixes and a body search of the rooms; the related tickets are under Depends on.

## Covers

| Request | Room | Words (verbatim) | Picture | What the picture shows |
|---|---|---|---|---|
| cb052f8805159900282258f4cb780567 (2026-12-17 22:00, the user's install) | 8344 End of the Path | "West flickers" | <keep>/finds/request-pictures/cb052f8805159900282258f4cb780567.webp | a still top view of mixed land and rock; the flicker cannot be seen in a still |

## Handoff / resume

Updated: 2026-12-17 CET
Commit: none
Implemented: nothing
Validation: none
Next action: find the writer of the fact named above and confirm the cause on today's bake.
Blockers / unverified: the pictures only; nothing measured yet.
