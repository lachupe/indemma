---
status: current
checked: 2027-01-02
---
# Runtime CPU review and Fable handover (2027-01-02)

Sub-plan under Goal 4 ([Performance track](performance-track.md)), created from the static runtime CPU review of 2027-01-02 across GDScript (`src/runtime/`, `src/shared/`, `project.godot`) and C++ (`native/` and `indemma-libs`: `mumecore`, `mumeproto`, `mumesync`, `mumetext`).

The user, 2027-01-02:
- "Do a complete review of our CPU time in runtime. Currently just by reading code, mostly godot script, but also C++ / Seek ineffcencies, bad data structures use, constant cpu hogs, waits, wasted potential and bad smell"
- "Create a topic, or tickets and write a handove rfor fable session"

## Measured and corrected, 2 January 2027 (Fable)

The user, 2027-01-02: "please do a similar study - go over our runtime code, look for bad quality models and data structure.
Unnecessary conversions, slow access times, bad data, constant IO to disk. Check for unnecesary mutexes, locks, waiting, races.
See where the CPU time is lost every frame for NO reason. Double check with previous report and start fixing. I am looking for
simplicity, clarity and performance. Do not add new complex constructs - search for ways to untangle, simplify, reduce complexity."
Then: "I am off, decisions are yours". The decisions below are Fable's, not the user's.

**This section rules over the audit below it.** The audit was a reading of the code without one measurement. The game's own
frame log of the user's play on the test machine with a window (run `2027-01-02T101340`, 10:13 to 10:31, 179 settled ten-second
summaries and 225 long-frame records) gives the numbers.

### What the play log says

| View | Frame | Main-thread work | Where it goes |
|---|---|---|---|
| Standing, settled | 60 a second | 3.5 to 4.5 ms a frame (median of the summaries) | no large single item: about 150 named scopes of 1 to 400 us each |
| A walking step | 55 ms (median of 153 records) | 52 ms | `session` 6.2-6.7 ms, `explorer.dial` 3.9-4.6, `cover` 3.2-4.2, `picture.early` 2.5-2.9, `side_draw.follow` 2.4-2.8, `late.step` 1.8-2.1, `session.inspector` 1.4-1.6, `hud.layout` up to 1.2, `step.people.crowd` 1.0-1.1, `step.spaces` 0.8-0.9, `hud.action_buttons` 0.84, then a tail of 0.2 to 0.7 ms items |

Standing frame, the largest scopes (25th percentile to median of 60 records, microseconds): `explorer.dial` 70-700, `light` 178-380,
`explorer` 206-239, `explorer.pointer` 116-141, `hud.order_bar` 108-118, `land` 90-112, `window` 76-102, `bodies.entity_view` 73-90,
`audio.beds` 63-80, `walls.lids` 58-74, `bodies.steady_label` 21-58; all `hud.*` together about 520.

So:

1. **The step is where the time is lost.** One step holds the main thread for about 52 ms, three frames at 60 a second. The
   standing frame is at about 4 ms and has been worked over before (PERF.206).
2. **The audit's first wave is small.** Figures, plates and labels together (`PERF.324`) cost about 0.1 to 0.15 ms of a standing
   frame; the listed 3D scans of `PERF.325` about as much again. They are worth doing because they are simple, not because they are large.
3. **Developer mode is in these numbers.** `session.inspector` (1.4-1.6 ms on a step) runs only while the developer menu is on
   (`GameHands.developer_set()`), as it was in this play; a player's game does not pay it.
4. **Unmeasured so far:** what runs unnamed inside `session` on a step (the package handlers; they are named only with
   `INDEMMA_FRAME_DETAIL`), and what the timing scopes themselves cost (`FrameBudget.begin()`/`end()`: two `Engine` meta reads,
   a mutex, four array appends and two dictionary writes per pair, some 300 pairs a frame).

### Corrections to the audit

- **`FIX.2560` names no race in the game.** `NatureKit.entry_of()` uses the shared table only when the main loop answers
  `held_entries`; the one script that does is the bake's `bake/room_tiles/produce.gd`, which starts no thread. In the game every
  call reads `entry_read()` directly and mutates nothing. Left: no cache at all in the game, and `Workers._s.waited`.
