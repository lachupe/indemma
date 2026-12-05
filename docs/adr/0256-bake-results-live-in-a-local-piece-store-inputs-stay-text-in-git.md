# 0256 — Bake results live in a local piece store; inputs stay text in git
Status: accepted
Date: 2026-12-05   Decided by: the user (Fable's decisions D1-D9 while the user slept)
Tags: bake, architecture, store, release   Tickets: FEAT.514

## The user's words
> Ok, this sounds good. I am off to sleep. Consult with fable and implement this switch, please. Be careful, but persistent

(answering Fable's storage advice, option A: inputs stay text in git, everything computed lives in a local SQLite store never
committed, a release is a store artifact.) Standing: "We should never reference the map hash." (ADR 0255).

## Context
The bake recomputed every result from the whole map on every run and kept some results in git as stamped files (people.json held a
map hash and input sums; reading_facts.json the map's sha1 and a `rev` on every fact). A map edit could not say what it changed, and
two sessions met in one-line result files git can neither show nor merge. The proof of concept (storage bake-model/PROOF.md) showed
people and the reading facts run per room on a keyed store with exports equal to the whole-map run.

## Decision
- Inputs (the map, the hand layers, the readings) stay text in git. Intermediate results live in one SQLite file a checkout,
  `<storage>/bake-store/<checkout folder name>/pieces.sqlite` (`MUME_BAKE_STORE` or `--store` override; D3), never committed, never
  hashed, never compared as a file. `bake/store.py` is its one door.
- A piece is (kind, key) -> canonical JSON; a put of equal bytes does nothing (read-on-write); a removal stays as a change. The ingest
  (`bake/ingest.py`) turns the inputs into pieces; a transformer (`bake/transform.py`) wakes the calls its declared reach names for
  the pieces changed since its cursor, computes only those, puts its outputs, removes a woken call's old outputs not made again
  (the outputs index), and exports the file the bake reads, all in ONE transaction (D4).
- Results carry no input stamps: no map hash, no input sums, no `rev` (D1). Freshness of a result file for the bake is
  bake/stale.py's one answer, held by content (D2).
- A step's code version is its `manifest.code_key()`; a new key wakes every call of that step, and read-on-write moves only what
  really changed (D8). The journal keeps hashes, not values (D9).
- Slice 1: people (`bake/transform_people.py`) and the reading facts (`tools/transform_facts.py`, in tools/ beside its rules). The old
  whole-map writers (`folk.write_people()`, `terrain_facts.readings_everywhere()`) are deleted; tests/test_transform_rules.py forbids
  another writer of people.json or reading_facts.json.

## Why
A map edit becomes the few pieces it changes, and each step redoes only what those pieces reach: the user's "special procedures for
the original inputs". SQLite is in Python's standard library, one file, one writer, a step one transaction, and "changed since my
cursor" one indexed query. Dolt was tried and rejected: three systems where one does (FABLE-STORAGE-ADVICE.md).

## Consequences
- The first landing bake writes people.json without `inputs` and reading_facts.json without `map`, `reading_counts`,
  `contradictions` and `rev`; their content is otherwise equal (tools/pieces_proof.py).
- The steps still read their layer documents through today's readers; the `entry` and `reading` pieces are their change queue (D6).
  The `room.rr` / `room.pm` pieces are the two loaders' records (D7) until the "exits as corrected" step (FIX.927) exists.
- Later slices: edges per side, layout and spaces with stable ids, the result files leaving git for the world pack, release.db and
  changes.txt, ids for list sections.

## Sources
FEAT.514; storage bake-model/SLICE1-PLAN.md (D1-D9), FABLE-STORAGE-ADVICE.md, PROOF.md; FABLE-per-room-bake.md sections A-B.
