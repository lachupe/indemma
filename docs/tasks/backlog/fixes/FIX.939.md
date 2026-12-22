---
id: "FIX.939"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.939 — 107350 A Webbed Hole: its way down moved on its land plate (opening_off_plate 390 over 389)
## Goal and scope

107350 A Webbed Hole (a land room, frame none) has a way down, a hole to 107351, that the rules stood on its land plate (`fit_plate`).
The plate search could not hold the opening at the way's own spot and moved it to [0, 0.6] (`plate_fit` moved). That is one more than
the census ceiling: opening_off_plate 390 over 389 (tests/way_plate_ratchet.json, report only, so main is not red). It came with a plate
change in wide5bake. Neither the cave shell nor the cave floor blend is involved (107350 is no shell room).

Fact and owner: the land plate's rectangle (plate_rect, Blue Mountains' world_terrain plates) and WayRules.fit_on_plate(); the ceiling
only falls.

## Acceptance

- 107350's way down stands at its own spot with its opening on its plate (the plate grows to hold it, FIX.731), or a hand places it.
- opening_off_plate is at most 389 on the census.

## Validation

tools/vertical_ways_census.py --room=107350 after the bake; quick_gate.

## Decisions and evidence

- Census over dedc11603 (wide11bake): opening_off_plate 390 (ceiling 389); 107350 down hole, spot [0, 0.6], `moved`, small kind slope.
- Routed to Blue Mountains on 2026-12-05; handed back to Caves the same day (the Coordinator: Blue Mountains is on the exits round).
  Filed instead of fixed in wide12/caves-wayfloor, which is the cave shell's floor; the plate is another fact.

## Handoff / resume

Updated: 2026-12-05 (Europe)
Commit: none
Implemented: nothing yet (filed).
Validation: none.
Next action: read why 107350's plate does not hold the opening at its spot (the plate's rectangle against the opening's outline).
Blockers / unverified: none.

## Track C triage 2026-12-11

Judged maybe-covered by the Track C triage: later work (landed commits named in the survey, <storage>/tmp/survey/trackc/CLOSE-REPORT.md) probably fixed it, and only a picture or live look can show it. Moved to needs-verification for the verifier's pictures; rooms to shoot: 107350.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: b8fef2dfd1 FIX.731 plate growth; a13f4ceebc way_plate_ratchet 10 after FIX.731; filed 390 over 389
