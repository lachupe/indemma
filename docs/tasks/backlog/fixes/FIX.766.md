---
id: "FIX.766"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.766 — Map tier: materials reds (readings_places Escape Route masonry, lava over its floor 116600)
## Goal and scope

Red on main in the map tier (FIX.746). Owner: block B9 (materials from the words).

- readings_places_smoke: "Every room the layer gives a masonry is drawn in it (2 are not: mume:16061405 Escape Route (18094):
  worked, the layer's hewn; mume:5540404 Escape Route (17658))".
- lava_smoke: "116600's lava lies just over its floor everywhere: 6 of 7 places do not" (116601, 116613 the same).

## Acceptance

- both smokes green. No ratchet ceiling raised; a check that turns out to assert map state is removed or made a warning (AGENTS.md
  principle 2), not re-recorded.

## Validation

`tests/run_all.sh --no-cache NAME_smoke ...` for the smokes named above.

## Decisions and evidence

Logs: `stab/map-main/` and `stab/map-main2/` in the scratch folder (SCRATCH, machine.conf) (NAME.log), main 8aab442da, 2026-12-01, found by FIX.746.

## Handoff / resume

Updated: 2026-12-01 CET
Commit: none
Implemented: nothing
Validation: the reds above on main 8aab442da
Next action: read the first named smoke's log and find the cause
Blockers / unverified: whether a red needs a bake to show its fix

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: 69cdf00d01 map-tier tests read what the game reads; a19b3daf0f lava sheet at floor step
