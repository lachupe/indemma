---
id: "FIX.1416"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "A Mobile start's log has no mip, framebuffer or pipeline error"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "a SubViewport-size rule test"
deep_check: "one laptop Mobile start log"
landed: "81d1786c0336 2026-12-22"
landed_work: "81d1786c0336"
requests: []
dropped_requests: ["FIX.1415"]
implementers: ["6046e22c-8cfd-419c-b4c0-1a2dccc455f2", "Shaders track"]
review: {"reviewer": "Stabilize evidence review, Sonnet worker list 02", "model": "Claude Sonnet", "day": "2026-12-23", "sha": "53801977dd", "verdict": "land", "check": ["subviewport_jobs_smoke"], "source": "storage/topics/stabilize-1223/verdicts-02.md; the named test ran green on 53801977dd on 2026-12-23", "landed": "81d1786c0336 2026-12-22", "topic": {}, "recorded_by": "unregistered"}
closed: "2026-12-23"
---

# FIX.1416 — Mobile: from frame 11 on, every frame asks mip 6 of a 6-mip buffer, and a framebuffer, a pipeline and a draw fail
## Goal and scope

Request: found 2026-12-22 by the Shaders track's reader of FIX.1415 in the laptop's Mobile cold start log
(<storage>/topics/aa706/laptop-mobile/run/godot.log, lines 40-70; meta.txt counts shader_errors 11117). Findings:
<storage>/topics/shaders-1221/fix1415-reading.md, F3. The user's standing goal for the track: "old hardware" and "wasted work".
Outcome: no render error in a Mobile start's log; no framebuffer, pipeline or draw created and failed every frame.
Evidence: from frame 11 on, every frame: get_texture_slice_view "Index p_mipmap = 6/7 is out of bounds (mipmaps = 6)" at
render_scene_buffers_rd.cpp:441, then framebuffer_create_multipass "All attachments unused", a null framebuffer,
"Mismatch fragment shader output mask (1) and framebuffer color output mask (0)", pipeline null, draw list inactive. It
starts long before LandBake (frame 11 against 11134). Guess: a mip-chain effect (glow or a blur) on a small viewport (6 mips:
32-63 pixels on its long side) that shares an environment with glow; candidates: the warm-up's own view, a figure or portrait
stage, the minimap.
Depends on: none.
Constraints: ADR 0478 (the warm-up's view); no look change without the user's look.

Fact and owner: find the viewport's owner with `tools/facts.py who`; glow is GraphicsSettings' (FeatureGroups).

## Acceptance

- A Mobile cold start's log on the laptop has none of these errors; the same start on Forward+ none either.
- The viewport that asked for it is named in the ticket, with why it had too few mips.

## Validation

Fast: a test that no SubViewport sharing an environment with glow is smaller than the glow's mip chain needs (rule, not today's
sizes). Deep: one Mobile start's log on the laptop, with the next laptop batch of the Shaders track.

## Decisions and evidence

- 2026-12-22, Shaders track: filed from the reader's F3; cause not read yet.

## Cause (Shaders track fixer, 2026-12-22)

The viewport is ShaderWarmup's WarmView (src/runtime/render/shader_warmup.gd _make_view), 128x128, UPDATE_ALWAYS, drawing the main World3D whose environment has Enhanced glow (levels 1..5, GraphicsSettings.apply_atmosphere). 128 px gives the blur chain 7 mips (BLUR_0) and 6 (BLUR_1); Godot 4.7.2's Mobile raster glow (servers/rendering/renderer_rd/renderer_scene_render_rd.cpp:598 clamps max_glow_index to BLUR_1 mips - 1, but the downsample at :641-644 writes BLUR_1 mip i+1 and the upsample at :661-663 reads BLUR_0 mip i+3) asks mip 6 of 6 and 7 of 7 every frame the view lives (frame 11 to the pass end at frame 11125, capped). An engine off-by-one on the raster path only; no setting avoids it, and glow off in the warm view would compile the subpass post pipelines the main view never uses. Needs internal long side >= 2^(highest glow level + 3) = 256. FeatureWarm's 64x64 view has the same fault. Fix: GraphicsSettings.glow_least_side/glow_fit size both views; guard in tests/subviewport_jobs_smoke.gd. Notes: <storage>/topics/shaders-1221/1416-notes.md.

## Request link 2026-12-22

found by a session in a log; FIX.1415 names only what the reader was working on (requests none. dropped FIX.1415, which held camera unclear: the text of FIX.1415 names FIX.1242; say whose request it is with task_index.py set FIX.1415 --request=ID, or --drop-request=ID --note=WHY where it is only quoted)

## Independent review 2026-12-23 · 53801977dd · Stabilize evidence review, Sonnet worker list 02

- reviewer: Stabilize evidence review, Sonnet worker list 02
- model: Claude Sonnet
- day: 2026-12-23
- sha: 53801977dd
- verdict: land
- check: subviewport_jobs_smoke
- source: storage/topics/stabilize-1223/verdicts-02.md; the named test ran green on 53801977dd on 2026-12-23
- recorded_by: unregistered
