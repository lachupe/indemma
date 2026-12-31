---
status: current
checked: 2026-12-21
---
# Architecture

How Indemma's code is put together: the layers and the lint that holds them, the one composition root, the typed
contexts features read, the shared core services and native twins, and the rules every change keeps. The code is the
source of truth; this page says where to look. Tests and tools are in [testing-and-tools.md](testing-and-tools.md).

## File map

| Path | Role |
|---|---|
| `project.godot` | Main scene `scenes/world.tscn`; no `[autoload]` section, no addons in what ships (ADR 0220) |
| `scenes/world.tscn`, `src/runtime/app/map_explorer.gd` | `MapExplorer`, the composition root (below) |
| `src/runtime/app/*.gd` | The explorer's controllers: `SessionController`, `StartupWatch`, `Walker`, `Navigator`, `CameraController`, `InputController`, `MainMenu`, `RoomMenu`, `DiscoveryController`, `ProfilesController`, `StartController`, `LogOffController`, `ZoneController`, `CommandRunner` |
| `src/runtime/features/contexts.gd` | `Contexts`: the typed contexts handed to features |
| `src/shared/core/*.gd`, `src/runtime/core/*.gd` | Leaves with no project imports: `Grid`, `AtomicFile`, `JsonFile`, `SavedStore`, `IoQueue`/`IoJob`, `Workers`, `JobQueue`, `FanOut`, `FrameBudget`/`FrameMarks`/`MainThreadWaits`, `FastRooms`, `BuildClock`, `QuitClock`/`QuitExit`, `script_keeper.gd` |
| `src/runtime/app/baked_map_load.gd` | `BakedMapLoad`: the game's one load order of a map, from the bake's files |
| `tools/found_gd/layout/layout_pipeline.gd` | `LayoutPipeline`: laying a map out, for tools and tests only |
| `src/runtime/session/protocol.gd` | `Protocol`: every MMapper frontend-protocol package name, and the one Room.Info id parse |
| `src/runtime/render/material_library.gd`, `src/runtime/render/layers.gd` | `MaterialLibrary` (shared materials), `RenderLayers` (visual layers and node groups) |
| `native/` | C++ GDExtensions with GDScript twins: `band_body/`, `mumecore_godot/`; [native/README.md](../../native/README.md) |
| `bake/` | The bake's code: the Python package `bake` and the Godot bake steps (`bake/steps/`); not exported |
| `tests/architecture_layers.txt` | The layer of every `src/` file |
| `tests/test_folder_split.py` | The folder split: which top (`bake/`, `src/shared/`, `src/runtime/`) may name which |
| `tests/architecture_allowlist.json` | The ratchet's frozen counts and the reasons kept counts stand |
| `tests/architecture_smoke.gd` | The lint: layers and counted patterns, against the allowlist |

## Layers

1. The tops (ARCH.22b), by who runs the code:
   - `bake/`: the bake's code, the Python package `bake` (on `sys.path` from the project root) and the Godot bake steps
     in `bake/steps/`. The game's export leaves it out (`export_presets.cfg`, beside `tools/*`).
   - `src/shared/<layer>/`: what the bake's Godot steps and the game both run, exactly what `godot_reach()` reaches in
     `src/` (core, map with `height/`, profile, ground, rooms).
   - `src/runtime/<layer>/`: the game alone, every other `src/` file.
   - `tools/`: developer tools (probes, captures, Meshy, Blender, store, gates) and the bake's commands (`world_bake.py` ...).
   `tests/test_folder_split.py` holds which may name which: `bake/` names `bake/` and `src/shared/`; `src/shared/` only
   `src/shared/`; `src/runtime/` any of `src/`; nothing under `src/` names `bake/` or `tools/`; and the bake's reach holds
   nothing under `src/runtime/` (`tests/folder_split_allowlist.json`, empty, only goes down).
2. The layers, lowest first:
   `core → launcher → data → map → profile → session → ground → render → bodies → rooms → world → features → app → demo`.
   A `src/` file may name, by `class_name` or by `preload`, only files of its own layer or a lower one.
3. `tests/architecture_layers.txt` maps each file to its layer, one `<path or glob> <layer>` a line: `src/<top>/<layer>/*`.
   An exact path wins over a glob; among globs the first match wins (`*` crosses `/`).
4. Directory = layer (ARCH.18): the layer is the second path step (`src/shared/map/*` and `src/runtime/map/*` → map,
   `src/runtime/hud/*` and `src/runtime/audio/*` → features), and a file's directory is its layer's. The ground-height
   family sits in `src/shared/map/height/` (map layer: the layout holds the height function).
