---
id: "FIX.1263"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
landed: "99c79cffb0d5 2026-12-18"
implementers: ["FIX.1263 session (75424509-7112-42bc-adab-656f80594eaf)"]
review: {"reviewer": "Orga reviewer subsession 2026-12-22 (Claude)", "model": "claude-opus-5-6", "day": "2026-12-22", "sha": "99c79cffb0", "verdict": "land", "check": ["land_bake_held_smoke"], "source": "<storage>/orga-audit-1221/review-30.md", "landed": "99c79cffb0d5 2026-12-18", "topic": {}, "recorded_by": "de1f7735-7aa1-43a8-b8e6-bbcdf0609d17"}
---

# FIX.1263 — A land tile shows garbage (black and colour noise) before its bake pass has drawn
## Goal and scope

Request: the user, 2026-12-18 on the laptop (PERF.153 run, Mobile, Intel ARL iGPU), with a screenshot: "But then there
is also this issue": outdoors on a grass trail, one square land tile beside the player is drawn black with bright colour
noise along two of its edges (uninitialised texture memory). Picture: <storage>/perf/pcores-1218/pictures/land-tile-garbage-1218.webp
Outcome: a land tile is never drawn from a bake texture that its passes have not filled; until they have, the tile shows
what it showed before (the coarser level or the sampled land), never undefined memory.
Depends on: PERF.18 (the same bake shader is the one kind drawn but not held on Forward+).
Constraints: ADR 0419 (every drawn kind compiles before entry); no stand-in look, no clamp: the fill state is the fact.

Fact and owner: the land's baked tiles: src/runtime/world/land_bake.gd:LandBake (levels, held slots, draw_pass, read_measures).

## Acceptance

- No frame shows a land tile whose bake passes have not all drawn; a pass that drew nothing (its pipeline not ready,
  the viewport not rendered) leaves the slot not held and the tile queued again.
- Seen on the laptop: the same walk shows no garbage square.

## Validation

A smoke on LandBake's slot state: a pass that reports no render leaves the slot unheld. Live: the laptop walk.

## Decisions and evidence

Lead (not proven): `Shader warm-up: drawn but not held: res://src/shared/world/shaders/world_terrain_bake.gdshader#23#3#0`
appears in the same run (<storage>/perf/pcores-1218/run5-stdout.log); if the bake pass's pipeline compiles late, the pass
may draw nothing while the slot is marked held, and the land samples the untouched texture. Check LandBake's
held/drawn bookkeeping (_held, _drawn_at, read_measures) against a pass that did not render.

## Handoff / resume

Updated: 2026-12-18 (Europe; fix1263 session, laptop)
Branch: fix/land-tile-unfilled-1218 @ 99c79cffb0 (PLEASE LAND sent)
Implemented: LandBake keeps a render state per pass (asked / drew / blank). At frame_post_draw the pass viewport's
visible draw calls, as the renderer reports them, answer each asked pass. No pass is planned and no tile copied while a
pass waits for a drawn frame; a tile is copied and held only when all five passes drew; one blank pass drops the flight
and queues its chunks again (bare if unheld, stale if they still hold an older bake). blank_tiles joins the all-baked line.
Cause: LandBake copied the pass viewports on the next process frame without knowing a frame had been drawn. Process
frames run without drawing while the window is dimmed (no keyboard, pointer outside: UnseenWindow draws at the dim rate),
unseen or minimised; the copy then took render targets never drawn (a freshly resized one is uninitialised memory).
The warm-up lead is not the cause: Godot 4.7.2 waits for the ubershader pipeline on that draw (render_forward_mobile.cpp).
Validation: land_bake_held_smoke (fast tier, 14 checks); quick_gate --landing --add-test=land_bake_held_smoke PASSED (5 of 5) and handover_check ok on the test machine.
Next action: land; then the laptop walk with the window in the background while the land bakes (acceptance 2).

## Independent review 2026-12-22 · 99c79cffb0 · Orga reviewer subsession 2026-12-22 (Claude)

- reviewer: Orga reviewer subsession 2026-12-22 (Claude)
- model: claude-opus-5-6
- day: 2026-12-22
- sha: 99c79cffb0
- verdict: land
- check: land_bake_held_smoke
- source: <storage>/orga-audit-1221/review-30.md
- recorded_by: de1f7735-7aa1-43a8-b8e6-bbcdf0609d17
