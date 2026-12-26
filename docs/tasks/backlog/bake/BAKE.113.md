---
id: "BAKE.113"
kind: "bake"
status: "open"
priority: "P1"
area: "perf"
renamed_from: ["PERF.122"]
owner: "unassigned"
verification: {"measurement": "Report groups selected, decoded and copied, bytes written and phase times before and after. No unaffected group is recomputed.", "scenario": "Interrupt assembly, resume and compare both files with a clean build including the empty-storey case."}
topic_plan: "docs/plan/bake-track.md"
fast_check: "Move the only side out of a storey and compare the resulting ranges with a complete assembly. Reject unrelated side decoding."
deep_check: "Replay rooms 101424 and 3980 separately. Compare the side and frame files, headers and ranges with clean exports on each move and undo. Include a shared rule change."
---

# BAKE.113 — Reassemble only affected side records after a local frame edit (7s)
## Goal and scope

A tower move took 48.69 seconds in step 7s and the mound move took 62.65. The tower needed
one frame and three storeys. All 14,053 first-pass results and 72 laid groups were reused. Measure
loading, preparation, assembly and writing separately before attributing the difference to one operation.
Keep `side.what_stands` in `bake/side_pieces/side_compose.py`. This work concerns the queue and final
assembly in `side_keys.py`, `side_frames.py` and `side_pieces.py`, with no change to wall rules.

Part of the [Bake reshaping plan](../../../plan/bake-track.md#queue-follow-up). The user requested
these follow-ups on 2026-12-15 after the single-edit and code-change trials. ADR 0362 applies.

## Acceptance

- For an isolated frame move, find affected frames, storeys and tile ranges from the queue. Do not decode every unchanged side or rebuild the world census to select work.
- Retain untouched encoded groups. Account for old and new ranges, changed offsets, removals and empty storeys. Distinguish unavoidable final file copies from side calculations.
- A real change to a shared side rule still reaches its readers. An unrelated local move leaves them asleep. No change means no assembly or write.

## Validation

Extend tests/test_side_keys.py and tests/test_side_frames.py.

Move the only side out of a storey and compare the resulting ranges with a complete assembly. Reject unrelated side decoding. Replay rooms 101424 and 3980 separately. Compare the side and frame files, headers and ranges with clean exports on each move and undo. Include a shared rule change.

## Decisions and evidence

Baseline from BAKE.109 at `099323a271`. See the [trial evidence and test conditions](../../../plan/bake-track.md#queue-follow-up).
The measurements describe the original problem. Acceptance depends on correctness and work avoided, with timings recorded on comparable inputs.

## Local reassembly edge case from BAKE.216, 2026-12-26

A synthetic world gains its first footprint. A distant retained first-pass candidate omits off_building_rows while a clean build adds the count with value zero (side_small.py, off_rows). Reproduced on b39b2e307a and the dependency split. Frame records and packed game files match. Moving an existing footprint matches even internal bytes. Include first and last footprint as accounting cases when comparing local reassembly. Arch evidence under storage/topics/performance-laptop-1226/build345/ in 216-base.log, 216-local-replay.log and 216-shift.log.
