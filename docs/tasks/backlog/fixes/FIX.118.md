---
id: "FIX.118"
kind: "fix"
status: "done"
priority: "P1"
area: "bugfix"
legacy_id: "FIX.118"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1507-1518"
closed: "2026-11-02"
---

# FIX.118 The release build crashes at exit: "double free or corruption"

## Cause found and fixed (2026-10-14, mume-da on the aza desktop)

**The cause: the native band body (`NativeBands`, libband_body.so) was kept in Engine's meta (`MumeNativeBands`,
`BandBodies.native()`) until Engine itself was deleted.** Godot's `Main::cleanup()` (main/main.cpp, 4.7.2) deletes
the main loop, finishes the script languages, deinitializes the GDExtensions (`deinitialize_extensions(SCENE)` ...)
and closes their libraries (`unregister_core_extensions()`), and only then `unregister_core_types()` deletes the
Engine singleton, whose `Object::~Object()` clears its metadata and unreferences the body: a RefCounted whose
extension is gone, through freed memory. Most of the time the stale memory still reads right and the exit is clean;
sometimes the heap is corrupted and glibc aborts later, the ThinkPad's "double free or corruption (!prev)", or, on
this desktop's core from the release of 2026-10-03 (pid 1654136), `free()` aborting inside `XCloseDisplay()` →
`_XFreeAtomTable()` in `finalize_display()`.

**Reproduced every time** with `MALLOC_PERTURB_=165` (glibc fills freed memory, so a use after free cannot read
right): the release build of 961b9c1a4 (`tools/make_release.sh`), started in a real window under Hyprland 0.56
(Wayland, Xwayland), the warm-up on, closed through the compositor (`hyprctl dispatch
"hl.dsp.window.close({window='pid:N'})"`, the window's close button) 5, 12, 25, 60 and 300 s after the start:
**9 of 9 runs SIGSEGV at exit**, Mobile, Forward+ and Compatibility alike, every core the same stack. Without the
variable 1 run of 1 exited clean (the usual case). Backtrace with a Godot 4.7.2-stable (ed1daf0) release template
built here with debug symbols, the same .pck:

    #0  RefCounted::unreference (core/object/object.h:525)
    #1  Variant::ObjData::unref (core/variant/variant.cpp:1122)
    #4  KeyValue<StringName, Variant>::~KeyValue          key = "MumeNativeBands"
    #8  HashMap<StringName, Variant>::_clear_data          Object's metadata
    #10 Object::~Object (core/object/object.cpp:2372)
    #11 memdelete<CoreBind::Engine>
    #13 unregister_core_types () (core/register_core_types.cpp:425)
    #14 Main::cleanup (main/main.cpp:5398)
    #15 main (platform/linuxbsd/godot_linuxbsd.cpp:126)

The other objects kept in Engine's meta do not outlive the tree: RoomPlans' FLOOR_SCOPE only for one call,
IoQueue's SHARED removed when it closes.

**The fix (`src/runtime/rooms/band_bodies.gd`):** when `native()` keeps a loaded body, it connects `forget_native()` once
to the root's `tree_exiting`, which Godot emits after every node's `_exit_tree()` (children first: the plans'
workers are joined by then) and before the main loop is deleted, so the body is let go while its extension is
still loaded. `forget_native()` removes only what is there. **After the fix: 5 of 5 runs exit 0** under
`MALLOC_PERTURB_=165` (Mobile at 5, 20 and 120 s, Forward+ and Compatibility at 30 s), and the symbol build
under `MALLOC_PERTURB_` with glibc's malloc checks preloaded exits 0 too. (The official binary with
`libc_malloc_debug.so` preloaded aborts at the START, before any log line, inside the NVIDIA GLX driver's own
initialization; old and fixed build alike, a clash of that preload with the driver, not this defect.)

Regression: `tests/native_fallback_smoke.gd` (fast tier) loads the real library and checks that the body is let go
when the root leaves the tree, connected once, and that then Engine's meta holds nothing of it; it fails on the
old band_bodies.gd ("the loaded body is let go when the root leaves the tree").

To verify: quit the release built from this branch on the ThinkPad a few times (`play.sh -- --warm-up=on`, the
explorer and the land, as on 2026-10-09); nothing is drawn differently. The `focus_entered`/`tree_exited`
disconnect errors and the three tangent warnings below are other matters and unchanged.