5. A `src/` file no line maps fails the lint, and so does one outside `src/shared/` and `src/runtime/`. `bake/`, `tools/`
   and `tests/` have no layer.
6. New files go into `src/runtime/<layer>/`, or `src/shared/<layer>/` when the bake's steps run them too (the guard fails
   a runtime file the bake reaches). The lint (kind `misfiled`) counts a file whose own line in the layer map names another
   layer than its directory; it is allowlisted with a reason and falls (none today). Moving a file is `git mv` of the file
   and its `.uid`, then `tools/move_paths.py` with the pair in `tools/moved_paths.json` (it rewrites every mention; re-run it
   on a late branch: by default it rewrites only the files the branch changed since origin/main, so main's bake inputs
   keep their sums; `--all` rewrites the whole tree).

Lower layers reach upward through hooks the higher layer installs, never by naming it: `MapOverlay.seeding` (the
overlay's seeded props, installed by whoever builds an overlay), `BakedMapLoad.Options.ground_prep` (the ground's
input, made by `GroundInput` and kept as a plain `RefCounted` in `BakedMapLoad.Loaded.ground`), and Callables in the
contexts.

## The ratchet

`tests/architecture_smoke.gd` counts, per file under `src/`, `bake/` and `tools/`, the patterns below in code lines (comments
skipped), and compares each count with `tests/architecture_allowlist.json`.

