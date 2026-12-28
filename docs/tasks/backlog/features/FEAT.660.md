---
id: "FEAT.660"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
review: {"reviewer": "gatereview", "model": "gpt-6-luna", "day": "2026-12-28", "sha": "1d4a8129fe0b", "verdict": "land", "check": ["test_side_frame.py", "test_side_families.py", "side_draw_smoke", "barrier_openings_smoke"], "remaining": "FEAT.660 is a programme. This slice is gate posts and beams. Verify joins after bake. Remaining platform branches and palisades tracked separately.", "source": "<storage>/trees794/seven/gatefinal.md", "topic": {}, "recorded_by": "01a2af97-804c-7922-99be-aa7a1a71ddcc"}
---

# FEAT.660 — No code-built stand-in models left: every model made in code is pictured and judged; the good ones are kept, the rest are replaced by real models
## Goal and scope

Request: The user, 2026-12-17, adding to the unfinished topics: "And get rid of all (almost?) procedurally generated models. Wheby i recall being surprised that some of them looked great."
Outcome: every model the game makes in code (built wall and way pieces, generated archways and placeholders, code-built props, town and
palisade pieces ...) is listed and pictured; the user marks which look great and stay; the rest are replaced by real models, then their
code is deleted.
Depends on: FEAT.659 (one census of models), FEAT.633 (the house kit replaces building pieces), FEAT.143 and FEAT.151 (generated
archways and ruins first, Meshy after).
Constraints: the user decides which stay ("some of them looked great"); one drawer per place; no straight lines in nature.

Fact and owner: to name in refinement.

## Acceptance

- A list of every code-built model with where it is drawn and one picture each, on one page for the user.
- The user's verdict per model (keep / replace), recorded here.
- Each "replace" is drawn by a real model in all its places, and its building code is deleted.

## Validation

The list and pictures; the user's verdicts; pictures of the replaced places on the whole room.

## Decisions and evidence

- No earlier ticket for this (search 2026-12-17). Related: FEAT.143, FEAT.151, WallPieces' built looks, TownModel, PalisadeRing.

## Handoff / resume

Updated: 2026-12-17 CET
Commit: none
Implemented: nothing
Validation: none
Next action: the list of code-built models with a picture each
Blockers / unverified: none

## Refresh 2026-12-22

FEAT.682 (ruin models, landed 2026-12-20, unverified) already replaced a number of kinds built in code. Make the list from what the game still builds after it.

## Performance and looks, the user 2026-12-24

The user, 2026-12-24: 'When replacing such models, keep performance in mind. We need LODs, we need looks'. Every replacement records triangles near and far, instances and draw calls before and after, and has working distance levels.

## Count of 2026-12-24

Side pieces still drawn from code shapes: reed 16,307 (flat colour; textured lcplants_reed_clump_c is installed, 2,131 triangles, needs a light level), limb 538, post 329 (Bree 103), lintel 16; the stone wall 'block' 102,218 is FIX.1632. Code-built meshes under src/runtime not surveyed. storage/topics/untextured-models-1224/census.md.

## Note 2026-12-24

Reeds: the user, 2026-12-24: 'Align with vegetation session'. Proposed to Vegetation (FEAT.113) that it draws the border reeds with its own cattail model and distance levels; answer pending.

## Note 2026-12-24

Reeds: Vegetation takes the border reeds (board c24033ee20b5, 2026-12-24 10:17), own ticket and branch on feat/113-small-plants-b-1224. Graphics leaves reeds alone.

## Note 2026-12-24

Gate posts and beams (post 329, lintel 16): the user, 2026-12-24: 'Bree gates and beams - align with House kit session'. Proposed to House kit on the board: it chooses or makes the models, Graphics wires them with distance levels after FIX.1632. Answer awaited.

## Note 2026-12-24

