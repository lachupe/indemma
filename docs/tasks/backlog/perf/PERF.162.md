---
id: "PERF.162"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "Performance track"
verification: {"scenario": "Verify the opt-in flag and GPU data with scaling and cost measurements"}
topic_plan: "self"
fast_check: "launcher_run_smoke"
deep_check: "GPU readings and fixed-scene Arch runs"
implementers: ["01a290c2-06ff-7c60-91dc-9acfb5a0ec71", "Performance track"]
stage: "handed-over"
branch: "perf/gpu-passes-1220"
worktree: "mume3d"
stage_note: "1412f109e0. Landing gate 4/4 plus 18 Python modules. Arch Goblin-town profiling verified, timestamp capacity raised. Repeat comparison pending release verifier. Bake needed."
assignment: {"session": "01a290c2-06ff-7c60-91dc-9acfb5a0ec71", "name": "Performance track", "machine": "archalpha", "worktree": "mume3d", "branch": "perf/gpu-passes-1220", "started": "2026-12-20T20:31:36Z"}
---

# PERF.162 — Opt-in GPU pass and hardware logging for sustained gameplay slowdowns
## Goal and scope

User on 2026-12-20 requested “Add GPU render-pass profiling and log GPU clocks, utilization, power and temperature. Test on Arch in the same scene where Alex was getting 20 FPS, so we can see where those 46 ms go.” Also “Will this slow us down?” and “We need to know what does not scale well.”

The 4070 log has only a whole viewport time and Goblin-town as the last built area. No exact room, camera, settings snapshot or saved state survives. Use a documented Goblin-town proxy if no more evidence appears. Preserve ADR 0251 and frame.held in FrameBudget. GPU profiling belongs to Godot's profiler. GameLog records its output and optional device readings separately from frame holds.

## Acceptance

- Give the launcher an explicit single-run diagnostic for engine GPU passes and companion hardware readings. Ordinary play launches without either. Log NVIDIA clocks, utilization, temperature and power with units and time. Unsupported devices must not prevent play.
- Compare on and off in the same scene on Arch. Measure render scale sensitivity and separate measured Arch results from Alex's unknown GPU passes.

## Validation

Launcher smoke for forwarding and reset. Telemetry parsing tests for partial or unavailable readings. Actual GPU comparison under isolated Cage.

## Decisions and evidence

Use existing engine timestamps and a nonblocking monitoring process. Preserve the renderer, frame cap and display settings.

## Handoff / resume

Arch performance track, implementation pending.

## Scene evidence 2026-12-20

The user answered “No, i dont” when asked about room or screenshot. Use Goblin-town Great Hall 9243 as a proxy with fixed camera. The last logged area was Goblin-town, and no exact view was saved.
