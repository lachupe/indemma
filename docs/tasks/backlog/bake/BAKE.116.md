---
id: "BAKE.116"
kind: "bake"
status: "open"
priority: "P1"
area: "perf"
renamed_from: ["PERF.125"]
owner: "unassigned"
verification: {"measurement": "For each variant report selected steps, solves, joins, paint tiles read and elapsed time. Export-only edits cause zero terrain calculations.", "scenario": "Prove a real changed calculation reaches its readers and a missing record rebuilds safely, including restart after interruption."}
topic_plan: "docs/plan/bake-track.md"
fast_check: "Exercise isolated exporter, diagnostic, local and shared calculation edits. Check both false invalidation and stale reuse."
deep_check: "Warm one private baseline. Apply and undo each code variant separately, executing the affected steps. Compare files, manifest and verification with a clean build and check the next unchanged run."
---

# BAKE.116 — Keep Land, World and paint calculations when only exporter code changes
## Goal and scope

During a code migration involving an exporter, Land took 416 seconds and World 504.
All 17 surface outputs stayed equal. Paint replayed 2,263 cached tiles. Isolate which recorded file
or shared input caused each replay before changing the dependency boundary. This is separate from
the unchanged-input release check in BAKE.109. Keep `room.floor` in `bake/land/story.py` and preserve
the actual executed dependencies of each calculation under ADRs 0314, 0324 and 0362.

Part of the [Bake reshaping plan](../../../plan/bake-track.md#queue-follow-up). The user requested
these follow-ups on 2026-12-15 after the single-edit and code-change trials. ADR 0362 applies.

## Acceptance

- With fixed data, change only an exporter. Run that exporter and any required bookkeeping. No surface solves, joins or paint tile replay when their inputs and calculation code are unchanged.
- Separately change a diagnostic, a step-local rule and a genuinely shared calculation. Record which steps start and why. A shared calculation must reach every actual reader, including helper and worker calls.
- Propagate changed payloads only. Equal results do not invalidate downstream geometry. A missing code record or an incompatible cache must cause an explicit safe rebuild.

## Validation

Extend tests/test_code_ran.py, tests/test_bake_replay_keeps.py and tests/test_step_folders.py.

Exercise isolated exporter, diagnostic, local and shared calculation edits. Check both false invalidation and stale reuse. Warm one private baseline. Apply and undo each code variant separately, executing the affected steps. Compare files, manifest and verification with a clean build and check the next unchanged run.

## Decisions and evidence

Baseline from BAKE.109 at `099323a271`. See the [trial evidence and test conditions](../../../plan/bake-track.md#queue-follow-up).
The measurements describe the original problem. Acceptance depends on correctness and work avoided, with timings recorded on comparable inputs.