- **`.optimize()` gains nothing per line (`PERF.326`).** Qt 6 compiles a pattern with the JIT at its first use; `optimize()` only
  moves that to the start. The 3x target rests on the other items and needs a timed replay first.
- **Not "zero rebake".** `FIX.2560` (`nature_kit.gd`, `workers.gd`), `PERF.328` (`map_overlay.gd`) and `PERF.329`
  (`tile_store.gd`, `ground_height.gd`) edit scripts under `src/shared/` that the bake's Godot steps load. Ask
  `python3 -m bake.needs` on the edit; if a step wakes, the change goes with the next planned bake.
- **No timed wait.** `Semaphore` has `wait()` and `try_wait()` only, so `Watchdog` (a 100 ms tick) and `LinkThread` (which polls
  the socket) cannot simply "wait on a semaphore". A longer sleep in `LinkThread` delays the game's text. Needs its own decision.
- **`WeatherView`:** `preprocess = 7.5` runs 7.5 s of particle time in one frame at a restart, a burst of milliseconds, not a
  7.5 s stall. **`always_track_call_stacks`:** check `get_stack()` in `late_work.gd`, `gpu_readback.gd` and `map_overlay.gd`
  before turning it off. **Hidden rooms (design call 2):** `SteadyLabel` already stops when not visible in the tree, and no
  code in `src/runtime` casts a physics ray; check whether the doorway colliders are used at all before toggling them.

### Order of work (Fable, 2027-01-02)

1. Committed on branch `perf/settled-frames-324` (`e32f22dbd0`, not landed yet): `BodyHold.to()` writes only what changed and allocates nothing in a standing
   frame; `LabelKinds.world_per_pixel()` takes the depth by one dot product instead of inverting the camera's transform per
   label; `MapWindow` syncs the edges once a frame, not twice.
2. Next: one walk with `INDEMMA_FRAME_DETAIL=1` on an idle test machine, to name what `session` does on a step and to price the
   timing scopes. Then the step's items from the largest down, each with its before and after from the same walk.
3. The C++ line and package tickets (`PERF.326`, `PERF.327`) wait for a timed replay; the thread tickets (`PERF.328`) for the
   decision on the missing timed wait.

## Standing constraints

1. **Zero rebake.** Every ticket in this plan changes runtime GDScript, C++ (`native/` or `indemma-libs`), shaders, or `project.godot` only. Before committing any branch, verify `python3 -m bake.needs` wakes **no bake step** and `tools/landing_kind.py` reports **runtime code only**.
2. **Height rules stay in GDScript.** The user, [2 January handover](performance-handover-0102.md): `"Park c++ move for now"` (with BAKE.128). `GroundHeight` optimizations must use cached `PackedFloat32Array` / `PackedByteArray` buffers in GDScript rather than moving height rules to C++.
3. **Scarce machine time, minimal Godot runs.** Find the root cause, review twice before any Godot run, share one worktree per track where practical, run only the smokes a slice touches during development, and run `tools/quick_gate.sh --landing` once on the branch tip before hand-over (ADR 0513). No trial bakes.
4. **Commands and text first.** Respect ADRs 0463, 0601, and 0611 (`FrameBudget.held_usec()` target under ~15 ms in warm play; network drain and transcript presentation never wait on scenery).
5. **Native twins stay equal.** Any new or changed `NativeBands` (`native/band_body/`) method keeps an identical GDScript twin verified byte-for-byte or value-for-value by `tile_store_smoke`, `crowd_smoke`, `minimap_source_smoke`, and `native_fallback_smoke`.
6. **Code hygiene.** No comments in code (delete comments in touched regions; explain why in the commit message, ticket, or ADR). No absolute paths or machine hostnames in committed files (`<storage>/...`, "the test machine", "the edit machine").

## Topic acceptance

