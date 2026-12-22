---
id: "FIX.886"
kind: "fix"
status: "superseded"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-18"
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

## Superseded 2026-12-17 (old bugs batch 18)

The comparison this record changes is gone. 6826788b6d (2026-12-06, ADR 0273) deleted bake/stale.py with keep_for(), heights_only()
and the attempt state (FIX.880's key None): a release keeps no earlier stage by key, it bakes every step into its own folder.
`git grep -n "keep_for\|heights_only" -- bake tools tests` is empty. Guard: tests/test_bake_needs.py forbids bake/stale anywhere in the
tree.