| Kind | Counts | The one owner, not counted |
|---|---|---|
| `app_lookup` | `app.get(`, `app.has_method(`, `app.call(`, `app.set(` | |
| `app_in` | `"name" in app` | |
| `app_untyped` | `var app: Node` or an untyped `var app` | |
| `static_var` | `static var` | |
| `material_new` | `StandardMaterial3D`/`ShaderMaterial`/`ORMMaterial3D.new(` | `src/runtime/render/material_library.gd` |
| `protocol` | a written-out package name (`"MMapper.X"`, `"Room.X"`, `"Char.X"` ...) | `src/runtime/session/protocol.gd` |
| `grid_const` | `MapRoomView.SIZE` and its other grid constants | |
| `load_order` | `set_decks(`, `SpaceRules.derive(`, `seat_vertical(`, `apply_spaces(` | `tools/found_gd/layout/layout_pipeline.gd` |
| `group_task` | `WorkerThreadPool.add_group_task(` / `wait_for_group_task_completion(` | `src/shared/core/fan_out.gd` |
| `add_task` | `WorkerThreadPool.add_task(` | `src/shared/core/workers.gd` |
| `thread_new` | `Thread.new(` | `src/shared/core/workers.gd` |
| `placement_y` | `position.y` / `origin.y` written | `src/runtime/ground/placement.gd` |
| `height_source` | a height worked out by a ground module's function, or the old floor names | the `HEIGHT_IMPL` files (ARCH.13; in `src/shared/map/height/`, `src/runtime/ground/land_height.gd`, `src/runtime/rooms/ground_field.gd`; LandHeight and GroundField are in the kind); a sibling in `bake/ground/` and `src/runtime/ground/` is counted |
| `json_read` | a JSON file read and parsed in place (`JSON.parse_string(FileAccess.get_file_as_string(`...), `src/` only | `src/shared/core/json_file.gd` (`JsonFile`) |
| `json_write` | a JSON text written to a file in place (`IoQueue.replace`/`AtomicFile.write_text`/`store_string` of a `JSON.stringify`; ARCH.10), `src/` only | `src/shared/core/json_file.gd` (`JsonFile.write()`, `text()`) |
| `file_write` | a file opened for writing in place (`FileAccess.open(.., WRITE/READ_WRITE)`; ARCH.10), `src/` only; saved state goes through `AtomicFile.write_text()`/`JsonFile.write()`, what stays (logs, appends, caches) is allowlisted with its reason | `src/shared/core/atomic_file.gd` |
| `profile_write` | `.save_profile(` outside the store (ARCH.10): a profile changes through `ProfileStore`'s fields (`set_field`, `set_field_now`, `set_discovery`), `src/` only | `src/runtime/profile/profile_store.gd` |
| `write_in_frame` | a whole file written by the caller (`JsonFile.write(`, `AtomicFile.write_text/bytes(`), `src/runtime/` only, the launcher aside: in play a write goes to the writer's thread through `IoQueue.append/replace/in_order`, since any write can wait for the disk's journal; what stays (start-up, a worker's or the writer's own, click-only until PERF.66) is allowlisted with its reason | `src/runtime/core/io_queue.gd` (`IoQueue`) |
| `bake_read` | any bake file named (`path_join("<name>")` of a name world.json names or `BakeFolder.NAMED`), the `res://data/world` literal, or any `MUME_*`/`INDEMMA_HEIGHTS` variable read (a bake is one folder, BAKE.1) | `src/shared/map/bake_folder.gd` (`BakeFolder`) |
| `link_subscribe` | a `MumeLink` signal connected (`.connect(`/`.disconnect(`/`.is_connected(`, `connect("name"`) | `src/runtime/session/package_router.gd` (`PackageRouter`) |
| `command_sink` | `link.send_command(` / `link.send_package` (a line or package sent to MMapper outside the sink; ARCH.1) | `src/runtime/session/command_sink.gd` (`CommandSink`) |
| `link_driving` | `.is_driving()` asked of the link (ARCH.1) | `src/runtime/session/command_sink.gd`; the definer `src/runtime/session/mume_link.gd` is not counted |
| `auto_note` | the auto rule written outside the sink: `auto_commands.note(`, `commands.note_auto(`, a feature's own `func note_auto(` (ARCH.1) | `src/runtime/session/command_sink.gd` |
| `fake_link` | a class `extends MumeLink` (also under `tests/`; ARCH.28): the stand-in is `OfflineLink` | `src/runtime/session/offline_link.gd` (`OfflineLink`) |
| `reader_receive` | `.receive(` in `tools/`: a tool feeds frames with `OfflineLink.feed()` so the router fans them out; it does not call a reader (ARCH.28) | counted in `tools/` only |
| `tests_from_tools` | `res://tests/` named in `tools/`; a tool's helpers live in `tools/lib/headless_world.gd` and its test-style base in `tools/lib/tool_base.gd` (ARCH.28, ARCH.21); only the hand fixture under `tests/fixtures/` is read by path | counted in `tools/` only |
| `window_internal` | a `MapWindow` subsystem reached through the window by name: `window.reach_preload.`, `.resting_pool.`, `.local_spaces.`, `.roofing.`, `.wall_fade.`, or the window fetched up the tree: `get_parent() as MapWindow`, `.get_parent().get(` (ARCH.14), `src/` only | `src/runtime/world/map_window.gd` |
| `explorer_reach` | `explorer.` or `MapExplorer` in `src/runtime/app/` (ARCH.17): a controller holds its ports, not the explorer ("Controllers take ports" below); frozen 2026-10-31 at 2607 (2638 with the composition root, now left out) | the composition root, `src/runtime/app/map_explorer.gd` and `explorer_root.gd` |
| `misfiled` | a `src/` file whose directory's layer (its `src/<directory>/*` line) is not the layer its own line gives it, or that sits at the top of `src/` (ARCH.18); none today | |
| `tools_from_src` | `res://tools/` or `res://bake/` named in `src/` (ARCH.18, ARCH.22b): the export leaves `tools/*` and `bake/*` out, so the game and editor never load from them | |
| `surround_shell` | `TileStore` or a `"shell"` key in `instance_surround.gd` and `surround_*.gd` (FIX.652): the bake's SHELL points (`FrameLandFile.shell_plane()`) decide who owns a cave shell frame's rock; none today | |
| `awaited_answers` | in `src/runtime/hud/` and the trade, followers and group state: a member list of what waits for MUME (`var pending: Dictionary`, `_asked`, `awaiting` ...), a limit for it (`AWAIT_SECONDS`, `GIVE_UP_MS` ...) or `HudStyle.account_menu_wait(`, the account menu's own timer (FEAT.719); a button follows its own command through `CommandButton`/`CommandPress` | |
| `upward_edge` | the files of a higher layer a `src/` file names | |

The allowlist's keys:
- `counts`: `{kind: {res:// path: count}}`, the most each file may hold. A file over its count fails, and the
  failure names the new lines and the allowlist line that would allow them. A file under its count is reported with
  the line to lower, in the same landing.
- `reasons`: `{kind: {path: why}}`, why a kept count stands and how it would be cut. The test does not read it and a
  freeze keeps it.
- `enforce`: `true`. With `false`, excesses are printed as "would fail" and the test passes.
- `frozen`: the date of the first freeze.

Re-freeze after removing violations:
`./run.sh --headless --script tests/architecture_smoke.gd -- --freeze` (every kind) or `-- --freeze=upward_edge`
(one kind; the rest unchanged). The test also prints each layer's upward edges (file → names), so what is left to
cut is visible.

## The composition root

`MapExplorer` (`src/runtime/app/map_explorer.gd`, the root node of `scenes/world.tscn`) builds and owns everything the
game runs. There are no autoloads: nothing is reachable by a global name except `class_name`d scripts and their
static members.

