---
id: "PERF.64"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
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

## Handoff / resume

Updated: 2026-12-09 CET
Commit: none
Implemented: nothing
Validation: none
Next action: read the input path (InputController to CommandSink to the transport) and the output path (transport to Log) for where a frame is added
Blockers / unverified: none
