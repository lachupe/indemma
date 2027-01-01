---
id: "FIX.2479"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
requests: ["bc77e3eed7b6d69d4ad75d8696d9f951"]
verification: {"scenario": "On 17856 and 11586 the player walks to the parapet on every side and never past it"}
topic_plan: "self"
fast_check: "room_steps_smoke"
deep_check: "landing gate"
implementers: ["2e348d3e-1bd7-53f9-a43e-a98404ee970d", "Pull"]
landed: "e8c21bfe23c6 2027-01-01"
review: {"reviewer": "cove reviewer (fresh)", "model": "opus", "day": "2026-12-31", "sha": "93308c05d483", "verdict": "land", "check": ["room_steps_smoke"], "remaining": "run room_steps_smoke; walk 17856 and the corners of 11586 in the game", "source": "<storage>/topics/town-reports-1231/REVIEW-tower.md", "topic": {}, "recorded_by": "2e348d3e-1bd7-53f9-a43e-a98404ee970d", "landed": "e8c21bfe23c6 2027-01-01"}
stage: "shots"
stage_note: "landed 2027-01-01; next: python3 tools/verify_tickets.py capture --queue, a verifier's verdicts, apply \u00b7 Missing to close: the rest of the work: run room_steps_smoke; walk 17856 and the corners of 11586 in the game; the picture check (the request stores a camera) \u00b7 planned: scenario \u00b7 On 17856 and 11586 the player walks to the parapet on every side and never past it"
---

# FIX.2479 — Tower at the Gate 17856: walking stops short of the parapet, at a radius round the middle
## Goal and scope

Request: "cannot shift+W past this border, seems to be a radius. Allow to go to the edge of the room" (17856, the user in the game, 2026-12-31)
Outcome: an open floor on a building (tower top, balcony) is walked to its parapet instead of a circle round the middle; runtime only, no bake (e8c21bfe23)
Depends on: none
Constraints: the player never passes the parapet; rooms with other floors walk as before


## Acceptance

- On the tower top 17856 the player walks to the parapet on every side.
- On the tower 11586 the player walks into the corners.
- The player never passes or stands on the parapet.

## Validation

room_steps_smoke in the landing gate; after the landing a look at the rooms above.

## Decisions and evidence

Independent review below; storage/topics/town-reports-1231/REVIEW-tower.md.

## Handoff / resume

Updated: 2027-01-01
Commit: 6c8b0bbb1eb8a2d41d0a3f6e5e0f2dda27f960fe (integration/mapedit-nonbake-0101)
Implemented: the walk limit of open floors on buildings is their parapet (e8c21bfe23)
Validation: landing gate passed on 6c8b0bbb1e, 26 of 26 smokes; logs storage/tmp/nonbake-0101/gate6/tests
Next action: after the landing look at the rooms in the game, then close
Blockers / unverified: the look at the landed build

## Request, the user in the game, 2026-12-31

17856: "cannot shift+W past this border, seems to be a radius. Allow to go to the edge of the room". Pictures: keep/finds/request-pictures/REQUEST_ID.webp for each request id above; camera and room context in keep/finds/remote/records.

## Independent review 2026-12-31 · 93308c05d483 · cove reviewer (fresh)

- reviewer: cove reviewer (fresh)
- model: opus
- day: 2026-12-31
- sha: 93308c05d483
- verdict: land
- check: room_steps_smoke
- remaining: run room_steps_smoke; walk 17856 and the corners of 11586 in the game
- source: <storage>/topics/town-reports-1231/REVIEW-tower.md
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d
