---
id: "PERF.110"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
---

# PERF.110 — Parallelize the cold edge calculation in step 3
## Goal and scope

Step 3 took 812.8 s cold. `bake/edges/transform_edges.py` calls `per_room.run()`, which processes
records, rooms and frames serially. Profile and parallelize independent work with `bake/shared/piece_runner.py`.
This implements the edge work in [PERF.48, Order after the Fable review](PERF.48.md#order-after-the-fable-review-2026-12-01-docstasksbake-speedfable-reviewmd-supersedes-the-plans-order)
under FEAT.586.

## Acceptance

- Require identical edge decisions, keys, payloads, recorded dependencies and edge table contents from
  serial and pooled runs regardless of scheduling. Keep one writer and deterministic assembly. Compare
  decompressed `edges.json.gz` bytes for parity during migration. FEAT.586 moves consumers to pieces
  and limits file output to final game binaries.
- Target **under three minutes cold on the test machine**. Report serial and pooled times, actual worker
  counts and configuration (`BAKE_PIECE_WORKERS` override or `BAKE_JOBS` from machine settings).
  Parity gates correctness. Missing the speed target is a warning.

## Validation

Set `work` to a prepared scratch run through 3l with its matching store. Use separate copies of that
starting state for the serial and pooled trials.

```sh
python3 -m bake.step_folders try 3 --work="$work"
```

Measure one worker and the pool from equivalent cold edge stores on the same inputs. Compare all outputs
against the serial reference, then check a local edit, including effects on shared edges and frames.

Run the Python rule tests and quick gate. For FEAT.586 the coordinator compares a cold release with the same-input
whole-map reference, replays unchanged inputs with no recomputation, then checks a one-room edit against a clean
bake of the edit. Record which pieces changed. Timings are advisory.

## Decisions and evidence

Cold times come from [The release steps, one by one](../../../current/bake-pipeline.md#the-release-steps-one-by-one-measured-2026-12-12) (2026-12-12).

## Handoff / resume

Updated: 2026-12-13
Commit: none
Implemented: nothing yet
Validation: none
Next action: start when the track takes it
Blockers / unverified: none
