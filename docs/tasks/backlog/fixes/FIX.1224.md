---
id: "FIX.1224"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
landed: "3c707077348f 2026-12-17"
implementers: ["db542ac0-5eb8-5e4d-b6e7-e5644d9a611e"]
review: {"reviewer": "fresh reviewer (not named)", "day": "2026-12-17", "sha": "3c70707734", "verdict": "land", "check": ["test_godot_slot.py"], "source": "<storage>/ticket-analysis-1216/landing-bugs-1224-1223-review.md", "landed": "3c707077348f 2026-12-17", "topic": {}, "recorded_by": "de1f7735-7aa1-43a8-b8e6-bbcdf0609d17"}
closed: "2026-12-22"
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
Commit: branch fix/1224-stagger-rule-1217
Implemented: the gap was measured by each child's own `date` after godot_slot.sh had granted the slot, set up its wrappers
(peak_rss.py, taskset, timeout) and exec'd it; that setup differs per process, so two grants 2 s apart could show up 1.9 s
apart in the children. godot_slot.sh now writes the microsecond it granted the slot (the value the stagger counts from,
the same one written to `last-start`) as `granted=` on each runs.log line (`granted=-` for a command that never got one).
test_stagger asserts the recorded grants are at least STAGGER apart (exact, not wall time); the setting test proves the
rule with a `last-start` in the future: off (unset, or STAGGER=0 in the environment) starts at once, STAGGER=2 in
machine.conf holds the command until GODOT_SLOT_WAIT (exit 75, "stagger" named). No wall-clock assertion remains.
Validation: python3 -m unittest tests.test_godot_slot (64 OK); with the stagger check removed both tests fail
(45055 µs < 2000000; 0 != 75).
Next action: land
Blockers / unverified: none
Blockers / unverified: none

## Independent review

Reviewer: a fresh reviewer, 2026-12-17. Judged SHA: 3c70707734. That is the landed commit. Verdict: LAND. Original: <storage>/ticket-analysis-1216/landing-bugs-1224-1223-review.md.

## Independent review 2026-12-17 · 3c70707734 · fresh reviewer (not named)

- reviewer: fresh reviewer (not named)
- day: 2026-12-17
- sha: 3c70707734
- verdict: land
- check: test_godot_slot.py
- source: <storage>/ticket-analysis-1216/landing-bugs-1224-1223-review.md
- recorded_by: de1f7735-7aa1-43a8-b8e6-bbcdf0609d17
