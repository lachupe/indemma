---
id: "BAKE.122"
kind: "bake"
status: "superseded"
priority: "P3"
area: "feature"
renamed_from: ["FEAT.502"]
owner: "unassigned"
closed: "2026-12-30"
superseded_by: "BAKE.110"
---

# BAKE.122 — Nightly audit of code_stages: sys.setprofile records the first stage each bake function runs in, fails where code_stages says later
## Goal and scope

Proof for per-symbol code staging (code_stages.changed_stage(), FIX.880, used for a resumed failed release only): a static name walk
can miss a dynamic edge, and by symbol a miss under-bakes far more easily than by file.

Fact and owner: none in docs/contracts/facts.json (a pipeline fact); where a resume restarts is bake/stale.py plan().

## Acceptance

- The nightly full bake records with sys.setprofile the first stage each top-level function and class of the bake's modules runs in,
  and fails where that is earlier than code_stages' stage (the kind of audit the input tags got on 2026-10-30).
- Only after it is green may finer_stages() widen from a resumed attempt to every incremental release.

## Validation

python3 -m unittest tests.test_bake_stale; tools/quick_gate.sh.

## Decisions and evidence

Found by the Fable review of FIX.880 (fix/resume-after-verify, 2026-12-04; <storage>/coordinator/FABLE-resume-fix.md, finding 10). Depends on FIX.880.

## Handoff / resume

Updated: 2026-12-04 CET
Commit: none
Implemented: nothing yet
Validation: none
Next action: build it as its own branch
Blockers / unverified: none

## Superseded 2026-12-30 by BAKE.110

The thing to audit is gone: bake/stale.py was deleted in 6826788b6d (2026-12-06) and bake/code_stages.py with changed_stage() and finer_stages() in f778c8d54b (2026-12-10). A step now runs again by the record of the code it really ran (ADR 0355, bake/shared/code_ran.py), so there is no static table of stages to check.
