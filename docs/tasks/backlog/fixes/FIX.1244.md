---
id: "FIX.1244"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Curtains hang flush on their wall/doorway face in 5616 instead of floating in room air"}
topic_plan: "self"
fast_check: "Focused curtain/wall-face seating smoke test"
deep_check: "quick_gate --landing + visual check"
landed: "96a7a92e5fc3 2026-12-19"
implementers: ["agy-ca702afd"]
review: {"reviewer": "fresh reviewer 51c4855c (Antigravity subagent)", "day": "2026-12-19", "sha": "96a7a92e5f", "verdict": "land", "check": ["curtain_wall_seat_smoke"], "source": "reviewer's own transcript, Antigravity session 51c4855c (verdict PASS); it judged the diff of 96a7a92e5f, compared line by line on 2026-12-22", "landed": "96a7a92e5fc3 2026-12-19", "topic": {}, "recorded_by": "de1f7735-7aa1-43a8-b8e6-bbcdf0609d17"}
requests: ["a9f18ae6f6a125cce9866e965a6e3684"]
stage: "shots"
stage_note: "waits for the picture from its request's camera, table picture-orders-1222.md"
---

# FIX.1244 — Curtains hang in thin air inside the room, not on its wall (5616 The Hidden Passage)
## Goal and scope

Request: the user, 2026-12-17 evening, in play on the user's install: 5616 The Hidden Passage: "The curtains stand way too much out in the room. They should be hanging on the wall. Right now they hang in the thin air" (request a9f18ae6f6a125cce9866e965a6e3684, picture <keep>/finds/request-pictures/a9f18ae6f6a125cce9866e965a6e3684.webp: curtains standing free in the middle of the room, away from the wall).
Outcome: Curtains (a curtain door or a wall hanging) hang on the wall or in the doorway they close, flush with the wall's face, never in the room's air. Root class: the curtain's seat is not taken from its wall's face (the side line of the drawn wall); find the writer and take it from there.
Depends on: FIX.1199 (a hidden door's cover cut from its face's wall: at 5617 the curtain is the door); MAPEDIT.1429.
Constraints: ADR 0212; ADR 0402 (a facade is a finish of the wall that owns its stretch).

Fact and owner: to look up (`tools/facts.py who curtain`) when work starts.

## Acceptance

- 5616: the curtains hang on the wall.
- A rule test: a curtain's back lies on its wall's face within a small tolerance.

Capture rooms: 5616

## Validation

The rule test; picture of 5616 after the bake.

## Decisions and evidence

- Filed 2026-12-17 by the intake of the user's evening requests (<storage>/ticket-analysis-1216/intake-1217b.md). Duplicate check: task_index titles of the 247 open fixes and a body search of the rooms; the related tickets are under Depends on.

## Covers

| Request | Room | Words (verbatim) | Picture | What the picture shows |
|---|---|---|---|---|
| a9f18ae6f6a125cce9866e965a6e3684 (2026-12-17 21:05, the user's install) | 5616 The Hidden Passage | "The curtains stand way too much out in the room. They should be hanging on the wall. Right now they hang in the thin air" | <keep>/finds/request-pictures/a9f18ae6f6a125cce9866e965a6e3684.webp | curtains standing free in the middle of the room, away from the wall |

## Handoff / resume

Updated: 2026-12-17 CET
Commit: none
Implemented: nothing
Validation: none
Next action: find the writer of the fact named above and confirm the cause on today's bake.
Blockers / unverified: the pictures only; nothing measured yet.

## Pictures read 2026-12-22

A fresh verifier read the pictures of 2026-12-19 (<storage>/ticket-shots/stabilize-nobake-1219/laptop and its two retake folders; full text in <storage>/topics/stabilize-1221/VERDICTS-1222.md). Reading: retake: seen straight on, the gap between curtain and wall cannot be read. View wanted: 5616:orbit:20:0.9:24. Not applied as a verdict: tools/verify_tickets.py takes only its own capture as evidence, and these were custom views, so stage and status stay. Retake ordered 2026-12-22 (board 51ff0b5d986d).

## Independent review 2026-12-19 · 96a7a92e5f · fresh reviewer 51c4855c (Antigravity subagent)

- reviewer: fresh reviewer 51c4855c (Antigravity subagent)
- day: 2026-12-19
- sha: 96a7a92e5f
- verdict: land
- check: curtain_wall_seat_smoke
- source: reviewer's own transcript, Antigravity session 51c4855c (verdict PASS); it judged the diff of 96a7a92e5f, compared line by line on 2026-12-22
- recorded_by: de1f7735-7aa1-43a8-b8e6-bbcdf0609d17

## Note 2026-12-22

Reopened 2026-12-22: request camera in request a9f18ae6f6a125cce9866e965a6e3684 (<keep>/finds/remote/records), room 5616, camera pose 4852.68:30.61:497.74:336.6:57.1, field of view 40. Picture missing: no passed picture of the whole room from this camera on or after the landing 96a7a92e5fc3 2026-12-19. The review of 2026-12-22 and its named check stand.

## Request link 2026-12-22

the request's words, room and day are this ticket's own; the intake held it for this ticket (requests a9f18ae6f6a125cce9866e965a6e3684)
