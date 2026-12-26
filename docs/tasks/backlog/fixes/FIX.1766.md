---
id: "FIX.1766"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "AGY Stage B"
verification: {"test": "core_fault_recovery_smoke"}
worker_size: "medium"
topic_plan: "self"
fast_check: "core_fault_recovery_smoke"
deep_check: "core_guard_smoke and offline connection checks"
implementers: ["01a2af9d-7834-72a1-b37a-bdfb61c122b3", "AGY Stage B"]
stage: "in-progress"
branch: "fix/agy-stage-b"
worktree: "mume3d-agy-stage-b"
stage_note: "Offline tests reproduced both defects at 0229d54f3f"
assignment: {"session": "01a2af9d-7834-72a1-b37a-bdfb61c122b3", "name": "AGY Stage B", "machine": "archalpha", "worktree": "mume3d-agy-stage-b", "branch": "fix/agy-stage-b", "started": "2026-12-26T02:16:09Z"}
---

# FIX.1766 — Stop embedded writes after a core fault and report the first cause once

## Goal and scope

User, 2026-12-26

> Go ahead with Stage B. Verify the connection reliability issues, open tickets for the confirmed ones, fix them and add regression tests. Use workers and pick the models yourself.
> I send performance block to performance session btw.

Stop outbound commands after an embedded fault. Preserve and report the first cause once. A fresh connection on the same core must take new input with no replay. Preserve the embedded link and recovery contracts in ADRs 0170 and 0223. LinkThread owns link.heartbeat. Performance work stays separate.

## Acceptance

- Stop outbound commands after an embedded fault. Preserve and report the first cause once. A fresh connection on the same core must take new input with no replay.
- Use the real embedded library with dialing disabled. No live character.

## Validation

tests/core_fault_recovery_smoke.gd and tests/core_guard_smoke.gd

## Decisions and evidence

A command between simulated faults reached the stream. The second fault replaced the first close reason and both were logged. No concurrent ownership or destructor failure reproduced. Offline baseline at 0229d54f3f, storage/agy-stage-b/repro/core_fault_recovery_smoke.log.
