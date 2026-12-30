# 0611 — MUME's text and room are drawn before the world does the step's work
Status: accepted
Date: 2026-12-30   Decided by: the user (point 1); the performance session (points 2 to 7)
Tags: perf, input, link, render   Tickets: PERF.307

## Evidence
- The user, 2026-12-29 (PERF.307): "Incoming data is NOT slowed down by anything and if possible is rendered in at least 2 things ASAP: Log /
  Transcript and Room Info. This two must be almost detached from the rest."
- Laptop, play of 2026-12-27: a frame with a step in it took 183 ms at the median and 374 ms at the 90th percentile, and MUME's text for that
  step was on the screen only at its end.

## Decision
1. What MUME says and the room it names are on the screen before the world does anything with the step.
2. The link is drained as the frame begins, before any node runs (`SceneTree.process_frame`).
3. While the packages are read, a step changes only what the client knows and says: the body's room, the room card, the minimap, the fight's
   state, the visit. The rooms built, the light, the land, the walking figure and the refresh of what is discovered wait in `LateWork`,
   the step first, in the order they had (`Navigator.step_in_world`).
4. When a position came with the text, the frame is drawn twice: once at once (`EarlyPicture`, the frame's first node), once at its end as
   ever. Text without a position causes no long frame and is drawn with its frame.
5. Nothing is drawn early while the world is loading or while the window is not drawn.
6. The window's input is read again after the early picture and after the last node's work (`KeyLook`), so a key pressed during a long frame
   is sent within that frame. On X11 only: on native Wayland, Windows and macOS such a look can hold the frame (2026-12-30, both found in review).
7. The people of the room and the things on its floor are drawn after the step's work, in the same frame.

## Why
The step's work can be made shorter but not short on a slow machine. The order makes the text independent of it. A second thread cannot
draw the interface: Godot's nodes and controls belong to the main thread.

## Consequences
- A step costs one more drawn frame. The early picture shows the world as it stood before the step.
- Refines 0463 (rules 6 and 7) and 0313; replaces nothing in them.
- `frames.jsonl` tells `early_ms`, from the frame's start to the early picture.
- Open: what the early picture costs on the laptop's graphics chip, to be read from the first real session.

## Sources
PERF.307; `docs/current/session-and-protocol.md` (Delay); `tests/late_step_smoke.gd`, `tests/heartbeat_smoke.gd`.
