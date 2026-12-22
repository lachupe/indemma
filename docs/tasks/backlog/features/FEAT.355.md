---
id: "FEAT.355"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
closed: "2026-11-25"
---

# FEAT.355 — Capture console: one running client takes a queue of setup and screenshot commands
## Goal and scope

The user, 2026-11-24, on the showcase pictures taking hours ("Why? Shall we improve this by adding some sort of
commands to 'goto X, screenshot, setup Y, screenshot'? Via internal commands, similar or the same as keybinds?"):
specify what the coordinator, picture workers and screenshot tests need, so one running client does many set-ups and
shots without a restart.

Today every change of hour, season, weather, profile or open dialog is a new `tools/verify_capture.sh` run: Godot
boots off-screen, loads the baked world and compiles shaders (2-4 min) before the first picture
(`tools/world_capture.gd`: `--hour`, `--season`, `--weather`, `--profile` are per run; `--view=` lines are the only
per-shot input). UI shots need a separate hand-written script (scratchpad `ui_shots.gd` of 2026-11-24).

Build a **capture console**: the client's own command layer (the `#`-commands of the command line, the same family as
`#alias`, `#bind`, `#var`; `src/runtime/hud/` command handling) gains capture and set-up commands, and three ways in:

1. **Script file**: `--capture-script=FILE` (after `--`), one command a line, `#` comments; the client runs it top to
   bottom and quits after the last line unless `#stay`.
2. **Live channel** for a session kept open by an agent or a test: a local line socket
   (`--capture-port=PORT`, 127.0.0.1 only) or an inbox file it polls (`--capture-inbox=DIR`, files `NNN.cmd`
   consumed in order); replies come back on the same socket, or as `NNN.reply` files.
3. **By hand**: the same commands typed on the command line or bound to keys (`#bind F12=#shot`), developer mode only.

`tools/verify_capture.sh` and `tools/verify_tickets.py` turn their view lists into such a script (one boot for the
whole list); `tools/world_capture.gd` keeps working for old callers until they move over.

### Commands (first set)

