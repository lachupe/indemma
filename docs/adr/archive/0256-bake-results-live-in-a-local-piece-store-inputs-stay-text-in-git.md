# 0256 — Bake results live in a local piece store; inputs stay text in git
Status: superseded by 0472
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
- **Reach of each slice-1 step (Fable, after the review of slice 1, 2026-12-05).** People: per room (a room's own pieces wake it, a group
  entry wakes every room; people read nothing of another room, so the order of runs cannot hurt them). The reading facts: **whole map,
  per-piece compare**: every run computes every room's facts (about 4 s) and puts them read-on-write, so only the facts that really
  changed move and later steps still see a per-fact change list. Declared in the transformer (`REACH`), one path in the driver.

## Why
A map edit becomes the few pieces it changes, and each step redoes only what those pieces reach: the user's "special procedures for
the original inputs". SQLite is in Python's standard library, one file, one writer, a step one transaction, and "changed since my
cursor" one indexed query. Dolt was tried and rejected: three systems where one does (FABLE-STORAGE-ADVICE.md).

Why the facts step is whole map (FABLE-REVIEW-S1.md): F1, a moved room's old neighbourhood was known only to the ingest run that saw
the change, so when the people step ingested first (bake/release.sh --probe runs it alone) the facts step lost it and two facts stayed
missing (room 20818 Cliff Brink moved 100 cells: a neighbour's "cliff" named another place). F2, the facts rules read data tables that
are neither pieces nor in the step's code key (data/vocab/terrain_kinds.json, directions.json, data/world/bake.json's step_max): an
edit of one woke nothing. A per-room reach for the facts returns only with the step's own old view kept in the store by the step and
those tables as pieces or in its key; tests/test_transform_rules.py runs every edit in three orders and changes both tables.

## Consequences
- The first landing bake writes people.json without `inputs` and reading_facts.json without `map`, `reading_counts`,
  `contradictions` and `rev`; their content is otherwise equal (tools/pieces_proof.py).
- The steps still read their layer documents through today's readers; the `entry` and `reading` pieces are their change queue (D6).
  The `room.rr` / `room.pm` pieces are the two loaders' records (D7) until the "exits as corrected" step (FIX.927) exists.
- Later slices: edges per side, layout and spaces with stable ids, the result files leaving git for the world pack, release.db and
  changes.txt, ids for list sections.

## Sources
FEAT.514; storage bake-model/SLICE1-PLAN.md (D1-D9), FABLE-STORAGE-ADVICE.md, PROOF.md; FABLE-per-room-bake.md sections A-B.
