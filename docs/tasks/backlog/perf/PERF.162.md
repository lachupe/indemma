---
id: "PERF.162"
kind: "perf"
status: "done"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Verify the opt-in flag and GPU data with scaling and cost measurements"}
topic_plan: "self"
fast_check: "launcher_run_smoke"
deep_check: "GPU readings and fixed-scene Arch runs"
implementers: ["01a290c2-06ff-7c60-91dc-9acfb5a0ec71", "Performance track"]
landed: "ca02b5592e82 2026-12-21"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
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

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
