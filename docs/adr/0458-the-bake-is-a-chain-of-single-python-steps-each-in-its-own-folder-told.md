# 0458 — The bake is a chain of single Python steps, each in its own folder, told by the step before it what changed
Status: accepted
Date: 2026-12-21   Decided by: the user (source decisions 2026-12-11 to 2026-12-15)
Tags: bake, architecture, store, perf, process   Tickets: FEAT.517, FEAT.586, FEAT.604, PERF.79

Note: Accepted (merges three accepted decisions; no new rule).

## Evidence
- 2026-12-11 (0328): "inputs -> transformator -> output / transformators in python / intermediate steps fully in database, not as files,
  not as json files / all steps fully resumable / all steps support per-edit processing / only in the end we start exporting binary
  files, which are optimized to be inhested by the game. (...) No jsons, not temporary outputs in json or bin"
- 2026-12-11 (0346): "They NEVER read outside of them, they NEVER write outside of them. no copying of output of step 5 into input of
  step 3"
- 2026-12-15 (0362): "each next step KNOWS what to do based on the previous steps outputs. No scanning, no recalculating to find out that
  something did not change"; "i have to be able to just say - recalculate step (or from step) X"; "This path only calculation
  shouldn't make the full map re-layout much slower though"

## Decision
**A step** (from 0328)
1. A step reads its inputs (the map, the overlays, the data files, other steps' pieces) and writes pieces, keyed so that an edit wakes only
   the pieces it touches. It never writes a file another step reads and never rewrites another step's output.
2. Steps are Python. A step still in Godot is migrating: it hands its result to its Python driver through one scratch home,
   `paths.handover(step)`: made at the step's start, deleted at its end, read by no other step, never kept, ignored by the read recorder.
   Godot writes no store.
3. Every step is single and resumable alone: its own release tag, its own row in `bake/folders.json`, its own record in `step_run`.
   Freshness is that record and the pieces' content keys. No second key scheme: no file caches with their own freshness rules, no
   input-file hashes beside the record.
4. Only the exporters at the end write files, and only files the game reads: binary, made to be ingested whole or searched and loaded in
   parts (index tables, not JSON headers). An exporter writes nothing when its pieces did not change.

**Its folder** (from 0346)
5. Each release step runs in `<work>/<tag>/` with `in/` (read-only links to the declared files of earlier steps' `out/`), `out/`, `tmp/`,
   `step.log` and `done.json`. Its reads, writes, piece kinds and data files are declared once, in `bake/recipe.py` (Code) and
   `bake/folders.json`.
6. `bake/step_folders.py check()` fails the step, naming the file, when it touched or read anything outside its folder, left an undeclared
   file, missed a declared one, or wrote an undeclared piece kind. Data only moves forward. Derived
   inputs are made by bake steps, not committed; found.json and readings_sides.json are authored and committed (ADR 0462).
7. A step whose code, knobs, inputs and read kinds are unchanged is kept, not run.
8. Outside the rule: step 11 (placing the release into data/world) and 12 (store push).
9. Stage 2 (approved 2026-12-12): step 7 keeps planes and faces together; then five steps, each with its own run record: paint
   (`7p`), ring gates (`7v`), cover and ground field (`7c`), side pieces (`7s`), cave shell and play zones (`7k`).

**What an edit costs** (from 0362)
10. Ingest source files once per run. Each consumer owns a cursor and reads the additions, replacements and removals since it. Index
    dependencies so a change finds its readers directly. Account for absence, neighbours, and old and new membership.
11. A producer commits its results, dependency updates and cursor together. A partial checkpoint may preserve work while the previous
    completed cursor still identifies what must be consumed.
12. On unchanged input, decide to skip before starting the transformer. On edits, feed the affected calculations and propagate only changed
    payloads. Scope a file dependency to the file the consumer uses. Receipts, diagnostics and scheduling state stay private. A
    genuinely global dependency must be named and justified.
13. Keep the calculation in the step's folder; keep orchestration and storage out of calculation keys. Move any calculation still in a
    tool into its owner before dropping its dependency. A tool edit alone should cost no bake.
14. Support ordinary resume, forced recalculation of one step and forced recalculation of a suffix. Keep unrelated completed work.
    Validate prerequisites before forgetting results. Recalculation ends before placement or publishing.

## Why
"a small map edit costs a small bake". Files, JSON and whole-map programs make every edit cost the whole stage, and steps that rewrite
each other's files cannot be kept or resumed.

## Consequences
- Measure records visited, work scheduled, outputs offered and actual payload changes separately. Check an edit, its undo, deletion,
  interruption and unchanged replay against clean results. A warm run scanning a table to select its work still needs conversion
  (PERF.79). Test code edits separately from data edits; check both the full recalculation time and a single edit's cost on
  the same map. (from 0362)
- The migration is open (docs/plan/bake-track.md): some steps still write files other steps
  read. The file-copy keep is gone; the resume's file sums go once every step's output is pieces. Open: which game files keep a JSON form
  for tools. (from 0328)
- The store: ADR 0472. The keys: ADR 0459, ADR 0460. When a bake runs is a process decision.

## Replaces
- 0328: carried in 1-4; its decision 5 in ADR 0459. Dropped: the migration order (docs/plan/bake-track.md holds it).
- 0346: carried in 5-9. Its "one writer a kind" is in ADR 0472. Dropped: steps 1 and 1s from the exemptions (0352 removed
  them).
- 0362: carried in 10-14; its rule on recorded callers in ADR 0459. Dropped: the measured example.

## Sources
ADRs 0328, 0346, 0362; `bake/recipe.py`, `bake/step_folders.py`, `bake/folders.json`; docs/current/bake-pipeline.md.
