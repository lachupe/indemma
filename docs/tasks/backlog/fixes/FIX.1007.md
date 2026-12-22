---
id: "FIX.1007"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "8709a3f2dd55 2026-12-09"
proven: "a987c55e3097 2026-12-09 test_edges_no_land.py"
closed: "2026-12-09"
---

# FIX.1007 — Gates fail when the test machine is busy: a Python test that runs Godot spends its 300 s limit waiting for a slot
## Goal and scope

2026-12-08 evening every gate on the test machine failed on one module, tests/test_edges_no_land.py ("timed out after
300 s"): PERF.61 twice (gates 13850 and 178855), the land placer (3845606). The module runs Godot through
tools/godot_slot.sh; tools/py_tests.sh gives each module PY_TEST_TIMEOUT (300 s) of wall time, and the slot wait (about
94 min that evening, behind a 14 GB full-map batch and the user's game) counts against it. Run alone on the same tree it
passed (job perf61-edges, exit 0 after 5636 s, nearly all of it slot wait).

Root cause to remove: a module's time limit must not include the wait for a Godot slot. Every `# runs: godot` module
is exposed, not only this one.

## Acceptance

- A Python test that runs Godot fails on its own running time, never on the slot wait; a gate on a busy machine passes
  when its tests pass.
- A test proves it on a held slot (no machine state).

## Handoff / resume

Updated: 2026-12-08
Next action: decide where the limit belongs (godot_slot's run timeout for the Godot part, py_tests' limit for the Python
part) and change py_tests.sh / the godot modules' callers accordingly.
