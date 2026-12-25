---
id: "FIX.1221"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
landed: "74d760c5b58f 2026-12-23"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1221 — A doorway piece several kits lay is fitted to one kit's wall, and stands proud of the thinner walls
## Goal and scope

Request: found by FIX.94 round 3 and its review (2026-12-17, <storage>/ticket-analysis-1216/gate-94-r3.md, gate-94-r3-review.md).
side_kits.doorway_walls() maps a doorway file to one wall. A gate file several kits lay (elven/gate-open: elven 1.0 deep,
elven_house 0.6, elven_house_ruined 0.66) takes the first kit's wall by name, and the header carries one depth per mesh, so the
piece stands proud of the thinner walls. Not a regression: main gave it 1.4 deep everywhere, FIX.94 makes it 1.0.
Outcome: a doorway piece is fitted to the wall of the kit that lays it in each place (a mesh name per kit, or the fit carried
per laid piece), never one kit's wall for all.
Depends on: FIX.94, FIX.1195 (the wall's span since ADR 0403).
Constraints: ADR 0403; ADR 0212.

Fact and owner: side.doorway_depth (bake/side_pieces/side_kits.py doorway_fit / doorway_walls).

## Acceptance

- A rule test: one doorway file laid by two kits of different wall depths lies within each kit's wall.
- A doorway in an elven house wall does not stand past the wall's faces.

## Validation

Unit test with synthetic kits (tests/test_side_kits.py); a picture of an elven house doorway after the bake.

## Decisions and evidence

Filed 2026-12-17 by the Stabilization session. Duplicate check: task_index.py find "elven gate-open", "shared gate": no open hit.

## Handoff / resume

Updated: 2026-12-17 CET
Commit: none
Implemented: nothing
Validation: none
Next action: after FIX.94 lands, choose mesh-per-kit or a per-piece fit in side_kits.table().
Blockers / unverified: FIX.94 must land first.

## Refresh 2026-12-22

FIX.94 (the shard at the elven gate) has landed: d10b4f1471, 2026-12-17, not verified yet. So this can start. It still names FIX.1195 (the arch centred on the one wall), which is open and also ready.

## Check 2026-12-22 (House kit)

Checked at f2ebdd82b3: still real for the elven gate only, 1.0 m deep in 0.6 m walls, about 107 places. Taken with FIX.1195 on fix/kit-wall-depth-1222.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
