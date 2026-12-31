---
id: "PERF.40"
kind: "perf"
status: "done"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close all, then", "day": "2026-12-31", "source": "session Performance tickets, answer to the question whether these fourteen may be closed", "recorded_by": "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb"}
closed: "2026-12-31"
---

# PERF.40 — far shadows cut and the LOD threshold per preset (HLOD study, package 1)
Depends on: PERF.1 (the tour). Study: docs/perf/hlod-lod-study.md.
## Goal and scope

The study of 2026-11-27 found shadows are two thirds of all drawn primitives in every view (Fangorn map view 4.87 of
7.27 M; Bree 0.66 of 0.97 M), and the sun's shadow off cuts primitives 3x. First: run `tools/hlod_study_probe.gd` on
arch (it was full during the study) for the same three views at 117089 and 20326. Then, with PERF.5: casters past a
reach (start at 60 units, by preset) stop casting (shadow-only twins and caster flags by range, as NatureKit's tree
shadow twin does), the forest band's chunks cast only near (they cost 0.31 M shadow prims and draw nothing in view),
and `rendering/mesh_lod/lod_change/threshold_pixels` 2.0 on the laptop preset (1.0 elsewhere), each preset's value
stated in this ticket.

## Acceptance

- The probe's rows on arch and the ThinkPad before and after; shadow prims at least 40 % lower in the map view.
- Pictures at play distance unchanged (shadows near the figure as before).

## Validation

The tour (PERF.1) before and after on both machines; quick gate. No bake.

## Findings 2026-12-05 (worker, branch perf/41-visibility; PERF.5 folded in here)

Measured on the tour's Mirkwood leg (road_crack_mirkwood) on the test machine, off screen, Mobile 1920x1080, through
the slot (PERF.45's draws_cfg.sh; notes <storage>/perf/perf41-1205/notes.md). Draw calls / primitives, the leg's median:

| Full, main 745 / 3.05M | draws | prims |
|---|---|---|
| tree shadows' twin ends where the sun's shadow does (+16) | 742 | 3.08M |
| twin ends 48 from the body (+ the camera's distance) | 743 | 3.01M |
| twin drawn coarser into the shadow map (lod_bias 0.1 / 0.02) | 742 | 2.91M / 2.37M |
| sun's reach 1.45 x the camera's distance (was 1.8) | 742 | 2.99M |
| sun with 2 cascades (PARALLEL_2_SPLITS, was 4) | 742 | 2.46M |

- The tour walks this leg zoomed out: the camera stands 47 to 127 from the body, so the sun's shadow reaches 85-180.
- **Far casters are not the cost.** Cutting tree shadows past the sun's reach, or past 48 from the body, gains nothing;
  the 1.4M primitives of "tree shadows all" are the trees near the body, drawn into each of the sun's four cascades.
- The one lever that bites on Full is the cascade count (2 splits: -0.62M, -20 %), a change in how near shadows look:
  a design call for the user, not taken. The user's measure (2026-12-04) is the blocked frame time (main thread), which
  primitives do not move; Full keeps its look.
- Done on perf/41-visibility: the mesh LOD threshold per preset (DrawReach.LOD_PIXELS: laptop 2 px, balanced and full
  1 px, set by DrawReach.follow()); "near" tree shadows end 20 from the BODY and follow the zoom (before: 48 from the
  camera, so from about zoom 30 no tree cast at all on Balanced).

## Shadow cascades setting 2026-12-05 (m821, branch perf/40-shadows on perf/41-visibility)

The user, 2026-12-05 09:0x, on 2 cascades instead of 4: "where? In game make it a setting? For tests - sure".
- Game > Graphics… > Shadow cascades: 2 ("faster") or 4 ("sharper near you"), applied at once. Stored as [indemma]
  shadow_cascades (GraphicsSettings.CASCADES_KEY); nothing stored reads as 4 (the look before).
- The presets set it: Laptop 2 (its shadows are off anyway), Balanced 2, Full 4. A look call: Balanced's near shadows
  are a little softer with 2; Full keeps its look.
- One writer: MapLighting.lay_cascades() (facts.json row `sun.cascades`, forbids any other `directional_shadow_mode =`
  in src/; drawn check tests/graphics_settings_smoke.gd check_cascades()).
- The perf tours always run 2 (tools/perf_tour.gd TOUR_CASCADES; the PRESET line prints cascades=).
- Far casters by reach and the forest band casting only near: not done, by the findings above (cutting far tree casters
  gains nothing; Tree shadows "near" already casts the forest band's trees only round the character, MapFiller.lay_shadows()).
  The mesh LOD threshold per preset is in PERF.41 (DrawReach.LOD_PIXELS).

Tours 2026-12-05 10:43-10:55, the test machine, quiet window, Balanced, forward_plus, serial (runs in <storage>/perf/tour/runs/,
labels PERF.40-*): before = 3a69655e2 (4 cascades), after = this branch (the tour writes 2). The first before run was a
cold cache (kit_ms 2793) and is left out.

| Balanced, whole tour | draws | prims | held over 100 ms | held p99 | gpu ms (Xvfb, noisy) |
|---|---|---|---|---|---|
| before (4 cascades) | 692 | 736k | 331 | 312 | 21.3 |
| after (2), run 1 | 646 | 702k | 295 | 297 | 21.1 |
| after (2), run 2 | 646 | 705k | 288 | 306 | 21.8 |

- 2 cascades: 7 % fewer draw calls and 4.5 % fewer primitives on Balanced (its trees cast only near). The main thread's
  held frames are unchanged within noise; the GPU time under Xvfb cannot judge it.

## Handoff / resume

Updated: 2026-12-05
Implemented: the shadow cascades setting (perf/40-shadows); LOD threshold per preset and the tree shadow rule (PERF.41)
Next action: land with perf/41-visibility

## Current work 2026-12-15

The visibility and shadows work merged through `ecb8ad4fe7`. The measured cascade saving fell short of the target. Recheck shadow counts and near-view quality on both machines before choosing the next change.

## Closing reason 2026-12-31

In the game since ecb8ad4fe7 (two shadow cascades, LOD threshold per preset).

## Closed by the user, 2026-12-31

> Close all, then

Source: session Performance tickets, answer to the question whether these fourteen may be closed. Recorded by d166a7ab-cd58-5fc9-98a4-64cf6941fdbb.
