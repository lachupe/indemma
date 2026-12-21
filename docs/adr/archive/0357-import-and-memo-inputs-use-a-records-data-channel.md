# 0357 — Import and memo inputs use a record's data channel
Status: superseded by 0460
Date: 2026-12-14   Decided by: the user via the Codex bake-track brief
Tags: bake, perf, architecture

## Context

The review of perf/world-stage-reuse found that memo handoff (`_handed()` through `saw()`) and import closure (`_close()`) put
input files into Python step code sets. A map-room edit or a found-layer rewrite then invalidated whole steps for code, repeating
the regression ADR 0356 removed. An import value is an input of the code that uses it; that does not make its source file code.

The user asked for separate code and data channels, whole-result caches keyed by both, tables beside the step code key, and map
and overlay inputs supplied through per-room ingest. The same brief requires the ImportReads contract, the UNKNOWN entry rule,
cache isolation from ordinary test processes, tools-library import failures, and caller attribution for runner reading helpers.

## Decision

1. A `code_ran.Run` has separate `files` and `data` channels. Import closure returns code only. The import data of selected
   modules joins `data` when the record closes. Memo fills, memo hits, cache hits, fork spools and launched Python children
   preserve that separation. Both the code and data of an import-time memo stay with the import, joining a running record only
   when it uses that module. Reads of an unused import do not become step data merely because the import ran, in either import order.
2. A whole-result call cache and TaskStore entry checks code and data independently. The data includes files read during import
   or an earlier memo fill, even where this call opens none. Found layers use `found_layer.sum_of()` of the bake view, including
   when accessed through another path; their bytes and stat are not a second key. Old call-cache entries have another version.
3. `manifest.per_room_data()` is the one classification for step inputs. Overlay layers, the map seed and the selected map are
   per-room inputs, absent from step code, tables and retained file-read keys. Ingest still reads and fingerprints its source
   inputs to update the per-room pieces. Whole-result caches retain those inputs because their results cover the whole call.
   Other recorded data is a table beside code, alongside declared tables (`manifest.step_data()` and `table_sums()`).
   A recorded table is named as the record names its code (`code_ran.name_of()` over the record's roots) and summed again the same
   way (`code_ran.tables_now()`, `path_of()`), never joined to the project folder: a source file such as `bake/shared/found_facts.json`
   resolves where the code that read it lives. Declared tables are named under the project and summed by `manifest.table_sums()`.
4. Store-step `Kept` state retains recorded table names in a fourth field, so the next run checks their sums before deciding
   freshness. A table change runs the step with code current and is reported as data. A state without that channel is migrated
   by running once. Release-folder records use format 3 with independent `code`, `static`, `data` and `reads` fields; static
   sums contain code and declared tables move into data. NEEDS BAKE consumes those same fields.
5. The import hook starts with `code_ran`. `ImportReads` in `tests/test_bake_import_contracts.py` enforces at zero: no bake module
   or tools library opens project data before it is loaded. Each candidate imports in a fresh process. A failure to import a
   bake module **or a tools library** fails the contract; a missing dependency cannot silently exempt a library.
6. A tools script already running as `__main__` before `code_ran` has an UNKNOWN import-data dependency. No real file has that
   sum, so neither whole-result caches nor step freshness accepts it. The release launcher loads the recorder before its entry;
   its entry body is import time and its main guard is executed code. Other import contracts of ADR 0355 still apply.
7. `call_cache.enabled()` owns persistent-cache eligibility: a running store-step record, a release-process record, or a tools
   `__main__` is required. An arbitrary span, ordinary test process or `python -c` cannot write entries. Explicit temporary
   step records let cache tests exercise the production path. An UNKNOWN tools entry disables these caches entirely, including
   top-level calls whose caller frame is a module body. `MUME_BAKE_CALL_CACHE=off` still disables it.
8. Runner helpers that read on their caller's behalf use `code_ran.for_caller`. This includes the JSON reader, its naming helper,
   the required-input check and file stamping in `paths`. Both read recorders use `whose()`; import and memo reads through
   these helpers belong to the caller, while runner settings and bookkeeping belong to the machinery.

9. A data dependency carries its read-time sum, captured when a file is opened for reading at import or during computation. Import
   records, memo entries, fork spools and cache hits hand over those versions, never just paths to be summed after consumption.
   Two observed versions of one input invalidate the record. When a record closes, a current sum differing from its read-time
   sum marks the result changed: no memo fill or persistent whole-result entry is kept, and no reusable store-step state is kept.
   A new read of current contents cannot replace the sum carried by an older memo or import value. Found inputs still use their
   view sum; data_sums.py owns the shared file sums and comparisons. Hashing suppresses recursive recording only after the
   found accessor has loaded, so its import-time tables are recorded too. A named input first held by bytes can adopt its
   accessor's view sum only while its original bytes still match. System files are resource telemetry, excluded by the same
   SYSTEM classification as the read recorder, rather than input versions of the computation.
10. A base piece may be copied only when Kept.fresh() accepts both the base's code and its tables, including the base's own declared
    tables, with the base static code matching the destination's. Dirty.base_current() uses that owner for TileRecords and Patches and carries the accepted base dependencies into the
    destination record, so later table changes also invalidate the destination.

## Relationship to earlier decisions

Amends ADR 0355's inclusion of imported values in the executed-code key, its blanket byte checks for data, and its record format.
Those inputs belong to data; code keys contain code only. ADR 0354 still owns the found-layer accessor and view sum. ADR 0356
still owns the distinction between per-room inputs and tables; this decision applies it to Python records and release folders.

## Verification

`tests/test_data_not_code.py` extends the zero ratchet to step-shaped Python records around found and map-seed memos, on fills,
hits and fork handoff. It checks room edits preserve step keys and table edits keep code current. `tests/test_code_ran.py`,
`tests/test_call_cache.py`, `tests/test_runner_reads.py` and `tests/test_bake_import_contracts.py` cover the data channel,
cache eligibility, caller attribution and failed tools imports. The test-machine follow-up adds read-time version changes,
fork transfer, unused import-time memo fills in both import orders, and call/task cache refusal. tests/test_code_one_rule.py
checks base-table freshness and dependency transfer for TileRecords and Patches. No tests were run on the edit machine, by the
user's instruction.
