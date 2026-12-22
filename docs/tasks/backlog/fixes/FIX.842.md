---
id: "FIX.842"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "3e3ea7a8d9c2 2026-12-03"
proven: "baab3058aa04 2026-12-03 test_preview_bake.py"
closed: "2026-12-03"
---

# FIX.842 — test_preview_bake reads the machine's real package queue: every gate fails while a landing package waits
## Goal and scope

tests/test_preview_bake.py failed three of its thirteen on every branch of the test machine while a landing package waited for the bake
lock (2026-12-03, package c1: "refused, a landing package waits for the bake lock", exit 75 where 5 was asked). The test pointed the Godot
slots, the jobs and the scratch at its own folder, but tools/preview_bake.sh read the package's waiting marker from the real
`<storage>/package-waiting` whatever the environment said, and tools/props_bake.sh took the real `<storage>/props-bake.lock` the same way.

Owned paths: tools/preview_bake.sh, tools/props_bake.sh, tests/test_preview_bake.py.

Fact and owner: where the bake lock, the props lock and the waiting marker stand: tools/package_locks.sh (BAKE_LOCK, PROPS_BAKE_LOCK, the
marker beside the bake lock), as bake/release.sh already reads it. The two tools now read the same names; no other place decides it.

## Acceptance

- preview_bake.sh finds the waiting marker beside `${BAKE_LOCK:-<storage>/bake.lock}`, props_bake.sh takes `${PROPS_BAKE_LOCK:-<storage>/props-bake.lock}`.
- test_preview_bake points every queue and lock at its scratch (slots, jobs, BAKE_LOCK, PROPS_BAKE_LOCK) and drops the machine's own
  GODOT_SLOT*/BAKE_LOCK*/LANDING_QUEUE* settings; a package waiting beside the scratch's lock is yielded to (a new case).

## Validation

test_preview_bake and test_package_locks: 18 passed while a real package (n1203a) waited for the real bake lock; quick_gate.

## Handoff / resume

Updated: 2026-12-03 CET
Commit: fix/preview-test-isolation
Implemented: the two tools read the lock names; the test isolated, one case added.
Validation: above.
Next action: none after landing.
Blockers / unverified: none
