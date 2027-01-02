---
id: "FIX.2560"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "Concurrent NatureKit.entry_of reads touch only frozen read-only Dictionaries with zero Engine.get_main_loop worker dispatch, and Workers.wait cleans task state properly"}
worker_size: "small"
topic_plan: "docs/plan/runtime-cpu-track.md"
fast_check: "job_queue_smoke and scripts_compile_smoke"
deep_check: "Concurrent worker reads of NatureKit.entry_of across light=false and light=true without unlocked Dictionary mutation or unbounded Workers.waited growth"
track: "Performance track"
---

# FIX.2560 — Freeze NatureKit piece entries read-only across workers and bound Workers.waited
## Goal and scope

Request: the user, 2027-01-02: "Do a complete review of our CPU time in runtime. Currently just by reading code, mostly godot script, but also C++ / Seek ineffcencies, bad data structures use, constant cpu hogs, waits, wasted potential and bad smell"; "Create a topic, or tickets and write a handove rfor fable session".
Outcome: eliminate the multi-thread `Dictionary` data race and per-call `Engine.get_main_loop()` dispatch in `NatureKit.entry_of()`, cache `Workers.pool_threads()` / `queued_most()` settings once instead of querying `ProjectSettings` on every queued task submission, and stop `Workers._s.waited` from growing unboundedly across task waits without `forget()`. No bake input or visual output changes.
Depends on: none.
Constraints: runtime-only (`src/shared/rooms/nature_kit.gd` and `src/shared/core/workers.gd` sit under `src/shared/`, so check `python3 -m bake.needs` before committing; if a `src/shared/` hash wakes any bake step, schedule the branch with the next planned bake rather than a no-bake package). Every `static var` obeys rule 5 of `docs/current/architecture.md` (explicit reset + thread contract + `tests/architecture_allowlist.json` reason if a new `static var` is added).

Fact and owner: `plant.drawn_height` (`src/shared/rooms/nature_kit.gd:drawn_height`); `Workers` (`src/shared/core/workers.gd`).

## Acceptance

- `NatureKit.entry_of(piece, light)` reads from pre-populated, `.make_read_only()` piece tables for `light = false` and `light = true` without mutating a shared `Dictionary` across worker threads and without calling `Engine.get_main_loop().call(&"held_entries")` on every lookup.
- Concurrent worker calls to `NatureKit.entry_of` across `MapFiller`, `CoverClutter`, `RoomPlans`, and `RoomFill` return the exact same entries as `entry_read(piece, light)` with zero unlocked `Dictionary` writes.
- `Workers` synchronizes or cleans `_s.waited` so tasks joined via `Workers.wait()` cannot leak entries across a long play session, and caches worker pool sizing constants without per-task `ProjectSettings.get_setting` lookups.
- Before hand-over, `python3 -m bake.needs` is recorded in the ticket: if a `src/shared/` hash wakes any bake step, the branch is labelled accordingly for the next planned bake rather than slipped into a no-bake package.

## Validation

- `tests/job_queue_smoke.gd` (extended with concurrent `NatureKit.entry_of` reads verifying `.is_read_only()` and bounded `Workers.waited_count()`)
- `tests/scripts_compile_smoke.gd`
- `tests/architecture_smoke.gd`

## Decisions and evidence

- Static runtime CPU review of 2027-01-02 (`docs/plan/runtime-cpu-track.md`):
  - `src/shared/rooms/nature_kit.gd:598-607`: `NatureKit.entry_of(piece, light)` is called thousands of times from concurrent background worker threads (`MapFiller`, `CoverClutter`, `RoomPlans`, `RoomFill` via `PiecePlacer.class_of`, `NatureKit.is_tree`, `is_rock`, `is_plant`, `radius_of`, `height_of`, `path_of`). Every call invokes `Engine.get_main_loop().call(&"held_entries")` and mutates `held[piece] = entry_read(piece, light)` with no lock (contrast `NatureKit.present()` in the same file, which uses `_present.mutex`).
  - `src/shared/core/workers.gd:54-69, 172, 244-256`: `queued_most()` queries `ProjectSettings.get_setting("threading/worker_pool/max_threads", -1)` on every queued `Workers.start()`, and `_s.waited` is written without a lock and retained whenever callers use `Workers.wait()` without `forget()`.
- Trap check for Fable/worker: both files sit under `src/shared/`, so check `python3 -m bake.needs` first!

## Handoff / resume

Updated: 2027-01-02 CET
Commit: none
Implemented: nothing yet
Validation: not run
Next action: Fable checks `python3 -m bake.needs` reach on `src/shared/rooms/nature_kit.gd` and `src/shared/core/workers.gd`, then dispatches a small fixer branch.
Blockers / unverified: none

## Note 2027-01-02

Fable, 2027-01-02: no race in the game. entry_of() uses the shared table only when the main loop answers held_entries; only the bake's bake/room_tiles/produce.gd does, and it starts no thread. In the game each call reads entry_read() and mutates nothing. Left: no cache in the game, Workers._s.waited. Both files are loaded by bake steps: goes with a planned bake. Priority lowered to P3 (Fable's decision).
