---
id: "FIX.873"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.873 — Cover kinds of amount many or littered thin far through PiecePlacer.thinning(), as props do (Fable's ruling on FIX.754)
## Goal and scope

Fable's ruling in the review of lane 7 (2026-12-04, storage/coordinator/FABLE-lane7.md; the user asleep, recorded as Fable's): props of
amount many or littered keep FIX.754's direction (every copy near, a half or a third far, PiecePlacer.thinning(), the owner of
prop.amount_dial), and the cover's extra ranks are not flipped; but the cover kinds of amount many or littered (TerrainDressing,
DialRanks) should thin far through the same PiecePlacer.thinning(), so one rule says how a many/littered installation reads by zoom,
whichever builder draws it (FIX.754's acceptance: "one rule for every kind whose installation's amount is many or littered").
Not for the build of 2026-12-04.

Fact and owner: prop.amount_dial (src/runtime/rooms/piece_placer.gd:thinning)

## Acceptance

- A cover kind whose installation's amount is many or littered stands its pieces through thinning() as a prop's do.
- The forbid of prop.amount_dial (no many/littered installation no dial rank owns) covers the cover too.

## Validation

distance_dial_smoke, prop_amount_dial_smoke extended; quick_gate; a near and a far picture of a littered room.

## Decisions and evidence

- Fable, 2026-12-04: props keep the direction; the cover follows through thinning() (this ticket).

## Handoff / resume

Updated: 2026-12-04 (CET)
Commit: none
Implemented: nothing
Validation: none
Next action: find where the cover's many/littered amounts make extra ranks (DialRanks.extras, PiecePlacer.extra_ranks) and route them through thinning()
Blockers / unverified: FIX.754 (fix/lane7-props-drawing) lands first