## Current triage

**needs-verification.** The cause is found for the disconnects and for the free-once ordering in the room
pools; the double free itself could not be reproduced headless.

What was searched (2026-10-13, worktree `opencode/fix-118`):

- **Connects/disconnects on the root Window.** `grep -rn "focus_entered\|tree_exited" src/` finds one hit, and
  it is not a connection at all: `src/runtime/bodies/rig_pool.gd:55`, the list of signals `RigPool.reset()` watches on
  a body's own nodes. **No script in `src/` connects or disconnects `focus_entered` or `tree_exited` on the
  root Window, or on any Window.** The only connection the game makes to the root Window's signals was
  `src/runtime/hud/edge_menu.gd:83`, a fresh lambda on `mouse_exited`. The `focus_entered`/`tree_exited` pair on
  `root:<Window>` is the engine's own: `Popup::_initialize_visible_parents()` /
  `_deinitialize_visible_parents()` (scene/gui/popup.cpp:52-77) connects those two signals on every visible
  window above a popup when it is shown and drops them when it hides, both only while `is_embedded()`. The
  user's runs were under Wayland/Hyprland with subwindows embedded, which is why aza (X11 and Xvfb) never
  printed one. That was already recorded in archive: tasks/igpu-rerun/TASK.md (git tag docs-archive-2026-10-21) (2026-10-01 ~22:55 and 2026-10-02
  ~02:00); nothing in `src/` can guard it.
- **Everything the game frees by hand on quit**: `queue_free` and `free()` across `src/`, every
  `_exit_tree()` and every `NOTIFICATION_PM_CLOSE_REQUEST`/`NOTIFICATION_PREDELETE` handler. The teardown that
  runs on quit: `MapExplorer._exit_tree()` (the loader threads joined, `MaterialLibrary.clear()`), the loader
  in `StartupWatch` freeing the old `MapWindow` with `queue_free()`, the plans' workers
  (`MapWindow._exit_tree()` → `RoomPlans.drain()`), the ground's and the horizon's workers
  (`WorldTerrain._exit_tree()`, `MapHorizon._exit_tree()`), the surround's (`InstanceSurround._exit_tree()`),
  the frame cache evicting its nodes with `free()` one at a time (`FrameCache.step()`), the two room pools
  freeing every body they kept (`RoomOccupants`/`RoomMobs` → `RigPool.close()`, called from
  `NOTIFICATION_PREDELETE`), the file writer's thread (`IoQueue.close()`), the shader warm-up's view and
  stage (`_close()`), and the stores' flushes on `NOTIFICATION_WM_CLOSE_REQUEST`.

## What is fixed

1. **`src/runtime/hud/edge_menu.gd`: the fresh lambda on the root Window's `mouse_exited`.** The connection was made
   in `_ready()` with a lambda that nothing else held, so the Window outlived the only reference to the
   callable and a release build could not say which connection it was dropping. It is now a stored
   `Callable` (`_pointer_left`), and `_exit_tree()` drops it only when it is still connected. This is the one
   root-Window connection the game did make, and it now follows the guard the task names.
2. **`src/runtime/bodies/rig_pool.gd`: freed once, and dropped from every list that held it.** Every body the pool
   frees (a cap reached, a zone that left the reach, the pool closing, a making dropped) goes through one
   `_free_body()`, and each caller drops it from the list that held it before freeing. `_keep_spare()` now
   takes the body out of `_making` **before** it frees it, so the `scan` state's `_making["body"]` can no longer
   name a node that has already been freed and be freed with it again by the next `_drop_making()`. A body
   freed by the pool is out of the tree wherever it stands, so the immediate `free()` is right for it; what
   was wrong was that nothing proved it was only freed once.
3. **`src/runtime/bodies/body_props.gd`: the settle handler's disconnect.** The engine's own drop of a
   `BoneAttachment3D`'s connection does not find it in a release build's export, so the connection is taken
   from the signal's own list and dropped by the callable that list names, as `RetargetedBody.release_rests()`
   already does for the same defect on `Skeleton3D.rest_updated`.
4. **`src/runtime/bodies/rig_pool.gd`, `reset()`**: a watched node is checked for validity before its connection list
   is read, so a body whose node has already gone is not asked about its signals.

## What is not fixed, and why

