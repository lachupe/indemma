---
id: "PERF.120"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Reduce worker queue delay and elapsed time under comparable load while preserving coverage and machine limits"}
topic_plan: "docs/plan/fast-loop-tests.md"
fast_check: "Check slot admission and refusal with controlled concurrent requests"
deep_check: "Compare identical worker runs and competing jobs under idle and contended conditions, recording queue and execution separately"
---

# PERF.120 — Reduce Godot queue delays in the one-minute worker gate
## Goal and scope

The user on 2026-12-15 requested “Implement the one minute quick gate” and asked to track the remaining
queue delays under [goal 4](../../../plan/goals.md). Reduce the time a worker waits to start Godot when
other jobs are active. Keep equivalent coverage and measure the whole wait seen by the worker.

PERF.119 narrows test selection. This ticket addresses the remaining wait in `tools/godot_slot.sh`.
Trace admission decisions against the settings read by `tools/machine.sh` and the timing evidence from
`tests/run_all.sh`. [FEAT.591](../features/FEAT.591.md) proposes separate queues. Its design and sizes
are undecided. Investigate the cause before choosing a scheduling change.

## Acceptance

- Identify why the worker waits to start compilation and which waits delay completion. Distinguish queue time, actual execution and overlap with Python.
- Compare matching worker runs before and after the change, idle and under comparable contention. Show lower queue delay and elapsed time under contention, and report the gap to the one-minute target.
- Keep the same selected checks and verdicts. A refused slot, timeout or failed check cannot count as a pass.
- Preserve memory, load and thermal limits, exclusive operations, serialized captures and landing progress. Check that improvements do not simply transfer the delay to another queue.

## Validation

Use `test_godot_slot.py` and `test_slot_charge.py` for controlled competing requests, occupied capacity,
release and refusal. Replay a small prop edit and a script change requiring compilation with matching cache
policy and job mix. Record wall time, start waits, test durations and other jobs' progress. Check the worker
verdict and selected tests. A single idle result cannot demonstrate improvement under contention.

## Decisions and evidence

On 2026-12-15 the gate on `a7abb73418` took 225 s. Python passed in 34 s while compilation waited
156 s for a slot. The same 90-path selection took 52 s and 217 s under different loads. The latter waited
93 s for compilation. See `<storage>/perf/one-minute-gate-20261215`, runs `final`, `broad2` and `broad3`.
Waits summed across processes overlap. These are diagnostic observations, not a controlled comparison.

## Handoff / resume

Filed 2026-12-15. First correlate the wait records with admission decisions on the test machine.
The cause and improvement remain unverified. Keep timing as evidence rather than a hard pass threshold.

## Refresh 2026-12-22

The base has changed: gate tokens landed (FIX.899, f95d00e103, 2026-12-17) and the test lists became fixed (ADR 0436). FIX.1310 (slots count memory) is in work. Measure again after it, before any change here.
