---
id: "FIX.190"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
legacy_id: "FIX.190"
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.190 — Closing the game takes about 10-13 s with a frozen window (quit-time drains and joins)
## Goal and scope

The user (TODO list, 2026-10-14): "Closing the window takes like 10 seconds. I press keys to close the window, but
the window does not react."

**Question for the user:** is it the game window at quit (the reading the evidence supports), or an in-game
dialog/window that does not close on its key (Escape)?

### Reading (a): the game window at quit (supported by the user's files)

From `~/.local/share/godot/app_userdata/MUME · Room Playground/` (file mtimes; frames.jsonl `time` is UTC):
- 23:44:16.8 `rent` sent; 23:44:18.99 `# link disconnected` (end of `captures/live/all-2026-10-14-230826.log`). MUME and
  MMapper were already gone, so no socket wait at quit.
- `logs/frames.jsonl` frames run at ~30 fps to frame 40219 (21:44:22 UTC, draw 366 ms), then stop.
- 23:44:22.45 `captures/live/2026-10-14.jsonl` and `captures/status.json` written: `LiveCapture.flush()` on
  `NOTIFICATION_WM_CLOSE_REQUEST` (`src/runtime/hud/live_capture.gd:444-448`): the close request.
- 23:44:35.77 last write of `logs/frames.jsonl`: `MapWindow._exit_tree()` -> `budget.flush()`
  (`src/runtime/world/map_window.gd:1357-1362`).
- So ~13.3 s from the close request to the end of MapWindow's teardown with no frame drawn. No store was rewritten at
  quit (mobs.json 23:39:30, items.json 23:28:42, exits.json 23:37:51, zone_models.json 23:43:30).