The double free could not be reproduced headless, so no change is claimed for it. See "Headless
reproduction" below. What the run found instead is the exit-leak shape the user already saw (the warm-up's
view and stage queue_freed, the library cleared at `_exit_tree`) with **no engine error at all**, which
narrows the remaining cause to the renderer's own teardown of a shader whose pipelines are still compiling —
the same wait `MaterialLibrary`'s header describes — and the popup's embedded-subwindow connections, both of
which need the release build on the user's machine.

## Headless reproduction

`tests/exit_teardown_smoke.gd` (new) builds the whole game tree and takes it down the way quit does —
the window's close request, the discard confirm answered, and then the root's children leaving, each node
through its own `_exit_tree()` and `NOTIFICATION_PREDELETE` — with no map and again with the land loaded,
drawn and a few frames of play. An `OS.Logger` counts every engine `ERROR` and, apart, every "nonexistent
connection".

    ./run.sh --headless --script tests/exit_teardown_smoke.gd -- --map=/home/db/mume/adra.xml
    PASS: the game tree, empty and with the land, comes down with no engine error and nothing left behind

**The double free was NOT reproduced headless.** Both phases leave 0 engine errors, 0
"nonexistent connection", and the node and orphan counts back where they stood before the teardown (5783
nodes with the land loaded, 2 orphans both before and after; the 2 are the `Nameplate`s the player's figure
and its ghost hold outside the tree until they are dressed, which `EntityView._notification` frees with the
figure). The only stderr at exit is the usual leak lines (`WARNING: 4 ObjectDB instances were leaked`,
`ERROR: 1 resources still in use`, the exit-time lines the test audit records as usual). Two things stand in
the way of a headless reproduction, and both were confirmed here: `ShaderWarmup.wanted()` returns false under
`DisplayServer.get_name() == "headless"`, so the warm-up the user's run had on never runs; and the Mobile
renderer the leaks are named for (`GeometryInstanceForwardMobile`, `SceneForwardMobileShaderRD`) does not run
headless either. A release export of `tests/exit_teardown_smoke.gd` on the ThinkPad would be the run that
closes it, as `tests/attachment_teardown_smoke.gd`'s header already says for its own case.

An earlier abort I did get headless (SIGSEGV, core dump) was my own probe's doing — it freed the explorer's
children one at a time while their `_process` was still running, which produced thousands of "previously
freed" script errors before the crash. It is not a reproduction of the user's run and is recorded here only
so it is not mistaken for one.

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1507–1518