- **Members it creates.** The map (`catalogue`, `overlay`, `window`), the camera rig, lighting, the player's figure
  and ghost, the HUD, the console, the link and the session's stores. `layout` is `catalogue.layout`.
- **Controllers.** Each `src/runtime/app/` controller is made with the explorer. A ported one is made with its ports
  (`ZoneController.new(contexts)`) and its peers wired by `ExplorerRoot.wire_controllers()`; the rest are still made with the explorer
  (`CameraController.new(self)`) and hold it typed as `MapExplorer` until their slice (see "Controllers take ports").
- **`_ready()` order.** In the game's own scene it first installs `IoQueue` on the tree root (`IoQueue.install()`):
  a test that builds the explorer keeps writing at once. `Contexts` is made with the explorer (a member, so a controller
  is handed it as it is made); `_ready()` fills each context with the members or with Callables that read them, wires
  the controllers' peers (`ExplorerRoot.wire_controllers()`), and only then adds the window, rig, views and features.
- **Features.** `add_feature(node)` gives a feature the contexts through `bind_contexts(contexts)` (and `app` to
  the few not migrated, which the `app_*` counts hold), appends it to `features` and adds it as a child. Its own
  `_ready()` then connects to the link and the menus.
- **Loading.** `StartupWatch.begin_load()` runs `BakedMapLoad.open_map()` on a loader thread. `finish_load()` takes the
  result up on the main thread through `BakedMapLoad.commit()`. The game reads the baked layout and never lays a map
  out; a changed overlay shows after the next bake.

## Typed contexts

`Contexts` (`src/runtime/features/contexts.gd`) has six context members, each a small `RefCounted`, and the body's port
`body_view` (`BodyView`: `current`, `body_room`, `body_confirmed`, `peeking`, written only through its methods;
MapExplorer has no member of those names, so every reader asks the port: `explorer.body_view.current`, `ports.body_view`):

