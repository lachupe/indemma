---
id: "FIX.258"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
legacy_id: "FIX.258"
owner: "unassigned"
closed: "2026-12-17"
---

# FIX.258 — body_scale_smoke flaky under load: Into the Pony's door crossing counts frames
## Goal and scope

body_scale_smoke fails on a loaded machine and passes alone. tests/body_scale_smoke.gd's check "Into the Pony: at 1.000
short of the door (... frames) and 0.667 past it (... frames)" counts rendered frames around a door crossing; under load
fewer frames land in the window (1 or 2, wanted more), so it reports `wrong []`. Make the check measure positions or
time along the walk, not a frame count, so it holds at any frame rate.

## Acceptance

- The check passes under the map tier's load (12 slots busy) as it does alone, and still fails when the body really
  scales wrong at the door.

## Validation

`tools/remote_gate.sh <branch> body_scale_smoke --no-cache` alone, and inside a full map-tier run.

## Decisions and evidence

- 2026-10-23, main 00a188ee4: red in `tools/remote_gate.sh --record-main` (map tier, 641 s waited for slots), "9.32
  along, 1 frames"; then passed twice alone (`tools/remote_gate.sh main body_scale_smoke --no-cache`, 57 s and 63 s).
  Also red on 2026-10-22 in a loaded gate ("2 frames"), green on the clean re-gate the same evening.
- From FIX.244 (superseded into this record 2026-10-29): first seen 2026-10-17 by the FEAT.24 worker at machine load
  around 10, on main bb0a3219c and later, with `./run.sh --headless --script tests/body_scale_smoke.gd --
  --map=<the map.conf map>` (FIX.244 named a home-directory path; the map comes from map.conf); without
  --map the smoke passed. "Into the Pony: at 1.000 short of the door (9.32 along, 1-2 frames) and 0.667 past it
  (0 frames), within ~6.5: wrong []". Gate logs: /tmp/indemma-gate-1187371, /tmp/indemma-gate-1275496 (machine
  scratch, likely gone). If a real hitch on entering the Pony exists, name it (FIX.244's second acceptance line).
- 2026-10-29: tests/body_scale_smoke.gd:129-145 still counts frames (`short`, `past`); no fix since 99bb33cda. A run
  that passes sometimes does not verify it.

## Handoff / resume

Updated: 2026-10-23 (CEST)
Commit: none
Implemented: nothing yet
Validation: none
Next action: rewrite the check by distance or time
Blockers / unverified: none
Proposed TODO / changelog text: body_scale_smoke no longer depends on the frame rate.

## Closed (2026-12-17)

Fixed by FIX.948 (commit bd424d3c4c, 2026-12-05): the Into-the-Pony door-crossing check no longer counts rendered frames. `tests/body_scale_smoke.gd` now samples the walk through `StepTrace.walk()` (tests/step_trace.gd), which drives the step's own tweens, and `sized_at_door` sets its slack from the distance between samples, so the result does not depend on frame rate. The wrong-scale branch still fails (`wrong` must be empty). The loaded-gate failure this record names ("0 frames", wide15bake) is the one FIX.948 fixed. Not re-run under load in this audit.