Gate posts and beams, agreed with House kit (board 49105e53f15c, 2026-12-24 10:20). Graphics wires, House kit names the parts. The package now being baked (FEAT.739) removes 68 of Bree's 103 posts (West Gate, 117094 west, 117095 east, north and south): count again on the new world. Left in Bree: 117625 west 11 posts; 24 posts with 10 beams at 12 house and garden gates (117707, 117708, 117674, 117675, 117676, 117678, 117635, 117624, 117627). Parts on main: assets/house_parts/post.glb (60 triangles, 0.5 x 4.15 x 0.5, origin in the middle), beam-a, beam-b, beam-c.glb (32 triangles, 2.0 x 0.18 x 0.1); they wear the house timber of data/house_kit/materials.json. Scale to the gate, do not stretch the grain; a fade distance is enough, no middle level. Grey Havens: stone post from assets/house_parts/grey_havens (balustrade-post, corner). Other places: the Bree post for now. Starts after FIX.1632, which edits the same side_draw.gd.

## Note 2026-12-24

Limbs (538 plain sticks at tree platforms): the user, 2026-12-24, 'Go on, as we just learned you blender skills are excellent too' and 'Don't forget about performance - polygon counts, LODs etc'. Made in Blender: storage/topics/untextured-models-1224/limb/ (make_limb.py, to go to tools/blender; Limb_Long.glb 16 m, 244 triangles; Limb_Short.glb 8 m, 120; one shared bark picture 512 x 256 unrolled from Fallen_Oak_Trunk_Bridge; look.png). The stick was 24 triangles. Wiring after FIX.1632 (same side_draw.gd): a family of its own, long or short by the piece's length, thickness kept (the shoots must not make the piece shrink to 0.38 high), generated distance levels proved, draw calls before and after, no bake if the draw code can choose by length.

## Orc places and a check, House kit, 24 December

The user saw the two plain orange-brown boxes at Dol Guldur's gate (115477 south): 'there is a square model, didnt load fully?' They are 'post' pieces with an empty model row, drawn by box() in side_draw.gd. Same fault: 329 posts on 126 sides in 116 rooms, 16 lintels in 14 rooms (world 844180beec). Orc places (111597, 114107, 114113; the camp of FEAT.753 gets its own gate on feat/dol-guldur-camp-1224): use an orc stake of assets/house_parts/orc once that branch lands, not the Bree post. Asked for with the wiring: a check that no piece placed by the bake falls through to box() unseen. BarrierOpening (src/runtime/rooms/barrier_opening.gd) also makes a plain 0.26 m box post at run time: count and replace it too.

## Note 2026-12-25

Part 1 (gate posts, gate beams, BarrierOpening posts, no-box guard) handed over for the 22:00 bake on feat/gate-posts-beams-660-1225 @ 12e5f34620. Two independent reviews (second verdict LAND on c5dc24b152, <storage>/topics/untextured-models-1224/review-posts660.md); landing gate PASSED 5/5 Godot smokes + 41/41 Python modules in 155 s. Left on FEAT.660: limbs (part 2), orc stakes (after assets/house_parts/orc/), and remaining untextured stand-ins.

## Note 2026-12-28

Graphics 28 Dec. User: “I think I also saw one huge oak,may be with a platform, which now stands out through smeared leaves. Can you check?” Confirmed Old East Road 1950 looking south to 118029, 118067. Storage trees794/zoom/oakcheck/shots/platform.png and south.png, Full. Preserve trunk, platform, deck height, ladder and fade. Replace opaque crown across exterior Shell and room/rim paths, judge near and moving LOD. Gate branch 12e5f34620 is missing from main deb2541994. Reconcile side_families, warm_kinds and side_draw before re-gating. See storage/trees794/zoom/plan1228.md.

## Note 2026-12-28

User, 28 Dec: Yes, let's do all 7. Start with the oak, gates and beams and tree platform branches in parallel with workers. Show me the before and after in the actual game. And keep an eye on LOD and laptop performance! Then stakes/fences, side trees, ground and distant landscape, Bree day/dusk. Preserve earlier branch 82aa181aa2 awaiting bake.

## Independent review 2026-12-28 · 1d4a8129fe0b · gatereview

