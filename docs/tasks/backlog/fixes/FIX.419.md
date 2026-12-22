---
id: "FIX.419"
kind: "fix"
status: "superseded"
priority: "P2"
area: "geometry/sides"
renamed_from: []
owner: "unassigned"
closed: "2026-11-09"
---

# FIX.419 — The bank round a miniature's cell is too wide and doubles into two strands at a corner (105509)
## Goal and scope

The bank laid round a miniature's cell (a ruin, a farm drawn as a small model) is too wide, and at a corner it doubles into two
strands side by side (105509, the ruin with a cellar). FIX.415 made the client draw each side's bank as one ridge; this is the
bake's layout: the rows of bank pieces round the cell, and the two sides' rows overlapping at a corner.

## Acceptance

- Round a miniature's cell the bank is one ridge a side, about one piece wide, and two sides meet at a corner as one bend, not two strands.
- A rule test on a synthetic miniature cell's bank pieces.

## Validation

Bake side tests; an off-screen picture of 105509 after the bake.

## Decisions and evidence

Found by P2.2 during FEAT.67 S4 (storage/laptop-channel/FROM-LAPTOP.md, "PLEASE LAND feat/67-s4 2ad4ea85f", 2026-11-09); not fixed in that branch.

- Superseded 2026-11-09 by FEAT.216 (the user's design: no field sides along a miniature's cell, so no bank ring).

## Handoff / resume

Updated: 2026-11-09 CET
Commit: none
Implemented: nothing
Validation: none
Next action: none; see FEAT.216
Blockers / unverified: none
