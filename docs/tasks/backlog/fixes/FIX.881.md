---
id: "FIX.881"
kind: "fix"
status: "superseded"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
superseded_by: "ADR 0273"
closed: "2026-12-12"
---

# FIX.881 — A release that fails in its stage 1 (step 5, or the stage-1 file checks) still loses everything: the next release bakes from read
## Goal and scope

A release that fails in stage 1 (step 5, or release.sh's "stage 1 left no land" checks) takes neither branch of release.sh's
failure trap (attempt_kept: current == 5): state.json.running stays and the next release bakes from read in a new keep folder. read,
fit and solve of a full stage 1 that dies in land or planes are thrown away: the class of bake1204 (FIX.880), at stage 1.

Fact and owner: none in docs/contracts/facts.json (a pipeline fact); where a resume restarts is bake/stale.py plan().

## Acceptance

- A stage-1 failure leaves an attempt state naming stage 1's run as far as it got; plan() restarts stage 1 no later than the stage
  it stopped in (as FIX.880's unfinished() does for stage 2), and stage 2 full.
- Contract test in tests/test_bake_stale.py beside FailedRelease.

## Validation

python3 -m unittest tests.test_bake_stale; tools/quick_gate.sh.

## Decisions and evidence

Found by the Fable review of FIX.880 (fix/resume-after-verify, 2026-12-04; <storage>/coordinator/FABLE-resume-fix.md, finding 5). Depends on FIX.880.

## Handoff / resume

Updated: 2026-12-04 CET
Commit: none
Implemented: nothing yet
Validation: none
Next action: build it as its own branch
Blockers / unverified: none

## Superseded 2026-12-11 by ADR 0273

bake/stale.py, state.json resume and the release probe were removed by 6826788b6d (ADR 0273): every release step replays from the piece store and bake/needs.py is the one NEEDS BAKE answer, so this resume/probe logic no longer exists. Closed 2026-12-11 in the Track C triage.
