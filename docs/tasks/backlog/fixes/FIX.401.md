---
id: "FIX.401"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-10"
---

# FIX.401 — Red on main: smial_roofs_smoke, the Comfortable Smial model (2431) is smaller than its rooms
## Goal and scope

`tests/smial_roofs_smoke.gd` is red on main (01ae84349, run alone, uncached, 41 s, 2026-11-08); it failed the same way in the
FEAT.181 measurement earlier that day, so it is not a test-runner effect. Log: `storage/reds-main-2026-11-08/smial_roofs/smial_roofs_smoke.log`.

Failing check(s):

- `2431 A Comfortable Smial: the model covers the rooms and stands over their walls: [P: (-6.71, 0, -6.65), S: (13.42, 8.35, 13.31)] over [P: (-8, 0, -8), S: (16, 0.1, 16)]`

Reading: The smial's model is 13.4 x 13.3 over a 16 x 16 room footprint, so the walls stick out from under it: the model is scaled or fitted short of its footprint.

## Acceptance

- `smial_roofs_smoke` green on main, with the rule it checks kept (no lowered limit or removed check without the user's word).

## Validation

`tests/run_all.sh --jobs=1 --no-cache smial_roofs_smoke` on the branch, then the plain quick gate.

## Decisions and evidence

Cause (2026-11-08): not a scaled room. MAPEDIT.323 (the user, 2026-11-04: "the hobbit houses should NOT be surrounded by the walls"),
applied in 6c2b3db54 (pkg13-1108), gave 2431 (mume:4657997) a hand's `house_model`, Hobbit_Small_Hole_B.glb. MapRoof.build_turf_model()
holds a hand's model to a kit house's height (SmialModel.house_scale(), E8) and, smaller than its rooms, stands it in their middle; only
the pool's models must cover HOUSE_COVER of the rooms. The test held every model to covering the whole cells: stale for a hand's model.
Fix (fix/401-smial-hand-model): the cover check for the pool's models as before; a hand's model is checked to stand in the middle of
its rooms and over their walls (the rule the code states). A Dunland hut on a dug smial (Settlements.hut_model() ahead of the hill) was
looked at as a cause and is not one here; it is not changed.

Found by the FEAT.181 follow-up session (nine map reds rerun on main, 2026-11-08); results `storage/reds-main-2026-11-08/results.txt`.

## Handoff / resume

Landed on main a61282b46 (checked 2026-11-09 by git log --grep; records pass). Needs the user's look or a verifier pass.

Updated: 2026-11-08 (Europe/Berlin)
Commit: fix/401-smial-hand-model
Implemented: the test change above
Validation: smial_roofs_smoke green on the branch (38 s, storage/tmp/fix401-sr2)
Next action: none
Blockers / unverified: none

- 2026-11-11: the user confirmed it on the retaken pictures (gallery, verify-shots-1111).