- Every change in this topic is runtime-only (`tools/landing_kind.py` reports runtime code only and `python3 -m bake.needs` wakes zero bake steps).
- Settled standing views perform no redundant per-frame `Node3D` transform writes, `Transform3D.affine_inverse()` matrix inversions, `TextServer` glyph measurements, `var_to_str()` or `%s` Dictionary stringifications, `Sky.sky_material` uniform mutations, or periodic 30-frame `OrbitRig` terrain sweeps while their inputs stand still.
- Hidden rooms in `RestingPool` and `FrameCache` disable per-frame node processing and physics broadphase participation while hidden, and restore identical visuals and doorway picking when woken.
- Embedded `mumecore`, `mumetext`, and `mumeproto` line and package paths preserve full protocol and `indemma-libs` test parity while eliminating un-JIT'd regex cascades, duplicate `VirtualSocket` telnet parsing, and redundant JSON re-parses.
- Native extensions (`band_body`, `mumecore_godot`) preserve exact parity with their GDScript twins where twins exist, and height rules remain in GDScript (`"Park c++ move for now"`).
- Every closed `PERF` ticket records before-and-after measurements on matched inputs (ADR 0521), and every closed `FIX` ticket names its regression check on `main`.

## Audit summary by runtime area

### A. Steady-state per-frame CPU hogs (60–240 Hz while stationary)
- **Per-figure and per-label loops:** `EntityView._process` (`src/runtime/bodies/entity_view.gd`) runs permanently on up to 53 figures and calls `BodyHold.to()` (`src/runtime/bodies/body_hold.gd`), which lacks an `is_equal_approx(factor, held)` guard—allocating ~50 Dictionaries and ~450 Arrays and dirtying ~200 `Node3D` transforms every frame while standing still. `SteadyLabel` (`HIDDEN_SCALE = 0.0001` instead of `visible = false`) and `Nameplate` (never disabling `_process` when `visible == false`, and explicitly kept `PROCESS_MODE_PAUSABLE` on settled corpses in `RoomCorpses._rest`) run 150–400+ full `camera.global_transform.affine_inverse()` matrix inversions per frame inside `LabelKinds.world_per_pixel()` (`src/runtime/bodies/label_kinds.gd`). `BodyLife` (`src/runtime/bodies/body_life.gd`) and `WeaponProps.GripReach` (`src/runtime/bodies/weapon_props.gd`) keep `SkeletonModifier3D.active = true` even when `breathe == 0`, `daze == 0`, and `weight <= 0`, and `RetargetedBody` ticks dual ~65-bone skeletons off-screen without throttling.
- **3D world per-frame scans, timers, and hidden rooms:** `CaveShellDraw.ask_near()` and `CaveFormationDraw.ask_near()` scan every cell in the entire frame's storey formatting strings every frame; `SideDraw.follow_trees()` calls `OS.get_environment()` twice per frame and hashes `fade.crowned_rooms()` every frame; `PlaceCover.stale()` and `PlaceParticles.stale()` call `var_to_str(detail_now())` every frame; `WallFade.fade_walls()` allocates and hashes `get_nodes_in_group(STANDING_HOUSE)` every frame and computes a global `holding` boolean across `LocalSpaceRoot`s (so one faded root forces all roots to `update_lids()` every frame); `MapWindow._process` and `MapWindow.stream()` call `EdgeLayer.sync()` **twice** every frame while `EdgeLayer.release()` is $O(R \times E)$ quadratic; `WorldTerrain` queries `get_shader_parameter` twice per frame; `OrbitRig.keep_out()` expires every `KEEP_STALE_FRAMES = 30` frames (1.2–2.5 ms 96-sample height + rock `TriangleMesh` spike 2–5×/sec while motionless); `MapExplorer.sweep_rock()` runs `find_children("*", "GeometryInstance3D")` across four subtrees every 0.3 s; `SkyDome.update()` mutates `Sky.sky_material` (`PROCESS_MODE_QUALITY`) every frame even underground; and 200+ `RestingPool` + up to 700 `FrameCache` hidden rooms stay in `SceneTree` without `PROCESS_MODE_DISABLED` (keeping `AfloatBob._process`, `WayObject` `StaticBody3D` colliders, and `get_nodes_in_group` scans alive across 900+ hidden rooms).
- **HUD and audio always-on `_process` loops (tracked under `PERF.92`):** `HudCorners` + `InfoBar.words_rect()` shapes font glyphs across 21 controls every frame; `Hud.step_room()` recomputes minimum heights before checking settlement; `SmartPanel` stringifies nested context Dictionaries via `"%s"` every frame and busts its cache every 0.5 s via `int(now() * 2.0)`; `OrderBar` evaluates `ActionModel` every frame even with zero followers; `DoorRow` scans `guards_here()` every frame while closed and calls `offer_quick()` even on cache hit; `OwnCard` watches `camera_transform` on an always-on `HudInputs` (rebuilding while closed on every camera move); `FrameStats` shifts 1,200–2,400 `Vector2`s via `pop_front()` every frame before checking `if not visible`; `StatsBar.measure()` runs ~55 `TextServer` measurements 4×/sec; `GroupFrames` and `CharacterEffects` allocate `StyleBoxFlat` inside `_draw()`; closed `InventoryWindow` runs uncached $O(N^2)$ `GroupState.whose_figure` on every ally vitals tick; and `RoomAcoustics`, `StepSounds`, `PointSounds`, and `BedPlayer` allocate containers / write `AudioServer` / repeat 2-ring BFS walks at rest.

