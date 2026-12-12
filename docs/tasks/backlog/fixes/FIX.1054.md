---
id: "FIX.1054"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "d6125f362da4 2026-12-10"
stage: "shots"
stage_note: "landed 2026-12-10; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.1054 — Main red: upper_storey_town_smoke: surround at storey 1 and 22047's earth wall top 3.50 over its floor
## Goal and scope

tests/upper_storey_town_smoke.gd: around a town on an upper storey the surround must be the town's ground, and earth wall tops sit at their floor. Found red on a clean main while gating PERF.43 (far ring); not caused by that branch.

Fact and owner: the owner named above finds the fact with `tools/facts.py who` while fixing.

## Acceptance

- The test passes on main for the reason its check names, the check unchanged.

## Validation

`tests/run_all.sh --jobs=1 TEST` with the test named in the title, then quick_gate.

## Decisions and evidence

Failing lines, word for word:
- "The surround is the town's ground, not bare land at the wall's height (storey 1)"
- "22047 ... earth wall top 3.50"

Proven: main 36a48d3383 and 98ba11b581, throwaway worktree, test alone. First seen: 2026-12-10.
Cause, part 1: MapWindow.surround_storey() took the room's own storey in a frame with land (shown_storey()), so on the
wall walk (storey 1) the surround stood at the wall's height; the window draws from floor_storey() (the town's base).

Cause, part 2 (traced by Codex with Python probes): `side_kits.parapet()` lays one `kit_plain` course on each closed
side of 22047; `side_kits.seat()` extends it down to its lowest support (base 4.55 -> 2.30, thickness 1.25 -> 3.50). The
top stays at 5.80, 1.20 over the room's 4.60 floor. `SidePieces._mark_closed()` read the thickness as the wall's top over
the floor: 3.50. Fix: the edge keeps its highest piece top (z + h) and wall_top() subtracts the asking room's floor in its
frame (SpaceRead.floor_in_frame()), also right for an edge two rooms at different floors share.

## Handoff / resume

Updated: 2026-12-10 CET
Commit: fix/map-reds-1210
Implemented: surround_storey() starts from floor_storey(); SidePieces.wall_top() is the piece top over the room's floor.
Validation: Python probes (Codex) reproduce 22047's baked pieces; upper_storey_town_smoke alone after the change.
Next action: hand over with the batch bake.
Blockers / unverified: none

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (d6125f362d 2026-12-10 A side's wall top is measured over the room's floor, from the pieces t); not re-verified by picture.
