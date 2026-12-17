---
id: "FIX.1224"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.1224 — test_godot_slot test_stagger fails the landing gate on timing (1.91 s < 1.95 s)
## Goal and scope

Request: coordinator finding, 2026-12-17. Package bake1217v (FIX.462 + FIX.484) failed its land quick gate at 12:05
on `tests/test_godot_slot.py` `test_stagger`: `AssertionError: 1.9105150699615479 not greater than or equal to 1.95`.
An earlier gate (indemma-gate-1299682) failed the same way with 1.92 s. Neither branch touches tools/godot_slot.sh or the test.
Outcome: the stagger check stops failing a gate on machine load. AGENTS.md principle 2: a timing or load check warns.
Find why the measured gap between two staggered starts comes out shorter than STAGGER (where the start mark is taken
against where godot_slot.sh measures its own stagger), and make the test assert the rule godot_slot.sh actually keeps
(order and spacing as godot_slot.sh records it), not a wall-clock gap measured from the child.
Depends on: none
Constraints: AGENTS.md principles 1 and 2; STAGGER is a machine.conf key (godot_slot.sh).

Fact and owner: tools/godot_slot.sh stagger (`tools/facts.py who tools/godot_slot.sh`).

## Acceptance

- `test_stagger` cannot fail on a loaded machine while godot_slot.sh keeps its stagger.
- A real loss of stagger (two starts at once) still fails.

## Validation

tests/test_godot_slot.py

## Decisions and evidence

Logs: <storage>/tmp/indemma-gate-1186140/python/test_godot_slot.py.log, <storage>/tmp/indemma-gate-1299682/python/test_godot_slot.py.log.
The package was resumed unchanged (resume-bake1217v).

## Handoff / resume

Updated: 2026-12-17 CET
Commit: none
Implemented: nothing
Validation: none
Next action: an owner for the godot_slot tools takes it
Blockers / unverified: none