- reviewer: gatereview
- model: gpt-6-luna
- day: 2026-12-28
- sha: 1d4a8129fe0b
- verdict: land
- check: test_side_frame.py, test_side_families.py, side_draw_smoke, barrier_openings_smoke
- remaining: FEAT.660 is a programme. This slice is gate posts and beams. Verify joins after bake. Remaining platform branches and palisades tracked separately.
- source: <storage>/trees794/seven/gatefinal.md
- recorded_by: 01a2af97-804c-7922-99be-aa7a1a71ddcc

## Note 2026-12-28

Stockade slice 172f1e2b5c reviewed LAND by stockfinal independent reviewer after first review fix. test_side_variants.py FenceRule, side_draw_smoke. 112256 E and 114113 S for shared 7s.

## Note 2026-12-28

User decision December 28: ‘Advanced lighting and environmental detail / All but this one should go in the new release.’ Include platform oak and limbs, gates and beams, palisades, documented roadside conifers, distant terrain. Leave advanced lighting and environmental detail out. Combined 349a4fdbf3. Two independent integration reviews and follow-up checks, test_platform coverage via platform_oak_smoke, side_dial_smoke, side_draw_smoke. FEAT.845 woodland included in bake/nb5-1228 at 0ffeff9d87.

## Note 2026-12-28

Release 0.5.1. Verified bake/nb5-1228 e141d91df1 contains woodland 82aa181aa2, gates 1d4a8129fe, stock 172f1e2b5c, timber test bbb3e1f65a. Coordinator 8fc92f013332 received runtime 7deadaa2fa after nb5. 13/13 checks executed at identical tree 270a455944. Mesa 26.2.7 Mobile 5806 to 5856 of 6000, 108 sends unchanged. Ten in-game pairs storage/trees794/seven/compare.html. Forward+ land_foam_smoke passed. Mobile foam off 3 vs tolerance 2 reproduced on 57462a6cf2 and 7deadaa2fa, added grain checks pass. Room 2240 exit_lines.gd:482 empty surface seen, outside change. Background walls differ in oak captures, cannot assign scene delta to tree. Verify 115477, 117678, 112256 east, 114113 south after bake. Three arms with Performance planned on laptop.

## Note 2026-12-28

User requests landing and post-bake gate, beam and palisade shots. Investigate different walls by oak 1950. Prefers walls where supported. Do not delay approved landing waiting on pictures.

## Note 2026-12-28

Laptop 2026-12-28, 57462a6cf2 against 5f3914b2da and 7deadaa2fa, three views, tree kit light: under 0.1 % more primitives, no time difference shown above up to 40 % noise. The new conifers are in none of the views. storage/topics/laptop-1228/RESULTS.md

## Note 2026-12-28

Room 1950: 57462a6cf2 actual old build first load and return. 57/145 field-wall instances, 88 missing across 14 nearby tiles, same side hashes. Found invalidation of already learned facts before SideFill freezes wave; fix/vis-side-wave-1228 runtime follow-up. Original graphics release unchanged.

## Note 2026-12-28

Graphics follow-up fix/vis-side-wave-1228 at 7e8fcde95c reviewed independently by firsttrees and finaltrees, both LAND. side_dial_smoke.late_model_facts simulates held model completion before snapshot. side_fill_smoke for queue.

## Note 2026-12-28

Verified actual game 1950. 7deadaa2fa 57/145 field-wall pieces at middle and again on settled return. 7e8fcde95c 145/145 at middle and settled return. Identical SHA256 of side_chunks.bin and side_pieces.bin. storage/trees794/seven/walls.html and wallcounts.py. All 14 gate tests passed. PLEASE LAND to coordinator 7ce3486be233.

## Note 2026-12-28

Paused at user request. Graphics and wall fix verified in origin/main 8c73b8a472 for 0.5.1. Handover and next goals in storage/trees794/seven/HANDOVER.md. Active watch for post-bake gates, beams and palisades. Preserve B world, C vegetation, house colours, shared growth and mob exclusions. Lighting deferred. PERF.297 stays on hold.
