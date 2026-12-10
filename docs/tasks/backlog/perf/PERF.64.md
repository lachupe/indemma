---
id: "PERF.64"
kind: "perf"
status: "needs-verification"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
landed: "9ce779ddb831 2026-12-10"
stage: "shots"
branch: "perf/64-input-output-delay"
stage_note: "landed 2026-12-10; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# PERF.64 — Input to send and game output to screen: measured, and never more than one frame of 30 fps added
## Goal and scope

The user, 2026-12-09 (ADR 0298): "Very important is the time it takes for the game to process user input and send it and to process game output and show it. For real PK back in the day, i'd say 0ms delay is the goal :D Nowadays, we just need to be very careful and not add more then a frametime of 30fps"

Two delays, each measured inside the client and each at most 33 ms added by the client:
1. From a key or click that makes a command to the bytes handed to the socket.
2. From the game's bytes arriving to the frame that shows them (the Log line, the room, the prompt).

Nothing measures either today. Wanted: both timed in the client (a stamp where the input event arrives and where the send
returns; a stamp where bytes arrive and where the frame that shows them is drawn), reported by the start report and the
performance tour (median, 95th, worst), and the paths that add a frame or more named and cut: input handled only once a
frame, a command queued behind a long frame, output parsed on a later frame than it arrived, a send waiting for the main
thread. A long frame delays both by its own length, so this ticket leans on the long-frame work (PERF.63 the link-quality
stall, FIX.1011).

Fact and owner: none yet; new rows `input.send_delay` and `output.show_delay` with the measuring owner.

## Acceptance

- Both delays are measured in every play session and shown in the tour's table.
- On the test machine and the edit machine, at 30 fps or better: median under one frame, 95th under 33 ms for both.
- A warning (never a gate failure) when a tour's 95th is over 33 ms.
- No input path waits for a frame to send: a command typed while a frame is long is sent before that frame ends, or the reason it cannot is written here.

## Validation

A scripted session against the offline play server with timed input and output; the performance tour; quick gate. Timing checks warn (AGENTS.md principle 2).

## Decisions and evidence

