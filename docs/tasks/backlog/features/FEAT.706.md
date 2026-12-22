---
id: "FEAT.706"
kind: "feature"
status: "open"
priority: "P2"
area: "presentation/graphics"
renamed_from: []
owner: "Graphics"
verification: {"visual": "Edges are smooth at rest and in motion, night sky without bands, HUD and text as sharp as before", "scenario": "The row applies, survives a restart, follows the presets and shows what is really drawn"}
topic_plan: "docs/plan/visuals-track.md"
fast_check: "graphics_settings_smoke"
deep_check: "Pictures and GPU time per choice on Forward+ and Mobile, at 100 and 75 percent, still and in motion, on desktop and laptop"
implementers: ["3b786bc1-5468-50ca-bf93-782cf7ba770d", "Graphics", "Graphics review"]
stage: "handed-over"
branch: "feat/anti-aliasing-706@e48b0ee9c6"
worktree: "mume3d-aa706"
stage_note: "Reviewed LAND, three smokes green, goes with the 13:00 package. Stays open after landing for the night-sky picture and a quiet GPU measurement"
assignment: {"session": "3b786bc1-5468-50ca-bf93-782cf7ba770d", "name": "Graphics", "machine": "archalpha", "worktree": "mume3d-aa706", "branch": "feat/anti-aliasing-706@e48b0ee9c6", "started": "2026-12-22T06:55:45Z"}
---

# FEAT.706 — Smooth edges: an anti-aliasing row in Graphics and debanding, the default per renderer chosen by pictures
## Goal and scope

Request: the user, 2026-12-21, relayed by the session "Shader": "antialiasing fixes (send this to looks session, adding it now - graphics and rendering review)". Step 2 of the [Shaders track](../../../plan/shader-track.md), findings V1 and V2 of the [shader review](../../../plan/shader-review-1221.md). A slice of [FEAT.624, advanced graphics](FEAT.624.md).

Outcome: edges of roofs, timber, fences, grass and leaves are smooth and hold still while the camera moves, and night skies and fog show no bands. Graphics gets one row for it, set by the presets. The default for each renderer is chosen by the user from pictures and GPU times.

Today: the game sets no MSAA, TAA, FXAA, SMAA or debanding for the main view, and Graphics has no row. The Balanced preset draws at 75 % with FSR 1 (`GraphicsSettings.PRESETS`, `RenderScale.mode_for()`), which expects an anti-aliased picture and sharpens jagged edges.

Excluded: temporal anti-aliasing and FSR 2 (the adviser: no motion vectors, and the screen-door fades would smear). The dots of the opened tree crowns (`palette_canopy.gdshader`): anti-aliasing does not cure a pattern that leaves pixels out, so that is separate work. Water, window bars and floor shimmer are step 8 of the Shaders track.

