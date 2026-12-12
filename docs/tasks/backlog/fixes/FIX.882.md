---
id: "FIX.882"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "c120318a39c2 2026-12-10"
stage: "shots"
stage_note: "landed 2026-12-10; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.882 — world_bake.py names its snapshot run when it creates it: a second failure inside planes otherwise costs stage 2 from fine_field
## Goal and scope

A --from-stage=planes run that fails before its first snapshot prints no "snapshot" line, so release.sh names no stage-2 run
(r2 = -) and the next resume bakes stage 2 from fine_field. The child run exists (snapshots.Run.new saves run.json with the linked
stages at once). Do NOT fall back to the parent run ($run2): with a start at write that would skip the write stage under new code.

Fact and owner: none in docs/contracts/facts.json (a pipeline fact); where a resume restarts is bake/stale.py plan().

## Acceptance

- world_bake.py logs its run folder when it creates it; release.sh's run_of() reads that line, so the failed attempt names the child run.
- Contract test: a failure before the first snapshot of a --from-stage run plans the restart on the child run.

## Validation

python3 -m unittest tests.test_bake_stale; tools/quick_gate.sh.

## Decisions and evidence

Found by the Fable review of FIX.880 (fix/resume-after-verify, 2026-12-04; <storage>/coordinator/FABLE-resume-fix.md, finding 6). Depends on FIX.880.

## Handoff / resume

Updated: 2026-12-10 CET
Commit: none
Implemented: `world_bake.py` logs the run folder once after creation and before running any stage. `release.sh` reads that
line in `run_of()`. A simulated failure at the start of `planes` checks that the logged child can be reopened through
`snapshots.find()` using its linked `write` snapshot.
Validation: `python3 -m unittest tests.test_bake_snapshots` passed (6 tests). The new test reproduced the missing log line
before the fix. `python3 -m unittest tests.test_bake_stale` could not import the removed test module.
Next action: Review the snapshot naming fix and reconcile the planner acceptance with the piece-store release pipeline.
Blockers / unverified: The piece-store pipeline removed `bake/stale.py` and its failed-attempt planner. The planner acceptance
cannot be exercised on this branch.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (c120318a39 2026-12-10 world_bake.py names its snapshot run when it creates it; release.sh re); not re-verified by picture.
