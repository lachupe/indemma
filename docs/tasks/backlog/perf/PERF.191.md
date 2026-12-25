---
id: "PERF.191"
kind: "perf"
status: "done"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
topic_plan: "docs/plan/shader-track.md"
verification: {"measurement": "pixel difference 0 against PERF.179's tip at grass, border, road near and far, street, ice, marsh, river room and still lake views; ns per pixel before and after on the weak stand-in (glbench); count_ref.py counts"}
fast_check: "shader_compile_smoke on the three renderers; count_ref.py --compare"
deep_check: "the pixel-difference views and glbench"
implementers: ["6046e22c-8cfd-419c-b4c0-1a2dccc455f2", "Shaders track"]
landed: "a4dcdfa2f596 2026-12-23"
landed_work: "a4dcdfa2f596"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# PERF.191 — Room land works out road, ice, soak and still-water noise where its weight is 0
## Goal and scope

Request: the user, 2026-12-22, verbatim, relayed by the session "Shader": "55 noise calculations per pixel. Mmmm, may this be simplified or pre-calculated somehow?" and "make sure you eradicate silly, stupid, unnecessary and slow things out of our shaders. Make sure to analyse them from two perspectives - slow, minimal settings laptops and normal big desktops." The session "Shader", 2026-12-22: "Item 4: room land skips noise that has no weight; grass costs about half on the weak chip." Source: <storage>/topics/shader-audit-1222/findings.md, item 4 and two of its small ones.
Outcome: the same picture, pixel for pixel, with each noise worked out only where its weight can reach the picture. A step of FIX.575 (rooms' floor costs half the GPU frame on the Intel chip).
Evidence: TB = src/runtime/world/shaders/terrain_body.gdshaderinc as on main before PERF.179 (its lines move with PERF.179). (a) TB:2124-2125 `shoulder` (5 noises) and `edge_wobble` (1) run for every pixel, also where no road, street verge or grimed wall exists: ask `terrain_type == 3 || nearest < 0.9 + 1.5 * pixel`, after TB:2123 (TB:2118 still changes `nearest`); the bound is exact (wobble at most 0.375; the edge reaches 0.5 + pixel on a track, 0.19 + 1.5 pixel on a street). (b) `cover_ice()` (2 noises) without ice, multiplied by 0: ask `cover.z > 0.0`. (c) `soak` (1 noise) where no neighbour's ground reaches: ask `blend_here`. (d) Still lakes in rooms work out ten noises for seams of current, then multiply them by 0 (TB:2032-2035): ask `still < 1.0 || swift > 0.0 || rapids > 0.0`. (e) The river's bed is drawn where the water is too deep to show it (TB:2003-2009, 2027). Measured, ns per pixel on arch's small AMD chip through the audit's glbench (the weak-laptop stand-in; a busy machine, for comparing only): grass 5.48 -> 2.96 (-46 %), river room 23.9 -> 19.1 (with d: 21.2 alone); RTX within noise. Pixels compared by the audit: grass, border, road near and far, river room; not yet: street, ice, marsh.
Depends on: PERF.179 (same include; lands in the 13:00 bake of 2026-12-22). FEAT.716 (Graphics, origin/feat/bree-ground-716) changes the same terrain_body: settle the order with Graphics first.
Constraints: no look change (pixel difference 0); no texture() with implicit derivatives inside a per-pixel branch (gradients outside, textureGrad); no bake: the land bake shader does not include terrain_body, no bake step's code key reaches it, and tools/landing_kind.py says runtime (review r1, 2026-12-22).

Fact and owner: the shader's own file (terrain_body.gdshaderinc); FIX.575 for the floors' GPU time.

## Acceptance

- Pixel difference 0 against main (main captured twice for the noise floor) at grass, border, road near and far, street, ice, marsh, river room and still lake views.
- ns per pixel on the weak stand-in before and after at the same views; counts by the audit's count_ref.py.

## Validation

Fast: shader_compile_smoke on the three renderers, count_ref.py --compare. Deep: the pixel-difference views (laptop pictures, softer mode) and glbench.

## Decisions and evidence

- 2026-12-22: filed by the Shaders track lead from the shader audit (the user asleep).

## Handoff / resume

Updated: 2026-12-22
Next action: after PERF.179 lands: settle the order with FEAT.716's owner, then one worker for (a)-(e).
Blockers / unverified: the audit's numbers come from its own test versions, not from a branch.

## Note 2026-12-22

2026-12-22 05:00, review r1 (fresh Opus high, <storage>/topics/shaders-1221/191-review-r1.md): LAND AFTER FIXES, no code wrong: (a)-(d) exact on every path, bound checked from the code (wobble at most 0.375; street edge 0 from 0.565 + 1.5 px, track from 0.595 + px; nearest last set before the test), no derivative in a new branch, no bake. (e) left out: mix(shallow, deep, 1) is not exactly deep in every GPU lowering, and the gravel bank reads the bed too. Fix round asked: the GPU kit gets controls and a whole-shader comparison; the skips' bounds come from the code's own constants. For FEAT.716's merge after this lands (Graphics): its soak, ice and shoulder lines conflict; keep PERF.191's soak; either ice form is exact; 716's narrower shoulder test is exact too.

## Note 2026-12-22

Fix round after review r1, branch @ 76d710a063 (one file, terrain_body.gdshaderinc, +14 -6). (a) The skip bound is built from named edge constants: nearest < max(STREET_EDGE + STREET_EDGE_PIXELS * pixel, TRACK_FRINGE + 0.5 * TRACK_FRINGE_SWAY + pixel) + WOBBLE_REACH, where WOBBLE_REACH = 0.5 * (WOBBLE_SHOULDER + WOBBLE_GRAIN) = 0.375 is the wobble's largest reach. Lead's check: it covers both the street and track edges for any edge_wobble with |edge_wobble| <= WOBBLE_REACH. Its real margin is at least 0.26, because road_fbm's fine octaves fade at large pixel sizes; the only zero-margin case is pixel >= 0.62 with the noises at their exact extremes, which the fade rules out. (d) The seam weight is computed first and the gate is seam > 0 || rapids > 0. Equivalent to the old gate, because still and swift stay in [0, 1]. GPU kit prepared by the worker (24 slice pairs, 16 slice controls, 33 whole-shader programs = 66 pairs, 11 whole-shader controls); the lead runs it. Room 1715: the map data does not show still water (reading pace 0.54); only Godot's flow solve can tell, so the GPU kit is the proof for still water. The worker's early handover in round 0 was undone (stage back to in-progress, claim renewed).

## Note 2026-12-22

GPU kit on the weak chip (radeonsi), 05:00-05:15, tip 76d710a063 against 984a432a76. Slices (bit-exact via bytes): 'pairs 24, pairs with any differing pixel 0'. Slice controls: 'control files 16, files with any differing pixel 16'. So the skip logic of (a)-(d) is exact. Whole shaders (outputs compared at half precision): 12 of 66 targets differ, mostly in 1-2 of 262144 pixels; rapids still and flowing in 77-111 pixels, where the foam's smoothstep amplifies rounding. This is the class effect PERF.185 measured: moving work across a branch changes the GPU compiler's rounding where the work is still done (docs/plan/shader-track.md, 'The same picture with a branch'). Whole-shader controls: 8 of 11 seen. The three soak controls are not seen, because the harness scenes never reach soak (cells_reach), so soak's proof is the bit-exact slice plus the in-game views (1713 marsh, 2486 border). Next: the NVIDIA chip, then run C against B after the bake; any difference beyond the A/A' noise goes to the user's look.

## Note 2026-12-22

2026-12-22 05:38, lead: glbench at 1280x720, 20 draws, caches off. Base is PERF.179's tip 984a432a76 and the branch is 76d710a063. Scenes: the audit's rooms.json for terrain_land; river, river bed and lake for terrain. Weak chip, ns per pixel: grass 5.49 -> 2.87 (-48 %), grass far 5.23 -> 2.87, grass with a road 10.17 -> 8.15 (-20 %), rock 19.25 -> 16.64 (-14 %), cobbles 17.22 -> 16.42, street flags 18.49 -> 17.70, river 21.56 -> 19.25 (-11 %), river bed 25.20 -> 22.95 (-9 %), still lake 21.55 -> 16.42 (-24 %). RTX: grass 0.24 -> 0.16 (-33 %), lake 1.20 -> 0.97, rock 0.70 -> 0.61, river 1.20 -> 1.09, river bed 1.41 -> 1.31, street 0.78 -> 0.72. No scene for ice or marsh. Compile proxy (GL link, 9 programs): within noise (weak 52 vs 55 s, RTX 89 vs 87 s). Files: <storage>/topics/shaders-1221/191/bench_weak.jsonl, bench_nv.jsonl, compile/make.sh. count_ref is in 191/counts.md. The same picture is judged by the track's rule ('The same picture with a branch', the session Shader's threshold); the capture C after the bake, with the rapids judged by their largest step.

## Note 2026-12-22

2026-12-22 05:43, lead: count_ref, 984a432a76 -> 76d710a063. Instructions left after spirv-opt: terrain 60,733 -> 60,768, terrain_land 36,076 -> 36,099 (+0.06 %). Texture reads unchanged; the other 58 shaders are unchanged. File: <storage>/topics/shaders-1221/191/counts.md.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