| Group | Commands |
|---|---|
| Place | `#goto ROOM` (map id or key; as `mgoto`, the body placed in the room), `#goto ROOM toward ROOM2 0.4` (a frame of a walk) |
| Camera | `#cam high` / `#cam third` / `#cam first`; `#cam orbit YAW PITCH SIZE`; `#cam side north`; `#cam look YAW PITCH` (first person); `#cam cut on/off` |
| Time and sky | `#hour 23.5`, `#season winter`, `#weather snow` / `rain` / `clear`, `#clock freeze` / `run` |
| Figure and world | `#profile NAME` (a profile folder given by path or name: race, body, name, portrait), `#discovery on/off`, `#mobs theory`, `#feed FILE` (MUME/MMapper packages through OfflineLink: room contents as MUME's own lines, group, vitals, affects, a fight) |
| Interface | `#open inventory` / `map` / `zone NAME` / `transcript` / `shop` / `guild` / `settings TAB` / `room details`; `#close all`; `#hud hide fps,tooltips,labels` / `show ...`; `#hud width room 420` |
| Picture | `#size 2560x1600`; `#shot NAME [png|jpg QUALITY] [crop X Y W H]` |
| Flow | `#wait settled [TIMEOUT]`, `#wait frames N`, `#wait seconds S`, `#echo TEXT`, `#stay`, `#quit` |

Every command answers one JSON line: `{"id": N, "cmd": "...", "ok": true|false, "ms": 1234, "error": "...",
"path": "..." (for #shot), "settled": {...}}`, on stdout (`Capture: ` prefix) and on the live channel.

### Readiness: events and hooks, never a timer

The user, 2026-11-24: "15 seconds does not feel safe. We need events and hooks ... Like, goto and then hook up on local
room cache fill ending its work." So readiness is pushed by the engine, not guessed from time:

- The client emits **capture events** from the systems that do the work, each the moment it is true (a signal on one
  `CaptureEvents` hub, mirrored as a JSON line on stdout and the live channel):
  - `goto_done {room}`: the body is in the room and the frame/storey is chosen;
  - `rooms_ready {room, built, woken}`: the local room cache fill for the view has ended its work: MapWindow has nothing
    pending or desired for the frame drawn, ReachPreload's critical rooms are built, RoomPlans jobs are laid;
  - `tiles_idle`: TileLoader, BarrierPreload, KitWarmer and threaded ResourceLoader queues empty;
  - `shaders_ready`: the warm-up's compiles for the view are through (WorkerClock.compiled());
  - `camera_settled`: no tween or ease on the camera, the dial's ranks applied (DialFollow);
  - `ui_settled`: one laid-out frame after the last `#open`/`#close`/`#hud`, no window animating;
  - `settled`: all of the above hold at once (recomputed whenever one of them turns false again);
  - `shot {name, path}` and `error {cmd, what}`.
- **Hooks**: `#wait EVENT [EVENT ...]` blocks the script until each named event has fired after the previous command;
  `#on EVENT COMMAND` runs a command when it fires (e.g. `#on settled #shot weathertop-night`). `#shot` itself waits for
  `settled`.
- A **watchdog**, not a timer, guards against hangs: if no event moves for a long time (default 120 s), the reply
  names the parts still not ready and the shot is taken with `"settled": false`. Durations are reported in every reply
  for the record; no check passes or fails on a time.
- The existing near-black retake stays as the last check before saving.

### Determinism for tests

`#clock freeze`, `#anim pause` (figures and water at a fixed phase), a fixed seed for the room dressing (already
hash-based), `#hud hide` for anything time-dependent. Two shots of the same view in one session must match
(tools/room_fingerprint.gd for geometry; pixels within a small tolerance).

### Safety

Capture commands are client-only: nothing reaches MUME or MMapper. With a live MUME connection they are refused unless
the developer switch is on. `#feed` only works on OfflineLink. Paths written only under the given output folder.

## Acceptance

- One off-screen run with a script of at least 20 shots over 3 hours of the day, 2 seasons, 2 weathers, the inventory,
  the large map and a zone card, a fight fed by `#feed`, and 2 profiles, finishes with one boot.
- Every `#shot` is taken only after `settled` fired; a test that sets up a room and shoots never sleeps or counts
  frames. `#goto` followed by `#wait rooms_ready` returns when the local room cache fill has ended, with the counts.
- Events fire in a sane order for a goto (goto_done, then rooms_ready, tiles_idle, camera_settled, settled) and fire
  again after anything that unsettles the view (a new #hour, #season, #open).
- `#shot` of the same view as an old `--view=` line gives the same picture as world_capture.gd (fingerprint equal,
  pixels within tolerance).
- Replies: one JSON line per command; a timeout names the busy part.
- `tools/verify_capture.sh` runs its view list through the console in one boot; its callers need no change.
- A smoke test drives a short script through the live inbox and checks the replies and files.

## Validation

`tests/capture_console_smoke.gd` (new): a 6-command script through `--capture-inbox`, replies and files checked.
Off-screen run of the acceptance script through `tools/verify_capture.sh` (virtual display; never the user's screen),
timings in the report. `tools/quick_gate.sh`.

## Decisions and evidence

- 2026-11-24: showcase pictures took hours: 6 mood runs, 27 UI shots, 74 + 31 landscape captures, each set its own
  boot; workers wrote their own UI capture script (scratchpad ui-shots/tools/ui_shots.gd) and OfflineLink package
  feeding; CAPTURE_SIZE added to verify_capture.sh (main, tools/capture-size).
- Same family as the client's `#` commands so the user can use them by hand and bind them (the user's wording).
- Client-only, no bake: to be done "in between bakes".

## Handoff / resume

Updated: 2026-11-25 (CET)
Landed: steps 1 and 2 (feat/capture-console, 9a124e5fa). First real use, the ticket check of 2026-11-25: 81 of 86 views in
about 14 minutes through the console (world_capture had taken 18 of 87 in 10 minutes); the 5 missing were room 330, which is
no room of the map (verify_tickets read "330 M indices" in FIX.578 as a room; the old path silently shot the room before).
Branch: feat/capture-console-2 (step 3 and set-ups)
Implemented on it:
- Step 3: tests/region_smoke.gd's --capture shots go through the console (#goto, #shot: no counted frames), its shared-wall
  check waits on #goto's rooms_ready instead of forty frames, its map loads wait for the load to end instead of a minute; the
  shots are named area and terrain (the two Moria ones no longer overwrite each other).
- tools/verify_capture.sh: VERIFY_FLAGS --hour/--season/--weather become script lines; lines `@hour 23`, `@season winter`,
  `@weather snow` in a view list change the set-up for the views after them in the same boot; the console's time limit grows
  with the list (240 s + 45 s a view, never below the caller's).
- The console stops polling when its explorer leaves the tree (a test that frees it had two script errors).
- tools/accept.py is_room(): a "NUMBER Name" or "room NUMBER" in a ticket is a room only where the map has that id and its
  name starts with that word; verify_tickets.py's title numbers too.
Validation: region_smoke headless ok; region_smoke --capture on the GPU: nine pictures in one boot; a view list of noon, dusk,
winter snow and a second room in one boot (265 s, 4 of 4); capture_console_smoke ok; quick_gate.
Branch 3 (feat/capture-console-3): #open inventory|map|zone KEY|shop|guild|settings [TAB]|room details|keys, #close all
(every open dialog through DialogStack, the large map, the trade windows), #mobs theory|off, #profile NAME|FOLDER,
#feed FILE, #discovery on|off. The runner starts as world_capture does (free travel); --offline-link puts the offline link in
for #feed, and then the game acts as with a character in it (theory mobs stand back, the game's clock over #hour).
Found and fixed: SessionController bound AutoCommands to the readers' first clock; SessionReaders.use_clock() (every
offline boot) left it pointing at a freed clock, a script error at the inventory's first read.
Validated: capture_console_smoke ok (11 commands, 41 checks); one boot of HUD, inventory, large map, zone card, room details,
settings, keys, mobs on and off at At the Well (3890), no script error.
Not yet: verify_tickets capture moved to set-ups per ticket (#hud show, #open, #mobs theory, @hour); #clock, #anim,
#cam look and prop, the live port, way 3.
Branch 5 (feat/capture-console-5, on branch 4): every caller of tools/world_capture.gd that takes pictures goes through the
console. New: #cam prop KIND and #cam look DIRECTION (the eyes on a prop of a kind, on a way to another storey), #doors
open|shut (each #shot opens the doors of rooms built since). tools/verify_capture.sh has no world_capture engine any more:
VERIFY_FLAGS --hour/--season/--weather/--theory-mobs/--third-person/--doors=open become console lines, any other flag is
refused (exit 2; measured 2026-11-25: no caller passes another, the only one in the tickets is --hour). tools/render_capture_set.sh
(preview_bake --then=capture, mapedit_batch, verify_tickets' sheets, feat126) and tools/batch_captures.sh write a console
script of #view lines; their extra arguments are console lines ('#doors open'), nothing else.
Step 6 (same branch): tools/world_capture.gd is deleted; one capture system is left. Its diagnostics are console commands
in tools/lib/capture_looks.gd: #hide LAYERS (and #hide pieces ACCENTS; what it hides is put back after each #shot), #dial
on|off|all, #fine on|off, #accent NAME, #stats [FRAMES] (draw calls, primitives, ms a frame, memory, dressing: in the
reply), #dump sides IDS | near X0 Z0 X1 Z1 (lines in the reply). --baseline is `#hide land` and a second #shot. Dropped,
no user found (2026-11-25): the named views (VIEWS, NAMED_VIEWS, --list-views; their test in map_report_smoke), --hover,
--land-detail, --no-far-ways, --place-lines. overlay_plan() moved to HeadlessWorld; geo render takes a view spec only.
Closed 2026-11-25 (the Coordinator's close-out): steps 1-6 landed (9a124e5fa, console-2/3/ui-wait, cd268e35b, 2815257a0);
one capture system left. Timings: the ticket check took 81 of 86 views in about 14 minutes through the console against 18
of 87 in 10 minutes on world_capture; on main 65894aa35, `verify_tickets.py capture --local FIX.347 FEAT.266 MAPEDIT.1159`
took 16 of 16 pictures in 242 s in one boot, each ticket's set-ups on and reset (theory mobs and #ground, the HUD in summer
and in winter snow), and `render_capture_set.sh 117079` (play, wide, eyes0, frontN) 4 of 4 in 202 s. Not built, for a later
ticket if wanted: #clock, #anim, the live port, way 3 (typing the commands in the client).
