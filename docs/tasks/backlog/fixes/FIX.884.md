---
id: "FIX.884"
kind: "fix"
status: "superseded"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
superseded_by: "ADR 0273"
closed: "2026-12-12"
---

# FIX.884 — A release killed by SIGKILL, a reboot or a wedge leaves only state.json.running: a per-step marker lets the resume continue it
## Goal and scope

SIGKILL of release.sh, a reboot or a wedge run no EXIT trap: only state.json.running stays and the next release bakes in full in a
new keep (FIX.880 covers exits and SIGTERM/SIGHUP only).

Fact and owner: none in docs/contracts/facts.json (a pipeline fact); where a resume restarts is bake/stale.py plan().

## Acceptance

- release.sh writes a started marker at each step (the step, the runs so far); resume_keep() continues from it as from an attempt.
- Contract test: a marker without a final state plans like the attempt of that step.

## Validation

python3 -m unittest tests.test_bake_stale; tools/quick_gate.sh.

## Decisions and evidence

Found by the Fable review of FIX.880 (fix/resume-after-verify, 2026-12-04; <storage>/coordinator/FABLE-resume-fix.md, finding 8). Depends on FIX.880.

## Handoff / resume

Updated: 2026-12-04 CET
Commit: none
Implemented: nothing yet
Validation: none
Next action: build it as its own branch
Blockers / unverified: none

## Superseded 2026-12-11 by ADR 0273

bake/stale.py, state.json resume and the release probe were removed by 6826788b6d (ADR 0273): every release step replays from the piece store and bake/needs.py is the one NEEDS BAKE answer, so this resume/probe logic no longer exists. Closed 2026-12-11 in the Track C triage.