### B. C++ (`indemma-libs` & `native/`) and protocol/FFI waste
- **~700 un-JIT'd PCRE2 regexes + 9–11× redundant plain-text passes + duplicate Telnet sink:** Zero `QRegularExpression`s in `mumetext` or `mumeproto` call `.optimize()` (PCRE2 JIT); every prose/shop/inventory line cascades through ~25 readers (~700 bytecode regex evaluations, >150 of which are static literal strings in `CombatLines.cpp` and `CharRefused.cpp`); trackers re-run `plainOf()` and `removeTwiddlers` PCRE2 regexes 9–11× on already-plain `chunk.plain`; `MumeXmlParser::parse` constructs a `Utf16StringBuilder` per UTF-8 codepoint; `Proxy` feeds `UserTelnet` $\rightarrow$ `VirtualSocket` $\rightarrow$ `FrontendSession` (a complete second `AbstractTelnet` parse) into `FrontendSession::virt_sendToMapper`'s empty no-op; and `FrontendSync::observationOf` eagerly UTF-8 copies room names and multi-line descriptions on the ~99% of moves that immediately return `Confirmed` by `serverId`.
- **Multi-parse, 9-copy package pipeline & `LineEngineNode` FFI churn:** `GmcpMessage(type, json)` converts enum to string, eagerly re-parses `m_json` into `QJsonDocument`, and runs 110 case-insensitive string comparisons to recover `type`; `FrontendReplayCache::parse()` ignores `msg.getJsonDocument()` and re-parses JSON 2–5 more times per `Room.Chars.Update`; `GmcpMessage::toRawBytes` concatenates `name + " " + json` via `std::ostringstream` $\rightarrow$ `QString` $\rightarrow$ `InProcessPeer::virt_sendFrame` converts back to UTF-8 and splits on `' '`; `ProtocolDecoder.decode()` on the main thread calls `body.to_utf8_buffer().size()` on every package (instead of `body.length() * 4 <= MAX_MESSAGE_BYTES`), runs a 5-buffer + regex `valid_utf8()` check, parses JSON on the main thread, and eagerly formats `"%s.%s"` strings on every valid field; `LineEngineNode` interns ~15 C-literal `StringName`s per line with double `Dictionary` lookups and UTF-32 $\leftrightarrow$ UTF-8 $\leftrightarrow$ UTF-16 intermediate allocations (instead of `QString::fromUcs4` and `String::utf16`); `WildcardPattern::match` allocates 3–9 heap `std::vector`s per match attempt; `CommandEngine.hear` duplicates `_by_key` before checking if `actions` is empty; `CommandEngine.fate_of_entry` eagerly evaluates `AnsiText.strip()` as a default argument; `ActionFacts.gather` deep-copies `KnownSkills` on every HP tick; and `ConsolePanel` slices 1k–10k arrays per line at capacity and re-parses all 10,000 lines of BBCode in `drop_oldest` whenever an expiring line had `paragraphs != 1`.

