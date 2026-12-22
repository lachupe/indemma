---
id: "FIX.576"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.576 — At rest the reach preload builds a room every frame whatever the budget (laptop: 55 ms of main thread a frame)
Area: streaming (`src/runtime/world/reach_preload.gd` ahead_grade(), `src/runtime/world/map_window.gd` room_due())
Depends on: none (pairs with FIX.577)

## Goal and scope

With the body standing and the camera still, ReachPreload.ahead_grade() returns GRADE_NOW and MapWindow.room_due()
lets rooms through every frame whatever the budget gives (only REST_ROOMS caps the count). On the laptop a room costs
35-500 ms, so "at rest" the user's 506 long frames had work 59 ms a frame (room.dressing 22.5, room.build 12.8,
room.sides 5.7 ms a frame on average) on top of the GPU's 69 ms: 150 ms frames while standing still. The CPU work
also takes package power from the GPU (PL1, see FIX.579/report).

Make building ahead at rest follow the frame budget on a slow machine: build ahead only where the room's measured
cost fits, else pace it, and say how long the fill then takes.

## Acceptance

- Laptop, standing still after arriving: process-step (work) median <= 15 ms while the reach fills; the fill's
  duration is logged and stated.
- A fast machine (arch) fills as quickly as now.

## Validation

long_frames_probe (or a standing variant) with INDEMMA_FRAME_DETAIL=1 on the laptop off screen; summarize_frames.py
from the raw folder.

## Decisions and evidence

Evidence: sibling `storage/perf/laptop-7fps-2026-11-20.md` (raw runs in `storage/perf/laptop-7fps-2026-11-20/`), "Q3". Advised by Fable, 2026-11-20: GRADE_NOW at rest only when the dearest-room average fits the
budget, else GRADE_PACED. Also measure GPU MHz with the preload paused (PL1 coupling, not yet proven).

## Handoff / resume

Updated: 2026-11-20 CET
Commit: none (filed from the laptop 7 fps investigation, branch perf/laptop-7fps)
Implemented: nothing
Validation: none yet
Next action: make room_due() honour the measured room cost at rest and measure work/frame on the laptop
Blockers / unverified: none

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: 805ba4dab4 PERF.95: standing still the stream slice is the cap
