---
id: "FEAT.422"
kind: "feature"
status: "done"
priority: "P2"
area: "release"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.422 — Release build: the first start compiles shaders for minutes behind a black screen; show progress
## Goal and scope

On the laptop (Intel ARL, Vulkan) the first start of the R4 release build compiled its 122 shaders for about 8 minutes
behind a black view (0 at 2 min, 48 at 5 min), then ran at 30 fps with no errors. A tester sees a hung game. The start
needs a visible progress (the start screen's shader warm-up line, docs/current/world-streaming.md, "Start-up,
renderers and the shader warm-up") and, where Godot allows it, fewer compiles on later starts (its pipeline cache, which
FIX.720 must make work first). A warmed cache cannot be shipped: it belongs to one GPU and driver.

## Acceptance

- During the first start a tester sees that shaders are being prepared and how far along it is.
- A second start on the same machine compiles far fewer shaders (measured).

## Validation

The laptop's start of a release build, first and second time, with the counts and the minutes.

## Decisions and evidence

- 2026-11-30, the laptop's try of R4: arch storage/tmp/release-r4/laptop-try/shots-gpu2 (t120, t300, t480).
- 2026-12-01, the user (ADR 0209): online Play waits until the held shader set is compiled and the world around the
  character's last known room is built; the logo screen's bar shows the warm-up; offline play does not wait.

## Handoff / resume

Updated: 2026-11-30 CET
Commit: none
Implemented: nothing yet
Validation: none
Next action: after FIX.720: measure the second start; then show the warm-up progress on the start screen
Blockers / unverified: none

## Current work 2026-12-15

The warm start path merged in `d46b1dad68`. Check progress on first start and measure repeat shader compilation on the same machine before deciding what remains.

## Refresh 2026-12-22

The first half is built: the start shows "Compiling shaders" with a count (src/runtime/hud/loading_panel.gd), and FIX.720 (the shader cache folder) is done. Left: the second start measured on one machine, with PERF.132 (shader warm-up).

## Closed by the user, 2026-12-25

> Close

Source: in chat to Orga Small, 2026-12-25. Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
