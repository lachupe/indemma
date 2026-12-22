---
id: "FIX.853"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "282cc6ef5640 2026-12-03"
proven: "af322a2076bc 2026-12-03 test_store_check.py"
closed: "2026-12-03"
---

# FIX.853 — Publish pushes the store's world pack before main names it: every branch's handover_check refuses until the package lands
## Goal and scope

During the doors package (2026-12-03) publish force-pushed the store's world branch to world-5b1928c9, then the landing gate failed. main's data/store.json still names world-8c8fb996, which the store no longer holds, so `tools/store.sh check` and every branch's handover_check refused for hours (Blue Mountains, Cities, Release train all hit it). The store must keep the pack main names until main moves, or the push of the world pack must happen only after the landing gate passes, in one step with main.

Fact and owner: none (tools)

## Acceptance

- After a package fails between store push and main push, `tools/store.sh check` on main still passes.
- The pack main names is never removed from the store before main names another.

## Validation

The tools test named above; quick_gate.

## Decisions and evidence

Filed by the coordinator, 2026-12-03; evidence: `<storage>/packages/doors/publish.log`, store.sh check output on 2026-12-03.

## Handoff / resume

Updated: 2026-12-03 CET
Commit: branch fix/landing-tools-wide
Implemented: tools/store_check.py send_world(): the world kept on world-prev is the one origin/main's data/store.json
names (main_world()), before the checkout's own record (kept_world()) and the branch head. Root cause: the doors package
published, failed, resumed and published again; by then its own record named its first world, so world-prev took that one
and main's world left both refs. Now main's world stays on world-prev through any number of package pushes, so store.sh check
and handover_check on main keep passing until main names another world.
Validation: tests/test_store_check.py test_a_package_that_pushes_twice_leaves_main_its_land (red before the fix).
Blockers / unverified: the push of the world pack still happens before the gate (release step 11); not moved, only made safe.
Next action: land (between packages)
