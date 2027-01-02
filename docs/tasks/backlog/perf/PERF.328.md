---
id: "PERF.328"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Drop idle LinkThread and Watchdog wakeups from ~1,500/s to timer/event-driven levels and eliminate per-scope Engine.get_meta/Mutex and MapOverlay.resolve deep-copy overhead"}
worker_size: "medium"
topic_plan: "docs/plan/runtime-cpu-track.md"
fast_check: "frame_budget_smoke, io_queue_smoke, heartbeat_smoke, and layout_pipeline_smoke"
deep_check: "Idle connected process thread wakeups/sec and per-frame FrameBudget overhead before and after on Linux"
track: "Performance track"
---

# PERF.328 — Quiet idle background threads, freeze read-only MapOverlay looks, and cut FrameBudget and main-thread I/O overhead
## Goal and scope

Request: the user, 2027-01-02: "Do a complete review of our CPU time in runtime. Currently just by reading code, mostly godot script, but also C++ / Seek ineffcencies, bad data structures use, constant cpu hogs, waits, wasted potential and bad smell".
Outcome: eliminate ~1,500+ idle background thread wakeups and ~3,000 mutex locks per second (`LinkThread` 1,000 Hz poll, `Watchdog` 500 Hz mutex poll), remove per-scope `Engine.get_meta` + `Mutex` and 2×/frame VFS `/proc` file-open overhead + 2-second `Thread.new()` spawns in `FrameBudget`, freeze cached `MapOverlay` resolved looks and `MapFiller` region specs read-only instead of mandatory `duplicate(true)`, stop post-load per-frame `KitLoad.watch_reads()` `ResourceCache` mutex polling, and move `CommandRunner.poll_rules` 1 Hz filesystem stats off the main thread.
Depends on: none (`PERF.66` covers remaining click-only synchronous writes; keep scope distinct).
Constraints: runtime-only (zero rebake; check `python3 -m bake.needs` before touching `src/shared/map/map_overlay.gd`!). Preserve exact `FrameBudget.held_usec()` measurement on every frame (ADR 0463 rule 1) and sub-frame command/socket responsiveness on `LinkThread`.

Fact and owner: `frame.held` (`src/runtime/core/frame_budget.gd:held_usec`); `frame.stream_slice` (`src/runtime/core/frame_budget.gd:stream_slice`).

## Acceptance

- `LinkThread` paces idle sleeps using `MumeCoreGodot::next_timer_due_ms()` / bounded backoff (waking immediately on `_wake` semaphore for outbound commands), avoids allocating `_asks = []` when empty, and locks `_mutex` once per batch in `_take_packages()` rather than per package.
- `Watchdog._rest()` waits on a `Semaphore` instead of waking every `SLICE_MS = 2` ms (500 Hz) to lock `_lock`.
- `FrameBudget.begin()` / `end()` on `Threads.main()` use a cached main-thread reference without per-scope `Engine.has_meta`/`get_meta` or `_now_lock` contention, keep `held_usec()` exact without 2×/frame VFS `FileAccess.open("/proc/thread-self/schedstat")` + `String.split` allocations (per Fable design call 3), and write `frames.jsonl` lines through `IoQueue` rather than spawning `Thread.new()` every 2 s; `project.godot` `always_track_call_stacks` follows Fable design call 3.
- Cached `MapOverlay` resolved looks and `MapFiller.chunk_job()` region specs are frozen `.make_read_only()` and returned zero-copy (mutating callers explicitly `.duplicate()`), `CommandRunner.poll_rules()` checks file timestamps off the main thread, and `KitLoad.watch_reads()` no longer polls `ResourceLoader.has_cached()` every frame forever after startup.

## Validation

- `tests/frame_budget_smoke.gd`
- `tests/io_queue_smoke.gd`
- `tests/heartbeat_smoke.gd`
- `tests/layout_pipeline_smoke.gd`
- `tests/architecture_smoke.gd`
- Measured idle thread wakeups/sec (`/proc/<pid>/task/*/schedstat` or `ctxt` switches over 10 s idle connected) and per-frame `FrameBudget` overhead before and after.

## Decisions and evidence

- Static runtime CPU review of 2027-01-02 (`docs/plan/runtime-cpu-track.md`):
  - `src/runtime/session/link_thread.gd:6, 139-168, 253-279, 310-316`: `IDLE_USEC = 1000` wakes 1,000×/sec while connected, locking `_mutex` 2,000×/sec and making 5,000 GDExtension calls/sec while ignoring `MumeCoreGodot::next_timer_due_ms()` (`native/mumecore_godot/src/mumecore_godot_node.cpp:233`).
  - `src/runtime/core/watchdog.gd:11-12, 147-207`: `SLICE_MS = 2` wakes 500×/sec locking `_lock`.
  - `src/runtime/core/frame_budget.gd:165, 195-250, 507, 583-591, 857-875` & `project.godot:18, 46`.
  - `src/shared/map/map_overlay.gd:153-216, 486-512` & `src/runtime/world/map_filler.gd:403-422`: mandatory `.duplicate(true)` on every `resolve()` and 67× per `chunk_job()`. (Trap: check `python3 -m bake.needs` before committing any edit to `src/shared/map/map_overlay.gd`!)
  - `src/runtime/app/command_runner.gd:574, 1603-1635` & `src/runtime/hud/config_tree.gd:96-100` (1 Hz main-thread `file_exists`/`open`/`get_modified_time`); `src/runtime/render/kit_load.gd:344-361, 516-519` (permanent per-frame `ResourceLoader.has_cached` polling).
- Design calls 3 and 4 for Fable (`docs/plan/runtime-cpu-track.md`): settle `FrameBudget` `schedstat` `pread` helper + `always_track_call_stacks` policy, and `.make_read_only()` zero-copy contract on `MapOverlay.resolve()`.

## Handoff / resume

Updated: 2027-01-02 CET
Commit: none
Implemented: nothing yet
Validation: not run
Next action: Fable records design calls 3 and 4 (and checks `bake.needs` reach for `map_overlay.gd`), then dispatches a fixer.
Blockers / unverified: none

## Note 2027-01-02

The user, 2027-01-02: "Yes, reduce the amount of locks whenever possible." Measured the same day on the test machine (storage/topics/runtime-cpu-0102/lock_cost_probe.gd, scope_cost_probe.gd): one Mutex lock and unlock from GDScript 30 ns; one FrameBudget begin/end pair 1556 ns with a budget, 455 ns without. The two locks are 4 percent of a pair. FrameBudget.stall_words() reads the scope stack and the owners from the watchdog's thread under that lock; without it those arrays would be read while the main thread may resize them. Fable's decision: fewer scopes (one per group of figures and labels, not one per node) removes the locks and the other 96 percent together; the lock around what the stall report reads stays.
