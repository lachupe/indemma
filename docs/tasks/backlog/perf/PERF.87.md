---
id: "PERF.87"
kind: "perf"
status: "done"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
landed: "d3ef1a207386 2026-12-10"
closed: "2026-12-10"
---

# PERF.87 — Detail curve per preset: fewer trees and extras on zoom-out, simple trees earlier on the laptop presets
## Goal and scope

The user, 2026-12-10, about the weak laptop (integrated GPU): "Can we also tweak the image generation settings for different
profiles? Possibly have something like distance-details curve. ... still too many details land in the view for the weak
laptop. we draw too much detail. So we should probably try not to add that many trees, when we zoom out. Add more
simplistic trees earlier. Do not draw some extras and draw extras in smaller numbers."

One detail curve per Graphics preset (the small-prop detail word: Minimum and Laptop near, Balanced normal, Full far):

- Size-driven pieces (props, prop pieces, kit trees off the dial; DrawReach.decor/small) are drawn while at least
  DrawReach.PIXELS tall on screen plus DrawReach.HOLD of the camera's distance to the body: HOLD 0 on Minimum and Laptop
  (pure screen size: zooming out drops small things), 0.5 Balanced, 1 Full (today's look). An orthographic camera shows a
  piece by its one size on screen. Body-distance ranges (far ring, cover chunks, the tree shadow twin) are unchanged.
- The simple far tree (FarTree) takes over under DrawReach.TREE_PIXELS tall: 40 px near (was 25), 12.5 normal and far.
- The distance dial adds no extra trees, undergrowth or stones as the view zooms out on near (count_far 1, filler_extra 0),
  fewer on normal (tree 4, undergrowth 3, stone 2, filler_extra 8000); near's ground cover budgets lowered
  (clump 8000, model 150, grass 5000).

Fact and owner: draw.reach (src/runtime/render/draw_reach.gd); new: tree.simple_copy (draw_reach.gd:far_tree_error);
new: dial.budget (distance_dial.gd:budget, data/render/distance_dial.json).

## Acceptance

- On the laptop preset zooming out thins small props and adds no trees; trees turn simple sooner; Full looks as before.
- tests/detail_curve_smoke.gd green.

## Validation

tests/detail_curve_smoke.gd, graphics_settings_smoke, block_batch_smoke; perf_tour gpu laptop before and after
(<storage>/perf/detail-curve-1210/NOTES.md); quick_gate.

## Decisions and evidence

Design and measurements: <storage>/perf/detail-curve-1210/NOTES.md. Own trees are not thinned by a share (that would
need a stable shuffled instance order beside DialFollow's counts); the dial's extra ranks were what zooming out added.

## Accepted

The user, 2026-12-10, after a laptop play test of main 8b9d7b63ce (verbatim): "one thing we managed for sure - the fps and snappiness feeling is way, way better." and "Well, i guess you can mark quite some tickets as finishjed". Closed on that word; the slow arrival detail at start is PERF.95, walking outrunning the building is PERF.36.

## Handoff / resume

Updated: 2026-12-10
Commit: branch perf/detail-curve
Implemented: see Goal and scope
Validation: detail_curve_smoke ok (97 checks), graphics_settings_smoke ok, block_batch_smoke passed; quick_gate PASSED.
perf_tour gpu laptop (default zoom only): draws 228 / prims 68305 both, stay 30.8 -> 31.7 fps, walk 16.4 -> 17.2 fps (noise).
frame_cost_probe props near, zoom 150: Old East Road prims 1.75M -> 1.53M, draws 3226 -> 2891; Mirkwood prims 2.77M -> 2.46M,
draws 2045 -> 1839; zoom 40: -1 to -4 %. Numbers: <storage>/perf/detail-curve-1210/NOTES.md
Next action: land with a look on the laptop at a zoomed-out wood and Bree
Blockers / unverified: none
