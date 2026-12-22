# 0290 — A shared red is the same failing checks, not only the same test
Status: superseded by 0513
Date: 2026-12-07   Decided by: the laptop coordinator and the Bake reshaping coordinator (the ADR 0285 follow-up, agreed 2026-12-07)
Tags: landing, tests, process   Tickets: FIX.981   Amends: 0285

## Context
ADR 0285 lets a gate pass a landing when its only reds are reds main's stored result also has, compared by test name. On 2026-12-07
package nb1207e's gate accepted ground_edges_smoke as main's red: main's failed for "A room and a footprint stand apart only across a
side the bake closes", the bake's for "No seam between open grounds within 2.0: room|foot (1)", a new fault (FIX.971's order).

## Decision
Main's stored result and a gate's record keep each red's failing checks (the name before the numbers: a Godot test's "FAILED CHECK:
<name>: ...", a Python test's "FAIL:/ERROR: <test>"), read from the test's log (tools/gate_results.py checks_of()). A red is shared only
when its failing checks are main's; a red main has under the same name for other checks stops the landing, and the line names both
(main's checks, this gate's). A main result stored before the checks were kept is compared by name until the next is stored.

## Consequences
tools/gate_results.py compare() returns the changed reds; the gate record carries `failed_checks` and `changed_reds`; accepted() refuses
a changed red. tests/test_gate_results.py holds the rule.
