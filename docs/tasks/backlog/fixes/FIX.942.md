---
id: "FIX.942"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.942 — A vertical space seated with its entrance's way past its cell claims the ways meet (vertical_entrance_smoke red)
## Goal and scope

vertical_entrance_smoke red on main since the wide11bake landing (dedc11603): "Every space whose ways meet has them at one
point: [space:an-underwater-tunnel 0.450, space:underground-lake 0.116]". The baked way records (ways.json.gz) now stand the
entrance's way back past its cell's edge: 98609's at [0.0, 8.45] (placed_by shell) and 113650's at [0.0, 8.35] (placed_by
well, shell_rule), a cell half being 8.0. Storeys.entrance_reach() clamps the way to the entrance's rectangle, so
place_vertical() stands the storey 0.45 / 0.35 off the anchor's way and still records `ways_meet`. The clamp is old
(2026-12-01 import); the records changed with the wide11bake release bake (no commit in c04bc1109..dedc11603 changes the
shell's way rule; the bake inputs did). The old world pack is no longer in the store, so the earlier spot was not compared.

Fact and owner: way.vertical (the way records); the seat, Storeys.place_vertical() / entrance_reach().

## Acceptance

- A space whose ways meet has them at one point, whatever spot the records give the way back; vertical_entrance_smoke
  passes.

## Decisions and evidence

Probe (`<storage>/main-reds-1205/ve_probe.txt`): both spaces miniature, scale 1, reach (0, 8.0) clamped from 8.45 / 8.35.
Proposed: entrance_reach() takes the way's spot unclamped (storey_fit() already checks the cells with that reach and falls
back to the middle where it does not fit). Trial with that one line (the `clampf()` dropped): vertical_entrance_smoke passes
(`<storage>/main-reds-1205/ve_probe_noclamp.log`). NEEDS BAKE
(src/shared/ is a bake input), so not done in the main-reds batch.

## Handoff / resume

Updated: 2026-12-05
Commit: none
Implemented: nothing (diagnosed in the main-reds batch, FIX.940).
Validation: see the trial run above.
Next action: the coordinator puts the one-line entrance_reach() change in a package with a bake.
Blockers / unverified: needs a bake.
