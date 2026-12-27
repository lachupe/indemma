---
id: "PERF.278"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Report memory, resource ownership and frame costs on matched tests"}
topic_plan: "docs/plan/performance-track.md"
fast_check: "Exercise setting selection and resource lifetime in a small fixture"
deep_check: "Measure Mobile startup, travel, live changes and frame time with visible Medium characters and no new model reads"
---

# PERF.278 — Stream texture detail within a graphics memory budget and differentiate all four presets
## Goal and scope

User, 2026-12-27

Let's go ahead with dynamic texture streaming and dropping shadow meshes on Mobile when shadows are off. Please align with the other session. Aim for below 3 GB while keeping visible characters at Medium and avoiding loading stalls.

But does this instantly cover the issue, that our minimum and max and mid settings do not defirentiate between the textures loaded? This needs to be covered

## Acceptance

- Choose distinct nearby texture tiers for all four presets and start eligible models with small resident mips.
- Give visible characters priority at Medium.
- Restore detail from preloaded pictures without model reads or GPU readbacks during travel.
- Keep manual settings and the uncompressed override available.
- Stream within the frame allowance and reserve room for upload overlap.
- Keep preloading under ADR 0469.
- Fact model.texture_stream in texture_stream.gd.
- Check tests/texture_stream_smoke.gd, tests/graphics_settings_smoke.gd, tests/launcher_graphics_smoke.gd and tests/full_textures_smoke.gd for setting changes, mip limits, priority, pressure and re-entry.

## Validation

Compare Mobile graphics counters on the same route at startup and after travel, with visible character quality, memory pressure and frame timing. Report the gap to 3072 MiB. Verify on a 4 GB device before claiming minimum hardware support.

## Decisions and evidence

ADR 0573. PERF.274 measured the reference run. Texture inventory remains with PERF.271. No change to baked data. Only the implementation branch changes runtime behaviour.

## Handoff / resume

Branch perf/vram-mobile-1227. Evidence in storage/topics/gpu-buffers-1227. Test results pending.