- ADR 0298, decisions 6 and 7: 20 frames a second is the bare minimum, 30 the aim; the delay matters more than the rate.
- Decided by Fable, 2026-12-09: the measure lives in one owner, `DelayMeter` (src/runtime/core/delay_meter.gd), held by the
  shared `FrameBudget`, and is reported where the held time is (the minute line of frames.jsonl, the tour's columns);
  facts `input.send_delay` and `output.show_delay`.
- Decided by Fable, 2026-12-09: the link's place in the frame (after the window's and the HUD's `_process`) and the frame
  cap's sleep are left as they are in this branch; see "What can still add a frame".

## Path map: input to send

One thread, the main one; no queue, timer or deferred call between the key and the transport.

| Hop | Where | Can it wait? |
|---|---|---|
| The key or click reaches the game | the engine's input pump before each frame's `_process`; `Window.window_input` (the meter's stamp, `FrameBudget._on_window_input`) | Yes, not ours to see: an event that arrives while a frame runs or sleeps at its cap waits for the next pump, at most one frame |
| Key to command | `MapExplorer._input` / `_unhandled_input` / `_unhandled_key_input` -> `InputController._input`, `press_in`, `run_one` -> `KeyPresses.press` -> `CommandRunner.run_bound` | No: one call chain. A key bound `release:` or a combo runs on its release, by its binding (fact `input.binding`) |
| A typed line | `ConsolePanel.submit` (the LineEdit's `text_submitted`) -> `SessionController.submit_typed` -> `CommandRunner.run_typed` | No |
| A click on a HUD button, a menu entry, the room menu | the control's signal -> `CommandRunner.run` / `run_cell`, or `ports.sink().send` | No; a Prompted cell waits for the player's own Enter |
| Command to lines | `CommandEngine.run` / `run_typed` / `_run_one` -> `engine.send` = `CommandRunner.send_line` | No: aliases, `;` and variables are expanded in the call |
| A bound step | `CommandRunner.send_line` -> `Navigator.move_key` -> `CommandSink.send` | No (offline it is the explorer's own step) |
| Line to sink | `SessionController.run_line` -> `CommandSink.send` -> `_send` (guard, echo, taps) -> `MumeLink.send_command` -> `send_package` -> `transport.send` | No |
| Embedded core | `CoreTransport.send`: `MumeCoreGodot.send_from_frontend` (MMapper's core runs what is due in the call, CORE-BACKEND.md "runDue"), then `_write_to_mud`: `take_to_mud` and `StreamPeerTLS/TCP.put_data` | WAS a hop, cut here: the bytes stayed in the core until the link's next `_process` (`pump()`), which runs after the window's and the HUD's work of the frame, and a whole frame later for a line sent after it (an `#action`'s reply, a HUD node's own `_process`) |
| The socket | the kernel's TCP | WAS a hop, cut here: Nagle's algorithm held a second small write until the first was acknowledged (a round trip to MUME for every line typed within one of the last); MMapper's own socket to MUME sets the low-delay option (proxy/mumesocket.cpp), the game's `StreamPeerTCP` did not |
| Separate MMapper | `WebSocketTransport.send`: `WebSocketPeer.send_text` (the engine queues and sends in the call; read, not measured here) | No on our side; Nagle off here too. What MMapper does after is its own (its TCP sockets set low delay) |

The sink's stamp is taken as `link().send_command()` returns: for the embedded core that is after `put_data`.

## Path map: output to screen

| Hop | Where | Can it wait? |
|---|---|---|
| Bytes reach the machine | the kernel's socket | Yes, not ours to see: they wait for the frame's poll, at most one frame |
| The frame's poll | `MumeLink._process` -> `process_frame_work` -> `transport.poll()`. The link is a child of the explorer added after the window and the HUD, so it polls after their `_process` | Once a frame |
| Embedded core: read | `CoreTransport._poll_stream`: `get_partial_data` (at most 64 KiB a frame, none while more than 256 packages wait: `LinkLimits`) -> the meter's stamp -> `feed_from_mud` | A flood only (ADR 0223) |
| Embedded core: packages | `pump()` -> `_deliver(true)`: `take_packages`, at most 256 packages or 1 MiB a frame, the rest next frame (counted from their arrival: `DelayMeter.note_backlog`) | A flood only |
| WebSocket: frames | `WebSocketTransport.poll` -> `take_frames`: the same budget | A flood only |
| Decode and dispatch | `MumeLink.receive_package` (the meter's stamp for a package with no read of ours) -> `ProtocolDecoder.decode` -> `dispatch` -> `PackageRouter.route`, synchronous, in registration order | No |
| The Log and Main | `SessionController.setup_link`'s terminal handler -> `ConsolePanel.write` -> `render` -> `RichTextLabel.append_text`; `ImportantLog.line_added` -> `add_log_entry` | No: the label is changed in the call |
| The room | `on_remote_position` -> `apply_remote_position` -> `Navigator.confirm_room` -> `take_room` (the body, `MapWindow.refresh`) | The call is at once; the rooms round it stream by `FrameBudget` over the next frames, and the glide is an animation |
| Vitals, the prompt's bars, people | the readers' signals (`CharVitals`, `RoomChars`, `GroupState`) -> the HUD's handlers | No; `SessionController.queue_facts` defers `update_facts` to the end of the same frame, before the draw |
| The frame drawn | `RenderingServer.frame_post_draw` (the meter's second stamp, `FrameBudget._on_post_draw`) | The rest of the frame: the draw and the present |

## What can still add a frame (measured or named, not cut)

- The wait before the game looks, on both paths: at most one frame, and with a frame cap most of a frame is sleep. It is
  the tour's frame time; the meter cannot see it (the engine gives an input event no time stamp, and the socket is only
  read on the main thread). On an integrated GPU the cap is 30 a second, so this alone can be 33 ms. Cutting it means
  waking the loop on input or bytes, or reading the socket on a thread: a new ticket if the figures ask for it.
- The link polls after the window's and the HUD's `_process`. What a handler sets in the call is drawn this frame; a node
  that reads a reader's state in its own `_process` sees it a frame later. No such reader of the Log, the room or the
  prompt was found. Polling first would let the window stream a new room in the frame of its position, and would leave
  bytes that arrive during the frame's work for the next frame: not changed without figures.
- A long frame: the read happens after the window's work of that frame, so output waits its length; a send no longer does
  once the key is handled.
- A flood over the link's frame budget (ADR 0223): counted from arrival.
- Inside MMapper (the embedded core or the separate program): not read here and not edited. Measured up to the boundary:
  the stamp is before `feed_from_mud`, so the core's parse is inside `show`; what it holds across a `tick` is not.
- Not measured: a click inside a popup window that is not embedded (its events do not pass the root window); headless
  runs (no frame is drawn: `show` has no samples); the unseen window (nothing is drawn, the meter forgets what waits).

## Question for the user

None.

## Handoff / resume

Updated: 2026-12-09 CET
Commit: branch perf/64-input-output-delay
Implemented:
- `DelayMeter` (new): two rolling windows of 512 (send, show), median, 95th, worst, sends late by a frame, a warning text.
  `FrameBudget` holds it, stamps the root window's key and mouse-button events and each drawn frame, adds its figures to
  the minute line and prints the warning (never a failure). `CommandSink` stamps each send as it returns, `MumeLink` each
  package, `CoreTransport` the read of MUME's bytes.
- Cut 1: `CoreTransport.send` writes the core's bytes to MUME in the call (`_write_to_mud`); a failed write is reported by
  the next `pump()` with the same words as before. What is sent is unchanged.
- Cut 2: no Nagle delay on MUME's socket (`CoreTransport`) nor on the WebSocket (not on the web export, which has none).
- The tour feeds one line of output at each step and prints `send_*`, `show_*`, `send_late` in its TOUR line (table
  columns added at the end); a `TOUR_DELAY ... WARNING` line when a 95th is over 33 ms. A tour types nothing, so `send_n`
  is 0 there: the scripted session below measures it.
Validation (the test machine, headless, one at a time): `tests/run_all.sh --jobs=1 input_output_delay_smoke
link_transports_smoke frame_budget_smoke command_sink_smoke architecture_smoke offline_link_smoke main_thread_waits_smoke
mumecore_godot_smoke` all passed; `python3 -m unittest tests.test_fact_owners tests.test_tiers_declared
tests.test_perf_tour` passed; `tools/perf_tour.gd` parses (`--check-only`). No number was measured: every run was
headless, where no frame is drawn.
Next action (the lead):
- `tools/quick_gate.sh` (not run: the machine was held by a package), then `tools/handover_check.sh`.
- The tour, before and after on one machine: `tools/perf_tour.sh --mode=gpu --preset=laptop --label=PERF.64-after`, then
  `tools/perf_tour.py add RUN/tour.txt --commit=SHA --machine=HOST --mode=gpu --preset=laptop --caches=warm`; read
  `show_p95`, `show_worst` and any `TOUR_DELAY` line. The line fed at each step is new work in the walk: compare
  `stay_median` and `walk_fps` with the last row before judging another ticket by this run.
- An offline scripted session for `send_*`: a session with the link attached (the fake MUME of tests/session_live_smoke.gd
  or `./run_core.sh -- --mume-host=127.0.0.1 --mume-port=PORT --mume-insecure`), lines typed and keys pressed for a
  minute, then the last `{"minute": true}` line of `user://logs/frames.jsonl`: `send_median_ms`, `send_p95_ms`,
  `send_worst_ms`, `send_late`, `show_*`; and the game's log for `WARNING delay over 33 ms`.
- On the edit machine at its 30 a second cap: the same two, for the acceptance's second line.
Blockers / unverified: the two cuts are proved by reading and by tests/link_transports_smoke.gd (the bytes are written in
the call); the gain in ms is not measured. Nagle's effect needs a real round trip to MUME to see. That
`WebSocketPeer.send_text` sends in the call is the engine's behaviour as read, not measured.
