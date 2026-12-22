---
id: "FIX.405"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-09"
---

# FIX.405 — Red on main: found_fresh_smoke, the bake's found paths differ from the found layers
## Goal and scope

`tests/found_fresh_smoke.gd` is red on main (01ae84349, run alone, uncached, 27 s, 2026-11-08); it failed the same way in the
FEAT.181 measurement earlier that day, so it is not a test-runner effect. Log: `storage/reds-main-2026-11-08/found_fresh/found_fresh_smoke.log`.

Failing check(s):

- `the bake's paths are the layers' now (run found bake-input if not): 85 stored, 85 now`

Reading: The found bake-input on main is stale: same count (85), different paths. The coordinator refreshes found (tools/found_refresh.sh) in the next bake landing; this record closes when found_fresh_smoke is green after it.

## Acceptance

- After the next bake landing's found refresh, `found_fresh_smoke` green on main; no change to the test.

## Validation

`tests/run_all.sh --jobs=1 --no-cache found_fresh_smoke` on the branch, then the plain quick gate.

## Decisions and evidence

Found by the FEAT.181 follow-up session (nine map reds rerun on main, 2026-11-08); results `storage/reds-main-2026-11-08/results.txt`.

## Handoff / resume

Landed on main cb87302e9 (checked 2026-11-09 by git log --grep; records pass). A test guards it, so done.

Updated: 2026-11-08 (Europe/Berlin)
Commit: none
Implemented: nothing
Validation: red on 01ae84349, log above
Next action: found refresh in the next bake landing (coordinator)
Blockers / unverified: none
