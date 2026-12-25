---
id: "PERF.179"
kind: "perf"
status: "done"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "instructions and compile time of each land pipeline before and after; identical land pictures"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "land bake smoke; offline compile counts"
deep_check: "the laptop batch of FIX.1415 on this branch"
worker_size: "medium"
requests: []
dropped_requests: ["FIX.1415"]
implementers: ["6046e22c-8cfd-419c-b4c0-1a2dccc455f2", "Shaders track"]
landed: "984a432a7690 2026-12-23"
landed_work: "c67119419145"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# PERF.179 — Ground shaders compile code they can never run: ring 0's snapping in the land bake, river, gravel and sea-bottom code in terrain_land, 67 stone copies in terrain
## Goal and scope

Request: the user, 2026-12-21: "Make sure shader code does what it has, is ultra lean, optimized and at the same time optimal for
compilation." and "wasted work"; 2026-12-22 on the land (FIX.1415): "Many terrains look rather weak and bleak", called a performance
issue the same day. Found by the session "Shader code audit" (first report <storage>/topics/shader-audit-1222/first-report.md,
numbers and commands in findings.md there), handed to the Shaders track 2026-12-22.
Outcome: every land pipeline (bake, sampled, sampled lit; colour and depth) compiles without code it cannot run, and ring 0's snapping is
one loop instead of 48 written-out copies, with the same pictures.
Evidence: land_vertex.gdshaderinc: ring0_snap -> snap_quad (4 places) -> snap_line (6) -> split_height (2) = 48 copies, 87 % of the
vertex stage (77,000 of the bake's 91,000 vertex SPIR-V instructions). `split_on` is a uniform (land_vertex.gdshaderinc:179), so no
compiler removes it; the bake sets it false and can never run it (land_table.gd:7 BAKE_SET; land_bind.gd:151). One Forward+ colour
pipeline on the desktop's NVIDIA driver, cache off, machine busy, one try: land bake 110 s (vertex 18), sampled lit 27 s, sampled
14-23 s; a lit shader with no code of ours 0.4 s. Intel and the laptop: not measured.
Excluded: the floors' doubled size since 17 December (FIX.575, step 6 of the plan); the fill's pace and the stand-in (FIX.1415).
Depends on: FIX.1415 (same land variants; its wait fix lands first). The land bake reads these shaders: check `tools/bake/stale.py` and
ask the coordinator before a change that makes the bake stale.
Constraints: no look change (the bake's code is dead: no picture can change; the sampled lands' loop must give the same heights);
ADR 0465 (16 texture inputs); one noise and hash (topic acceptance).

Fact and owner: `tools/facts.py who land_vertex` (src/shared/world/shaders/land_vertex.gdshaderinc and its land owners).

Widened 2026-12-22 (the session "Shader", relaying the user's go: "make sure you eradicate silly, stupid, unnecessary and slow things
out of our shaders"): three cuts that cannot change a picture, proven by the shader audit (<storage>/topics/shader-audit-1222/
first-report.md, findings.md F12, F13): (1) ring 0's snapping out of the land bake's vertex stage (by the preprocessor; the bake sets
split_on false); (2) terrain_land (all floors but water rooms): the river, gravel and sea-bottom code behind OWN_BED, OWN_SHALLOWS,
OWN_RIVER and their like is still compiled, because `#define X false` only makes `if (false)` and glslang keeps it: take it out with
`#ifndef LAND_FLOOR` or its like; (3) terrain (rooms with water): the street-stone function stands in it 67 times since 034d6ad8f0
(MAPEDIT.1197, 17 December; 27 before): bring it down without changing the result. The sampled lands' ring 0 snapping as one loop is
NOT in this ticket (it can change heights): it goes to PERF.182 with numbers. Floors: agree the order with FEAT.716 of the session
"Graphics", which changes terrain_body.

## Acceptance

- The bake variant holds no split code (preprocessor, never a uniform or `if (false)`), checked by the audit's scripts
  (<storage>/topics/shader-audit-1222/scripts/: copies.py, optone.sh, pipestat.c) before and after.
- terrain_land holds no river, gravel or sea-bottom code (preprocessor); terrain's stone function is written out far fewer than 67 times;
  instructions and compile time of each changed pipeline before and after, on the desktop, then on the laptop with the next laptop batch.
- The same pictures: the land at 5702 and 1882 and a water room and a dry floor at play distance, before and after, identical by pixel
  difference (the user's look only if any pixel differs).

## Validation

Fast: land bake smoke and the land height tests that cover ring 0 (find them); the audit's offline compile counts. Deep: the laptop
batch of FIX.1415 run on this branch as well.

## Decisions and evidence

- 2026-12-22, Shaders track: filed from the audit's first report; to start after FIX.1415's code round, with the audit's scripts as the
  before-and-after tool.

## Bake's answer 2026-12-22

Bake session: go ahead; no decision by hand (ADR 0525, being written: a kept picture is made again when the code or data drawing it changes). land_vertex.gdshaderinc wakes bake step 8f once: all 678 far tiles redrawn, about 8-10 minutes, accepted. Hand over for the same package as PERF.174 (which wakes all tiles anyway), or ride the next normal bake if ready first. Bake asks for: seconds per tile before and after if measured anyway, and after that bake whether the tiles came out equal byte for byte (expected: equal, the cut code is dead in the bake).

## Corrected compile times (audit, 2026-12-22 02:26)

The audit's first driver times were wall times on an overloaded machine, the bake about 7 times too high. Same release file, RTX 3060 Ti, processor time: land bake colour pipeline 15.2 s CPU (20.8 s wall), not 110 s; sampled colour 6.0 s CPU (8.5 s wall), not 14.5-22.8 s. Instruction counts stand (bake vertex 91,024, snap_quad 87 %); the lands are still the dearest compiles by far, the other 52 shaders 0.07-1.2 s. Before/after tool: <storage>/topics/shader-audit-1222/scripts/pipestat2, field cpu_ms (not pipestat).

## Note 2026-12-22

2026-12-22 (Fable, the user away; Graphics had not answered): the floor cuts 2 and 3 go on this branch from main, not on FEAT.716's branch, whose look is still pending. They change no picture (a pixel diff in the laptop batch proves it), so FEAT.716's pictures stay valid. Whichever lands second resolves the overlap: land(), land_blend, and fragment() at main lines 1747-1750, 1891 and 1990 (board message f1119235fa9d to Graphics). Cut 1 (land_vertex, a bake input) makes the whole branch land with Bake's package (13:00 window or PERF.174's).

## Note 2026-12-22

2026-12-22 04:40 (the lead): cuts 2-3 ready @ cd86e205a7 (terrain_body only; fresh high-effort review r2 running). Cut 3 took the audit's item 1: the bed of a water room calls bed_floor (sand and gravel only) instead of built_floor: terrain fragment written out 382,047 -> 200,997 instructions (after spirv-opt 99,307 -> 60,732), stone copies 67 -> 27; terrain_land written out 382,021 -> 166,919. Driver compile not yet measured. NEW cut 4 (lead's decision, reverses this ticket's earlier exclusion): the sampled lands' ring 0 snapping as small loops (audit item 7: count 88,356 -> 14,863; compile sampled 7.2+4.6 -> 4.1+1.5 s, sampled_lit 8.5+4.2 -> 5.1+1.5 s; same picture per the audit). Why here: same file as cut 1 (land_vertex.gdshaderinc), whose change already wakes bake step 8f, so it costs no second bake; the user asked for old hardware and the first start. Proof required: identical heights (same operations in the same order per element; offline SPIR-V reasoning plus the pixel diff of 5702 and 1882), not just a similar picture.

## Note 2026-12-22

2026-12-22 05:40 review r2 of cuts 2-3 (fresh, high effort; <storage>/topics/shaders-1221/179-review-r2.md): PASS WITH FIXES. (1) the underwater floor block (terrain_type 7) was still compiled in terrain_land: #endif two lines too high; fixed with cut 4, expected terrain_land 166,919 -> 118,840 written out, stone copies 27 -> 17. (2) a Python test over tools/shader_inputs.py guards the rules. (3) ten dead locals behind #ifndef LAND_FLOOR. Lead decision on the pixel diff: 0 differing pixels everywhere; main is captured twice first for the capture's own noise; anything beyond it goes to the user's look. FEAT.716 resolution for the second lander: take 716's ground line, delete floor_ground, bed_floor returns loose_floor(p, BED_SILT * ground_mottle(p, false), pixel) * BED_WET (exact: the bed runs only for terrain types 4-6, where 716's argument is false); rerun the t4/5/6 x fk 8/10 proof pairs.

## Note 2026-12-22

cut 4 (ring 0 snapping as loops) pushed @ 81452eab3e; notes <storage>/topics/shaders-1221/179-cut4-notes.md; next: r2 fixes

## Note 2026-12-22

cut 4 @ 81452eab3e + r2 fixes @ 365ac2655a pushed, READY FOR REVIEW; proofs in <storage>/topics/shaders-1221/179-cut4-notes.md

## Note 2026-12-22

2026-12-22 04:14, C2 (c) GREEN, run by the lead with the coordinator's leave as this session's one heavy process: the GPU check of cut 4 (<storage>/topics/shaders-1221/179-measure/c4/gpu, 96 programs at 448x448, old and new ring0_snap per vertex, ring 0, its edge and the ring 1 band). Small AMD chip (radeonsi, ACO): 'pairs 96, pairs with any differing pixel 0', 192 dumps, 3 min. RTX 3060 Ti: the same, 192 dumps; the first run stopped at 65 of 96 at its 600 s limit (NVIDIA compiles each program in about 9 s with the disk cache off), the other 31 run after. Not run: the optional ring0_step 2.0 rerun; land_mesh 1 is covered by the in-game views.

## Note 2026-12-22

2026-12-22 04:30, the lead's decisions for C2 (d), the pixel-difference runs: main is the merge base 9bb3d5e71c (main's 39 later commits change no ground or water shader, no height code, land_bind or world_terrain: checked), so the base isolates the branch. land_mesh 1 views leave the in-game runs; a GPU check at mesh 1's own uniforms (bit-exact per vertex on both chips) replaces them, because the capture console cannot switch the land mesh and a boot settings file would double the Godot starts. Coordinator (1b340c0453cb): A and A' with the union of the views of PERF.179, PERF.191 and PERF.185, then B, in this window; C (PERF.191) and D (PERF.185) after the bake.

