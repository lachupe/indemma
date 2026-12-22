---
id: "BAKE.112"
kind: "bake"
status: "open"
priority: "P1"
area: "perf"
renamed_from: ["PERF.121"]
owner: "unassigned"
verification: {"measurement": "Report edits schedule zero room decisions. Record contributions read, outputs changed and elapsed time.", "scenario": "Interrupt before commit and verify that retry applies the pending contribution once."}
topic_plan: "docs/plan/bake-track.md"
fast_check: "Change the aggregation rule on a warm fixture and fail if Baker.room runs. Check a last-use removal and a true decision edit."
deep_check: "Repeat the counting edit and well suppression in mm:103031 on the same input. Compare room records, explanations and report with a full decision pass before and after undo."
---

# BAKE.112 — Rebuild the prop report from saved counts without deciding room props again
## Goal and scope

A test changed the guard for retaining a counter in `bake/props/prop_queue.py:adjust` from
`if uses + sign` to `if uses + sign > 0`. The driver discarded the shared code key, ran 30,057 room
decisions plus the report and offered 90,173 outputs in 33 seconds. None changed. Each saved room
context already contains its contribution. Give aggregation its own code dependencies and reuse those
contributions. Keep `prop.room` decisions in `bake/props/decide.py`.

Part of the [Bake reshaping plan](../../../plan/bake-track.md#queue-follow-up). The user requested
these follow-ups on 2026-12-15 after the single-edit and code-change trials. ADR 0362 applies.

## Acceptance

- Changing only the counter calculation makes zero room decisions and rewrites no room explanations or contexts. Rebuild only the affected totals and report, with the same result as a fresh calculation.
- Change a counting rule that actually changes the report. Deliver the new report without waking placement or geometry readers. A real prop decision change must still invalidate the affected decisions.
- Subtract a removed room’s contribution exactly once, including the last use of a category. Undo and retry after interruption restore correct totals. An unchanged pass reads no contributions.

## Validation

Extend tests/test_props_step.py and tests/test_transform_rules.py.

Change the aggregation rule on a warm fixture and fail if Baker.room runs. Check a last-use removal and a true decision edit. Repeat the counting edit and well suppression in mm:103031 on the same input. Compare room records, explanations and report with a full decision pass before and after undo.

## Decisions and evidence

Baseline from BAKE.109 at `099323a271`. See the [trial evidence and test conditions](../../../plan/bake-track.md#queue-follow-up).
The measurements describe the original problem. Acceptance depends on correctness and work avoided, with timings recorded on comparable inputs.
