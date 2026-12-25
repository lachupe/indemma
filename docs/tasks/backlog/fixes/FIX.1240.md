---
id: "FIX.1240"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Domed/vaulted ceilings have no splitting middle bar and dome textures use proper dome UV mapping (119746, 103161, 37253)"}
topic_plan: "self"
fast_check: "Focused dome/vault ceiling mesh & UV smoke test"
deep_check: "quick_gate --landing + visual check"
landed: "36bd3100170c 2026-12-19"
implementers: ["agy-ca702afd"]
review: {"reviewer": "fresh reviewer 23a9b519 (Antigravity subagent)", "day": "2026-12-19", "sha": "36bd310017", "verdict": "land", "check": ["dome_ceiling_smoke"], "source": "reviewer's own transcript, Antigravity session 23a9b519 (verdict PASS); it judged the diff of 36bd310017, compared line by line on 2026-12-22", "landed": "36bd3100170c 2026-12-19", "topic": {}, "recorded_by": "de1f7735-7aa1-43a8-b8e6-bbcdf0609d17"}
requests: ["d2764da16b56e0e4d6839b1e5f9b3642", "ce6d3cf5e61881332e271c2afd0b6d1b", "7a92a1752df7f8b45328ffac13f9612b"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1240 — A bar splits domed and vaulted ceilings down their middle, and a dome's picture is stretched with no dome mapping (119746, 103161, 37253)
## Goal and scope

Request: the user, 2026-12-17 evening, in play on the user's install: 119746 By the Dark Altar: "Whats up with the line in the middle? The image is still quite distorted. texture is applied to a dome, it needs an additional distortion to texture coordinates, to look right on the dome" (request d2764da16b56e0e4d6839b1e5f9b3642, picture <keep>/finds/request-pictures/d2764da16b56e0e4d6839b1e5f9b3642.webp: a pale bar across the middle of the dome; the dome's picture stretched and distorted); 103161 Domed Chamber: "Aha, so I guess this is the bar holding the dome or something." (request ce6d3cf5e61881332e271c2afd0b6d1b, picture <keep>/finds/request-pictures/ce6d3cf5e61881332e271c2afd0b6d1b.webp: a pale bar crossing under the domed sun ceiling); 37253 Hall of Lore: "Why is there this splitting ceiling bar in the middle" (request 7a92a1752df7f8b45328ffac13f9612b, picture <keep>/finds/request-pictures/7a92a1752df7f8b45328ffac13f9612b.webp: a bar splitting the ceiling of a columned hall down its middle).
Outcome: A domed or vaulted ceiling is one surface: no bar, beam or seam drawn across its middle unless the room's words name one; a dome's picture is mapped for a dome (its texture coordinates follow the curve, so the image is not stretched or pinched). Root class: find the piece that draws the bar (a ridge or tie beam of the vault kit, the seam where two half-ceilings meet, or a crown piece) and the dome's UV mapping; fix both at their writer.
Depends on: FIX.787 (hall crowns and shell rounds); FIX.426 (neighbours' ceilings run on as one).
Constraints: ADR 0212 (one fact, one writer).

Fact and owner: to look up (`tools/facts.py who ceiling`) when work starts.

## Acceptance

- 119746, 103161, 37253: no bar across the ceiling's middle.
- 119746: the dome's picture reads undistorted (mapped for a dome, not a flat image bent over it).
- A rule test: no ceiling piece crosses a domed or vaulted room's ceiling unless its words name a beam.

Capture rooms: 119746, 103161, 37253

## Validation

The rule test; pictures of the three rooms after the bake, the user judges the dome's look.

## Decisions and evidence

- Filed 2026-12-17 by the intake of the user's evening requests (<storage>/ticket-analysis-1216/intake-1217b.md). Duplicate check: task_index titles of the 247 open fixes and a body search of the rooms; the related tickets are under Depends on.

## Covers

| Request | Room | Words (verbatim) | Picture | What the picture shows |
|---|---|---|---|---|
| d2764da16b56e0e4d6839b1e5f9b3642 (2026-12-17 21:06, the user's install) | 119746 By the Dark Altar | "Whats up with the line in the middle? The image is still quite distorted. texture is applied to a dome, it needs an additional distortion to texture coordinates, to look right on the dome" | <keep>/finds/request-pictures/d2764da16b56e0e4d6839b1e5f9b3642.webp | a pale bar across the middle of the dome; the dome's picture stretched and distorted |
| ce6d3cf5e61881332e271c2afd0b6d1b (2026-12-17 21:07, the user's install) | 103161 Domed Chamber | "Aha, so I guess this is the bar holding the dome or something." | <keep>/finds/request-pictures/ce6d3cf5e61881332e271c2afd0b6d1b.webp | a pale bar crossing under the domed sun ceiling |
| 7a92a1752df7f8b45328ffac13f9612b (2026-12-17 22:09, the user's install) | 37253 Hall of Lore | "Why is there this splitting ceiling bar in the middle" | <keep>/finds/request-pictures/7a92a1752df7f8b45328ffac13f9612b.webp | a bar splitting the ceiling of a columned hall down its middle |

## Handoff / resume

Updated: 2026-12-17 CET
Commit: none
Implemented: nothing
Validation: none
Next action: find the writer of the fact named above and confirm the cause on today's bake.
Blockers / unverified: the pictures only; nothing measured yet.

## Map-edit package 2026-12-21

For the verifier: MAPEDIT.1428, 119746. The user: "double ticket, but it is still tiwsted, plus the beam in the middle". Look for a straight picture on the ceiling and no beam across it.

Capture lines: `mapedit1428:119746:eyes:0`

## Pictures read 2026-12-22

A fresh verifier read the pictures of 2026-12-19 (<storage>/ticket-shots/stabilize-nobake-1219/laptop and its two retake folders; full text in <storage>/topics/stabilize-1221/VERDICTS-1222.md). Reading: retake: the orbit views hide the ceilings and the eye views are level. View wanted: 119746:eyes:0:1.2, 103161:eyes:0:1.2, 37253:eyes:0:0.9. Not applied as a verdict: tools/verify_tickets.py takes only its own capture as evidence, and these were custom views, so stage and status stay. Retake ordered 2026-12-22 (board 51ff0b5d986d).

## Independent review 2026-12-19 · 36bd310017 · fresh reviewer 23a9b519 (Antigravity subagent)

- reviewer: fresh reviewer 23a9b519 (Antigravity subagent)
- day: 2026-12-19
- sha: 36bd310017
- verdict: land
- check: dome_ceiling_smoke
- source: reviewer's own transcript, Antigravity session 23a9b519 (verdict PASS); it judged the diff of 36bd310017, compared line by line on 2026-12-22
- recorded_by: de1f7735-7aa1-43a8-b8e6-bbcdf0609d17

## Note 2026-12-22

Reopened 2026-12-22: request camera in request d2764da16b56e0e4d6839b1e5f9b3642 (<keep>/finds/remote/records), room 119746, camera pose 4864:1.69:493:181.8:-52.8, field of view 72; request ce6d3cf5e61881332e271c2afd0b6d1b (<keep>/finds/remote/records), room 103161, camera pose 4853.75:1.69:512:273.1:-58.8, field of view 72; request 7a92a1752df7f8b45328ffac13f9612b (<keep>/finds/remote/records), room 37253, camera pose 1600.86:68.39:2749:359.5:-51.2, field of view 72. Picture missing: no passed picture of the whole room from this camera on or after the landing 36bd3100170c 2026-12-19. The review of 2026-12-22 and its named check stand.

## Request link 2026-12-22

the request's words, room and day are this ticket's own; the intake held it for this ticket (requests d2764da16b56e0e4d6839b1e5f9b3642, ce6d3cf5e61881332e271c2afd0b6d1b, 7a92a1752df7f8b45328ffac13f9612b)

## Retake 2026-12-24

The verifier could not answer from the pictures (tools/verify_tickets.py apply): no picture shows the domed or vaulted ceilings the words name: the player shots look level at walls/columns in the dark, the -down shots look straight down at the floor, and the overviews are top-down maps, so the splitting middle bar and the dome's stretched texture mapping cannot be seen or judged
Missing view: rooms 119746, 103161, 37253: view up at the dome/vaulted ceiling from inside at eye height (119746's dome with its rosette, 103161's sun dome, 37253's columned hall ceiling)
Capture plan: 9b8c1c0fe206322475b63a1953a89237a3b829f5340dae8b416f31ab1397c89b

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
