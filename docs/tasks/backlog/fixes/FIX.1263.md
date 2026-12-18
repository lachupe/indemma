---
id: "FIX.1263"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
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

Updated: 2026-12-18 (Europe; laptop performance session)
Commit: ticket only
Implemented: nothing yet
Validation: none
Next action: read LandBake's pass-to-held path; reproduce with a pass that skips its render.
Blockers / unverified: room id not known; the picture is from the PERF.153 build @ 4fd80bbcb1 (main 1d87574a6b).
