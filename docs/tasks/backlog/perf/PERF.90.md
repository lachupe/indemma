---
id: "PERF.90"
kind: "perf"
status: "done"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
landed: "cd3972caa7de 2026-12-10"
closed: "2026-12-10"
---

# PERF.90 — Heartbeat: MUME's socket and the core run on the link's own thread, the transcript is fed first in every frame; drawing never stops input or output
## Goal and scope

The user, 2026-12-10 (ADR 0313): "I'd like to go for this proposal of yours. This solves my issue with the network being pulled and transcript lagging behind, possibly. This make sure we have a heartbeat and none of the graphics slowness completely freezes the UI, log & transcript and input/output."

Today the socket read, MMapper's embedded core (`feed_from_mud`, `tick`), decode, dispatch and the transcript's append all
run on the main thread, in `MumeLink._process`. That runs after the window's streaming and the HUD in the frame. A long
frame (2635 ms on a relocation) is 2.6 s with no socket read, no core tick and no transcript, and the link-quality ping
measures frames instead of the network (PERF.63). The play log file is already off the main thread (IoQueue).

1. **LinkThread** (new, src/runtime/session/link_thread.gd): one dedicated thread owns MUME's socket (or the WebSocket)
   and the embedded core. It waits on the socket with a short timeout, reads, feeds and ticks the core, writes the core's
   bytes to MUME, queues the core's packages with their arrival stamps, and writes the lines the main thread queued (woken
   at once). It never touches a Node; the core leaves the tree.
2. **Transcript first**: MumeLink runs first in every frame (lowest process_priority), and drains under LinkLimits (ADR
   0223) before the window, the HUD and any streaming scope.
3. **The ceiling**: room streaming takes no more of a frame than `FrameBudget.stream_slice()` (PERF.88), and nothing is
   forced.

Owned paths: src/runtime/session/ (mume_link.gd, core_transport.gd, websocket_transport.gd, link_thread.gd new),
src/runtime/core/frame_budget.gd (heartbeat gap), src/runtime/core/delay_meter.gd (stamps from the thread).
The MMapper side: a read of `MumeCoreGodot` for main-thread assumptions first. If it must become an Object, or be safe off the
main thread, that is a small change on branch `indemma`, named here.

Fact and owner: new: `link.heartbeat`, owner `src/runtime/session/link_thread.gd:LinkThread`: "the game's link reads and
writes MUME and runs the core on its own thread whatever the frames do; the frame's first work is the link's drain to the
transcript; room streaming never takes more of a frame than the stream slice". Readers mume_link.gd, core_transport.gd,
websocket_transport.gd, frame_budget.gd. Forbid: `get_partial_data(`, `put_data(`, `core.call(&"feed_from_mud"` and
`core.call(&"tick"` outside link_thread.gd. The `link.edge_limits` allow list moves with them. drawn_check:
tests/heartbeat_smoke.gd.

## Acceptance

- While a frame holds the main thread for 500 ms, MUME's bytes are read and the core's replies are written; a line typed
  before it is on the wire before the frame ends.
- In the frame after, every waiting package reaches the Log before the first streaming scope opens.
- input.send_delay and output.show_delay (PERF.64) hold their 33 ms 95th on the tour; the heartbeat gap is reported (warn).
- The link-quality ping (PERF.63) reads the network's round trip, not the frame's.

## Validation

tests/heartbeat_smoke.gd (the fake MUME of session_live_smoke; a held frame; scope order), the process-order check, forbid
rows at 0, the link smokes (link_transports_smoke, protocol_decoder_smoke, input_output_delay_smoke, offline_link_smoke,
mumecore_godot_smoke, main_thread_waits_smoke); quick gate; the tour's show_* and heartbeat gap; a live check only when
the user asks.

## Decisions and evidence

- The user, 2026-12-10, on the one new entry in tests/architecture_allowlist.json (`Thread.new` in link_thread.gd): "Agree, keep it".
- Laptop tour, performance power profile, laptop preset, Forward+ (2026-12-10): main 2f2abe0b81 walk 12.0 / stay 31.9 fps,
  show median 51 ms; this branch cd3972caa7 walk 11.5 / stay 31.5, show median 55 ms, heartbeat_gap_worst 639 ms (Mirkwood).
  No cost within noise; the tour has no MUME link (send_n 0), so the heartbeat's gain is proven by heartbeat_smoke, not the tour.

