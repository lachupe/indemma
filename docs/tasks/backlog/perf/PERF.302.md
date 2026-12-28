---
id: "PERF.302"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "GPU budgets"
fast_check: "texture_stream_smoke"
deep_check: "Mobile Minimum and Laptop route with a shared RAM budget and visible character"
verification: {"measurement": "Minimum and Laptop route has no model reads after Play and visible Medium character"}
topic_plan: "self"
implementers: ["01a2b85e-2842-7393-99ff-124011f30669", "GPU budgets"]
stage: "in-progress"
branch: "perf/shared-start-1228"
worktree: "mume3d-shared-start-1228"
assignment: {"session": "01a2b85e-2842-7393-99ff-124011f30669", "name": "GPU budgets", "machine": "archalpha", "worktree": "mume3d-shared-start-1228", "branch": "perf/shared-start-1228", "started": "2026-12-28T11:24:39Z"}
---

# PERF.302 — Reduce startup reads and preparation on shared-memory machines while preserving nearby models
## Goal and scope

Request from the user on 28 December 2026

> Let's go ahead with all four. Please align with the other session. Let's aim for comfortable performance on 16 GB RAM with integrated graphics, keeping visible characters at Medium and avoiding loading stalls.

Build on PERF.292 and PERF.278. Keep ADRs 0469, 0573 and 0575. Owners are model.texture_stream in TextureStream and performance.switches in PerformanceSwitches.

## Acceptance

- Read only the required scenery mip levels where supported and preserve character and painting detail.
- Avoid preparation for disabled effects while preserving live controls and explicit choices.
- Scale room preparation on shared RAM and keep nearby rooms and models ready.

## Validation

Use texture_stream_smoke and a rendered Minimum and Laptop route. Check the visible player, model reads after Play and movement times.

## Decisions and evidence

The user asked whether graphics changes still work. Keep live controls and existing restart indications.

## Handoff / resume

Implementation in progress.
