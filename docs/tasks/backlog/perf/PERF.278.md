---
id: "PERF.278"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "f4f9633d-52e8-5090-b45b-3bb6686d665e"
verification: {"measurement": "Peak graphics memory and frame times per preset on the same route, against main"}
topic_plan: "docs/plan/performance-track.md"
fast_check: "texture_stream_smoke, graphics_settings_smoke, launcher_graphics_smoke, full_textures_smoke"
deep_check: "paired rendered run, main against the branch"
review: {"reviewer": "review agent second look of the texture landing", "day": "2026-12-28", "sha": "f58c89ab815b", "verdict": "land", "check": ["texture_stream_smoke", "graphics_settings_smoke", "launcher_graphics_smoke"], "measured": "peak video memory on Minimum 4320 -> 2054 MiB; final version laptop 2133, balanced 2672, full 2820 MiB, limit 2944; long frames under memory shortage are FIX.2168", "source": "<storage>/topics/room-data-1227/review-278-land.md; reviewer agent started by session Improvement; runs in review-278-sha-note.txt", "topic": {}, "recorded_by": "f4f9633d-52e8-5090-b45b-3bb6686d665e"}
implementers: ["Codex performance session, Improvement", "Improvement", "f4f9633d-52e8-5090-b45b-3bb6686d665e"]
stage: "baking"
branch: "perf/278-texture-land@f58c89ab81"
worktree: "mume3d-perf287"
stage_note: "package nb6b-1228"
assignment: {"session": "f4f9633d-52e8-5090-b45b-3bb6686d665e", "name": "f4f9633d-52e8-5090-b45b-3bb6686d665e", "machine": "archalpha", "worktree": "mume3d-perf287", "branch": "perf/278-texture-land@f58c89ab81", "started": "2026-12-28T11:05:21Z"}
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

## Independent review 2026-12-28 · f58c89ab815b · review agent second look of the texture landing

- reviewer: review agent second look of the texture landing
- day: 2026-12-28
- sha: f58c89ab815b
- verdict: land
- check: texture_stream_smoke, graphics_settings_smoke, launcher_graphics_smoke
- measured: peak video memory on Minimum 4320 -> 2054 MiB; final version laptop 2133, balanced 2672, full 2820 MiB, limit 2944
- remaining: single long frames on Full when the machine is short of memory: follow-up ticket
- source: <storage>/topics/room-data-1227/review-278-land.md; reviewer agent started by session Improvement; runs in review-278-sha-note.txt
- recorded_by: f4f9633d-52e8-5090-b45b-3bb6686d665e

## Independent review 2026-12-28 · f58c89ab815b · review agent second look of the texture landing

- reviewer: review agent second look of the texture landing
- day: 2026-12-28
- sha: f58c89ab815b
- verdict: land
- check: texture_stream_smoke, graphics_settings_smoke, launcher_graphics_smoke
- measured: peak video memory on Minimum 4320 -> 2054 MiB; final version laptop 2133, balanced 2672, full 2820 MiB, limit 2944; long frames under memory shortage are FIX.2168
- source: <storage>/topics/room-data-1227/review-278-land.md; reviewer agent started by session Improvement; runs in review-278-sha-note.txt
- recorded_by: f4f9633d-52e8-5090-b45b-3bb6686d665e
