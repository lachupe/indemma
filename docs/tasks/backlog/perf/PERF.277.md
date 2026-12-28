---
id: "PERF.277"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "Improvement"
verification: {"scenario": "Mobile without shadows holds no shadow meshes and draws them again without file reads"}
topic_plan: "docs/plan/performance-track.md"
fast_check: "kit_load_smoke"
deep_check: "Mobile graphics counters on the same route"
review: {"reviewer": "review agent second look of the texture landing", "day": "2026-12-28", "sha": "f58c89ab815b", "verdict": "land", "check": ["kit_load_smoke", "gpu_readback_smoke"], "measured": "with PERF.278 on Minimum: buffers 1450 -> 1350 MiB peak in the scrub", "source": "<storage>/topics/room-data-1227/review-278-land.md; reviewer agent started by session Improvement", "topic": {}, "recorded_by": "f4f9633d-52e8-5090-b45b-3bb6686d665e"}
implementers: ["Codex performance session, Improvement", "Improvement", "f4f9633d-52e8-5090-b45b-3bb6686d665e"]
stage: "baking"
branch: "perf/278-texture-land@f58c89ab81"
worktree: "mume3d-perf278"
stage_note: "package nb6b-1228"
assignment: {"session": "f4f9633d-52e8-5090-b45b-3bb6686d665e", "name": "Improvement", "machine": "archalpha", "worktree": "mume3d-perf278", "branch": "perf/278-texture-land@f58c89ab81", "started": "2026-12-28T11:05:21Z"}
---

# PERF.277 — Release dedicated shadow meshes on Mobile when shadows are off
## Goal and scope

User, 2026-12-27

Let's go ahead with dynamic texture streaming and dropping shadow meshes on Mobile when shadows are off. Please align with the other session. Aim for below 3 GB while keeping visible characters at Medium and avoiding loading stalls.

But does this instantly cover the issue, that our minimum and max and mid settings do not defirentiate between the textures loaded? This needs to be covered

## Acceptance

- Mobile with shadows off must release dedicated shadow geometry on incoming and cached scenes and copies.
- Toggling back on must keep drawing using ordinary geometry without model file reads.
- Forward+ depth geometry is unchanged.
- Geometry sharing deferred.
- Fact model.shadow_mesh in ShadowMeshes.configure.
- Check tests/kit_load_smoke.gd with cached and copied references, live toggle and the other renderers.

## Validation

Compare Mobile graphics counters on the same route at startup and after travel, with visible character quality, memory pressure and frame timing. Report the gap to 3072 MiB. Verify on a 4 GB device before claiming minimum hardware support.

## Decisions and evidence

ADR 0573. PERF.274 measured the reference run. Texture inventory remains with PERF.271. No change to baked data. Only the implementation branch changes runtime behaviour.

## Handoff / resume

Branch perf/vram-mobile-1227. Evidence in storage/topics/gpu-buffers-1227. Test results pending.

## Independent review 2026-12-28 · f58c89ab815b · review agent second look of the texture landing

- reviewer: review agent second look of the texture landing
- day: 2026-12-28
- sha: f58c89ab815b
- verdict: land
- check: kit_load_smoke, gpu_readback_smoke
- measured: with PERF.278 on Minimum: buffers 1450 -> 1350 MiB peak in the scrub
- source: <storage>/topics/room-data-1227/review-278-land.md; reviewer agent started by session Improvement
- recorded_by: f4f9633d-52e8-5090-b45b-3bb6686d665e
