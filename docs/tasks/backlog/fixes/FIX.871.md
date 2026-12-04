---
id: "FIX.871"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "0922de336c00 2026-12-04"
stage: "shots"
stage_note: "landed 2026-12-04; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.871 — Seated mouths: other readers still list mouths_of(SEATED), verify adds the floor by hand, lay_bank's tear exit leaves the way unlaid (FIX.645 follow-up)
## Goal and scope

FIX.645 made `mouth_land.seated_mouths()` the one list of seated mouths and `mouth_land.mouth_floor()` the one floor. Left behind: bake/seat_census.py (about line 225) and tools/entrance_report.py (about lines 369 and 441) still build their own list with `mouths_of(edges, SEATED)`, so they miss the up-bank mouths; bake/verify.py (about line 805) adds the bank sill to the door floor by hand instead of calling mouth_floor(); and lay_bank's tear exit (mouth_land.py about line 1172, all-or-nothing only when `new is not None`) leaves an up-bank way in `unlaid`, against its docstring. A seat key collision is possible too: an up-bank way whose bank side also carries an edge's mouth shares the `room:side` key.

Fact and owner: wayin.seat, owner bake/mouth_land.py:lay_all (list: seated_mouths, floor: mouth_floor)

## Acceptance

- Every reader of the seated mouths calls seated_mouths(); verify calls mouth_floor(); a contract test forbids `mouths_of(edges, SEATED)` outside mouth_land.py.
- A torn bank pocket lays nothing and the way is not in `unlaid`.

## Validation

tests/test_mouth_land.py (tear case), a forbid in the facts row; quick_gate.

## Decisions and evidence

Fable's lane 4 check (storage/caves/wide-lane4/FABLE-VERDICT.md, FIX.645 section). No way hits the tear exit today.

## Handoff / resume

Updated: 2026-12-04 (Europe)
Commit: none
Implemented: nothing yet
Validation: none
Next action: switch the three readers to seated_mouths(), verify to mouth_floor(), and make the tear exit all-or-nothing
Blockers / unverified: not seen on today's map; found by reading the code
