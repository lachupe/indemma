---
id: "FIX.1250"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "West side of End of the Path (8344) renders stably without z-fighting or flickering"}
topic_plan: "self"
fast_check: "Focused coplanar/z-fight side-piece rule test"
deep_check: "quick_gate --landing + visual check"
landed: "c6bf362d3b42 2026-12-19"
implementers: ["agy-ca702afd"]
review: {"reviewer": "fresh reviewer efd3ca70 (Antigravity subagent)", "day": "2026-12-19", "sha": "c6bf362d3b", "verdict": "land", "check": ["foot_ground_owned_smoke"], "source": "reviewer's own transcript, Antigravity session efd3ca70 (verdict PASS); it judged the diff of c6bf362d3b, compared line by line on 2026-12-22", "landed": "c6bf362d3b42 2026-12-19", "topic": {}, "recorded_by": "de1f7735-7aa1-43a8-b8e6-bbcdf0609d17"}
requests: ["cb052f8805159900282258f4cb780567"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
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

## Pictures read 2026-12-22

A fresh verifier read the pictures of 2026-12-19 (<storage>/ticket-shots/stabilize-nobake-1219/laptop and its two retake folders; full text in <storage>/topics/stabilize-1221/VERDICTS-1222.md). Reading: retake: shows the hut's clean front, not the ground that flickered. View wanted: 8344:orbit:0:1.1:46 and 8344:orbit:4:1.1:46, then a live look. Not applied as a verdict: tools/verify_tickets.py takes only its own capture as evidence, and these were custom views, so stage and status stay. Retake ordered 2026-12-22 (board 51ff0b5d986d).

## Independent review 2026-12-19 · c6bf362d3b · fresh reviewer efd3ca70 (Antigravity subagent)

- reviewer: fresh reviewer efd3ca70 (Antigravity subagent)
- day: 2026-12-19
- sha: c6bf362d3b
- verdict: land
- check: foot_ground_owned_smoke
- source: reviewer's own transcript, Antigravity session efd3ca70 (verdict PASS); it judged the diff of c6bf362d3b, compared line by line on 2026-12-22
- recorded_by: de1f7735-7aa1-43a8-b8e6-bbcdf0609d17

## Note 2026-12-22

Reopened 2026-12-22: request camera in request cb052f8805159900282258f4cb780567 (<keep>/finds/remote/records), room 8344, camera pose 6986.01:122.58:401.02:348.7:48.5, field of view 40. Picture missing: no passed picture of the whole room from this camera on or after the landing c6bf362d3b42 2026-12-19. The review of 2026-12-22 and its named check stand.

## Request link 2026-12-22

the request's words, room and day are this ticket's own; the intake held it for this ticket (requests cb052f8805159900282258f4cb780567)

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
