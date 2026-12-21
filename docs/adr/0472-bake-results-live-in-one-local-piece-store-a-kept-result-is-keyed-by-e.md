# 0472 — Bake results live in one local piece store; a kept result is keyed by everything it read, and each kind has one writer
Status: accepted
Date: 2026-12-21   Decided by: the user (source decisions 2026-12-03 to 2026-12-11; the store's details on delegated design)
Tags: bake, architecture, store, release   Tickets: FEAT.207, FEAT.514, FEAT.517, FIX.990

Note: Accepted (merges three accepted decisions; no new rule).

## Evidence
- 2026-11-07: "One room added somewhere on the edge does not change entire map. One change in height possibly affects some rooms
  around, but it should not affect the whole map." (0239)
- 2026-12-05, on the storage advice (inputs text in git, everything computed in a local SQLite store never committed, a release a store
  artifact): "Ok, this sounds good. (...) implement this switch, please." (0256)
- "drop kinds no step owns" (0321)

## Decision
**The store** (from 0256)
1. Inputs (the map, the hand layers, the readings) stay text in git. Intermediate results live in one SQLite file a checkout,
   `<storage>/bake-store/<checkout folder name>/pieces.sqlite` (`MUME_BAKE_STORE` or `--store` override), never committed, never
   hashed, never compared as a file. `bake/shared/store.py` is its one door.
2. A piece is (kind, key) -> canonical JSON. A put of equal bytes does nothing. A removal stays as a change. The journal keeps
   hashes, not values.
3. The ingest (`bake/inputs/ingest.py`) turns the inputs into pieces. A transformer wakes the calls its declared reach (`REACH`) names for the
   pieces changed since its cursor, computes only those, puts its outputs, removes a woken call's old outputs not made again, and
   exports, all in ONE transaction.
4. Results carry no input stamps: no map hash, no input sums, no `rev`. A new code key wakes every call of its step, and only what
   really changed moves.
5. No other writer of people.json or reading_facts.json (`tests/test_transform_rules.py`).

**One writer a kind** (from 0321)
6. Every piece carries its writer (`by`), and the store's guard keeps one writer a kind. There is no second list of kinds.
7. Bake begin (`bake_store_driver.begin`), in the ingest's own transaction, drops every kind whose writer is no step of the recipe:
   the ingest, a release step's record (`step_run.step_name`) or a store name with a row in the step manifest
   (`manifest.code_row`, the longest dotted prefix: `planes.land.join.banks` is `planes`). Its pieces and outputs index lines go; the
   journal keeps their history. Opening the store drops nothing; readers open it read-only.
8. A test checks that every kind a recorded release step read or wrote has one writer, a recipe step. A kind a live step stopped
   writing keeps its writer; that step removes it itself.

**Keeping a result** (from 0239)
9. A part whose inputs did not change is not baked again. Its kept result is keyed by everything it reads (its code, the files it
   opens, its arguments as bytes), never by an assumption that it was not touched.
10. A test holds that nothing else is read. The same inputs give the same bytes with the store cold, warm and off.
11. Two stages meant to share a result read their inputs from the same place, never from "whatever folder it writes into".
12. `TaskStore` (`bake/shared/call_cache.py`) is the store for a step's pure tasks. A new store of this kind uses it, or says why not.

## Why
A map edit becomes the few pieces it changes, and each step redoes only what those pieces reach. A miss costs time; a wrong hit is not
possible by construction. SQLite is in Python's standard library: one file, one writer, a step one transaction.

## Consequences
- How the steps are cut and what an edit costs: ADR 0458. What is in a key: ADR 0459, ADR 0460.
- Freshness of the placed bake: [0273](archive/0273-a-release-bakes-into-its-own-folder-needs-bake-has-one-answer-and-a-go.md).
- People wake per room: a room's own pieces wake it, a group entry wakes every room; people read nothing of another room. (from 0256)
- `room.rr` and `room.pm` are the two map loaders' records until one corrected-exits step exists (filed as FIX.927, closed
  into FIX.925). (from 0256)
- The reading facts step was set to whole map, per-piece compare. It may wake per room only with its own old view kept in the store by
  the step, and with the data tables it reads as pieces or in its key; the rule tests run every edit in three orders and change both
  tables. (from 0256) The code declares `REACH = PER_CALL` today.
- Open in FEAT.207: parts still baked whole.

## Replaces
- 0239: carried in 9-12. Dropped: the measured times; the examples of its day (`--desolation-of`, the cave shell).
- 0256: carried in 1-5 and Consequences. Dropped: freshness through `bake/stale.py` (0273); slice 1's file names and deleted writers.
- 0321: carried in 6-8.

## Sources
ADRs 0239, 0256, 0321; `bake/shared/store.py`, `bake/inputs/transform.py`, `bake/bake_store_driver.py`; docs/current/bake-pipeline.md.
