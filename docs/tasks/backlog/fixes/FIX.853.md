---
id: "FIX.853"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "tools (coordinator)"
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
Commit: none
Implemented: nothing
Validation: none
Next action: build the fix with the tools test
Blockers / unverified: none
