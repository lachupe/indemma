---
id: "FEAT.198"
kind: "feature"
status: "done"
priority: "P2"
area: "runtime"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.198 — Outer land rings drawn from a pre-baked colour, the live land shader only near the camera

Area: runtime: src/runtime/world/world_terrain.gd, land_bake.gd, shaders/world_terrain.gdshader
Depends on: FIX.368
Owner: unassigned

## Goal and scope

Only ring 0 of the land (384 units, about 24 cells) draws from LandBake's pre-drawn textures; rings 1-7, out to the whole
box, run the full live land shader (paint, wood, marsh, shore, rock, snow, room grounds; almost no distance skips). On the
ThinkPad's Intel GPU that shader was 130 of 147 ms of a frame (2026-10-23, land_bake.gd's head). The zoom study on arch
(RTX 3060 Ti, xvfb, 104303, ms/frame with land / land hidden): orbit 40: 44.2 / 39.0; 150: 44.8 / 37.1; 500: 49.0 / 34.6;
1500: 43.6 / 35.4: the land's share nearly triples as the view widens. The user, 2026-11-04: zooming out is extremely
slow on the laptop.

Draw the outer rings from a pre-baked colour (the bake's ground.bin is one, 2 texels a cell; or LandBake's coarsest
level grown to the box) with the light, the cut-outs and the reported cover live; the live paint only near the camera.

## Acceptance

- The outer rings run a short shader (about ten reads, like LAND_SAMPLED); the look from far changes only within the
  pre-baked picture's detail.
- Measured on the ThinkPad (a short on-screen measurement with the user's OK) at three zoom levels before and after.

## Validation

world_capture --baseline zoom series on arch before/after; the ThinkPad measurement; the land's tests and quick_gate.

## Decisions and evidence

Study 2026-11-04 (ThinkPad): storage/edge-continuity/STUDY.md beside the checkout on arch, with the off-screen captures cap/all, cap/nodistant (River Lhun 104303), zoom/ (four zoom levels with --baseline), river_gaps.json and river_ends.json. Linked: MAPEDIT.212 (the Lhun's edge).

## Handoff / resume

Updated: 2026-12-06
Commit: none here
Implemented: folded into PERF.38 (Fable's design review, 2026-12-06): rings 1-7 draw through LAND_SAMPLED from far bake
levels; close this as done by PERF.38 when PERF.38 lands. Do not build it separately.
Validation: see PERF.38
Next action: none (PERF.38)
Blockers / unverified: PERF.38's

## Closed by the user, 2026-12-25

> Close

Source: in chat to Orga Small, 2026-12-25. Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