- ADR 0313; ADR 0298 decision 7 (no more than a 30 fps frame of delay); PERF.64's path map ("What can still add a frame":
  "reading the socket on a thread: a new ticket if the figures ask for it"); this is that ticket, asked by the user.
- Design: storage `perf/room-build-1210/DESIGN.md` (study `STUDY.md` beside it), section 3.
- Session 1 of 3 (it is independent of PERF.88's files); 7-9 Opus hours.

## Accepted

The user, 2026-12-10, after a laptop play test of main 8b9d7b63ce (verbatim): "one thing we managed for sure - the fps and snappiness feeling is way, way better." and "Well, i guess you can mark quite some tickets as finishjed". Closed on that word; the slow arrival detail at start is PERF.95, walking outrunning the building is PERF.36.

## Handoff / resume

Updated: 2026-12-10 CET
Commit: branch perf/90-heartbeat (see the PLEASE LAND line for the SHA)
No MMapper change (MumeCoreGodot and indemma-libs' MumeCore need only that one thread make, call and free the core;
LinkThread does)
Implemented:
- `LinkThread` (src/runtime/session/link_thread.gd): one long-lived thread owns the MumeCoreGodot node (made, called and
  freed there; never in the tree) and MUME's TcpDialer/StreamPeerTCP/StreamPeerTLS. Its loop: the main thread's asks
  (open, close, send, sync map, test seams), the socket (dial, TLS, read up to `LinkLimits.MUD_BYTES_PER_READ`, nothing
  while more than QUEUE_LOW wait), `tick`, the core's bytes written at once, faults and close requests, the core's
  packages queued with their arrival stamp; QUEUE_CAP drops counted. 1 ms idle sleep while open, a Semaphore wait while not.
- `CoreTransport` is the main side only: asks, and `poll()` drains the queue under LinkLimits' frame budget in order
  (per-open generation drops a closed session's leftovers). `settle()`/`flush()` are the tests' waits on the thread;
  `call_core()`, `has_core()`, `core_id()` replace the old `core` Node. `pump()`, `_poll_stream()`, `link.add_child(core)`
  and the main-thread socket path are deleted. `LinkTransport.release()` ends a transport (MumeLink calls it on predelete
  and when a transport is replaced).
- `MumeLink` runs first in every frame (`process_priority` `MumeLink.FIRST`, -1000; only FrameMarks is lower); its
  `_process` notes the drain (`DelayMeter.note_drain()`); OfflineLink inherits it (its own `_process` is gone).
- DelayMeter: show counts from the thread's arrival stamp (`note_read(at_usec)`); `heartbeat_gap_worst_ms` in the
  minute line; the tour prints and tables `heartbeat_gap_worst`.
- Facts: new row `link.heartbeat` (forbid `get_partial_data(`/`put_data(`, `call(&"feed_from_mud"|&"tick")` outside
  link_thread.gd, `process_priority =` outside mume_link.gd and frame_marks.gd); `link.edge_limits` no longer allows the
  read in core_transport.gd; send/show delay rows say where they now start and end.
- The WebSocket transport stays on the main thread (a separate MMapper holds MUME's socket itself; the web export has no
  threads).
Not in this ticket: point 3 (the stream slice as the ceiling) is PERF.88's `FrameBudget.stream_slice()`.
Validation: tests/heartbeat_smoke.gd passes (fake MUME, 500 ms held frame: the core's IAC DO GMCP and a typed "north"
reach the wire and the packages are queued during the hold; next frame the transcript has the room before a priority-0
node runs; heartbeat gap >= 500 ms). Passing alone too: mumecore_godot, core_guard, link_transports, protocol_decoder,
position_sync, input_output_delay, link_quality, offline_link, main_thread_waits, architecture smokes. quick_gate PASSED
(9 of 9 Godot tests, 172 Python modules); handover_check ok. The tour (show_*, heartbeat_gap_worst) not run here.
Next action: land (no bake needed by the files: src/runtime and tests only); then the tour's show_* and heartbeat_gap_worst before/after (PERF.88's session measures with it).
Blockers / unverified: native/mumecore_godot/src/mumecore_godot_node.h still says "Godot's main thread" in its header
comment (not changed: any source change rekeys the native library and asks every checkout for a rebuild); no live MUME
test (only when the user asks).