| Context | Holds |
|---|---|
| `session` | `link`, `room_objects`, `room_chars`, `occupants`, `group`, `collector`, `vitals`, `char_sheet`, `char_modes`, `skills`, `quiet`, `readers`, `lifecycle`, `gate` (`SessionGate`: `driving()`, `echo()`, `trade_running()`, `in_fight_self()`, `fight_in_room()`, `why_not(kind)`; ARCH.20); `router()`; accessors for the profile, remote echo, upstream, last position, `game_away()`, `mmapper_url()`, `profiles()` |
| `body` | `fps`, `actor`, `rig`; accessors for the body's room, facing, came-from, first person and `player_spot()` |
| `ui` | `hud`, `features`, `context_providers`; `add_feature()`, `can_add_feature()`, `pickers_open()`, `profile_open()`, `end_peek()`, `trade_running()`, `collecting_changed()`, `command_pending()`, `keepers()`, `profile_screen()`, `viewport()`, `add_node()` |
| `commands` | `sink` (the `CommandSink`), `send_to_mume()`, `send_auto()`, `press()`, `run()` |
| `map` | `catalogue()`, `overlay()`, `window()`, `loading()`, `terrain` (the explorer's `world_terrain`) |

1. A member the explorer never reassigns is a plain typed reference. One it reassigns or computes (the map, overlay
   and window on every load, the profile, the body's room) is a private Callable behind a typed accessor.
2. A feature never keeps what an accessor returns: the window is freed and replaced on a load.
3. A context holds only what a migrated feature reads. A missing member is added, typed, in its own commit, when its
   first user migrates; never as a new `app.get()`.
4. `persist()` on the root: whether this explorer keeps state between runs (false in a test run).
5. The features that bind contexts include `Collector`, `CharItems`, `RoomContents`, `Inventory`, `TradeWindows`,
   `CharacterSheet`, `ExaminePopup`, `SkillsList`, `GroupAsks`, `LiveCapture`, `ContainerView` and `FarWays`
   (`grep -rn "func bind_contexts" src`).

## Controllers take ports

ARCH.17: the `src/runtime/app/` controllers called each other and read the explorer's members through one shared `explorer`
(2627 reaches on 2026-10-31; `explorer_reach` is empty: the camera, navigator, session, overlay document, start-up watch and profiles controllers are at 0, the session controller with 37 peer fields and `SessionContext.link_now()` for the link a test replaces). A controller now takes the narrow ports it uses, as a feature does:

1. **Ports are `Contexts`, the same object the features get** (one port system, not two). A controller is made with
   it (`RoomMenu.new(contexts, room_context)`) and reads `ports.map.catalogue()`, `ports.ui.hud`, `ports.body_view.current`.
   What a port lacks is added to the context it belongs to, typed, by rule 1 of "Typed contexts" (a `host_` Callable
   where the explorer reassigns the value).
2. **Peers are typed fields**, set once by the composition root (`ExplorerRoot.wire_controllers()`): `room_menu.navigator`,
   `start_controller.session_controller`. A controller names only the peers it calls, never the explorer.
3. **State moves with the code** ("Split files"): what only a controller writes is its own (`RoomMenu.room_id`); a node the explorer puts in the tree and the tests read stays the explorer's and
   is handed in (`RoomMenu.popup` is `room_context`).
4. **Methods, not lambdas, into what the ports hold.** A controller registers its own methods with the lifecycle, the
   menus or a signal of a port's object: a GDScript lambda holds its RefCounted controller, which holds the ports,
   which hold the lifecycle, and the cycle is never freed (a leak count found it, 2026-10-31).
5. **The ratchet** `explorer_reach` counts `explorer.` and `MapExplorer` per file of `src/runtime/app/`; a ported file is at 0
   and leaves the allowlist. Ported: `LogOffController`, `StartController`, `ZoneController`, `RoomMenu`, `CommandRunner`, `InputController`,
   `Walker` (the eased `room_scale` is the walker's now), `DiscoveryController`, `MainMenu`, `Navigator` (the body's came-from side, the under-rock flag and the pace of the steps are `BodyContext` members; `UiContext.refresh_present()`, `MapContext.horizon_view`), `CameraController` (its zoom, facing and
   eyes writes go through `BodyContext.set_zoom_base()/set_facing()/set_first_person()`; `travel_zoom` and `combat_camera` are `BodyContext` fields).
   `StartupWatch` and `ProfilesController` (the map, overlay, window, world surface and path writes are `MapContext` setters, `MapContext.replace_window()` puts a loaded map's window in the tree; the loader thread and `initial_reference` are `Contexts.start`; the profile, store, knowledge and race-table writes are `SessionContext` setters; `ProfilesController` owns `xp_floors`). `release()` on predelete lets go of peers and ports.
   The status notice is `StatusNotice` (`src/runtime/hud/status_notice.gd`), held by `Contexts.UiContext` (`ports.ui.tell()`, `notice()`); the explorer keeps none. Left of ARCH.17: the geo_tool undo journal; the composition root is not counted.

## Core services

| Service | File | Contract |
|---|---|---|
| `Grid` | `src/shared/core/grid.gd`, `grid.gdshaderinc` | Cell width, level height, the four sides in per-side-array order. `MapRoomView.SIZE` and the like are aliases of it |
| `AtomicFile` | `src/shared/core/atomic_file.gd` | Write beside, then rename: a failed write never truncates. No state; any thread |
| `IoQueue`, `IoJob` | `src/runtime/core/io_queue.gd`, `io_job.gd` | The game's one writer thread for files during play: `append()`, `replace()`, `run()`, `log_line()`; saves batched to quiet moments. Without it installed (tests, tools) a store saves on its own Thread |
| `JobQueue` | `src/runtime/core/job_queue.gd` | Work on `WorkerThreadPool`, taken up on the main thread a few results a frame (`poll()`). Each job carries its owner's stamp; `bump(owner)` drops results made for a state that no longer holds |
| `Workers` | `src/shared/core/workers.gd` | The one way GDScript reaches a thread: `Workers.start(work, key, high, description, queued)` on the pool, `Workers.thread(work)` for a thread of its own. A key's first start runs alone (godot#124010; `start` answers -1 until it has finished); JobQueue keys its jobs by script and method (`Workers.key_of`). A game task is high priority (the low lanes are the engine's loads and pipeline compiles, FIX.1196, and the background groups of `Workers.start_fan_out()`); a queue's jobs (`queued`: JobQueue, TileRing) run at most `queued_most()` at once (half the pool, at least `ENGINE_RESERVE` threads left to the engine's own tasks), `start` answering -1 over it. `start_fan_out(task, count, label)` posts a background group as lanes, at most one for each low priority thread; a lane takes the next item until none is left, and the first group of a label runs item 0 alone before the others. Each lane first posts an empty urgent engine task (`wake_a_free_thread()`): the pool can lose the wake of an urgent task posted while a background group is being taken up, and that task then waited until the group ended (FIX.2141). `end_all()` waits for those empty tasks. The ground's and the room plans' lanes stay: they serialise whole bodies. Whoever starts a task waits for it before the scripts end: the pool keeps a finished task's callable, and what it holds, until then, and one left over holds the quit for ever (`WindowRoofs.end_dropped()`). |
| `FanOut` | `src/shared/core/fan_out.gd` | The one place that hands a numbered group of items to the pool. For the godot#124010 first-run race, `run()` runs item 0 on the caller first; `start()` posts a background group and is called through `Workers.start_fan_out()`, which keeps which labels have had their first group and holds that group's other items back itself, so the far tiles, which reach `FanOut` through `run()`, do not reach `Workers`. Groups of different labels, later groups and other threads are not held, so code a pool thread shares with them must not depend on it. Never called from a pool task. `run()` holds its caller and is urgent; `start()` is background work and never is: the engine culls and compiles the draw on the same pool and would queue behind it. `threading/worker_pool/low_priority_thread_ratio` keeps low priority work to seven threads in ten. High priority queue jobs (`JobQueue`, `TileRing`) may still take the rest, so the draw can wait for one such job, never for a whole group (PERF.228) |
| `FrameBudget` | `src/runtime/core/frame_budget.gd` | One streaming budget a frame: 6 ms at rest, 12 ms while filling, 3 ms in a step's frame (`CAP_USEC`). Work asks `take()` and reports `spent()`. Frames over 25 ms of work are logged to `user://logs/frames.jsonl` with their owners. `FrameMarks` brackets the frame's `_process`; `MainThreadWaits` names what a long frame waited on (Linux) |
| `BakedMapLoad` | `src/runtime/app/baked_map_load.gd` | `open_map()` on the loader thread: map, overlay, land, baked layout, ground input, edges, land pictures. `commit()` on the main thread |
| `LayoutPipeline` | `tools/found_gd/layout/layout_pipeline.gd` | Tools and tests only. `load()` and `relayout()` from any thread, in the order map, overlay stack, land, decks, spaces (`found.json` or the rules), elevation, paths, water, the hand's checks, optional ground input. `commit()` on the main thread seats the vertical spaces. `fingerprint()` names a layout in one string. `Options.parallel` fans the independent stages out |
| `CommandSink` | `src/runtime/session/command_sink.gd` | The one way a line or package goes to MMapper: the open/driving guard and its notices (`driving()`, `refusal()`), the echo, the taps, `send_auto()`/`note_auto()` (the one Log line per automatic send), `send_package()`. Session layer; made by `SessionController`. Ratchet kinds `command_sink`, `link_driving`, `auto_note` |
| `ClientVerbs` | `src/runtime/session/client_verbs.gd` | The client's only bare words, the offline door and the offline step (`ClientVerbs.ALLOWED`, FEAT.364), asked once by `SessionController.run_line()`; `client_verbs_smoke` holds the list. Every other client command (`#goto`, `#createticket`, `#socials`, `#collect`, `#scouting` ...) is a `#` command in `CommandRunner` |
| `Protocol` | `src/runtime/session/protocol.gd` | Package names as String constants, `MumeLink`'s subscriptions, `room_id_of()` |
| `MaterialLibrary` | `src/runtime/render/material_library.gd` | `standard()`, `shaded()`, `shaded_with()`, `see_through()`, `faded_model()`: one shared material per look; `keep()`/`pin()` for those warmed |
| `RenderLayers` | `src/runtime/render/layers.gd` | The visual layer bits and node groups light and rock read |
| `FastRooms` | `src/runtime/core/fast_rooms.gd` | One switch for the native tile unpacker, the plan workers and the room data cache; on unless `--no-fast-rooms` or `INDEMMA_FAST_ROOMS=0` |
| `QuitClock`, `QuitExit` | `src/runtime/core/quit_clock.gd`, `src/runtime/core/quit_exit.gd` | Times each quit step; after the tree has left, `save_at_exit()` everything and end the process without freeing |
| `script_keeper.gd` | `src/shared/core/` and `src/runtime/core/` | Holds every loaded script to engine exit, so the exit clears them all; preloaded first by `tests/test_support.gd` |

## Native extensions and their twins

Each native class has a GDScript twin that gives the same answers. The twin is used wherever the library does not
load (no `.so`, another OS or CPU, the web export) or a switch turns it off. The `.so` files are not in git:
`tools/native_libs.py` (run by `tools/worktree_setup.sh`) puts the build for the current sources in place, and
`tools/build_native.sh` builds it.

| Native | Library | Twin | Switch | Held equal by |
|---|---|---|---|---|
| `NativeBands` | `native/band_body/`, `native/bin/libband_body.so` | `TileStore`'s tile arrays unpacked in GDScript, chosen in `src/runtime/rooms/band_bodies.gd` | `--native-bands`, `INDEMMA_NATIVE_BANDS=0/1`, fast rooms | `tests/tile_store_smoke.gd` (fast) |

`INDEMMA_NATIVE_LIBRARY=res://...` loads another `.gdextension`. `tests/native_fallback_smoke.gd` (fast) uses a missing
one to check the fallback. The start log names which body is in use.

Both twins load through `NativeLoader` (`src/runtime/core/native_loader.gd`: platform test, environment override, load, class
check, the reason kept; `INDEMMA_NATIVE_LIBRARY` for the tile unpacker).
The CPU hashes behind the
noises are one definition per language (`ValueHash`, `bake/shared/noise.py`) from `data/vocab/hash_noise.json`, held by
`test_vocab_parity.py` and `vocab_parity_smoke`.

## How subsystems talk

- **Down the layers, by typed calls.** A higher layer calls a lower one's API directly: views read `MapLayout`,
  `RoomFacts`, `RoomSky` and `GroundHeight`.
- **Up, by signals.** Lower-layer objects emit signals and never name their listener. `MumeLink` emits
  `package_received`, `position_changed`, `session_state_changed`, `link_state_changed`, `terminal_output` and
  `channel_text`; its one subscriber is `PackageRouter.of(link)` (R7), and readers register there:
  `on(package, handler)` / `on_each(packages, handler)` for the packages they read, `on_session_state()`,
  `on_position()`, `on_terminal()`... for the rest, in registration order, synchronously. Stores and feeds (`GroupState`, `CharVitals`, `RoomChars`, `XmlStream`, `Collector`) emit their
  own. `SessionController.setup_link()` wires the explorer's stores to the link and the HUD. Features connect in their
  own `_ready()`, through the contexts.
- **Protocol frames.** A reader matches `package` against `Protocol` constants, never a literal.
- **Features to the game.** Through `Contexts`: a command through `commands.send_to_mume()` (or `send_auto()` for one the client sends by itself), its guard and packages through `ctx.sink()` (`CommandSink`), the client's own bare words in `ClientVerbs`, a room-menu item by appending to
  `ui.context_providers`.
- **Hooks.** Callables a higher layer installs on a lower object (`MapOverlay.seeding`,
  `BakedMapLoad.Options.ground_prep`, `IoQueue.quiet_source`).
- **Threads.** A worker job returns a value and the main thread takes it up (`JobQueue.poll()`, `commit()`). Workers
  never call into Nodes.

## Rules a change keeps

1. **Layers.** No new upward edge; the edges left each carry a reason. Enforced by `architecture_smoke`
   (`upward_edge`), with the map in `tests/architecture_layers.txt`.
2. **Counts only go down.** No file over its allowance in any kind. A count you lowered is lowered in the
   allowlist in the same landing. Enforced by `architecture_smoke` (`"enforce": true`).
3. **No string lookups on the explorer.** Features read `Contexts`; a missing member becomes a typed member.
   Enforced by `app_lookup`, `app_in`, `app_untyped`.
4. **One owner per concern.** Protocol names live in `Protocol`, the load order in `BakedMapLoad`, materials in
   `MaterialLibrary`, pool group tasks in `FanOut`, a y on the land in `Placement.place()`, heights in
   `src/shared/map/height/` (`GroundHeight`). Enforced by the kinds in the table above.
5. **Every `static var` has a reset and a thread contract.** It is written on the main thread only, or kept behind
   its own lock, and the reason is in the allowlist's `reasons`: a file with a `static var` and no entry there fails
   (`static_var`). What is worked out from one map is that map's (`MapCatalogue.derived_get/keep/set`, one lock, freed
   with the map), never a static keyed by the map's instance id. Which thread a call is on is asked of `Threads` alone
   (`thread_id`, allowlist 0); `Engine.set_meta(` is a global channel with no owner, counted with a reason per file
   (`engine_meta`); a value a call needs is handed to it (`relief_mesh()` is given its `RoomPlans`), not left in Engine's meta.
