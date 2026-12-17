---
id: "FIX.886"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.886 — A keep state and a manifest without a key compare None == None in keep_for and heights_only: write a non-None marker
## Goal and scope

An attempt state (key None, FIX.880) and a manifest without "key" compare None == None in keep_for() and heights_only().

Fact and owner: none in docs/contracts/facts.json (a pipeline fact); where a resume restarts is bake/stale.py plan().

## Acceptance

- Write a non-None key marker in an attempt state (or refuse None keys in both), with a contract test.

## Validation

python3 -m unittest tests.test_bake_stale; tools/quick_gate.sh.

Named checks: a new test: test_bake_stale.py (to be written by the fix: an attempt state and a manifest without a key never compare None equal to None in keep_for and heights_only).

## Decisions and evidence

Found by the Fable review of FIX.880 (fix/resume-after-verify, 2026-12-04; <storage>/coordinator/FABLE-resume-fix.md, finding small). Depends on FIX.880.

## Handoff / resume

Updated: 2026-12-04 CET
Commit: none
Implemented: nothing yet
Validation: none
Next action: build it as its own branch
Blockers / unverified: none
