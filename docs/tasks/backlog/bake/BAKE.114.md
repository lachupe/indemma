---
id: "BAKE.114"
kind: "bake"
status: "open"
priority: "P1"
area: "perf"
renamed_from: ["PERF.123"]
owner: "unassigned"
verification: {"measurement": "Count rows visited, encoded and copied, final bytes written and time in each exporter. No unaffected row is recalculated.", "scenario": "Restart after a partial export and verify ordering, endpoints, overlay precedence and the manifest against clean results."}
topic_plan: "docs/plan/bake-track.md"
fast_check: "Insert and remove a variable-length way and change an overridden overlay field. Check which rows were requested and which changed."
deep_check: "Run both portal moves and a layer-only edit through the actual readers. Compare exported bytes and decoded values against a full export, then undo and replay unchanged."
---

# BAKE.114 — Reuse unchanged way and overlay records during export (8w and 8)
## Goal and scope

The tower and mound moves changed only three and 58 way rooms respectively. Combined way
export still took 6.34 and 8.40 seconds. Layout and combined overlay took 12.73 and 17.96 seconds.
Separate the cost of calculating rows from encoding, copying and writing the final file. Preserve
`way.pieces_export` in `bake/ways/way_export.py:export` and the layer precedence of `overlay.merged`.
Keep the existing client format. Room tile packing belongs to BAKE.111.

Part of the [Bake reshaping plan](../../../plan/bake-track.md#queue-follow-up). The user requested
these follow-ups on 2026-12-15 after the single-edit and code-change trials. ADR 0362 applies.

## Acceptance

- Use changed keys and removals to identify affected records without walking all ways or overlay rooms. A change to a hidden layer that leaves the merged value equal sends no payload change downstream.
- Reuse unchanged encoded records. Cover insertions, deletions, variable-length replacements and ordering changes. Explain and measure any required whole-file copy separately.
- An edit that changes only overlay data leaves the way export untouched. A way edit updates both ends where needed. Repeating unchanged writes neither file.

## Validation

Extend tests/test_way_pieces.py, tests/test_layout_pieces.py and tests/test_baked_layout_pieces.py.

Insert and remove a variable-length way and change an overridden overlay field. Check which rows were requested and which changed. Run both portal moves and a layer-only edit through the actual readers. Compare exported bytes and decoded values against a full export, then undo and replay unchanged.

## Decisions and evidence

Baseline from BAKE.109 at `099323a271`. See the [trial evidence and test conditions](../../../plan/bake-track.md#queue-follow-up).
The measurements describe the original problem. Acceptance depends on correctness and work avoided, with timings recorded on comparable inputs.