6. **Threads.** The main thread owns Nodes, scene resources and every unlocked static. Worker work goes through
   `Workers` (`JobQueue` and `FanOut` sit on it or beside it). They take snapshots, return values, and call no Node and no
   unlocked static. `MapOverlay.resolve()` and `map_facts()` are asked on the loader's thread too, and each
   overlay has one memo owner: the thread that made it (`Threads.id()` in `_memo_owner`), until a job `claim()`s it
   (`BakedMapLoad.open_map()` claims the copy it works on) and
   `BakedMapLoad.commit()` claims it back for the main thread. A copy nobody owns (`disown()`: `snapshot()`, `OverlayCopies.reading_copy()`)
   keeps no memo, so another thread works the answer out afresh; a non-owner's ask of the live overlay warns once per call
   site (no hard assert yet). A worker that only reads the stated skies and regions (the forest band) reads
   `OverlayCopies.reading_copy()`, taken on the main thread (~10 ms a map load), not the live overlay. A worker's hot loop copies the members it reads into
   locals: another object's `object.member` takes a lock shared by every thread. Checked by
   `tests/layout_pipeline_smoke.gd` (parallel and serial fingerprints equal) and `tests/job_queue_smoke.gd`.
7. **No file writes on the main thread in play.** Use `IoQueue`, and `AtomicFile` for whole files. Checked by
   `tests/io_queue_smoke.gd`.
