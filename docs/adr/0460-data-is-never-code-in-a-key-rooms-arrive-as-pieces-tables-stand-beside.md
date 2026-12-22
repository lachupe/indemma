# 0460 — Data is never code in a key: rooms arrive as pieces, tables stand beside the code, reads carry their read-time sum
Status: accepted, revised in part by 0529
Date: 2026-12-21   Decided by: the user (2026-12-14, relayed)
Tags: bake, perf, architecture   Tickets: MAPEDIT.1330

Note: Accepted (merges two accepted decisions; no new rule).

## Evidence
Relayed, 2026-12-14 (0356): "a one-room map edit (MAPEDIT.1330) reran nearly the whole bake (72 min)."; "a data file is never code in any
reach (Godot or Python)"; "code keys hold code only; overlay layers are per-room data (already ingested); tables are a step-level data
key beside the code key; ratchet at 0 (no data/ path in a code key, no overlay layer in a data row)."

## Decision
**Three things apart** (from 0356, 0357)
1. A **code key** holds scripts, shaders, extensions and the engine only. `gd_data()` returns the data files a Godot reach names;
   NEEDS BAKE and a step folder's sums keep them, so a data edit still needs a bake and still runs the step.
2. **Per-room inputs** (`manifest.per_room_data()`, the one classification: the overlay layers of `overlay_defaults.py` `DEFAULTS`, equal to
   `MapOverlay.DEFAULTS`; the map seed; the selected map) are in no step code, table or retained read key. The ingest makes every
   section of every layer pieces, and a step reaches them through its room inputs. Room tiles' family stamp holds the room's own overlay
   digest (`RoomTileKeys.with_own()`); a far tile reads only job files whose rows are in its tile records. Whole-result caches retain
   these inputs, because their results cover the whole call.
3. **Tables** are every other data file a step reads, declared or recorded (`manifest.step_data()`, `table_sums()`): the step's data key
   beside its code key. A table change runs the step with its code current, and its line says "data: FILES". Room tiles keep a stamp only
   where code and tables are both the same. The sentence on `data/world_overlay.json` as a table of the layout rows is replaced by 0529: the file
   is no layer and no table of the bake.

**The record** (from 0357)
4. A `code_ran.Run` has separate `files` and `data` channels. The import closure returns code only; the import data of selected modules joins
   `data` when the record closes. Memo fills and hits, cache hits, fork spools and launched Python children keep the split. Code and data of
   an import-time memo stay with the import and join a record only when it uses that module, in either import order.
5. A recorded table is named by `code_ran.name_of()` over the record's roots and summed again the same way (`tables_now()`, `path_of()`),
   never joined to the project folder. Declared tables are named under the project.
6. Store-step `Kept` state holds the recorded table names in a fourth field; a state without it runs once. Release-folder records are
   format 3, with independent `code`, `static`, `data` and `reads`; static sums hold code, declared tables are data. NEEDS BAKE consumes the
   same fields. Another format runs the step (0355).
7. A data dependency carries its **read-time sum**, captured when the file is opened, at import or during computation; every hand-over passes
   that version, never just a path. Two observed versions of one input invalidate the record. When a record closes and a current sum
   differs, no memo fill, whole-result entry or reusable step state is kept. A new read cannot replace the sum an older memo or import
   value carries.
8. `data_sums.py` owns the shared file sums and comparisons. Found inputs use their view's sum. Hashing suppresses recursive recording only
   after the found accessor has loaded. A named input first held by bytes can adopt its accessor's view sum only while its original bytes
   still match. System files (the read recorder's SYSTEM) are telemetry, not input versions.
9. A base piece may be copied only when `Kept.fresh()` accepts the base's code and tables, its own declared tables included, and its static
   code matches the destination's (`Dirty.base_current()`, for TileRecords and Patches). Its dependencies go into the destination's record.

**Whole-result caches** (from 0357)
10. A call cache or TaskStore entry checks code and data independently; the data includes files read during import or an earlier memo fill. The
    found layer counts by `found_layer.sum_of()` of the bake's view, not by bytes or stat (ADR 0462).
11. `call_cache.enabled()` owns eligibility: a running store-step record, a release-process record or a tools `__main__`. An arbitrary span, a
    test process or `python -c` cannot write entries. Cache tests use explicit temporary step records. `MUME_BAKE_CALL_CACHE=off` disables
    it.
12. A tools script already running as `__main__` before `code_ran` has an UNKNOWN import-data dependency. No file has that sum, so no
    step freshness accepts it and the whole-result caches are off for it entirely, calls from a module body included. The release launcher
    loads the recorder before its entry; the entry body is import time, its main guard is executed code.
13. Runner helpers that read for a caller (the JSON reader, its naming helper, the required-input check, file stamping in `paths`) use
    `code_ran.for_caller`; both read recorders use `whose()`. Their import and memo reads belong to the caller, runner settings and
    bookkeeping to the machinery.
14. `ImportReads` (`tests/test_bake_import_contracts.py`), at zero: no bake module or tools library opens project data before `code_ran` is
    loaded. Each candidate imports in a fresh process; a failed import of either fails the contract.

## Why
A code key that holds data makes every data edit look like a code change, so the step's per-piece keys are thrown away.

## Consequences
- `tests/test_data_not_code.py` holds at 0: no `data/` path in a Godot step's code sums or the room tiles' code stamp; no overlay layer in a
  row's data or a step's tables; room edits keep step keys, table edits keep code current.
- `land_inputs` keys its tiles by the regions' land of its ranges. (from 0356)
- The height windows' keys, by value per room: [0291](0291-a-height-window-s-key-holds-per-room-exactly-the-values-its-solve-take.md).

## Replaces
- 0356: carried in 1-3. Dropped: the three-field `Kept` (0357: a fourth field); the measured runs; the first run after it.
- 0357: carried in 2-14. Dropped: the old entries' migration; which tests were run where.

## Sources
ADRs 0355, 0356, 0357; `bake/shared/code_ran.py`, `manifest.py`, `call_cache.py`, `data_sums.py`; `tests/test_code_ran.py`,
`tests/test_call_cache.py`, `tests/test_runner_reads.py`, `tests/test_code_one_rule.py`.
