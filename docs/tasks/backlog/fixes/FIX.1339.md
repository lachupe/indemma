---
id: "FIX.1339"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Big Stabilization"
verification: {"test": "tests/test_godot_slot.py and tests/test_scratch_layout.py pass with and without an agent's environment"}
topic_plan: "self"
fast_check: "tests.test_godot_slot and tests.test_scratch_layout pass"
deep_check: "The same two with an agent's environment and without one"
implementers: ["509f6c5f-7a9a-40b3-b8cd-0c577d46a8f3", "Big Stabilization"]
stage: "in-progress"
branch: "fix/1310-slot-memory-1221"
worktree: "mume3d-f1310"
assignment: {"session": "509f6c5f-7a9a-40b3-b8cd-0c577d46a8f3", "name": "Big Stabilization", "machine": "archalpha", "worktree": "mume3d-f1310", "branch": "fix/1310-slot-memory-1221", "started": "2026-12-21T21:10:16Z"}
---

# FIX.1339 — test_godot_slot is red on main and the whole verifier never runs it: the session scratch folders changed what machine_export answers
## Goal and scope

Request: the coordinator, 2026-12-21, after the FIX.1310 worker found the red test: "make the tests hold the rule both ways: a
plain shell with no agent gets the configured folder, an agent session gets its own folder below it."
Outcome: tests/test_godot_slot.py is green whoever runs it, and tools/lib/machine.sh follows that rule. Nothing about the verifier.
Depends on: none. On FIX.1310's branch, whose gate runs this on-demand test.
Constraints: scratch layout of 0bec167298 for agent sessions stays; SCRATCH given in the environment is used unchanged.

Fact and owner: no row in docs/contracts/facts.json; tools/lib/machine.sh (scratch_scoped_path) decides it.

## Acceptance

- A shell without an agent mark gets the SCRATCH folder of machine.conf, or the default storage/tmp.
- An agent session gets `<base>/<agent>/<session>/<ticket>`.
- tests.test_godot_slot passes with an agent's environment and without one.

## Validation

tests/test_godot_slot.py, tests/test_scratch_layout.py

## Evidence 2026-12-21

On f8f05de054, tests/test_godot_slot.py MachineLib.test_machine_export_resolves_every_key_with_its_default fails: SCRATCH reads /x/y/claude/WORKTREE/TICKET, the test expects /x/y. Likely since 0bec167298 (scratch under storage/tmp/agent/session/ticket, 2026-12-20). Fails with and without the session's own environment keys unset. The verifier run of f8f05de054 (verify030rt) has no log for test_godot_slot.py, so 'fast 572 of 572' did not include it: find why it is left out and which other test files are. Found by the FIX.1310 worker; that branch edits the same test file but leaves this failure alone.

## Correction 2026-12-21

The verifier leaves test_godot_slot.py out by design: tests/python_on_demand.txt:13 lists it, so 'fast 572 of 572' is right. What remains: the test is red on main since the scratch folder change and nobody sees it, because an on-demand test runs only when someone asks. Scope: make the test expect the session scratch folder rule (or run with none), nothing about the verifier.

## Handoff 2026-12-21

Done on fix/1310-slot-memory-1221@27d564f09c, own commit, not gated. The tool changed too: a shell without an agent now gets the configured folder instead of base/manual/worktree/ticket. tests.test_godot_slot exit 0 with an agent's environment and exit 0 without; test_scratch_layout and test_machine likewise. bake/needs.py: fresh. Waits for quick_gate.sh --landing.
