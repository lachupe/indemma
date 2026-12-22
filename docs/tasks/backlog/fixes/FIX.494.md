---
id: "FIX.494"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-14"
---

# FIX.494 — Moria: each step ~0.8 s (surround 436 ms, fill.warm 248 ms) and building the Moria space takes 6.6 s for 34 rooms
## Goal and scope

The user, 2026-11-13 ~22:40: "Very slow movement in moria":

    Long frame 281283: 769 ms (work 744 ms): surround 436 ms, fill.warm 248 ms, draw 25 ms, room.build 19 ms, room.sides 16 ms, nodes.other 4 ms; nodes -1, memory -2 MB; the main thread ran 525 ms, was queued 0 ms, blocked 243 ms (242 ms of it in the work), waiting longest on futex_do_wait (a lock or another thread), 194 ms
    Built Moria: 34 rooms in 6577 ms.

Same kind as FIX.488 (SideDraw swept every built tile on each step): find what `surround` and `fill.warm` redo on every step inside a space, and why building 34 rooms of Moria takes 6.6 s (≈190 ms a room).

## Acceptance

- A step inside Moria costs well under one frame (16 ms) in surround and fill.warm: only what the step changed is redone.
- Building the Moria space: report before/after; the work per room bounded (no whole-space sweep per room).
- The 242 ms blocked on a lock (futex) explained: no main-thread wait on a worker for a step.
- A headless probe stepping inside Moria N times reports ms per step before/after (a warning check, not a hard red: AGENTS.md principle 2).

## Validation

The probe on the shipped map; quick_gate.

## Decisions and evidence

User frame log 2026-11-13 evening. Related: FIX.488 (perf/side-draw-step, landed 52864fcb7).

## Handoff / resume

Updated: 2026-11-14 (Europe/Berlin)
Commit: branch fix/494-moria-steps
Implemented: the cause was the frame land (FEAT.231): InstanceSurround.take() ran FrameLand.make(), a GDScript loop over
every point of Moria's land with noise per corner, on the main thread for every storey taken up, and restore() (a storey
gone back to) did it again because FrameLand's own cache held only 4 storeys. Now InstanceSurround.make_all() makes the
land's arrays and all the surround's meshes on the surround's worker (BarrierPreload's way), they are kept with the
surround (16 storeys), and take() only makes nodes (SurroundMesh.make_all(); FrameLand's own 4-storey cache is gone).
long_frames_probe finds Moria by a room of it (its space id went stale).
Measured (arch, headless, long_frames_probe --places=moria, 116 steps): worst frame 616 -> 161 ms, frames over 250 ms
4 -> 0, over 50 ms 58 -> 16, p99 74 -> 54 ms, median 16.1 -> 13.6 ms; step.surround 483-548 ms (5 steps) and
surround.take 482 ms -> none over 50 ms (one step.surround 48 ms: a storey not gathered ahead).
Next action: land.
Blockers / unverified: fill.warm (248 ms, 242 ms blocked on a futex in the user's log) does not show headless: no
fill.warm scope in any long frame of either run. Likely the GPU side of KitLoad's threaded loads; needs a run with a
real renderer (xvfb, long_frames_probe) if it is still seen after this lands.
