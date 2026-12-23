---
id: "FIX.1555"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Laptops mume3d main sync"
verification: {"scenario": "At render scales 0.5 to 1 both warm-up views hold the mips their glow reads, and a Mobile start at 0.7 logs no mip error"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "subviewport_jobs_smoke at each render scale"
deep_check: "one laptop Mobile start log at 0.7"
implementers: ["1f10acee-1e61-4d44-8c73-c32b8deb5c17", "Laptops mume3d main sync"]
review: {"reviewer": "Fresh Sonnet reviewer for FIX.1555", "model": "Claude Sonnet", "day": "2026-12-23", "sha": "30970a10325e", "verdict": "land", "check": ["subviewport_jobs_smoke"], "remaining": "a laptop Mobile start log at render scale 0.7", "source": "reviewer's report to the session Laptops mume3d main sync, 2026-12-23", "topic": {}, "recorded_by": "1f10acee-1e61-4d44-8c73-c32b8deb5c17"}
stage: "baking"
branch: "fix/warm-glow-scale-1223"
worktree: "mume3d-glowscale"
stage_note: "package nb031b"
assignment: {"session": "1f10acee-1e61-4d44-8c73-c32b8deb5c17", "name": "Laptops mume3d main sync", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mume3d-glowscale", "branch": "fix/warm-glow-scale-1223", "started": "2026-12-23T11:20:26Z"}
---

# FIX.1555 — Mobile with a render scale under 1: the warm-up's views are still too small for the glow, every warm-up frame fails
## Goal and scope

Request: the user, 2026-12-23, starting the game on the laptop at main 53801977dd: "Buuunch of error trying to run the game", with
the start's log (Index p_mipmap = 6 / 7 out of bounds, All attachments unused, null framebuffer and pipeline), then "Fix it".
Outcome: no render error from the warm-up's views at any render scale the game offers.
Evidence: renderer.cfg holds scaling_3d/scale=0.7, renderer mobile, atmosphere enhanced. A new SubViewport starts at the project's
render scale (a headless probe with scaling_3d/scale=0.7 prints 0.7). FIX.1416 sized the views to 256 px for the glow, but at 0.7
they draw 179 px: 7 mips where the glow reads 8. The run of 2026-12-20 (PERF.159) fits too: 128 px drew 89, one mip fewer.
Cause: GraphicsSettings.glow_fit did not know the scale its view draws at; subviewport_jobs_smoke ran only at 1.0.
Depends on: none.
Constraints: ADR 0478; GraphicsSettings owns glow; the views keep the game's scale, so they compile what the main view draws with.
Out of scope: the main window at tiny sizes and the two dev probes (FIX.1432).

## Acceptance

- At each of RendererChoice.SCALE_CHOICES both warm-up views (WarmView, FeatureWarmView) draw at least the pixels their glow reads.
- A Mobile start on the laptop at render scale 0.7 with Enhanced glow logs no "is out of bounds (named_texture.format.mipmaps".

## Validation

Fast: tests/subviewport_jobs_smoke.gd at every render scale; it fails before the fix. Deep: one laptop Mobile start log at 0.7.

## Independent review 2026-12-23 · 30970a10325e · Fresh Sonnet reviewer for FIX.1555

- reviewer: Fresh Sonnet reviewer for FIX.1555
- model: Claude Sonnet
- day: 2026-12-23
- sha: 30970a10325e
- verdict: land
- check: subviewport_jobs_smoke
- remaining: a laptop Mobile start log at render scale 0.7
- source: reviewer's report to the session Laptops mume3d main sync, 2026-12-23
- recorded_by: 1f10acee-1e61-4d44-8c73-c32b8deb5c17