- The disk stalls for seconds in normal play on this machine (`logs/godot.log`: frame 27867 5832 ms "waiting longest
  on do_get_write_access (the disk's journal), 4258 ms"; frame 11434 `room.ground` 1848 ms; many 0.5-1.6 s
  `folio_wait_bit_common`); frame cache 6.5 GB, ~6016 rooms.

What runs on quit (main thread, blocking):
1. `auto_accept_quit = false` (`src/runtime/app/map_explorer.gd:477`), close request -> `editor.confirm_discard(get_tree().quit)`
   (`map_explorer.gd:1053-1054`, `src/runtime/editor/props/overlay_editor.gd:1097-1103`; immediate unless the overlay is dirty).
   Other close handlers: `src/runtime/session/json_store.gd:247-251` (`finish_writing()` joins the save thread, then saves if
   dirty), `src/runtime/hud/live_capture.gd:444-451` (`flush()`, `write_all(true)` waits for its writer, :543-548; again in
   `_exit_tree`), `src/runtime/profile/profile_knowledge.gd:375`, `src/runtime/hud/mode_badges.gd:587`,
   `src/runtime/profile/profile_xp_floors.gd:108`, `src/runtime/profile/profile_group_frames.gd:88`. The Quit menu entry takes the same
   path (`src/runtime/app/main_menu.gd:98`).
2. Tree exit: `IoQueue.close()` (`src/runtime/core/io_queue.gd:259-290`; root's last child, :90-98) busy-waits in
   `OS.delay_msec(1)` until every queued write is on disk, then joins its thread. `JobQueue.drain()`
   (`src/runtime/core/job_queue.gd:224-242`) in `src/runtime/world/world_terrain.gd:532`, `src/runtime/world/map_horizon.gd:111`,
   `src/runtime/world/instance_surround.gd:265` and `src/runtime/rooms/room_plans.gd:468` (via `map_window.gd:1360`) waits for every
   submitted WorkerThreadPool job and still starts held current jobs; nothing cancels them first. MapWindow's ~6000
   cached hidden rooms (`src/runtime/world/frame_cache.gd:3-8`) each get exit-tree/exit-world notifications.
   `MapExplorer._exit_tree` joins `worker` and `_overlay_worker` (`map_explorer.gd:977-982`).
3. After that (not timed by any log): `RigPool.close()`, `MobDatabase` save on PREDELETE if dirty
   (`src/runtime/session/mob_database.gd:528-532`), node frees, FIX.118's `forget_native`, the engine's pipeline-cache save.

FIX.118 (commit 519ec6ce6, `src/runtime/rooms/band_bodies.gd:56-79`) only adds a one-shot `tree_exiting -> forget_native()`
removing two Engine meta keys; it adds no wait. Not the cause.

Most likely blocker: one or more of IoQueue's flush-and-join, the un-cancelled JobQueue drains, and the exit-tree walk
over the frame cache, made long by the disk stalls. The logs cannot tell them apart.

### Reading (b): an in-game window not closing on its key (less likely)

The capture ends with rent and the disconnect and then the close request; no dialog was being dismissed. Escape:
`src/runtime/app/input_controller.gd:149-161` (returns early while a file picker is open), `src/runtime/features/console_panel.gd:855-872`
(with the cursor in the command line the first Escape only releases focus; held-key echoes are swallowed). Windows
closing on Escape: `room_details_window.gd:143` (FIX.149), `thing_card.gd:671`, `log_off_dialog.gd:132`,
`graphics_dialog.gd:263`, `login_dialog.gd:317/327`, `log_rule_editor.gd:389`, `profile_screen.gd:718`,
`offline_screen.gd:194`, `account_screen.gd:749` (all `src/hud/`). Room information and transcript windows have no
Escape of their own (FIX.149's scope).

## Proposed fix (reading a)

First measure: timestamped log lines at the start and end of each quit step (close handlers, IoQueue.close, each
drain, MapWindow `_exit_tree`). Then: cancel/bump queued jobs before draining at quit; hide the window or draw a
"Closing..." frame before the blocking work; do not exit-tree the frame cache node by node (free it without per-node
teardown, or drop it before quit); give IoQueue a bounded wait at quit.

## Acceptance

- (a) From the close request the window closes within about 2 s on this machine with a warm frame cache; queued
  writes that matter (overlay, stores, captures) are still complete.
- (b), if it is the user's case: the named window closes on its key.

## Validation

- A headless timing probe of the quit sequence with a filled frame cache (via `run.sh`/`tools/godot_slot.sh`), with
  per-step times before/after.
- `tools/quick_gate.sh` with the IO/job-queue smokes touched.
- Live (user): quit after a long session, release build.

## Decisions and evidence

- Investigation 2026-10-14 (records/user-todo-1014) from the user's logs/mtimes and code; no Godot run.
- Related: FIX.118 (release build crash at exit, needs-verification), FIX.149 (Escape for room/details/transcript
  windows).

### User answer, 2026-10-15

It is the game window (reading (a)): closing the game takes ~10 s and the window does not react meanwhile.
Reading (b) is dropped.

## Measured 2026-10-15 (night-hud-session): the quit is timed; headless it is fast

Added (no change to what is drawn or kept):
- `src/runtime/core/quit_clock.gd` (`QuitClock`): `start()` at the close request (`map_explorer.gd` `_notification`), then
  `mark()` lines `quit: +N ms <step> (M ms since the last mark)` on stdout (logs/godot.log in play): the quit asked,
  each JsonStore's close save (`json_store.gd`), the live capture's write (`live_capture.gd`), the writer's close
  start/end (`io_queue.gd` close()), the window's `_exit_tree` start (= its children, the cached frames, have left
  the tree), its plans' drain and its frame log, the land's and the distant map's drains, the playground's
  `_exit_tree` and its threads. Silent unless the close request started the clock (a map load frees the window too).
- `JobQueue.drain(start_held := true)`: at `_exit_tree` (window plans via `RoomPlans.drain(false)`, `world_terrain`,
  `map_horizon`) a job still held for its key's first run is dropped instead of started and waited for; nothing would
  take its result up. `instance_surround.gd` left alone (claimed by opencode/feat-29).
- `tools/quit_probe.gd`: loads adra.xml, sets the body down in 8 rooms (4951, 119546, 15158, 117986, 2434, 2463, 929,
  982) so frames are put away, then sends the root the close request.

Probe result (headless, ThinkPad balanced, 2026-10-15 01:53): 55 463 nodes, 52 894 under the window. Close request ->
quit asked 0-2 ms; zone_models/exits/items stores and the live capture written by +16 ms; distant map drained +129 ms
(its own 129 ms); window `_exit_tree` +129 ms; plans drained +129; frame log +140; land drained +166; playground
threads joined +166 ms; main loop finalize at +2033 ms (the frames until the tree quits and the free of the nodes).
A separate split run: the window left the tree in 103 ms and was freed in 932 ms (probe-only; that mode crashed the
game afterwards as expected and was removed).

So headless, with ~1600 rooms visited, everything up to the window's `_exit_tree` takes <0.2 s, and freeing the
nodes ~1 s. The user's 13.3 s ended at the window's `_exit_tree` (frames.jsonl's last write), so it was spent in
something the probe does not have: the game's writer (IoQueue is installed only for the main scene; root's last child,
so it closes before the window and waits for every queued write through the disk stalls the user's godot.log shows),
the real renderer, or ~4x the cached rooms. The marks will say which on the user's next quit.

Not done (needs the measurement first, or the user's eyes): hiding/minimising the window at the close request (not
verifiable headless and visible to the user), a bounded wait in IoQueue.close() (risks losing writes), freeing the
frame cache without per-node teardown.

## The user's quit log, 2026-10-15 (fix190-quit)

The user quit the game (dev build, a short session) and sent the `quit:` lines:

```
quit: +0 ms close request
quit: +0 ms quit asked (the close handlers have run) (0 ms since the last mark)
quit: +0 ms zone_models.json written (0 ms since the last mark)
quit: +1 ms exits.json written (1 ms since the last mark)
quit: +1 ms items.json written (0 ms since the last mark)
quit: +1 ms the live capture written (0 ms since the last mark)
quit: +33 ms the writer closes, nothing waiting (31 ms since the last mark)
quit: +34 ms the writer closed (1 ms since the last mark)
quit: +72 ms the distant map's jobs drained (38 ms since the last mark)
quit: +73 ms the window leaves the tree (its children, the cached frames' among them, have) (0 ms since the last mark)
quit: +73 ms the window's plans drained (0 ms since the last mark)
quit: +75 ms the window's frame log written (2 ms since the last mark)
quit: +95 ms the land's jobs drained (19 ms since the last mark)
quit: +95 ms the playground leaves the tree (its children have) (0 ms since the last mark)
quit: +95 ms the playground's threads joined (0 ms since the last mark)
quit: +522 ms the live capture written (426 ms since the last mark)
quit: +534 ms items.json written (12 ms since the last mark)
quit: +545 ms exits.json written (10 ms since the last mark)
quit: +653 ms zone_models.json written (107 ms since the last mark)
WARNING: 8 ObjectDB instances were leaked at exit (run with `--verbose` for details).
ERROR: 3 resources still in use at exit (run with --verbose for details).
```

Reading: the whole quit took 0.65 s; the 10-13 s was not reproduced. The writer (IoQueue) had nothing waiting, the
drains took <0.1 s together. The 13 s likely needs a long session (a full frame cache, writes queued behind the disk
stalls): still open, to be read from the next long session's lines.

**The second round of "written" lines was no writing.** Each store's and the live capture's `_notification` handled
both the close request and `NOTIFICATION_PREDELETE`, and marked "written" unconditionally; the write itself was already
guarded (a JsonStore saves only while `dirty`, the capture writes only a non-empty buffer). The second round is the
tree freeing the playground's children, last child first (hence the reversed order), and the time between those lines
is the nodes freed between them (the window's ~0.4 s first). Evidence: on this machine `user://zone_models.json` was
last written 2026-10-03, not at the quit; and none of the first round's "writes" took more than 1 ms (exits.json is
megabytes).

Fixed (no write could be lost: the dirty check stays, so a change made after the close request is written when the
store is freed):
- `src/runtime/session/json_store.gd`, `src/runtime/hud/live_capture.gd`: the mark says "written" only when something was written;
  at the close request otherwise "<file>: nothing to write"; at the free nothing is marked unless it wrote.
- `src/runtime/app/map_explorer.gd`: a mark when the playground is freed ("its nodes go next"), so the free of the nodes
  is the time from it to the process end.
- `src/runtime/core/quit_clock.gd`: `steps()`, the marks made (for the tests).
- Regression: `tests/io_queue_smoke.gd` (e): three stores, one changed, one clean, one changed again after the close
  request; the close request writes the changed two, the free writes only the one changed since, and its change is
  on disk; the marks match. `tests/live_capture_smoke.gd`: the close request writes the buffered line once, the free
  after it writes nothing and marks nothing.
- Probe (`tools/quit_probe.gd`, adra.xml, 2 rooms, headless, aza desktop at nice 19): close request -> handlers
  "nothing to write" at +0 ms, playground's threads joined +46 ms, playground freed +50 ms, main loop finalize
  +485 ms; no second round.

**The leaks at exit (8 objects, 3 resources) were not reproduced headless.** `--verbose` on the quit probe (the map,
two rooms, the close request) and on the main scene itself (`run.sh --headless --verbose --quit-after 900`, own
XDG_DATA_HOME: profile-less start, the map loaded, the HUD up) both end with no "Leaked instance" and no resource in
use (only Godot's own orphan StringName lines). The likeliest cause is FIX.165's: Godot 4.7.2's
`GDScriptLanguage::finish()` stops its walk of the scripts early depending on the order they were first loaded, and
every older script keeps its statics (a few RegEx/mesh objects, the scripts themselves as the "resources in use").
The tests avoid it with `src/runtime/core/script_keeper.gd` (`ScriptKeeper.hold_loaded()` in `tests/test_support.gd`'s
`_finalize()`); the game does not call it. A real session loads more scripts (the connection, cards, the profile), so
the order differs from the headless runs. Harmless at exit (the process ends), and not ours to fix in FIX.165's
reading. Not changed here: using it in the game touches `src/runtime/core/script_keeper.gd` (claimed by mume-da/reds-hud) and
needs it loaded first in the game. To name the objects: the user starts once with `./run.sh --verbose` and quits; the
lines after "Leaked instance" / "Resource still in use" say which.

## The user's quit log, 2026-10-16 (after a session in the cavern, closing the window)

```
quit: +0 ms close request
quit: +0 ms quit asked (the close handlers have run)
quit: +0 ms zone_models.json written
quit: +1 ms exits.json written
quit: +1 ms items.json written
quit: +1 ms the live capture written
quit: +50 ms the writer closes, nothing waiting
quit: +51 ms the writer closed
quit: +184 ms the distant map's jobs drained (132 ms since the last mark)
quit: +184 ms the window leaves the tree (its children, the cached frames' among them, have)
quit: +184 ms the window's plans drained
quit: +194 ms the window's frame log written
quit: +221 ms the land's jobs drained
quit: +221 ms the playground leaves the tree (its children have)
quit: +221 ms the playground's threads joined
quit: +2753 ms the live capture written (2531 ms since the last mark)
quit: +2762 ms items.json written
quit: +2769 ms exits.json written
quit: +2976 ms zone_models.json written (206 ms since the last mark)
WARNING: 4 ObjectDB instances were leaked at exit
```

### Reading (fix190-teardown, 2026-10-16)

**The second round of "written" is the old build, nothing was written twice.** The run was the FEAT.29 worktree at
caf982b5b (its reflog: HEAD from 2026-10-15 01:52 until 10:27 on 10-16), before this task's fix dcc958448 (2026-10-15
23:04) reached it: its log has no "nothing to write" and no "the playground is freed" line, both of which the fixed
code prints. In that code every store's PREDELETE marked "written" whatever it did. The files confirm no write at that
quit (01:17): `user://zone_models.json` last written 00:30:43, the worktree's `data/world/exits.json` and
`data/items/items.json` 2026-10-14 19:37. Main (and the merged FEAT.29 c2f56c9c3) has the fix; io_queue_smoke (e) and
live_capture_smoke check it. Nothing to change.

**The 2.5 s is the free of the playground: its nodes, then its data.** Measured with the quit probe (adra.xml, three
rooms 4951/117986/2434, ~600 rooms built, 34 500 nodes under the window; headless, ThinkPad):
- with new marks (`QuitClock.mark_freed()`: a token in an object's metadata, let go of after its children and its
  variables): the playground is freed +137 ms; **the window's nodes are freed +445 ms (308 ms)**; **the playground's
  nodes and data are freed +1578 ms (1132 ms)**; the tree +1580 ms.
- taken apart by hand (`--split=1`): the window 401 ms, the HUD 72 ms, the land 44 ms, the mob database 26 ms, then the
  playground's own variables ~1 s: the overlay ~0.4 s (`overlay.base` 219 ms, `overlay.data` 100 ms, found,
  provenance) and the map's data ~0.5 s (the last reference let go with the camera controller: the catalogue/layout).
- for scale: a plain tree of 52 000 MeshInstance3D nodes frees in 54 ms; the window's nodes cost ~10-15 µs each
  (scripts, 30 000 incoming connections, MultiMeshes). The user had ~5600 rooms in the frame cache, so their window's
  share is larger (~1.3 s by the per-node cost), the data's the same (~1 s): that is their 2.5 s.

Freeing that data is memory work only, which the OS would reclaim anyway; but leaking it at exit (Engine meta, extra
references) would add ObjectDB/RID leak reports and risk the exit crash of FIX.118, and killing the process early
skips the engine's own shutdown (the pipeline cache save, the log's last lines). Not done.

Changed:
- `src/runtime/app/map_explorer.gd`: when the quit goes ahead (`leave`, after `confirm_discard`), the window is
  **minimized** at once (`Window.MODE_MINIMIZED`, then `DisplayServer.force_process_and_drop_events()` so the request
  goes out with no frame drawn after it) and marked "the window is minimized (the rest goes on out of sight)": the
  saves that follow need no window, the frees then run unseen, and the quit's last frame is not drawn. Not headless.
  A second close request while quitting is not answered again (`_quitting`).
- `src/runtime/core/quit_clock.gd`: `mark_freed(owner, what)`; the close request marks the window's, the playground's and the
  tree's frees, so the free is named in the next log.
- `tools/quit_probe.gd`: `--anatomy=1` (the window's nodes by class/script, its connections, a plain tree's free for
  scale), `--split=1` (the playground taken apart, each child and variable's free timed).
- `tests/io_queue_smoke.gd` (e): an object's free is marked once, when it is freed.

The 4 leaked instances: not looked into again (the 2026-10-15 `--verbose` runs headless found none; the reading
stays FIX.165's script walk). One `./run.sh --verbose` start and quit by the user would name them.

## The user's quit after a 30-minute session, 2026-10-16 (main with 77f9cbfc2's marks)

The user: closing "took like 30 seconds again". Their lines (as relayed by the coordinator):

```
quit: +4 ms the window is minimized
quit: +5..9 ms zone_models/exits/items/the live capture: nothing to write
quit: +247 ms the writer closed
quit: +1164 ms the distant map's jobs drained (916 ms)
quit: +2532 ms the land's jobs drained (1358 ms)
quit: +2534 ms the playground's threads joined
quit: +4741 ms the playground is freed (its nodes go next) (2207 ms)
quit: +20118 ms the window's nodes are freed (the cached frames' among them) (15377 ms)
quit: +36547 ms the playground's nodes and data are freed (16429 ms)
quit: +36562 ms the tree is freed
```

So 34 s came after everything was saved: freeing (31.8 s) and two drains (2.3 s). The stores wrote nothing, and the
minimize worked.

### The quit without the free (fix190-fast-exit, 2026-10-16)

- `src/runtime/core/quit_exit.gd` (`QuitExit`): `plan()` when the quit goes ahead (the playground's `leave`), `planned()`, and
  `now(root)` at the end of the playground's `_exit_tree` (after its threads are joined, before `MaterialLibrary.clear()`;
  the playground is the root's first child, so it leaves the tree last): `save_all()` asks every node under the root for
  `save_at_exit()`, an open writer is closed, a mark "everything saved (N asked); the process ends without the free",
  then `OS.kill()` on its own pid.
- `save_at_exit()` on each node that writes as it is freed: JsonStore, MobDatabase (now also marks "written"),
  LiveCapture, ModeBadges, ProfileKnowledge, ProfileXpFloors, ProfileGroupFrames. Each writes only what is not yet
  written, so asking twice, or asking and then freeing, writes once.
- Not taken: with `--verbose` or `INDEMMA_FREE_AT_EXIT=1` (the leak hunt: the whole free as before); headless (tests,
  probes) unless `INDEMMA_FAST_EXIT=1`; within the first 15 s of a run (run.sh takes a death within 10 s for a failed
  renderer and moves renderer.cfg away).
- With the plan, the distant map's, the land's and the window plans' drains do not wait for running jobs (marked
  "left running"): nothing is freed before the process ends.
- Lost compared with the full shutdown: the engine's last pipeline-cache chunk (it saves in chunks during play; the
  driver has its own cache), the free's own checks, a 0 exit status (137, a kill; run.sh and play.sh pass it on). In a
  release build the log lines are flushed only if `flush_stdout_on_print` is on (debug builds: on).
- Probe (`tools/quit_probe.gd --fast-exit=1`, three rooms, 35 800 nodes under the window): the close request to the
  process end 148 ms ("everything saved (9 asked)" +148 ms); the same probe with the free ended at +1580 ms.
- Regression: `tests/io_queue_smoke.gd` (f): save_all() finds a dirty store deep in a tree and writes it once (asked
  again and freed after: nothing); every source whose `_notification` writes at PREDELETE defines `save_at_exit()`;
  headless keeps the free.

## Handoff / resume

Updated: 2026-10-16 (fix190-fast-exit)
Commit: branch claude/fix-190-fast-exit (see the commit)
Implemented: QuitExit (save everything a free would write, then end the process without the free; --verbose or
INDEMMA_FREE_AT_EXIT=1 keep the free); save_at_exit() on the seven savers; the quit's drains skip running jobs;
quit_probe --fast-exit=1; io_queue_smoke (f); docs/revision.md's FIX.190 row.
Validation: io_queue_smoke; quit_probe --fast-exit=1 (148 ms, exit 137); tools/quick_gate.sh io_queue_smoke
live_capture_smoke.
Next action: the user closes after a long session: about a second, the lines ending with "everything saved (N asked);
the process ends without the free". If something is ever found missing after a quit, a run with
INDEMMA_FREE_AT_EXIT=1 compares.
Blockers / unverified: the real window (the kill with a Vulkan device open; the minimized window going away); the
pipeline-cache loss in practice; the 2.2 s between the threads joined and the playground's free in the user's log
(MaterialLibrary.clear() and the root's later children) is skipped, not explained.
Proposed TODO / changelog text: FIX.190 closing the game after a long session takes about a second: once everything
is saved the game ends without freeing its memory (31.8 s after 30 minutes of play), and the quit no longer waits for
the distant map's and the land's jobs; `--verbose` or INDEMMA_FREE_AT_EXIT=1 keep the full free for leak hunting.

## Follow-up 2026-10-16: the start after the fast quit "compiled" for 300 s (claude/fix-190-pipeline-cache)

Reopened as needs-verification. The user's start at 20:53 after the fast quit at ~20:30 said "Shader warm-up (mobile):
44 of 195 kinds shown ..., 141 pipelines in 300.2 s (2129 ms each: compiled) ... stopped by its time cap", against
"from the caches" before FIX.190.

Root cause: not the kill. The evidence (the user's files):
- The engine's cache file (`user://vulkan/pipelines.mobile.intel(r)_graphics_(arl).cache`, 623 MB) was last written at
  20:23, 7 minutes before the kill: no save was running when the process ended. Its header (magic 869, the data's
  size, a murmur3 hash, read with a small C check) is whole and its hash matches. At 21:00 the running process wrote it
  again at 623.79 MB: the 20:53 start had loaded the old cache (a rejected cache starts empty and saves a file the size
  of this start's 141 pipelines) and it hardly grew (pipelines found, not made).
- The driver's disk cache (`~/.cache/mesa_shader_cache`) got 141 new files while the 20:20 start really compiled
  (20:21-20:23) and none from 20:53 to 20:58: the driver compiled nothing.
- `logs/frames.1.jsonl` (time in UTC): every frame from 18:54:20 to 18:59:28 UTC is 1000 ms long, 945 ms of it in
  `drm_syncobj_array_wait_timeout` (waiting for the frame it may draw), then 70 ms frames from 18:59:38. That is the
  pace Hyprland (Wayland) gives a window out of sight: the window was on another workspace while the start ran. The
  warm-up shows a batch per frame and pauses after a slow frame (twice its length, up to 4 s), so at one frame a
  second it made 141 pipelines in 300 s and hit its cap. Its "compiled" is only a time per pipeline (COLD_MS_EACH 40 ms).
  The same 1000 ms frames are in the 20:23-20:30 rest of the earlier session.

The risk the kill does carry, though it did not happen here: Godot 4.7 writes the cache file in place (FileAccess
WRITE makes no .tmp: checked headless), on a worker, whenever the cache has grown by a chunk. A kill during that write
leaves a file cut short, which fails the header check at the next start and loses the whole cache.

Fixed:
- `QuitExit.now()` waits, before the kill, for a cache file under user://vulkan written within the last 60 s that is
  not whole (its length differs from the header's data size + 48): until it is whole, at most 30 s; a file that has not
  grown for 0.5 s is left. In the common case nothing was written in the last minute and nothing is waited for. The
  quit line "the pipeline cache written out (whole)" says when it waited.
- The warm-up's line says "N of M frames a second long: the window was out of sight, which says nothing of the caches"
  instead of "compiled" when most of the set's frames were 900-1150 ms long (ShaderWarmup.verdict_words()); `cold`,
  the pacing and the sentinel are unchanged.
- Not fixable from the game: the cache's last chunk (under 0.25 MB) is still not written at a fast quit.

Regression: `tests/io_queue_smoke.gd` (g).
Unverified: the real quit during a cache save (a live window); the warm-up line on a start out of sight.
Next action: the user quits, starts twice with the window in view: the warm-up says "from the caches".

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed 2026-11-27; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply
- staged by the old landing rule (an id in a commit message): a first candidate for the fingerprint check against the bake of its filing day (FIX.791 step 4)

## Track C triage 2026-12-11

Judged maybe-covered by the Track C triage: later work (landed commits named in the survey, <storage>/tmp/survey/trackc/CLOSE-REPORT.md) probably fixed it, and only a picture or live look can show it. Moved to needs-verification for the verifier's pictures; the rooms come from the record.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: record: quit drains fixed, io_queue_smoke (g), landed 11-27; user's real quit check owed
