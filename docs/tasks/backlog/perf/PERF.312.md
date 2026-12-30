---
id: "PERF.312"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Key press to a changed pixel on the laptop's screen, per setting, 30 presses each"}
topic_plan: "docs/plan/performance-track.md"
fast_check: "frames.jsonl tells the wait at presentation beside the drawing time"
deep_check: "the laptop's presses against its changed pixels, at each frame queue size and VSync mode"
---

# PERF.312 — Measure what the display adds between a drawn frame and the screen, and choose the frame queue and VSync by it
## Goal and scope

Request: the user, 2026-12-30 (PERF.307): "by speed i mean responsiveness and RTT from the key press to mume and back, show on the screen".
Outcome: the time between a finished drawing and its picture on the screen is recorded, and the frame queue and VSync mode with the shortest
key to screen time that does not tear or stutter are the default.
Our figures end when the drawing is handed to the driver (`RenderingServer.frame_post_draw`). Frames waiting in the driver's queue and the wait
for the display's refresh come after it. At 60 Hz each queued frame can add up to 16 ms.
Depends on: PERF.307 (landed first)
Constraints: ADR 0463 rule 12 (the player's frame rate setting is never changed); ADR 0611 (a step's frame is drawn twice: its cost at
presentation belongs here).

Fact and owner: `output.show_delay` (`src/runtime/core/delay_meter.gd`)

## Acceptance

- A line in `frames.jsonl` tells the wait at presentation apart from the drawing.
- One table: key press to changed pixel, median and 95th percentile, for `frame_queue_size` 2, `swapchain_image_count` 2 and 3, VSync on and mailbox.
- The default follows the table, or the ticket says why it stays.

## Validation

The table from the laptop, 30 presses each. It draws on the user's screen, so ask first. `tests/input_output_delay_smoke.gd` for the record.

## Decisions and evidence

None yet.

## Handoff / resume

Updated: 2026-12-30 CET
Commit: none
Implemented: nothing
Validation: none
Next action: wait for PERF.307's first real session on the laptop, then measure
Blockers / unverified: needs the user's screen