### C. Threading, data race, telemetry, and GPU/native offload
- **Active data race in `NatureKit.entry_of()` (`src/shared/rooms/nature_kit.gd:598-607`):** Concurrent worker threads (`MapFiller`, `CoverClutter`, `RoomPlans`, `RoomFill`) call `Engine.get_main_loop().call(&"held_entries")` and mutate unlocked `sides[0/1]` Dictionaries without synchronization, while `Workers._s.waited` grows unboundedly when `Workers.wait()` is called without `forget()`.
- **1,600+ idle background wakeups/sec & telemetry/I/O overhead:** `LinkThread` wakes at 1,000 Hz (1 ms) locking `_mutex` twice and making 5 GDExtension calls/ms while never calling `MumeCoreGodot::next_timer_due_ms()`; `Watchdog` polls its mutex at 500 Hz (2 ms) instead of waiting on a `Semaphore`; `FrameBudget` opens `/proc/thread-self/schedstat` twice per frame via VFS `FileAccess.open`, looks up `Engine.get_meta` and locks `_now_lock` hundreds of times per frame on main-thread-only scopes, and spawns a raw `Thread.new()` every 2 s instead of using `IoQueue`; `project.godot` sets `always_track_call_stacks=true`; `CommandRunner.poll_rules` runs synchronous main-thread file stats every 1 s; `KitLoad.watch_reads` polls `ResourceLoader.has_cached` (locking `ResourceCache`) every frame after load; and `MapOverlay.resolve()` / `MapFiller.chunk_job()` execute mandatory `duplicate(true)` deep copies.
- **Native `band_body` & GPU offload:** `TileStore.instances()` (16 GDScript byte-plane passes) and `placements()` (12 passes + un-resized appends) have no C++ twin yet; `minimap_edges.cpp` makes ~220k un-hoisted GDExtension C-API `.size()` calls and `crowd_clearance.h` makes 6 C-API `begin()/end()` calls per point; `native/` CMakeLists override `-O3` with `-O2` and omit `-flto`; `RoomPlans.lane` serializes all `PlanJob` workers behind one global mutex (blocking the main thread in `RoomPlans.now()`); `GroundHeight.land_at_point()` calls `Image.get_pixel()` 4–7× and allocates a `PackedFloat32Array` per sample; and `WeatherView` simulates up to 3,400 particles on CPU (`CPUParticles3D`) with 7.5 s synchronous `preprocess` bursts.

## Tickets in this sub-plan

