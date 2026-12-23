---
id: "FIX.1339"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "tests/test_godot_slot.py and tests/test_scratch_layout.py pass with and without an agent's environment"}
topic_plan: "self"
fast_check: "tests.test_godot_slot and tests.test_scratch_layout pass"
deep_check: "The same two with an agent's environment and without one"
landed: "43dd80cfeb61 2026-12-22"
landed_work: "1565c3f21482"
implementers: ["509f6c5f-7a9a-40b3-b8cd-0c577d46a8f3", "Big Stabilization"]
review: {"reviewer": "Stabilize evidence review, Sonnet worker list 02", "model": "Claude Sonnet", "day": "2026-12-23", "sha": "53801977dd", "verdict": "land", "check": ["test_godot_slot.py", "test_scratch_layout.py"], "source": "storage/topics/stabilize-1223/verdicts-02.md; the named tests ran green on 53801977dd on 2026-12-23", "landed": "43dd80cfeb61 2026-12-22", "topic": {}, "recorded_by": "unregistered"}
closed: "2026-12-23"
---

# FIX.1339 — test_godot_slot is red on main and the whole verifier never runs it: the session scratch folders changed what machine_export answers
## Goal and scope

Request: the coordinator, 2026-12-21, corrected the same day: scoping every run, plain shells as `manual`, is deliberate, so that
tools/sweep_scratch.py can clean up per session. "That design stands."
Cause: tests/test_godot_slot.py did not follow the scratch rule of 0bec167298 and still expected the bare folder of
machine.conf. The scoping is right.
Outcome: the test controls the rule's inputs and is green whoever runs it. tools/lib/machine.sh is unchanged from main.
Depends on: none. On FIX.1310's branch, whose gate runs this on-demand test.

Fact and owner: no row in docs/contracts/facts.json; tools/lib/machine.sh (scratch_scoped_path) decides it.

## Acceptance

- Without an agent mark the tests expect `<base>/manual/<worktree>/<ticket>`, with one the agent's own folder.
- tests.test_godot_slot passes with an agent's environment and without one.

## Validation

tests/test_godot_slot.py, tests/test_scratch_layout.py

## Evidence 2026-12-21

On f8f05de054, tests/test_godot_slot.py MachineLib.test_machine_export_resolves_every_key_with_its_default fails: SCRATCH reads /x/y/claude/WORKTREE/TICKET, the test expects /x/y. Likely since 0bec167298 (scratch under storage/tmp/agent/session/ticket, 2026-12-20). Fails with and without the session's own environment keys unset. The verifier run of f8f05de054 (verify030rt) has no log for test_godot_slot.py, so 'fast 572 of 572' did not include it: find why it is left out and which other test files are. Found by the FIX.1310 worker; that branch edits the same test file but leaves this failure alone.

## Correction 2026-12-21

The verifier leaves test_godot_slot.py out by design: tests/python_on_demand.txt:13 lists it, so 'fast 572 of 572' is right. What remains: the test is red on main since the scratch folder change and nobody sees it, because an on-demand test runs only when someone asks. Scope: make the test expect the session scratch folder rule (or run with none), nothing about the verifier.

## Handoff 2026-12-21

Done on fix/1310-slot-memory-1221@27d564f09c, own commit, not gated. The tool changed too: a shell without an agent now gets the configured folder instead of base/manual/worktree/ticket. tests.test_godot_slot exit 0 with an agent's environment and exit 0 without; test_scratch_layout and test_machine likewise. bake/needs.py: fresh. Waits for quick_gate.sh --landing.

## Correction of the handoff, 2026-12-21

The tool change of 27d564f09c is taken back on the branch, tip 41785ea947; machine.sh equals main. Only tests changed. tests.test_godot_slot and tests.test_scratch_layout exit 0 with an agent's environment and without. The Changelog trailer of 27d564f09c is wrong and must not be published. Waits for quick_gate.sh --landing.

## Independent review 2026-12-23 · 53801977dd · Stabilize evidence review, Sonnet worker list 02

- reviewer: Stabilize evidence review, Sonnet worker list 02
- model: Claude Sonnet
- day: 2026-12-23
- sha: 53801977dd
- verdict: land
- check: test_godot_slot.py, test_scratch_layout.py
- source: storage/topics/stabilize-1223/verdicts-02.md; the named tests ran green on 53801977dd on 2026-12-23
- recorded_by: unregistered
