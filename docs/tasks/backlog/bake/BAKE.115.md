---
id: "BAKE.115"
kind: "bake"
status: "open"
priority: "P1"
area: "perf"
renamed_from: ["PERF.124"]
owner: "unassigned"
verification: {"measurement": "Measure records read, calls scheduled, outputs offered and changed per step for each variant and a clean run on the same input.", "scenario": "Check deletion, undo and interrupted retry against a clean bake. Unchanged replay schedules no work."}
topic_plan: "docs/plan/bake-track.md"
fast_check: "Change one raw field, remove an exit and move a last member between two frames on separate fixtures. Assert old and new reader sets."
deep_check: "Use one private map variant at a time. Compare layout, edges, affected terrain, props and static records with clean results. Stop at the first unexplained full pass, fix it, resume and undo."
---

# BAKE.115 — Route raw room and frame membership edits to old and new neighbours
## Goal and scope

The measured one-cell moves used layout overrides within existing portal frames. They do
not prove local processing for a change to the map seed, a shared floor or a room crossing a frame
boundary. For example, `bake/props/transform_props.py:wakes` requests every call on a `room.rr`
change. Trace one changed raw record from ingestion through layout, edges, surface consumers and static
tiles. Keep the existing room, portal and terrain rules. No permanent map change is requested.

Part of the [Bake reshaping plan](../../../plan/bake-track.md#queue-follow-up). The user requested
these follow-ups on 2026-12-15 after the single-edit and code-change trials. ADR 0362 applies.

## Acceptance

- A local raw room edit with unchanged connectivity wakes only readers of its changed fields. Record the input block read, rooms visited and work scheduled at each step. No full map scan to discover the edited key.
- Moving between frames or changing a neighbour invalidates both former and current readers, including an emptied cell, a removed exit and a previously absent neighbour. Delete obsolete pieces and recover them on undo.
- Exercise a surface move and a shared-floor change. Bound work by the actual dependency closure. If a global calculation is necessary, name the dependency, demonstrate the reason and keep unrelated steps reusable.

## Validation

Extend tests/test_ingest.py, tests/test_edges_frames.py, tests/test_local_edges.py and tests/test_room_tiles.py.

Change one raw field, remove an exit and move a last member between two frames on separate fixtures. Assert old and new reader sets. Use one private map variant at a time. Compare layout, edges, affected terrain, props and static records with clean results. Stop at the first unexplained full pass, fix it, resume and undo.

## Decisions and evidence

Baseline from BAKE.109 at `099323a271`. See the [trial evidence and test conditions](../../../plan/bake-track.md#queue-follow-up).
The measurements describe the original problem. Acceptance depends on correctness and work avoided, with timings recorded on comparable inputs.