| Ticket | Kind & Priority | Size | Scope |
|---|---|---|---|
| [FIX.2560](../tasks/backlog/fixes/FIX.2560.md) | `FIX` · P1 | small | Freeze `NatureKit.entry_of` piece tables read-only across workers (eliminating active multi-thread `Dictionary` data race and per-call `Engine.get_main_loop` dispatch) and bound `Workers._s.waited` / cache pool thread counts |
| [PERF.324](../tasks/backlog/perf/PERF.324.md) | `PERF` · P1 | medium | Stop settled-frame figure, skeleton-modifier, and label CPU churn (`BodyHold.to` guard, `BodyLife`/`GripReach` `active = false` when zero, `LabelKinds` cached camera plane instead of 150–400× `affine_inverse()`, sleeping hidden `SteadyLabel`/`Nameplate` & settled corpse plates) |
| [PERF.325](../tasks/backlog/perf/PERF.325.md) | `PERF` · P1 | medium | Eliminate standing-frame 3D world scans, `OrbitRig` 30-frame 1.2–2.5 ms spikes, hidden `RestingPool`/`FrameCache` room processing, `CaveShellDraw` whole-storey scans, `PlaceCover`/`PlaceParticles` `var_to_str()`, `WallFade` global `holding` bug, duplicate `EdgeLayer.sync()` + $O(R \times E)$ `release()`, `MapExplorer.sweep_rock()`, and `SkyDome`/`AfloatBob` CPU drift |
| [PERF.326](../tasks/backlog/perf/PERF.326.md) | `PERF` · P1 | medium | Speed up `mumetext`, `mumecore`, and `mumesync` line parsing (`indemma-libs`): PCRE2 JIT (`.optimize()`), $O(1)$ literal hash table (>150 static regexes), single `plainOf` pass (eliminating 9–11× redundant ANSI/twiddler regexes), bulk UTF-8 XML span decode, detaching `FrontendSession`'s duplicate `VirtualSocket` no-op telnet pass, and lazy `FrontendSync::observationOf` |
| [PERF.327](../tasks/backlog/perf/PERF.327.md) | `PERF` · P1 | medium | Remove redundant JSON parses, UTF round-trips, and per-line copies across `mumeproto` (`GmcpMessage`, `FrontendReplayCache`, `InProcessPeer`, `WildcardPattern`), `ProtocolDecoder` (`length()*4` fast path, lazy error strings, C++ UTF-8 check), `LineEngineNode` (`static const StringName`, `fromUcs4`/`utf16`), `CommandEngine`, `ActionFacts`, and `ConsolePanel` (`scrollback_lines` ring/paragraph trim) |
| [PERF.328](../tasks/backlog/perf/PERF.328.md) | `PERF` · P2 | medium | Quiet idle background threads (`LinkThread` `next_timer_due_ms()`, `Watchdog` `Semaphore`), freeze read-only `MapOverlay.resolve` looks & `MapFiller` specs zero-copy, cut `FrameBudget` per-scope `Engine.get_meta`/`Mutex` + VFS `/proc` opens + 2 s `Thread.new()` spawns, move `CommandRunner.poll_rules` off main thread, and gate `KitLoad.watch_reads` |
| [PERF.329](../tasks/backlog/perf/PERF.329.md) | `PERF` · P2 | large | Move `TileStore` `instances()` and `placements()` to `NativeBands` (`-O3 -flto` + hoisted C-API `.size()`/`begin()`/`end()`), sample cached raw `PackedFloat32Array`/`PackedByteArray` buffers in GDScript `GroundHeight` (`"Park c++ move for now"` respected), and replace `WeatherView`'s 3,400 `CPUParticles3D` (+ 7.5 s `preprocess` stalls) with a GPU/vertex shader |
| [PERF.92](../tasks/backlog/perf/PERF.92.md) | `PERF` · P2 (existing) | medium | Existing HUD dirty-flag ticket updated with 2027-01-02 audit findings (`HudCorners`/`InfoBar.words_rect` 21-control font shaping, `Hud.step_room`, `SmartPanel` `%s` + 2 Hz bust, `OrderBar` 0-follower `ActionModel`, `DoorRow.guards_here()` + `offer_quick()`, closed `OwnCard` `camera_transform`, hidden `FrameStats` 2,400-item `pop_front()`, `StatsBar.measure()`, `_draw()` `StyleBoxFlat.new()`, closed `InventoryWindow` $O(N^2)$ `GroupState.whose_figure`, idle audio loops) |
| [PERF.244](../tasks/backlog/perf/PERF.244.md) | `PERF` · P2 (existing) | medium | Existing moving-view text overlap grid ticket cross-linked with `PERF.324` so stationary/camera-plane/glyph-cache work does not collide |

## Handover for the Fable session

### Role and first actions for Fable
1. Register on the status board (`tools/status.py hello --role=advisor --topics="Performance track"` or lead if assigned by the user), run `tools/status.py brief --topic="Performance track"` and `tools/status.py inbox --brief`, and read both [performance-handover-0102.md](performance-handover-0102.md) (for the 2 January bake total comparison against `bake1231b` = 2,252 s and `BAKE.121` pricing) and this page.
2. Decide and record the **six architectural/design calls** below directly in their tickets (`"decided by Fable, 2027-01-02"`, per `docs/agent-workflow.md`), so worker subsessions never stall mid-branch.
3. Dispatch or work the tickets **one problem per branch, zero rebake**, starting with the P1 `FIX` (`NatureKit` data race) and the P1 steady-state & C++ line/package `PERF` tickets. Verify every branch with `python3 -m bake.needs` (must be empty) and `tools/landing_kind.py` (`runtime code only`) before `tools/quick_gate.sh --landing`.