8. **Streaming work stays in the frame budget.** After `finish_load()` no whole-world pass runs synchronously on the
   main thread. Speed is measured by probe legs (`tools/perf_probe.gd`), not by wall-clock asserts in ordinary
   tests; timing checks live in the nightly tier. Checked by `tests/frame_budget_smoke.gd`.
9. **A move changes no logic; a logic change moves no code.** A function group moved out of a large file keeps its
    callers working through one-line forwarders until they are repointed. The explorer's menu and input methods
    listed above stay as forwarders for good. This is a review rule; the equivalence checks in
    [testing-and-tools.md](testing-and-tools.md#equivalence-checks) back it.
10. **Native and GDScript twins stay equal.** A change to one changes the other. Enforced by the twin tests in the
    table above.
11. **Every script and shader commits its `.uid`.** Enforced by `tools/quick_gate.sh` (it fails on an untracked
    `.uid`).
12. **Tests read the shipped layers, never the live `data/world_overlay.json`.** Enforced by `tests/test_support.gd`
    (`_live_overlay_held()`).

## Split files

Large files are split by extracting one function group into a new file of the right layer, under a claim
(`tools/claim.sh`), with no logic change (rule 10). **The state moves with the functions.** The new file is a class
(RefCounted or Node) that owns the fields it reads; the host holds an instance and callers use it by name
(`layout.positions.local_of(id)`), never through a forwarder on the host. A static helper over the host
(`static func f(host, ...)`) is allowed only where it reads public members; one that reads `host._x` means the state
did not move. A forwarder kept after a split is dated and deleted at the next landing that touches the file; "for one
round" means one landing. Worked example: FEAT.88 part 2, where the EntityView components (`body_model.gd`, `BodyActions`)
own their state and are called by name, with no forwarders. The ratchet counts it: kind `private_reach` (another
object's `receiver._name`, property proxies `get: return takeup._x` included) and kind `forwarder` (functions and
one-line property proxies) per file in `tests/architecture_allowlist.json`, which may only fall. The explorer's work lives in the `src/runtime/app/` controllers.
`MapLayout`'s groups live in `src/shared/map/` and `src/runtime/map/` (`rect_index`, `room_positions`, `space_nesting`, `space_entries`,
`layout_placement`, `storeys`) and `tools/found_gd/ground/layout_land.gd`. `MapOverlay`'s live in `src/map/overlay_{io,keys,schema}.gd`
and `src/runtime/rooms/room_seeding.gd`. `SpaceRules`' live in `src/map/space_rules_{map,frames,finds}.gd`, and
`GeometryOps`' in `src/features/edit/ops_*.gd`. The room view's builders live in `bake/rooms/` and `src/runtime/rooms/` and the terrain's
helpers in `bake/ground/` and `src/runtime/ground/`, `src/shared/map/height/` and `src/world/ground_*.gd`. File sizes are reported by `tools/project_audit.py`; they are
not a gate.

## How to verify

| Check | Command | Tier |
|---|---|---|
| Layers and counts | `./run.sh --headless --script tests/architecture_smoke.gd` | fast; always run by `tools/quick_gate.sh` when a `.gd`, `project.godot` or data/tests JSON changes |
| Every script compiles | `tests/scripts_compile_smoke.gd` | fast; the gate on any `.gd` change |
| Load order and parity | `tests/layout_pipeline_smoke.gd` | map |
| Grid aliases | `tests/grid_smoke.gd` | fast |
| Render layers | `tests/render_layers_smoke.gd` | fast |
| Jobs, budget, writer | `tests/job_queue_smoke.gd` (fast, serial), `tests/frame_budget_smoke.gd`, `tests/io_queue_smoke.gd` | fast |
| Protocol, materials | `tests/protocol_smoke.gd`, `tests/material_library_smoke.gd` | fast |
| Native twins | `tests/native_fallback_smoke.gd`, `tests/tile_store_smoke.gd` (fast) | |

## History

`git show docs-archive-d6:docs/architecture-plan.md`,
`git show docs-archive-d6:docs/architecture-briefs.md`,
`git show docs-archive-d6:docs/handover.md`.