Depends on: none.
Constraints: ADR 0031 (renderer by GPU, Compatibility is no target), 0258 (the shadow cascade row, the pattern to follow), 0292 (lowest machine), 0298 (presets), 0372 (Graphics shows what is active and its cost), 0420 (a row's choice is a feature: compiled before it shows), 0419 (every drawn kind compiles before entry).

Fact and owner: new: `render.anti_aliasing`, owner in GraphicsSettings with one writer to the root viewport.

## Acceptance

- Graphics has one anti-aliasing row. A choice applies, is kept over a restart, and the row shows what is really drawn. A choice the renderer cannot draw is shown as unavailable and the stored choice is kept.
- Each preset sets the row. The defaults are the user's choice from the pictures.
- Roof edges, timber, fences, grass and leaves are smoother than without it at 100 % and at Balanced's 75 %, at rest and in a slow sideways move. Text and the HUD stay as sharp as before.
- Night sky and fog gradients show no bands with debanding on.
- GPU time per choice is recorded on the desktop and the laptop.
- Unchanged: no shader compiles in play because of the row, and the figure previews stay without MSAA (PERF.52).
- Failure cases: a still picture that is smooth while edges crawl in motion; a preset that leaves a costly choice on unseen.

## Validation

Capture rooms: 117078, 117089, 117097

Run graphics_settings_smoke. Pictures and GPU times by choice (off, FXAA, SMAA, MSAA 2x, MSAA 2x with SMAA) in Bree by day and night, open land from the low camera, and a forest, at 100 % and 75 %, on Forward+ and Mobile, each choice between two base samples (`tools/frame_cost_probe.gd`). Check that the ShaderWarmup stamp, which records the root viewport's msaa, ssaa, taa and deband, makes the next start count as cold once and only once.

## Decisions and evidence

- PERF.132, measured: FXAA and debanding add no pipeline compiles; MSAA 2x or 4x adds 77 draw compiles, also when on from the start, and the engine never precompiles them; TAA adds 50 to 181.
- Proposal, not measured or decided (the adviser of the Shaders track): SMAA on Forward+, FXAA on Mobile, none on Minimum and OpenGL.
- Proposal, not measured (graphics review, 2026-12-21): also try MSAA 2x, since roofs, timber and grass blades are real geometry here, not cut-out cards.
- To check: that the engine runs SMAA and FXAA before the FSR 1 upscale.
- FEAT.505 listed an SMAA row as an idea, never built.

## Handoff / resume

Updated: 2026-12-21, Europe/Berlin
Commit: none
Implemented: nothing
Validation: none
Next action: build the row on a branch, then the pictures and GPU times
Blockers / unverified: the default waits for the user's look

## The user's decision, 2026-12-21

The user on the Forward+ pictures (question: is SMAA right as the Forward+ default?): '1 sounds good to me. Could it be a setting?' SMAA is the Forward+ default. It is a setting: Graphics > Anti-aliasing (Auto, Off, FXAA, SMAA). Mobile's default waits for the laptop's pictures. Forward+ measured at d8f41ebc0a (17 of 32 pictures, <storage>/topics/aa706/FINDINGS.md): compiles on switching FXAA 0, SMAA 0, MSAA 2x 148 and 42; edge crawl against off SMAA -2 to -9 %, FXAA -15 to -28 %; the GPU times of that run are invalid (base moved 3.7 to 6.2 ms). Open: GPU times on a quiet card, debanding on a night sky, Mobile, and Minimum installs from before the row, which read Auto.

## Mobile pictures 2026-12-22

Laptop, Mobile, integrated graphics, d8f41ebc0a: 24 of 32 pictures, night missing and not repeated. SMAA keeps thin timbers and leaf edges sharper than FXAA there too. FXAA and SMAA compiled nothing on switching, MSAA 2x compiled 11 to 92 pipelines. The GPU times are noise (the base moved from 70 to 45 ms between neighbours) and decide nothing. Mobile's Auto stays FXAA until a quiet measurement. Pictures: <storage>/topics/aa706/laptop-mobile, comparison <storage>/topics/aa706/mobile-compare.png.

## Review 2026-12-22

Independent review found that a failed start could store Minimum after the smoothing was laid; cured in RendererChoice.check_at_start. Stays open after landing for: a night sky with and without debanding, a quiet GPU measurement, and whether the first FXAA or SMAA on Mobile re-queues all surfaces when the game started on Off with the classic atmosphere at 100 % (no preset is in that state).

## Handover 2026-12-22

e48b0ee9c6 and the launcher export fix f46811118e are merged into prep/bake1300-1222 for the 13:00 bake. Stays open for the night sky with and without debanding, a quiet GPU measurement and the first-effect pause on Mobile.

## Landed 2026-12-22, stays open

Landed with bake1300 as 89cca6448a (branches e48b0ee9c6 and f46811118e are on main). Owed before it closes: the night sky with and without debanding, GPU time per choice on a quiet machine, and the pause of the first effect on Mobile. Pictures wait for the user's word (they said to skip more screenshots for now).
