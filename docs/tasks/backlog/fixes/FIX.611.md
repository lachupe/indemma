---
id: "FIX.611"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
proven: "470966baa114 2026-12-11 reach_preload_smoke"
closed: "2026-12-12"
---

# FIX.611 — reach_preload_smoke kept a red mark from 2026-10-09: nightly tests are never rerun by the verifier, so it never clears
## Goal and scope

The verifier's `red/reach_preload_smoke` holds 4a9a0bcaa (2026-10-09, before the 2026-10-22 history rewrite).
reach_preload_smoke is tier `nightly serial` (tests/tiers.txt), which the verifier's fast and map runs never run, so the mark
never clears. At ef78fe98e (fix/reds-a, origin/main) the test passes: `tests/run_all.sh reach_preload_smoke --no-cache` on
arch, exit 0 in 319 s. No code change.

## Acceptance

- The stale mark is removed from `.git/verifier/red/` on arch (the verifier's state; the coordinator's call).
- Optional: tools/verifier.sh drops a red mark for a test it does not run, or reruns it when its tier is run.

## Validation

`tests/run_all.sh reach_preload_smoke --no-cache` on arch at ef78fe98e: green (log storage/tmp/redsa-1/reach_preload_smoke.log). `tools/quick_gate.sh` on fix/reds-a before hand-over.

## Decisions and evidence

Old report: .git/verifier/reports/20261009-044604-reach_preload_smoke.md.

## Handoff / resume

Updated: 2026-11-22 (Europe/Berlin)
Commit: fix/reds-a
Implemented: see Goal and scope.
Validation: see Validation.
Next action: coordinator removes the red mark
Blockers / unverified: none
Closed/marked by the wide round 2026-12-03: no red/reach_preload_smoke mark exists in <git common dir>/verifier/red/ on arch 2026-12-03 (record: test passes at ef78fe98e, no code change); state-only (ADR 0222). Status done.

