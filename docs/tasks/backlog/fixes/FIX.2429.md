---
id: "FIX.2429"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
requests: ["0d7655fee54af4bd581907386e127c7d"]
verification: {"scenario": "Moving camera at 103154 east and 8050 down shows no flicker"}
topic_plan: "self"
fast_check: "a check of the rule that fails before the fix"
deep_check: "landing gate and a picture from the stored camera"
track: "Bugfixing"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing", "mume-bc"]
landed: "aeb1a20a1e0c 2026-12-31"
landed_work: "b5a4bc435ed5"
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-31", "sha": "ea87550717", "verdict": "land", "check": ["coplanar_ways_smoke"], "source": "<storage>/topics/bugfixing-1230/review-337.md", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780", "landed": "aeb1a20a1e0c 2026-12-31"}
stage: "shots"
stage_note: "landed 2026-12-31; next: python3 tools/verify_tickets.py capture --queue, a verifier's verdicts, apply \u00b7 Missing to close: camera unclear: the text of FIX.2429 names request c9f0a7a17838f9310feb7894e5b1f93d; say whose request it is with task_index.py set FIX.2429 --request=ID, or --drop-request=ID --note=WHY where it is only quoted; the picture check (the request stores a camera) \u00b7 planned: scenario \u00b7 Moving camera at 103154 east and 8050 down shows no flicker"
---

# FIX.2429 — Entrances and stair-hole frames flicker where two surfaces lie on each other (103154 east, 8050 down)
## Goal and scope

Request: the user, 2026-12-30, by #createticket, client 0.6.0. The words verbatim:

> the entrance  where the colours differ, flickers

Room 103154 (Forest by the Temple Wall), request 0d7655fee54af4bd581907386e127c7d, picture `<keep>/finds/request-pictures/0d7655fee54af4bd581907386e127c7d.webp`, camera `{"fov_degrees": 40, "heading_degrees": 62.8, "looking_down_degrees": 44.1, "position": [4767.44, 17.8, 629.25]}`.

> the exit down frame is also flickering

Room 8050 (Stairway), request c9f0a7a17838f9310feb7894e5b1f93d, picture `<keep>/finds/request-pictures/c9f0a7a17838f9310feb7894e5b1f93d.webp`, camera `{"fov_degrees": 40, "heading_degrees": 181.3, "looking_down_degrees": 57.3, "position": [5824.31, 17.95, -132.17]}`.

Outcome: as under Acceptance, cured at the cause for every place of the kind.
Constraints: a change of bake code or hand layers waits for the next planned bake; say so in the ticket (docs/contracts/bake-rules.md).

## Acceptance

- No flicker at 103154's opening east and at 8050's frame down while the camera moves.
- A check over all openings and hole frames counts pairs of surfaces in one plane; none left of this kind.

## Validation

A check of the rule that fails on the state of 2026-12-30 where one can be written, then a picture from the stored camera.

## Decisions and evidence

Read from the picture and the data at filing, not run in the game:

- 103154 east: inside the ruined wall's opening, the floor strip and the left jamb are speckled yellow-brown and black, the look of two surfaces in one plane.
- 8050 down: the raised frame round the stair hole. The still picture shows no speckle; the user says "also flickering", right after the first report.
- Both may have one cause or two: find it per place, and split the ticket if they differ. FIX.1964 (a flickering door, landed 2026-12-30) and commit 838cbc568f (frames of planned houses no longer flicker) are later than client 0.6.0; check on today's main first.

## Handoff / resume

Implemented: nothing yet
Next action: Bugfixing

## Note 2026-12-31

Split 2026-12-31: the 103154 opening is another cause (door leaf model faces in one plane), now FIX.2451. This ticket is the frame down at 8050 and every place like it.

## Independent review 2026-12-31 · ea87550717 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: ea87550717
- verdict: land
- check: coplanar_ways_smoke
- source: <storage>/topics/bugfixing-1230/review-337.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780