## Note 2026-12-22

cut 4 GPU kit for land_mesh 1 prepared (not run, freeze): storage topics/shaders-1221/179-measure/c4/gpu_mesh1, 96 frags compile; notes section 9

## Note 2026-12-22

2026-12-22 04:32, land_mesh 1 GPU check GREEN (replaces the in-game mesh 1 views; <storage>/topics/shaders-1221/179-measure/c4/gpu_mesh1, uniforms from world_terrain.gd :294/:390 and LandBind.ring: ring0_step 2.0, spacing 2.0, ring_half 192, coarse 8, split_on; a 209 x 209 lattice = every ring 0 vertex of mesh 1, its edge, the ring 1 band and beyond): small AMD chip all 96 programs 'pairs 96, pairs with any differing pixel 0'; RTX the 12 programs that run cut 4's code (sampled, split on, on the lattice) 'pairs 12, pairs with any differing pixel 0'. The one path no kit takes is Godot's own SPIR-V compiled as a real vertex stage; the in-game default-mesh views (run B) close it.

## Request link 2026-12-22

FIX.1415 is a dependency and a quoted source, not a request with a camera (requests none. dropped FIX.1415, which held camera unclear: the text of FIX.1415 names FIX.1242; say whose request it is with task_index.py set FIX.1415 --request=ID, or --drop-request=ID --note=WHY where it is only quoted)

## Note 2026-12-22

2026-12-22 17:17 lead: lands in a BAKE package by hand: land_vertex.gdshaderinc is in world_terrain_bake's include closure (far step wakes); landing_kind says runtime only until FIX.1419 lands. Out of the 22:00 bake (Shader 15:34); proof pinC after the coordinator's GO.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
