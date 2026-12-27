---
id: "PERF.265"
kind: "perf"
status: "done"
priority: "P1"
track: "Hardening"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {}
requests: ["8032cdc7f8d7c299210acfc4157bbdbe"]
user_word: {"quote": "Close it. I close it as measured, with no change to the game", "day": "2026-12-27", "source": "chat, session Performance", "recorded_by": "ed1e9ec8-f2bc-44b0-bf56-9871be2bb1d8"}
closed: "2026-12-27"
---

# PERF.265 — Game messages are read faster than the capped frame rate
## Goal and scope

Request (the user, in game, 2026-12-27): "performance idea - may be we need to allow faster networking processing even when fps is capped to 30? like allow more engine runs to process networking"
Outcome: measure how long a message waits for the next frame at a 30 fps cap, and shorten it if it matters.

## Acceptance

- The added delay from arrival to handling is measured at caps of 30 and 60; a change is made only if it lowers that number without costing frame time.

## Validation

The measured delay before and after.

## Decisions and evidence

An idea of the user's, to be measured first.

## Handoff / resume

Updated: 2026-12-27 CET
Commit: none
Implemented: nothing
Validation: none
Next action: fix
Blockers / unverified: none

## Note 2026-12-27

Measured, no change made (<storage>/topics/perf-265-1227/RESULTS.md). Wait for the frame, median / worst: cap 30 16.0 / 33.2 ms, cap 60 8.2 / 16.7 ms. MUME is read on its own thread every ms, so more network runs between frames would show nothing sooner. Real play on the laptop at 30: median 88, 95th 499 ms, from long frames (events, save, session.hands), whose fixes are PERF.249, 253, 255, 266, 267, 268. Next: the delay line of the next play session; then close by the user's word.

## Closed by the user, 2026-12-27

> Close it. I close it as measured, with no change to the game

Source: chat, session Performance. Recorded by ed1e9ec8-f2bc-44b0-bf56-9871be2bb1d8.
