# 0328 — The bake is inputs, Python transformers and pieces in the store; files are written only by the exporters at the end
Status: superseded by 0458
Date: 2026-12-11   Decided by: the user (relayed by the perf session to the Bake reshaping session)
Tags: bake, store, architecture, perf   Tickets: FEAT.517, FEAT.586, PERF.36, PERF.91

## The user's words
> inputs -> transformator -> output
> transformators in python
> intermediate steps fully in database, not as files, not as json files
> all steps fully resumable
> all steps support per-edit processing
> only in the end we start exporting binary files, which are optimized to be inhested by the game. Either as a full file, or to be able to quickly search and load portions.
> No jsons, not temporary outputs in json or bin
> some steps are still godot, we are in the process of migrating.
> all code responsible for one specific step is as independent as possible. Rules and some general math or calculation solutions may be used together, but only where the dependency between them is important.

Earlier, on the ways (2026-12-11): "The pythin scripts must be writing directly into store." On how to get there: "Confirm internally, do not split it into 20 bake and 15 test runs."

## Context
The room tiles step (PERF.36, release step 8t) was found to write its file from Godot JSON lines, the whole map every run, without the
piece store. A read-only review of every release step against these words (storage/bake-review-1211/REVIEW.md, 2026-12-11) found the
same gap in the two big stages (tools/world_bake.py), in 14 JSON and about ten pickle or scratch hand-offs between steps, in seven Godot
steps that lay out the whole map, and in five file caches with their own freshness rules.

## Decision
1. A step reads its inputs (the map, the overlays, the data files, other steps' pieces) and writes pieces into the store, keyed so that
   an edit wakes only the pieces it touches. A step never writes a file another step reads, and never rewrites another step's output.
2. Steps are Python. A step still in Godot is migrating: it hands its result to its Python driver through one scratch home,
   `paths.handover(step)`. That home is made at the step's start, deleted at its end, read by no other step, never kept, and ignored by
   the read recorder. Godot writes no store (ADR 0257 D3).
3. Every step is single and resumable on its own: its own release tag, its own row in bake/folders.json, its own record in step_run.
   Freshness is that record and the pieces' content keys (ADR 0314, ADR 0324). No step keeps a second key scheme: no file caches with
   their own freshness rules, and no input-file hashes beside the record.
4. Only the exporters at the end write files, and only the files the game reads. They are binary, made to be ingested whole or searched
   and loaded in parts (index tables, not JSON headers). An exporter writes nothing when its pieces did not change.
5. A step's code is its folder (ADR 0314). Steps share a rule or a piece of maths only where the dependency is real, declared with
   its reason.

## Why
"a small map edit costs a small bake" and "Every step is SINGLE, every step is RESUMABLE (...) This is a MUST" (the user, earlier): files,
JSON and whole-map programs make every edit cost the whole stage, and steps that rewrite each other's files cannot be kept or resumed.

## Consequences
- Refines ADR 0257 (the store), ADR 0314 (code folders) and ADR 0324 (code sets). The file-copy keep of release steps (bake/shared/step_keep.py)
  and the resume's file sums go once every step's output is pieces.
- Migration order (the review's section 3, owners as agreed 2026-12-11): the room tiles onto the store (the perf session); one hand-over
  home; the ways and layout port (feat/ways-store, one branch); stages 1 and 2 read pieces, not the JSON exports; the file caches into
  the store; stages 1 and 2 split into release steps; then the file keep deleted and every game file exported from pieces.
- Open: which game files keep a JSON form for tools that read them (to be listed per exporter).
- Progress is tracked step by step in docs/plan/bake-track.md.

## Sources
storage/bake-review-1211/REVIEW.md; storage/perf/tiles-1210/SESSION7.md; storage/bake-model/switch/ways/PLAN.md (U2, U3); the coordinator's
notes, 2026-12-11.
