---
id: "FIX.1190"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Entering an instance draws its walls with its floor, never a bare floor"}
topic_plan: "self"
fast_check: "Enter 102596 headless and read the wall views drawn on the first settled frame"
deep_check: "Enter two other instances cold and warm and check the walls are drawn on arrival"
implementers: ["60a59fa4-9e14-4e7b-9232-08bcdf18b42f"]
stage: "fixing"
branch: "main"
stage_note: "Laptop stabilization session, 2026-12-19"
assignment: {"session": "60a59fa4-9e14-4e7b-9232-08bcdf18b42f", "machine": "dmitrijs-barbarins-thinkpad-t14", "started": "2026-12-19T07:40:20Z"}
---

# FIX.1190 — An instance's walls are not drawn for 15 seconds or more after entering (A Nice Garden 102596)
## Goal and scope

Request: the user, 2026-12-16, their install 86c4c606, request 6fcf809765c418fcd728598e81e095dd, room A Nice Garden (102596), verbatim:

> no walls in an instance for like 15 seconds at least. may be not at all

Request picture: <keep>/finds/request-pictures/6fcf809765c418fcd728598e81e095dd.webp (the garden's paved L-shaped floor with its props
on bare grass, no wall on any side).
Outcome: an instance's walls draw with its floor on arrival, every time.
Depends on: none
Constraints: ADR 0234 (one owner a stretch of side; an instance behind a stretch owns it).

Fact and owner: to find (`tools/facts.py who` on the instance's side drawer once the cause is known).

## Acceptance

- Entering A Nice Garden (102596) draws its walls on the first settled frame, cold and warm.
- Two other instances behave the same.

## Validation

Fast: a headless probe entering 102596 that reads the wall views drawn when the window first settles. Deep: two other instances
entered cold and warm.

Named checks: a new test: instance_walls_on_arrival_smoke.gd (to be written by the fix: entering an instance draws its walls on the first settled frame, cold and warm).

## Decisions and evidence

None yet.

## Handoff / resume

Updated: 2026-12-16 CET
Commit: none
Implemented: nothing; filed at intake.
Validation: none
Next action: find the cause (read the code path first, then one headless probe).
Blockers / unverified: none

## Capture

Capture rooms: 102596
Look from the south at the garden's walls on arrival.
