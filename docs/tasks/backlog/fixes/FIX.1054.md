---
id: "FIX.1054"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Bug Fixes"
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
Cause: (1) MapWindow.surround_storey() took the room's own storey in a frame with land (shown_storey()), so on the wall walk (storey 1) the surround stood at the wall's height; the window draws from floor_storey() (the town's base). (2) 22047's earth-wall top has full 3.50 sides: not traced yet (bake/edges/kit_face.py sets face low only for kind stone).

## Handoff / resume

Updated: 2026-12-10 CET
Commit: fix/map-reds-1210
Implemented: surround_storey() starts from floor_storey(); shown_storey()'s bank step only where the room stands on the base. Part (2) open.
Validation: the test named in the title fails on a clean main worktree; same checks word for word on perf/far-ring (PERF.43 Handoff).
Next action: confirm in the batch run; hand over with the batch bake.
Blockers / unverified: none
