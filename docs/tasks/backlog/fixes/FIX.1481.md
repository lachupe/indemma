---
id: "FIX.1481"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "after a start no water-showing land tile keeps a picture drawn before its levels were published (count at the end of the start); two captures of one list with far water in the first view agree (tools/capture_diff.py --threshold=0)"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "a headless check that publishing levels queues the reached tiles again"
deep_check: "two captures of one list on one commit with far water in the first view"
implementers: ["945cc9a8-eb81-5f35-9327-70f9596533ec"]
review: {"reviewer": "review-five-1225 sonnet reviewer", "model": "claude-sonnet-5-6", "day": "2026-12-25", "sha": "3f10f6b195", "verdict": "land", "check": ["land_bake_plan_smoke"], "remaining": "instance return, idle() and wanted levels, captures", "source": "storage/verify-queue/review-five-1225.md", "topic": {}, "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
user_word: {"quote": "Close it then, remove from the board.", "day": "2026-12-27", "source": "coordinator session, about FIX.1481 waiting 44h", "recorded_by": "170d0d0e-2678-44f3-bfb9-90375a0f4328"}
closed: "2026-12-27"
---

# FIX.1481 — A land tile drawn before the water levels are published keeps its old water: publishing the levels queues no redraw of the tiles it reaches
## Goal and scope

Request: none from the user; found by reading while FIX.1475 was reworked (<storage>/topics/shaders-1221/1475-notes.md, open risk 6; first named by FIX.1475's review r2, <storage>/topics/shaders-1221/1475-review-r2.md). Unverified in a run.

What happens (by reading, main 4d94045b67): LandBake.set_up_tile (src/runtime/world/land_bake.gd, the `_names` loop) copies the live ring material's parameters into the producer when a tile is drawn, and the producer reads the water levels (`water_level_rect`, `water_level_near`) that WaterReaches.publish_levels (src/runtime/world/water_reaches.gd) sets as the threaded levels arrive. publish_levels queues no tile again; tiles are queued only by land_changed / land_changed_in and by follow() on a camera move. Each tile is drawn once (SubViewport.UPDATE_ONCE). So a tile drawn before its levels (or a copied parameter) arrive keeps the old picture until a camera move or a land change redraws it.

Why it matters: in play the far land's water near the start may stay wrong until the camera moves; in captures, LandBake.idle() (the settled wait's `tiles_idle`) only waits for an empty queue, so two runs can differ in the first views' far water (the same-picture proofs of PERF.179 and PERF.185 show far land).

Outcome: a change of anything the producer reads from the live material or the water levels queues again the tiles it reaches, through the same path as land_changed_in; or the producer reads nothing that arrives after a tile can be drawn. The implementer measures first whether a tile is ever drawn before the first publish at a start.

Constraints: no change of look beyond the corrected water; no new main-thread pause; land_bind.gd, land_table.gd and the shaders are in the far_levels step's reach (a change re-keys the bake).

Fact and owner: the runtime land tiles' inputs (src/runtime/world/land_bake.gd); the near water levels (src/runtime/world/water_reaches.gd publish_levels).

## Acceptance

- After a start, every land tile that shows water was drawn with the levels published for it: none keeps a picture drawn before them (a log or a count read at the end of the start).
- Two captures of one list on one commit with far water in the first view agree (tools/capture_diff.py --threshold=0).

## Validation

Fast: a headless check that publishing levels for a window queues again the tiles that window reaches. Deep: two captures of one list on one commit with far water in the first view: every view max 0 or a scattered 1 step.

## Decisions and evidence

- 2026-12-22: filed by the Shaders track lead, apart from FIX.1475 (the Shader session: the capture chain keeps to what the comparisons need; anything further becomes a ticket).

## Handoff / resume

Updated: 2026-12-22
Commit: none
Implemented: none
Validation: none
Next action: measure whether a tile is drawn before the first publish at a start, then fix or close.
Blockers / unverified: everything above is read, not run.

## Note 2026-12-23

2026-12-23 (Shaders track, reading; storage/topics/shaders-1221/1481-findings.md). The first publication at a start is harmless: follow_near calls land_changed() in the same frame. The fault is one step later: WaterReaches.follow publishes flat levels first and the sloping sheets when the last chunk is built, up to 49 frames later, and the second publication queues no tile. Tiles drawn between keep a flat river: after a far goto near a sloping river, at a start by timing, not while walking. By reading, not seen in a run. The same fault: water_detail and ground_fine_on after a settings change, world_on on the way back from an instance. Decision of the track lead: the redraw goes through land_changed_in for the chunks whose sheet differs from the flat level (existing path, no pause); not the one-frame read of up to 14,135 points, which risks a main-thread pause. The settings and the instance case use the same path. Order: after FIX.1475 is on main (same file, land_bake.gd). Proof: the headless test in the findings, part 5, and one goto beside a sloping river with the held tiles older than the last publication counted: 0.

## Same fault, second input 2026-12-24

By reading, not run: the water setting is a second input that queues no redraw. GraphicsSettings (src/runtime/render/graphics_settings.gd) sets the global water_detail; the painter reads it (world_terrain_body.gdshaderinc:395, the foam at the sea shore), and no land_changed() follows. Tiles painted before the switch keep the old shore. PERF.216 replaces this painter: settle both inputs there.

## Independent review 2026-12-25 · 3f10f6b195 · review-five-1225 sonnet reviewer

- reviewer: review-five-1225 sonnet reviewer
- model: claude-sonnet-5-6
- day: 2026-12-25
- sha: 3f10f6b195
- verdict: land
- check: land_bake_plan_smoke
- remaining: instance return, idle() and wanted levels, captures
- source: storage/verify-queue/review-five-1225.md
- recorded_by: 945cc9a8-eb81-5f35-9327-70f9596533ec

## Closed by the user, 2026-12-27

> Close it then, remove from the board.

Source: coordinator session, about FIX.1481 waiting 44h. Recorded by 170d0d0e-2678-44f3-bfb9-90375a0f4328.

## Closed 2026-12-27

Superseded by PERF.216: main no longer paints land tiles at runtime (0148e9e49d removed src/runtime/world/land_bake.gd), so branch fix/1481-1225 patches deleted code and is not landed.
