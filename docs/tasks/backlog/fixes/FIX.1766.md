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
review: {"reviewer": "Codex second_b", "model": "gpt-6.3-astra high", "day": "2026-12-26", "sha": "328570f46f83", "verdict": "land", "check": ["core_fault_recovery_smoke"], "source": "storage/agy-stage-b/second-b.md after review-b.md, offline reproduction at 0229d54f3f in storage/agy-stage-b/repro", "topic": {}, "recorded_by": "01a2af9d-7834-72a1-b37a-bdfb61c122b3"}
implementers: ["01a2af9d-7834-72a1-b37a-bdfb61c122b3", "AGY Stage B"]
stage: "handed-over"
branch: "fix/agy-stage-b@328570f46f8340b32f9919a9bf28ae73d1dda6c9"
worktree: "mume3d-agy-stage-b"
stage_note: "Offline failures reproduced on 0229d54f3f then passed with rebuilt mumecore_godot, uncached landing gate all 10 Godot and 11 Python modules passed. Logs storage/agy-stage-b/gate."
assignment: {"session": "01a2af9d-7834-72a1-b37a-bdfb61c122b3", "name": "AGY Stage B", "machine": "archalpha", "worktree": "mume3d-agy-stage-b", "branch": "fix/agy-stage-b@328570f46f8340b32f9919a9bf28ae73d1dda6c9", "started": "2026-12-26T02:23:52Z"}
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

## Independent review 2026-12-26 · 328570f46f83 · Codex second_b

- reviewer: Codex second_b
- model: gpt-6.3-astra high
- day: 2026-12-26
- sha: 328570f46f83
- verdict: land
- check: core_fault_recovery_smoke
- source: storage/agy-stage-b/second-b.md after review-b.md, offline reproduction at 0229d54f3f in storage/agy-stage-b/repro
- recorded_by: 01a2af9d-7834-72a1-b37a-bdfb61c122b3
