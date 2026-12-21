# 0251 — Smoothness is judged by how long a frame holds the main thread, under about 15 ms; the C++ client engine waits
Status: superseded by 0463
Date: 2026-12-04   Decided by: the user (relayed by the coordinator)
Tags: perf, input   Tickets: PERF.50

## The user's words
2026-12-04 ~19:50: "About the C++ engine, lets no push this right now. [...] So, we got to focus on frame time, async
processing and similar things. Frame time may be high, but blocked frame time must be below 15ms or so. If we will not
manage to get that - then we need C++ engine etc. [...] Push for stabilization, but we shall place this topic higher on
priority list."

Earlier the same day: "networking, display on the transcript and keybinds are highest priority, the rendering of the
main window may not block any of it", and "Player keypresses MUST be processed instantly."

## Context
The game's frames are judged today by their whole time (the perf tour's median, p90, over50). A frame can be long
because the GPU is slow, which holds nothing: the main thread waits and could take input. What holds the player's keys,
the transcript and the link is the main thread's own work: our scripts, a file read in a frame, a build, a shader
compiled in the drawing. A native (C++) client engine was planned to take input off the main thread (FEAT.456).

## Decision
1. The measure of smoothness is a frame's **held time**: its process step whole (every wait inside our own work
   counts: a file, a lock, a build) and what the main thread ran of the drawing (the renderer's CPU, a shader compiled
   there); the waits for the GPU and the display after the work are not held time. One owner:
   `FrameBudget.held_usec()` (docs/contracts/facts.json `frame.held`).
2. The goal is no frame held past about 15 ms in warm play; total frame time may stay high for now. Cold start (the
   shader warm-up) is outside the goal.
3. Every frame is counted (`HeldMeter`: a line a minute in frames.jsonl with the median, p99, worst and the frames held
   past 15, 33 and 100 ms) and the perf tour prints the same per leg. A frame held past the long-frame mark is logged
   with its owners and what the main thread waited on (MainThreadWaits reads from 15 ms on).
4. The C++ client engine (native binds, aliases, key readers, the stall pane) is on hold; it comes back only if held
   frames cannot be brought under about 15 ms in GDScript with slices and worker threads.

## Why
The user's words above: keys and text must never wait on the window's rendering, and one code path (GDScript, slices,
workers) also keeps the web build possible.

## Consequences
- PERF.50's slices (PERF.14, PERF.3/11, PERF.18, PERF.45, PERF.2, PERF.20, FIX.898) each report held time before and
  after; a ratchet on the tour's held frames (over 100, then 33, then 15 ms) only falls.
- FEAT.456 waits.

## Sources
PERF.50; <storage>/coordinator/FABLE-input-first.md; src/runtime/core/frame_budget.gd (held_usec), held_meter.gd.
