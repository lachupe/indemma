---
id: "FIX.1432"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "On Mobile with Enhanced glow, at the smallest window and render scale 0.5, the game and both dev probes log no glow mip, unused-attachment or null-pipeline line"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "Rule test in tests/subviewport_jobs_smoke.gd against the engine's mip rule"
deep_check: "One Mobile start on the test machine at the smallest window and scale 0.5, plus both dev probes on Mobile"
track: "Bugfixing"
implementers: ["98eadd96-ad25-5797-8023-ee0843e66119", "Bugfixing", "Tickets Verification", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "handed-over"
branch: "fix/bugfixing-nobake-1230c@20e4c526b1bcc6c35fee3bb14618cc363378d6d1"
worktree: "mume3d-bf-1784"
stage_note: "Landing gate green; PLEASE LAND sent 2026-12-30"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1784", "branch": "fix/bugfixing-nobake-1230c@20e4c526b1bcc6c35fee3bb14618cc363378d6d1", "started": "2026-12-30T05:59:11Z"}
---

# FIX.1432 — Mobile with Enhanced glow: a game window whose 3D size is under 256 px on its long side reads past the glow buffer's last mip every frame
## Goal and scope

Request: found 2026-12-22 by the fresh review of FIX.1416 (<storage>/topics/shaders-1221/1416-review-r1.md, F6 and F4),
the user's standing goal for the Shaders track: "old hardware" and "wasted work". FIX.1416 sized the warm-up's own views;
the game's main window is not covered.
Outcome: on Mobile, no window size and render scale the game allows makes the glow read past its buffer's last mip.
Evidence (by reading, Godot 4.7.2): the glow buffer BLUR_0 is the 3D size with `Image::get_image_required_mipmaps` levels,
BLUR_1 half of it (render_scene_buffers_rd.cpp:525-535); the Mobile raster glow reads BLUR_0 level h + 2 and BLUR_1 level
h + 1 for the highest drawn level h (renderer_scene_render_rd.cpp:589-668). So the 3D size needs `2^(h + 3)` pixels on its
long side: 256 for Enhanced (h = 5). The 3D size is the window times the render scale (project.godot:58-59,
renderer_viewport.cpp:248); the scale goes down to 0.5 (renderer_choice.gd:170) and the window has no minimum size, so a
window under 512 px at 0.5 (under 256 at 1.0) with Enhanced glow fails every frame, as FIX.1416's log showed for the warm
view. The dev probes tools/pipeline_probe.gd:158 and tools/feature_probe.gd:84 make a 128 px view and fail the same way on
Mobile.
Options (none chosen): a minimum window size from the glow rule (GraphicsSettings.glow_least_side over the render scale's
floor); or the atmosphere draws no glow level its 3D size cannot hold (a look change only for windows nobody plays in).
The probes take GraphicsSettings.glow_fit.
Depends on: FIX.1416 (lands GraphicsSettings.glow_least_side and glow_fit).
Constraints: ADR 0478; GraphicsSettings is the one owner of glow; no look change at playable sizes without the user's look.

Fact and owner: glow is GraphicsSettings' (FeatureGroups); find the window size's owner with `tools/facts.py who`.

## Acceptance

- On Mobile with Enhanced glow, at the smallest window the game allows and render scale 0.5, the log holds no
  "is out of bounds (named_texture.format.mipmaps", "All attachments unused" or null-pipeline line.
- The two dev probes run on Mobile without those lines.

## Validation

Fast: a rule test that the smallest allowed 3D size holds the glow every atmosphere draws (by the engine rule, not by the
code's own function). Deep: one Mobile start on the test machine at the smallest window.

## Decisions and evidence

- 2026-12-22: filed by the Shaders track lead from FIX.1416's review; not on FIX.1416's branch (one ticket, one problem).

## Handoff / resume

Updated: 2026-12-22
Next action: choose between a minimum window and fewer glow levels at tiny sizes; read where the window size is set.
Blockers / unverified: the main-window failure is read from the code, not yet seen in a log.

## Fix on fix/1432-refix-1224, 2026-12-24

af9597be84, pushed, not landed. Chosen: draw no glow level the 3D size cannot hold (GraphicsSettings.fit_glow, called by MapLighting before each frame); levels return when the size grows; unchanged at 256 px and above. Not a minimum window: it misses a render scale under 0.5 from command line or file, and tiling window managers ignore it. Both dev probes size their views with glow_fit. Rule test: fitted_glow_pass in tests/subviewport_jobs_smoke.gd. Below 16 px of 3D size no level is left, untried. Unrun: everything (no Godot, tests, gate, shots, Mobile start); the test does not cover MapLighting's per-frame call. Before PLEASE LAND: gate, independent review, the Mobile start at the smallest window. The handoff line below about choosing an option is superseded.

## Independent review 2026-12-25 · af9597be845a · fresh reviewer 1225

- reviewer: fresh reviewer 1225
- model: opus
- day: 2026-12-25
- sha: af9597be845a
- verdict: land
- check: subviewport_jobs_smoke
- source: storage/verify-queue/reviews-1225.md
- recorded_by: 927ad807-151c-5fc8-8bcf-b5815dc2ebac

## Independent review 2026-12-30 · 087a21bd6e49 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-30
- sha: 087a21bd6e49
- verdict: land
- check: subviewport_jobs_smoke
- source: storage/topics/bugfixing-1224b/review-independent-176.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