### Six design calls for Fable to settle up front

1. **Off-screen `RetargetedBody` skeleton throttling:**
   - *Question:* Setting `BodyLife.active = false` and `GripReach.active = false` when idle/zero-weight is unconditionally invisible, whereas pausing `AnimationPlayer` / `RetargetModifier3D` off-screen via `VisibleOnScreenNotifier3D` could affect root/action completion callbacks if an action plays off-screen.
   - *Recommended call:* Disable `BodyLife.active` and `GripReach.active` immediately whenever their weights are zero; throttle dual-skeleton evaluation off-screen **only** when `actions.acting.is_empty() and not moving()`, snapping pose on screen re-entry so combat/arrival timings never drift.

2. **Disabling `process_mode` and `StaticBody3D` colliders on `RestingPool` (200+) and `FrameCache` (700) hidden rooms:**
   - *Question:* Setting `view.process_mode = Node.PROCESS_MODE_DISABLED` on hidden resting/cached rooms stops child `_process` (`AfloatBob`, etc.); does also toggling `CollisionShape3D.disabled = true` on `WayObject` colliders break any preload or raycast tool?
   - *Recommended call:* Verify callers of `PhysicsDirectSpaceState3D.intersect_ray` across `src/runtime/`: `CommandRunner.door_at` projects AABBs rather than raycasting, and hover raycasts only pick visible viewport rooms. Disable both `process_mode` and doorway `CollisionShape3D`s on `put_to_rest()` / `hide_frame()` and restore both on `wake()` / `show_frame()`.

3. **`FrameBudget.thread_clock()` `/proc/thread-self/schedstat` reads and `project.godot` `always_track_call_stacks`:**
   - *Question:* `FrameBudget.held_usec()` (`src/runtime/core/frame_budget.gd:711-718`) requires `ran_at_draw` and `ran_at_end` on **every** frame (ADR 0463 rule 1), so skipping `thread_clock()` on short frames would break `held_usec()`. Meanwhile `FileAccess.open("/proc/thread-self/schedstat")` runs twice every frame via Godot's VFS. And `settings/gdscript/always_track_call_stacks=true` in `project.godot` adds per-call VM stack tracking on non-release runs.
   - *Recommended call:* Keep `held_usec()` exact every frame by adding a tiny `pread` helper on an already-open `/proc/thread-self/schedstat` file descriptor in `band_body` (~300 ns, zero `open`/`close` syscalls, zero String splits; fallback to `FileAccess` when native is off); cache the main-thread `FrameBudget` reference in a static variable so `Threads.main()` scopes skip `Engine.get_meta` and `_now_lock` (synchronizing with `Watchdog.stall_words()` only via atomic/minimal state or a `stall_requested` flag); flush `frames.jsonl` through `IoQueue`; and check whether any crash reporter reads GDScript call stacks in `run.sh` before toggling `always_track_call_stacks` off by default.

4. **Read-only `MapOverlay.resolve()` zero-copy contract:**
   - *Question:* `MapOverlay.resolve()` and `remembered_look()` currently `.duplicate(true)` on every call as defensive protection against callers mutating the returned Dictionary.
   - *Recommended call:* Recursively freeze cached resolved look Dictionaries (and `NatureKit` piece tables + `MapFiller` region specs) with Godot 4's `.make_read_only()` so any accidental mutating caller fails loudly in fast/map smokes (`layout_pipeline_smoke`, `architecture_smoke`) during testing, and only the 1–2 genuinely mutating callers explicitly `.duplicate()` what they edit.