- **FIX.118 The release build crashes at exit: "double free or corruption"** (F H · U M · I M · C S) *the user's run
  of the release 20e8c90b on the ThinkPad, 2026-10-09 01:38*. After a normal session (`play.sh -- --warm-up=on`, the
  explorer and the land, no MUME login), closing the game printed the exit leaks (a `GeometryInstanceForwardMobile`
  page in use, 1 `SceneForwardMobileShaderRD` shader never freed, RIDs leaked: 2 meshes, 1 material, 1 shader, 2
  instances), then `double free or corruption (!prev)` and an abort with a core dump (pid 107290). Nothing in
  `data/` was being written. The leaks alone are the usual exit lines (archive: perf/test-audit-2026-10-08.md (git tag docs-archive-2026-10-21)); the double
  free is new: a node or resource freed twice in the shutdown, perhaps the one whose instances leaked. Look at the
  core (`coredumpctl info 107290`) and at what the game frees by hand on quit. Seen on the same runs, both starts:
  `Attempt to disconnect a nonexistent connection from 'root:<Window>'`, signals `focus_entered` and `tree_exited`,
  callable empty (a disconnect of a lambda or freed callable, after the first view's discovery frame); and, with the
  warm-up on, three "shader requires tangents with a mesh that doesn't contain tangents" warnings (a mesh the
  warm-up shows, before the map loads).

## Handoff / resume

Updated: 2026-10-14 Europe/Berlin, mume-da: cause found and fixed on mume-da/fix-118 (the section at the top); next
action the ThinkPad quit check. What follows is the 2026-10-13 handoff.

Updated: 2026-10-13 (UTC). Branch `opencode/fix-118`, worktree `/home/db/mume/mume3d-fix118`.
Owned paths: `src/runtime/hud/edge_menu.gd`, `src/runtime/bodies/rig_pool.gd`, `src/runtime/bodies/body_props.gd`,
`tests/exit_teardown_smoke.gd` (+ its `.uid`), `docs/tasks/backlog/fixes/FIX.118.md`.

Implemented:
- `src/runtime/hud/edge_menu.gd`: the root Window's `mouse_exited` is connected through a stored Callable
  (`_pointer_left`) instead of a lambda made at the call, and `_exit_tree()` drops it only when it is
  still connected. This is the only connection the game made to the root Window's signals.
- `src/runtime/bodies/rig_pool.gd`: every body the pool frees goes through `_free_body()`, and each caller
  (clear(), _make_room(), _let_go(), _drop_making(), _drop_aside(), _keep_spare()) drops the body from
  the list or dictionary that held it before freeing it. `_keep_spare()` takes the body out of `_making`
  before it frees it, so the `scan` state's `_making["body"]` cannot name an already-freed node and be
  freed with it again. `reset()` checks a watched node is still alive before reading its connection list.
- `src/runtime/bodies/body_props.gd`: the settle handler is disconnected through the signal's own connection
  list, by the callable that list names, as `RetargetedBody.release_rests()` already does for the same
  release-build defect on `Skeleton3D.rest_updated`.
- `tests/exit_teardown_smoke.gd` (new): builds the game tree and takes it down the way quit does, with
  no map and again with the land loaded and a few frames of play, and checks no engine error and nothing
  left behind. Run: `./run.sh --headless --script tests/exit_teardown_smoke.gd -- --map=<arda.xml>`.

Not implemented: the double free itself. Not reproduced headless (see the triage above), so nothing is
claimed for it and no change was made in the name of it.

Validation: `tools/quick_gate.sh scripts_compile_smoke exit_teardown_smoke figure_pool_smoke
attachment_teardown_smoke` — see the gate line in the commit body. On the tree, the new smoke passes
with 0 engine errors and the node/orphan counts back where they stood; `figure_pool_smoke` (52 checks)
and `attachment_teardown_smoke` (81 checks) are both green on the change.

Next action: the release export on the ThinkPad. `tools/export_bench.sh <dir outside the project>
release`, then from that folder with `DISPLAY`/`WAYLAND_DISPLAY` set and a scratch `XDG_DATA_HOME`,
`./mume3d_release.x86_64 -- --script=res://tests/exit_teardown_smoke.gd -- --map=<map>` as
`tests/attachment_teardown_smoke.gd`'s header describes. If the double free returns there, the stderr
of that run names it; this ticket's checks are the before/after. The core dump the user's run left
(`coredumpctl info 107290`) is the other half, and it is on the user's machine.

Blockers / unverified: nothing looked at in the game; a headless pass is not visual acceptance. The
`focus_entered`/`tree_exited` errors cannot be guarded from `src/` — they are the engine's
`Popup::_initialize_visible_parents()` on an embedded subwindow (scene/gui/popup.cpp:52-77), recorded in
archive: tasks/igpu-rerun/TASK.md (git tag docs-archive-2026-10-21). Closing them needs either `display/window/subwindows/embed_subwindows`
set off in the export, or a Godot-side fix. The three "shader requires tangents" warnings of the
warm-up run are out of this ticket's scope and unchanged by these edits.

## Integrator's review (2026-10-13)

Landed as hygiene and a teardown test, not as the fix. The double free is not reproduced and its cause is not found:
the "freed twice" path named above does not exist on main -- `_keep_spare()` already set `_making = {}` before it
freed the body, so no later `_drop_making()` or `clear()` could reach it. The rewrite through `_free_body()` and the
stored Callable in edge_menu.gd are harmless tidy-ups; the focus_entered/tree_exited disconnects are the engine's
embedded-popup bookkeeping (Wayland), not the game's. Separately, RigPool.close() now collects a model still loading
on a worker (eec76bf2), which leaked one object at exit. Status back to open: the next step is the release export on
the ThinkPad with the Mobile renderer and the warm-up on, as the handoff above says.


### 2026-10-14: quit takes ~13 s, FIX.190

The user reports closing the window takes about 10 s with no reaction. The user's files show ~13.3 s from the close
request to MapWindow's teardown; FIX.118's commit 519ec6ce6 adds no wait and is not the cause. Filed as FIX.190.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
