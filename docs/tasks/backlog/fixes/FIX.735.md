---
id: "FIX.735"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.735 — 518: a ragged lip over a way-down shaft cut in the land
## Goal and scope

The user, 2026-11-30, on FIX.715's opening dark: "the border is very, very sharp ... soft, following the lines of the
surrounding stone". The shader rounds of fix/opening-dark-depth (fba51df0b, fab952ae3) softened tunnel arches (14934),
but room 518 (the mine shaft in the boulder ring) still reads as a flat square with hard straight edges, day and night
(sheets: storage/cities-icons/fix715/depth/, zoom-518-14934.png).

The hard edge is geometry, not shading: the land's rectangular cut and the well's four straight walls,
`src/runtime/rooms/room_ways_builder.gd` `lining()` and `shaft_quad()`; the lip, when `rim` is set, is four straight
boxes. A shader cannot make that edge ragged. Fix in `lining()`: a ragged lip of earth or stones over the cut, so a
way down through the land reads as a hole broken into the ground, not a square cut into it. General for every
way down drawn by `lining()`, not a 518 special case.

Related: FIX.715 (parent: opening dark), FIX.524 (way down as a black square).

## Acceptance

- Seen from the play camera, a way down cut in the land has no straight, sharp rectangular border: the land's edge
  over the well is broken by a lip of earth or stones of the surrounding stuff, irregular in outline.
- The lip keeps the way usable: it does not cover the opening or stand above the treads or ladder head.
- Stable per room (no change between runs); the same look in every room built by `lining()` with a cut in the land.

## Validation

A rule test on `lining()`'s output (the lip's outline is not four axis-aligned boxes; no lip vertex inside the cut).
Quick gate. Captures of 518 (and another way down in the land) day and night at the play camera, before and after.
Client-built: no bake unless the ways are baked.

Named checks: a new test: test_lining_ragged_lip.py (to be written by the fix: the lip over a way down cut in the land is not four axis-aligned boxes and no lip vertex lies inside the cut).

## Decisions and evidence

- Split from FIX.715 by the Coordinator's read of the depth sheets on 2026-11-30 (cities track hand-over,
  storage/handover-laptop-1130/cities.md).

## Handoff / resume

Updated: 2026-11-30 (Europe/Riga)
Commit: none
Implemented: nothing yet
Validation: none
Next action: design the lip in lining() (stones from the bank rocks or an irregular earth ring)
Blockers / unverified: none

## Capture

Capture rooms: 518
Capture set-up: #hour 12.5
Capture set-up: #hour 22
Look from the south at the shaft in the boulder ring, by day and by night.
