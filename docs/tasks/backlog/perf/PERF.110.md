---
id: "PERF.110"
kind: "perf"
status: "done"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
closed: "2026-12-16"
---

# PERF.110 — Bake step 3 (edges) cold run in parallel: 813 s in one process
## Goal and scope

Step 3 (edges) took 812.8 s from an empty store on 2026-12-12: 343,251 outputs computed in one process (`bake/edges/per_room.py`, one call for the whole map). Warm it reuses pieces (41 s). Run the cold computation per room on the worker pool. Part of FEAT.586 (the bake is Python; the bake reshaping track, docs/plan/bake-track.md).


## Acceptance

- Step 3 cold under 3 minutes on arch with BAKE_WORKERS; the same pieces and edges.json.gz bytes.

## Validation

The step's own `python3 -m bake.step_folders try TAG`, then the quick gate; the batch's release bake.

## Decisions and evidence

Cold times: docs/current/bake-pipeline.md, The release steps, one by one (2026-12-12).

## Handoff / resume

Updated: 2026-12-13
Commit: branch perf/110-edges-parallel (code_ran fix, per-room pool, the edges worker budget)
Implemented: a whole run of bake/edges/per_room.py (cold, code changed) goes per room on piece_runner.compute (a room's unit: the record
units of the records whose face a is the room, then its room unit; the parent runs frames, facts and sums and checks.found on the records'
raw edges the units return). Records.record() answers by order (itself in progress, earlier final, later raw), so a forked chunk that
starts mid-order emits what the in-order run emits. Warm runs keep their one-process path. The root of most of the 813 s was the code
record, not the step: every memo miss restarted bake/shared/code_ran.py's events and each function's next start walked the stack for every
record already holding it (each id() also running the read recording's audit hook); _started now skips a record that holds the code.
Validation: `step_folders try 3` from step 3's rows emptied: ran in 139.7 s (pool 56.1 s on 12 workers, worker peak 1660 MB), against
811 s on 2026-12-12 and 435 s with the pool before the code_ran fix; edges.json.gz the same bytes as the 12-12 run's, all 343,251 pieces
the same hashes. tests/test_edges_per_room.py: a pooled whole run equals the run in one process.
Next action: land with the batch; the release bake confirms the time.
Blockers / unverified: every builtins.id audit event (deepcopy, id() keys) runs the read recording's Python hook under a step record;
not measured alone, a ticket if it shows.

## Closure on 2026-12-16

cd3b3eb2f8 parallelized the cold edge calculation. The recorded 139.7 s empty-step comparison preserved all 343,251 hashes and the compressed edge file. The cold release in <storage>/packages/perf791215/land.log took 98 s for step 3, below the 180 s target. The unchanged replay took 1 s. The separate audit hook cost does not affect the acceptance threshold.
