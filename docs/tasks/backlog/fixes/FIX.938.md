---
id: "FIX.938"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.938 — land_package's 'kept N newer hand lines' counts the whole apply.log, which resumes append to (1, 2, 3, 4 for one line)
Area: tools/land_package.sh step 4 (the package's hand specs)
Depends on: none
Owner: Bake reshaping
Branch / worktree: fix/apply-kept-count

## Goal and scope

keys915 (2026-12-05) reported "kept 1/2/3/4 newer hand lines" on its four resumes while the hand layer stayed unchanged. apply.log
is appended across resumes and the count grepped the whole file, so the one line kept (spaces space:inside-a-tree-of-rowans, the hand's
2026-11-15 over the spec's 2026-10-31) was counted once per attempt. The count now covers only this attempt's lines.

## Acceptance

- A resume reports the lines its own apply kept, not the sum of every attempt.

## Validation

bash -n; tests/test_specs_apply.py, test_package_culprit.py, test_bake_from.py (29 passed).

## Decisions and evidence

- Found from the coordinator's question after the keys915 landing (storage packages/keys915/apply.log: the same line four times).

## Handoff / resume

Updated: 2026-12-05 (local time)
Commit: this branch
Implemented: the counter reads apply.log from the line this attempt starts at
Validation: as above
Next action: none
Blockers / unverified: none

## Closed 2026-12-11 (Track C triage)

Verified in tools/land_package.sh:335-337: apply_from is the apply.log line count before this attempt's apply, and kept is counted from that line on, so a resume reports only its own kept lines.
