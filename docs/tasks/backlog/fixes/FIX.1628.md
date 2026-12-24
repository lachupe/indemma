---
id: "FIX.1628"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "mume-3b"
verification: {"scenario": "A run books its peak plus 5 percent and one that does not fit still waits"}
topic_plan: "self"
fast_check: "tests/test_slot_charge.py"
deep_check: "tests/test_godot_slot.py"
review: {"reviewer": "indemma-reviewer", "model": "claude-opus-5-5", "day": "2026-12-24", "sha": "07f86c092b0d", "verdict": "land", "check": ["test_slot_charge.py", "test_godot_slot.py"], "source": "review subagent of session 6d2c645e, 2026-12-24", "topic": {}, "recorded_by": "6d2c645e-82cd-5782-bf61-bb64d6b953c1"}
implementers: ["6d2c645e-82cd-5782-bf61-bb64d6b953c1", "mume-3b"]
stage: "baking"
branch: "fix/slot-margin-1224@07f86c092b"
worktree: "mume3d-slot-margin-1224"
stage_note: "package nb1228"
assignment: {"session": "6d2c645e-82cd-5782-bf61-bb64d6b953c1", "name": "mume-3b", "machine": "archalpha", "worktree": "mume3d-slot-margin-1224", "branch": "fix/slot-margin-1224@07f86c092b", "started": "2026-12-24T00:32:41Z"}
---

# FIX.1628 — Godot slots book 15 percent over a run's peak and runs wait while memory is free
## Goal and scope

Request: the user, 2026-12-23, "I guess slots need to be optimized a bit", then "Ok, do it" to lowering the booking margin.
Outcome: a Godot run books its largest recent peak plus 5 % (was 15 %). The budget, the slot count, the failed-run rule
and the bake pools' own margin (`bake/shared/pool_size.py`) stay.
Constraints: the memory rules of `tools/godot_slot.sh` (docs/manual/store-and-machine.md, Godot slots and memory).

## Acceptance

- The charge is peak x 1.05 rounded up to a tenth of a GB; a command never measured is still charged `GODOT_SLOT_GB`.
- A command that no longer fits beside the holders still waits.

## Validation

`tests/test_slot_charge.py`, `tests/test_godot_slot.py`.

## Decisions and evidence

- Rented machine, 2026-12-23: about 80 % of the head-of-queue wait messages said the booking budget was full; 53 GB booked
  while 26-36 GB was in use.
- Passed runs above their booking, replayed over `godot-slots/runs.log`: test machine (20696 runs) 5.0 % at 15 %, 7.6 % at
  5 %, above by more than 1 GB 362 -> 473; rented machine (1232 runs) 6.6 % -> 9.9 %, above 1 GB 49 -> 56. The second rule
  (available memory less what holders still owe) is unchanged.
- Not done: raising the budget (two whole-map runs were already killed for memory there).

## Independent review 2026-12-24 · 07f86c092b0d · indemma-reviewer

- reviewer: indemma-reviewer
- model: claude-opus-5-5
- day: 2026-12-24
- sha: 07f86c092b0d
- verdict: land
- check: test_slot_charge.py, test_godot_slot.py
- source: review subagent of session 6d2c645e, 2026-12-24
- recorded_by: 6d2c645e-82cd-5782-bf61-bb64d6b953c1