5. **`WeatherView` & `PlaceParticles` GPU migration across Forward+, Mobile, and Compatibility:**
   - *Question:* `GPUParticles3D` vs. a stateless world-space modulo-wrapping vertex shader on a single static `MultiMesh` for rain/snow (currently up to 3,400 `CPUParticles3D` with 7.5 s synchronous `preprocess` stalls on `fall_beyond()`).
   - *Recommended call:* Use a stateless wrapping vertex shader on one static `MultiMesh` for `WeatherView` rain and snow: zero CPU particle integration, **zero `preprocess` stall** when doorways/openings change, deterministic at any timestamp for captures, and identical across Forward+, Mobile, and Compatibility.

6. **`EarlyPicture.draw_now()` 3D cost (ADR 0611) & `RoomPlans.lane` mutex removal:**
   - *Question:* `EarlyPicture` calls `RenderingServer.force_draw(true, 0.0)` before `LateWork` runs the step, re-submitting the unchanged 3D scene alongside 2D HUD text. ADR 0611 explicitly left open measuring `early_ms` on the edit machine's integrated GPU first.
   - *Recommended call:* Do **not** restructure the main 3D viewport into a `SubViewport` blindly—first read `early_ms` from the edit machine's real play log (or a targeted step probe); only decouple 3D reuse if `early_ms` exceeds ~4–5 ms. For `RoomPlans.lane`, once pure-array decoding (`TileStore.instances()`, `placements()`) and `FloorJob` array math move to C++ `NativeBands` with read-only frozen inputs, mark those jobs `laned() -> false` so worker batches run genuinely in parallel without stalling `RoomPlans.now()` on the main thread.

### Suggested execution order & rough pricing
1. **Wave 1 (Fast, highest safety & steady-state ROI — 1 Sonnet worker each, no bake):**
   - `FIX` (`NatureKit` data race & `Workers` task tracking) — ~30 min.
   - `PERF` (Figures, `BodyHold`, `SkeletonModifier3D` active flags, `LabelKinds` camera plane & sleeping labels) — ~1.5 h.
   - `PERF` (3D World standing scans, `OrbitRig` keep-out version stamp, `RestingPool`/`FrameCache` `PROCESS_MODE_DISABLED`, `EdgeLayer` $O(1)$ release & single sync, `SkyDome`/`AfloatBob` shader `TIME`) — ~2 h.
2. **Wave 2 (C++ `indemma-libs` & session/protocol pipeline — 1 Opus/Sonnet worker each, no bake):**
   - `PERF` (`mumetext`/`mumecore`: `.optimize()` PCRE2 JIT, literal hash table, single `plainOf` pass, detach `FrontendSession` `VirtualSocket` no-op telnet, lazy `FrontendSync::observationOf`) — ~2 h (`ctest` in `indemma-libs` + `mumecore_godot_smoke`).
   - `PERF` (`mumeproto` lazy `GmcpMessage`/`FrontendReplayCache` + direct `InProcessPeer`, `ProtocolDecoder` fast paths, `LineEngineNode` `StringName`/`fromUcs4`/`utf16`, `WildcardPattern` small buffers, `CommandEngine`/`ActionFacts`/`ConsolePanel` ring & paragraph trim) — ~2.5 h.
3. **Wave 3 (Background thread quietness, zero-copy overlays, HUD `PERF.92` slice, & native/GPU offload — no bake):**
   - `PERF` (`LinkThread` `next_timer_due_ms()`, `Watchdog` `Semaphore`, `FrameBudget` low-overhead main-thread path & `IoQueue` flush, read-only `MapOverlay`, off-thread `poll_rules`, `KitLoad.watch_reads` gate) — ~2 h.
   - `PERF.92` top offenders (`HudCorners`/`InfoBar.words_rect`, `SmartPanel`, `OrderBar`, `DoorRow`, `OwnCard`, `FrameStats`, `StatsBar`, closed `InventoryWindow`) — ~2 h.
   - `PERF` (`NativeBands` `instances`/`placements`/`geometry` + `-O3 -flto` + hoisted C-API loops, GDScript `GroundHeight` raw float/byte buffers, GPU `WeatherView` shader) — ~3 h.
