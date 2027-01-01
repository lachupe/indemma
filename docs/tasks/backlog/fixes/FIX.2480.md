---
id: "FIX.2480"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
requests: ["e53702553b8244253a13d4f31ac1dbec"]
verification: {"scenario": "On 17856 the floor round the hatch keeps still while the camera moves"}
topic_plan: "self"
fast_check: "lane_bend_smoke"
deep_check: "landing gate"
implementers: ["2e348d3e-1bd7-53f9-a43e-a98404ee970d", "Pull"]
landed: "80dae7b0c2eb 2027-01-01"
review: {"reviewer": "tower reviewer (fresh)", "model": "opus", "day": "2026-12-31", "sha": "93308c05d483", "verdict": "land", "check": ["lane_bend_smoke"], "remaining": "run lane_bend_smoke; look at the hatch of 17856 while moving", "source": "<storage>/topics/town-reports-1231/REVIEW-tower.md", "topic": {}, "recorded_by": "2e348d3e-1bd7-53f9-a43e-a98404ee970d", "landed": "80dae7b0c2eb 2027-01-01"}
stage: "shots"
stage_note: "landed 2027-01-01; next: python3 tools/verify_tickets.py capture --queue, a verifier's verdicts, apply \u00b7 Missing to close: the rest of the work: run lane_bend_smoke; look at the hatch of 17856 while moving; the picture check (the request stores a camera) \u00b7 planned: scenario \u00b7 On 17856 the floor round the hatch keeps still while the camera moves"
---

# FIX.2480 — Tower at the Gate 17856: the floor round the hatch flickers
## Goal and scope

Request: "flickers real bad" (17856, the user in the game, 2026-12-31)
Outcome: no street paving is laid on a tower top, a balcony or a tree floor, where it lay in the same plane as the floor; runtime only, no bake (80dae7b0c2)
Depends on: none
Constraints: streets and courtyards on the ground stay paved


## Acceptance

- On the tower top 17856 the floor round the hatch keeps still while the camera moves.
- The balcony 113516 shows its boards.
- The courtyard 104123 is still paved.

## Validation

lane_bend_smoke in the landing gate; after the landing a look at the rooms above.

## Decisions and evidence

Independent review below; storage/topics/town-reports-1231/REVIEW-tower.md.

## Handoff / resume

Updated: 2027-01-01
Commit: 6c8b0bbb1eb8a2d41d0a3f6e5e0f2dda27f960fe (integration/mapedit-nonbake-0101)
Implemented: paving skips floors that stand on a building (80dae7b0c2)
Validation: landing gate passed on 6c8b0bbb1e, 26 of 26 smokes; logs storage/tmp/nonbake-0101/gate6/tests
Next action: after the landing look at the rooms in the game, then close
Blockers / unverified: the look at the landed build

## Request, the user in the game, 2026-12-31

17856: "flickers real bad". Pictures: keep/finds/request-pictures/REQUEST_ID.webp for each request id above; camera and room context in keep/finds/remote/records.

## Independent review 2026-12-31 · 93308c05d483 · tower reviewer (fresh)

- reviewer: tower reviewer (fresh)
- model: opus
- day: 2026-12-31
- sha: 93308c05d483
- verdict: land
- check: lane_bend_smoke
- remaining: run lane_bend_smoke; look at the hatch of 17856 while moving
- source: <storage>/topics/town-reports-1231/REVIEW-tower.md
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d

## Pictures, 2027-01-01

On 731735053e (the fix, before any landing): 17856 tower top with a clean hatch, 113516 balcony with boards, 104123 courtyard still paved. Right. (storage/topics/town-reports-1231/pics-main/tower-hatch.png, balcony-113516.png, floor-104123.png)
