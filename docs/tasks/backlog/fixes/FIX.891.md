---
id: "FIX.891"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Coordinator"
stage: "package"
branch: "fix/FIX.891-remote-gate-checkout-1217@2962eaa83f"
stage_note: "gated 2026-12-17 (batch 19); no bake"
---

# FIX.891 — tools/remote_gate.sh cannot run on the test machine: its test checkout ~/mume/indemma-tests does not exist
## Goal and scope

Found by Fable's FIX.821 plan (2026-12-04, <storage>/fix821/WORKER-PLAN.md): tools/remote_gate.sh gates in a test
checkout on the test machine that does not exist there (the indemma-tests folder beside the other checkouts), so it cannot
be used; workers gate in their own worktree instead. Make the tool create or find its checkout (or name the machine.conf
key it reads), or retire it and say so in the manual.

Fact and owner: where a remote gate runs: tools/remote_gate.sh (machine.conf key, docs/manual/tests-and-gates.md).

## Acceptance

- remote_gate.sh runs on a fresh test machine without a hand-made folder, or is removed with its mentions.

## Handoff / resume

Updated: 2026-12-04 CET

## Validation

Named checks: tests/test_remote_gate.py asserts that remote_gate.sh finds or creates its test checkout on a fresh test machine, or the tool is gone with its mentions.

## Fix 2026-12-17 (old bugs batch 19)

Still real on 2026-12-17: the test machine had neither the test checkout nor any folder of that name. remote_gate.sh now makes
a missing test checkout itself, as a detached worktree of the test machine's main checkout (REMOTE_GATE_MAIN, default the
main checkout's folder name under ~/mume) under a lock in its git common dir, readies it with tools/worktree_setup.sh, then
gates as before. tests/test_remote_gate.py: the made checkout (a worktree of the main one, setup once, then the usual
sequence) and the refusal when neither checkout exists. Manual: docs/manual/tests-and-gates.md (remote_gate.sh). No bake.
