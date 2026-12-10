---
id: "PERF.15"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: ["FEAT.343"]
owner: "Bake reshaping"
stage: "gate"
branch: "perf/15-land-placer"
---

# PERF.15 — the floor's shader on the GPU
Depends on: PERF.1 (the load test tour)
## Goal and scope

Hiding the floor's shader (terrain_land) took the laptop's Bree view from 34 ms to 13 ms of GPU time, more than
any model. The user, 2026-11-21: it needs a full-scale Fable review: what each part of the shader costs per pixel, what
can be baked (as the land bake did for the land), what a far or cheap version drops, and the order of the changes.

## Acceptance

- A Fable review of the floor's shader written into this ticket, its decisions recorded as decided by Fable.
- GPU ms of the tour's views before and after each change in the results table.

## Validation

the load test tour (PERF yardstick, PERF.1) before and after, on the ThinkPad and on arch; the numbers in this ticket; quick gate.

## Decisions and evidence

Assigned 2026-12-06 to Bake reshaping, with a Fable advisory review before implementation and after. The user, 2026-12-06 (verbatim): "I want the following tickets to be tackled: perf 14, perf 11, perf 3, perf 10, perf 2, and in the end perf 50 / release train should take: perf 18 perf 24 / bake reshaping takes: perf 15, perf 38 and perf 37 / Do a fable advisory review before implementation and after"


storage/perf/laptop-7fps-2026-11-20/NOTES.md step 2b.
Filed from the performance draft of 2026-11-21 (the user's list, in the user's order, and the additions); to refine, with a
Fable adviser where a design call stops it.

## Paired with PERF.33 (the user, 2026-11-21)

The review takes PERF.33 in as one of its main answers: the ground's look worked out ahead into a small set of
textures keyed by main ground kind + state (138 keys over the map; 48 cover 95 % of the rooms, ~6 MB of GPU memory at
256 px), drawn with one texture read in a room's middle and a seam band at its sides, accents, desolation and trails as
layers of their own; or per room in play (LandBake's way). The floors (terrain_land) and the land's cover
(world_terrain, cover_ground) draw the same looks, so one answer serves both. Later the same scheme may take cave floors
(rock, wet stone, gravel, dust) once caves get their kit and bake (a cave-systems feature, not filed yet).

## Handoff / resume

Updated: 2026-12-08 (Europe/Berlin)
Commit: `perf/15-land-placer` (cut from `perf/38-far-rings-merged-b` @ d80d80681; lands after it): 6e3529ef4 levels
as two texture arrays, f8fd41cc0 near detail from the patch, 6701abeed PERF.62 filed, 643b25820 validity bits; step 3,
the placer's own body: 035b2e519 ground pictures apart from the cover, 9cffa5902 mountain rock apart from its scree,
4a9ff8b23 land_vertex and land_finish, 8551323e4 world_terrain_sampled_body (no cover_ground, road_surface,
road_wear, land_paint; tests/test_land_placer_reach.py forbids them), 81bb5c281 input ceilings 24 rd / 18
Compatibility, e8662819c no local named as a global (the test machine's "Redefinition of 'reach'").
Implemented: the placer decides nothing the patch decided; the full shader and the producer unchanged (every function
the same preprocessed but fragment(), whose statements are the old ones renamed). Counts, the sampled rd fragment
(reachable): d80d80681 1,896 lines, 150 if, 33 for, 89 reads -> 1,431, 102, 17, 71; vertex 466, 64, 10, 12 both;
preprocessed source 4,298 -> 2,814 lines; inputs declared/used rd 42/35 -> 24/23, Compatibility 35/26 -> 18/16
(16 not reached: PERF.62).
Validation (test machine, Mobile and Forward+, Land detail Medium, frame_cost_probe, GPU ms, before d80d80681 ->
after; Xvfb-capped, compare GPU not fps): 7014 baked_ring0 Mobile 20.1 -> 19.7, Forward+ 19.7 -> 18.6; fine_off
19.9 -> 16.0, 18.8 -> 18.6; 104303 baked_ring0 16.1 -> 15.7, 18.3 -> 18.8 (noise about half a millisecond). The
after run's first base row at 7014 (4.8 ms) is not trusted: its base_end is 16.0 / 18.6. The fill ("LandBake: all
baked"): 7014 Mobile 2,331 passes, 47.8 s -> 9,060 passes, 96.0 s; Forward+ 53.7 s -> 98.0 s; 104303 Mobile 25.3 s
-> 30.7 s, Forward+ 30.5 s -> 44.5 s (five passes a near level, and the planner's smaller tiles at level 0; the two
are not separated here). Variants compiled (LandBake, cold): Mobile 12.0 s -> 12.1 s, Forward+ 14.6 s -> 13.0 s.
shader_compile_smoke: 48 shaders parsed headless, and drawn under xvfb on Forward+, Mobile and Compatibility, ok, no
SHADER ERROR. Pictures before/after (Mobile, baked ring 0) at 7014,
104303, 489 (a 45-degree hill face) and 8187 (sheer faces), and zoomed out at 7014 and 104303: no difference seen;
104303 and 8187 were captured at night. Runs and pictures: the test machine's scratch folder, placer-step3.
The fill's doubling split (the study's runs, 7014, Mobile, Land detail Medium, the same probe; an uncommitted tally of
the tiles in the test machine's scratch worktrees; tiles by level as size-in-chunks x count; the seconds are noisy:
mean load1 3.5, 4.9 and 9.0 in these three runs, 1.8 and 1.3 in the quiet pair above, 47.8 s -> 96.0 s):

| Run | Tiles | Passes | Frames | Fill s | Worst pass ms | Near levels' tiles (L0 / L1 / L2) |
|---|---|---|---|---|---|---|
| before d80d80681, 3 passes | 777 | 2,331 | 1,056 | 45.3 | 4.97 (L2) | 1x12 2x53 4x22 / 1x12 2x53 4x22 / 1x232 2x46 4x10 |
| after 4a86f33b2, 5 passes a near level | 1,965 | 9,159 | 2,802 | 143.1 | 2.48 (L3) | 1x572 2x1 / 1x456 2x30 / 1x572 2x1 |
| after, near levels at 3 passes (scratch) | 915 | 2,745 | 1,522 | 69.7 | 6.37 (L1) | 1x12 2x73 4x17 / 1x12 2x97 4x11 / 1x280 2x58 4x4 |

The two causes are one: the planner sizes a tile by its passes (tile_size(..., passes)), so five passes a near level
drop the near levels to one-chunk tiles (L0 87 tiles -> 573, L1 87 -> 486, L2 288 -> 573) and the passes rise 3.9
times, not 5/3. At three passes the tiles and passes come back near the old ones (915 / 2,745; the rest of the
difference to 777 / 2,331 and the seconds is within this load). Per-pass GPU ms for passes 3 and 4 on their own: not
in the log (LandBake measures a level's mean pass, L0-L2 above).
Next action (2026-12-08 evening, waits for the next update): the planner picks tiles by throughput() (54b13f57d) and
a frame takes as many of a tile's passes as fit the target (10c9449d1). 7014 Mobile Medium fill (tiles / passes /
frames / s / load1): before d80d80681 777 / 2,331 / 1,056 / 45.3 / 3.5; five passes, old planner 1,965 / 9,159 / 2,802
/ 143.1 / 4.9; throughput 720 / 3,042 / 1,911 / 92.7 / 2.9; passes that fit 810 / 3,234 / 1,518 / 105.6 / 4.2. Not
in the 55-65 s the study expected: frames fell a fifth but ran about 70 ms each under this load (43 ms in the
baseline), so the seconds are not settled; a fill on a quiet machine and a look at what else a bake frame costs come
first. Not landed tonight (the study's condition). State on the test machine: scratch folder placer-step3, STATE.md.
Blockers / unverified: a daylight look at a steep
lowland face (the scree's normal is no longer live on a face); the fill's doubling is a cost to judge (PERF.62 or a
ticket of its own).

## Refined 2026-12-07: the ground's shaders small in play (the land and the floors, one plan)

The user, 2026-12-07: "I think i expected the complexity of the shader and esp. its branching to be reduced drastically. I thought
by preparing some of the combinations we should be able to simplify the online logic a lot." And: "the main and slowest shader in
game may be reduced drastically".

This section is the plan for PERF.15, PERF.33, PERF.38 and FEAT.198 together; it refines the design of 2026-12-06
(`<storage>/bake-model/switch/FABLE-COVER-BAKE-DESIGN.md`), which lowered the cost a frame but left the shader's size alone.

### What was counted (perf/38-far-rings-main @ f876a887ac, comments and switched-off blocks removed, only code a pixel can reach)

| Shader on screen | Lines | Branches | Loops | Texture reads written | Texture inputs |
|---|---|---|---|---|---|
| Land, full (the outer rings today) | 3,215 | 311 | 45 | 148 | 25 |
| Land, drawn from pre-drawn texels (ring 0 today; all rings after PERF.38) | 2,114 | 205 | 42 | 80 | 37 |
| Land, the variant that draws those texels in play | 2,955 | 283 | 40 | 141 | 25 |
| Floors (rooms' plates; three variants) | 1,683 to 1,789 | 187 to 195 | 38 to 40 | 2 | 1 |

Counted by a script that follows the includes and the `#ifdef`s; the reads are call sites, not reads a pixel. To be confirmed by
the measurement of slice 1.

- The "cheap" land shader is the full body behind one define. It still reaches the whole cover decision (`cover_read()`, 771
  lines of tables), the road stones with their parallax march, the mountain's rock and snow, the cut-outs' loops and the zone
  votes. So a pixel that only needs a baked colour still compiles, and partly runs, two thirds of the full shader. This is why
  the near land costs 6.3 of 13.6 ms though it is "sampled".
- The floors are one shader for every kind of floor. Which kind a room is (land, road, river, shallows, sea, cliff side, quay)
  is asked a pixel through uniforms (`terrain_type`, `river`, `land_sides`, `water_edges`, `road_widths`, `course`, `streams`),
  about 190 branches, nearly all of it arithmetic and no texture. At Bree the plates are 62 % of the GPU frame.

### Goal

The shader that runs on a visible pixel of ground decides nothing. It reads what was decided ahead and adds only what changes
with the play: weather cover, sight and zone tints, darkness, the cutaway, light. What lies at a point (grounds and shares,
roads, rock, water's edge, a floor's kind and seams) is decided once: in the release bake where it depends on the world alone,
once a patch in play where it depends on the rooms in view. Never a pixel.

Ceilings to hold when done (a ratchet on the same script's count, lowered as slices land, never raised): land on screen under
400 lines and 30 branches; a floor on screen the same; no function of `cover_ground` or `road_surface` reachable from either.

### Slices, each landing on its own

1. **The cost table (measurement, no committed code).** On the test machine: cut switches on a scratch branch, A-B-A, for the
   sampled land and for the plates: flat colour; no discards; cut-outs off; noise reads off; weather cover off; near detail
   off; vertices only. Rooms 8778, 117089, 2432 and a dwarven hall; Mobile and Forward+. Says which of the parts below pays.
2. **The sampled land as its own small shader.** A new body, not the full one behind a define: the levels' reads, the tail,
   the cut-outs. What the full body still does there moves into the texels drawn once a patch: the two heaviest layers and
   their shares for the near detail (a fourth texture a near level), the marsh's share, the road's surface. The steep faces
   (rock on a cut seen from the side, which a picture from above cannot hold) keep one small function. Runtime only, no bake.
3. **Floors by kind, then from texels.** First the one floor shader becomes a few small ones chosen when the room's floor is
   laid (the room's kind is known then: plain, road, river or stream, shore, cliff side), each compiled without the others'
   branches: the user's "room shader-type-number". Then, where the land is hidden (towns, halls), the plates are drawn once
   from above into the land's levels and a plate reads them (`floor_sampled`). Needs the user's look: streets soften on the
   Laptop preset (16 texels a unit).
4. **The bake decides what lies where (the ground field).** `bake/cover_field.py` writes grounds and shares a point; the
   game's `cover_read()`, `cover_edge_pull()`, CoverPlan's and SideFalloff's ports and the test's twin are deleted. The
   patch-drawing variant shrinks by that much. One release bake.
5. **Far land from the release bake.** The far levels' texels are drawn by the bake machine's GPU and shipped; no far patch
   is drawn in play, the flat stand-in colours go. Same bake as 4.

PERF.38's branch (far rings from texels drawn in play) is the base slices 2 and 5 build on; its GPU proof is asked for.
PERF.33's "one picture a combination" is answered by 3 for floors (kinds as small shaders, then texels) and by 4 for the land
(shares a point into the 28-layer array we have, since the land's patterns cross rooms).

### Order against the release (around 2026-12-22)

Slices 1 and 2 are runtime only and can land before it if the far land's look passes. Slice 3's first half too. Slice 3's
second half waits for the user's look at the streets. Slices 4 and 5 are bake changes and wait for the split
(`feat/split-main`) to land.

### Open for the user

- Softer streets on the Laptop preset (slice 3, second half).

## Refined 2026-12-08 (the land study)

From the land study, `<storage>/bake-model/switch/LANDBAKE-STUDY.md` (sections 5.4 and 8), and its build plan
`LANDBAKE-BUILD-PLAN.md` beside it. Nothing above is removed; this section changes the slices and records the user's answers.

### Counted on main

- The sampled land's fragment is 1,766 lines and 150 branches, of which the near detail is 927 lines and 89 branches (it
  calls `cover_read()` a second time) and the live steep faces 379 lines and 19 branches. What a placed pixel needs is 460
  lines and 42 branches.
- The producer runs its whole fragment three times a chunk (the pass number only picks the output in the last statement)
  and draws the coarsest level's chunk first: 66,049 vertices and 65,536 pixels a pass (FIX.996).

### Changes to the slices

- **A bounded patch draw comes before slice 2**: one pass a frame, the finest level first, a chunk's size from the measured
  time of the last. It is built under FIX.996.
- **Slice 2 packs the levels into arrays** and holds the 16-input ceiling (PERF.60).
- **A new slice: `changed()` by region** for the near window and the room mask (PERF.61).
- **The ceiling "400 lines and 30 branches" is the fragment's.** The vertex stage (432 lines, 64 branches, up to 199 reads a
  vertex) gets its own row in the cost table (slice 1).
- **Composed pictures** (PERF.33's "one picture a combination") are 37 (kind, variant), not 138. They are an optional last
  slice after the cost table, and only if it shows the pictures' reads dominate a chunk.

### The user's answers, 2026-12-08 (verbatim, from the study's section 8)

- A GPU step in the release bake for the far land: "Yes". Decides: slice 5 may be built (the far levels drawn by the bake
  machine's GPU and shipped).
- Near detail taken from the patch instead of worked out on screen: "Yes". Decides: slice 2 as written; one look at the ground
  near the figure is still owed.
- The bounded patch draw before all other land work: "Yes". Decides: it goes first (FIX.996).
- The 16-texture rule: "Yes, is implemented. Though, only for compatibility or mobile, right?", then "I think compatibility
  or mobile too", then, asked whether to limit to 16 always: "Ok, lets do for 16 always". Decides: at most 16 texture inputs a
  shader on every renderer; the land's variants stay exempt by name with ceilings that only fall, the off-screen producer last.
  The rule's test is PERF.60.
- Composed material pictures: "Not sure, up to you". Decided by Fable, 2026-12-08: after the cost table, not before the release.
- The land's vertex stage: "mm ok". Read as the recommendation: measured first, in the cost table.

### Still open

- Steep faces: a small live rock function on screen (recommended) or faces drawn from a side view into the levels. The user
  asked what it means (2026-12-08); it was explained and is not answered. Needed before the placer's body is written.
- A prototype with no LandBake at all after the release (field and pictures read straight on screen). The user asked what it
  means (2026-12-08); it was explained ("Land detail off" is the full shader on every pixel every frame, the opposite) and is
  not answered.

Slice CoverPlan (2026-12-10, feat/cover-plan-field): the ground field gained a sixth picture, the grass family's two kinds,
share, weight and state (file version 2; the shader draws five). CoverPlan.read() blends the same four field points the
shader blends; per-cell facts come from CoverCells' three cell images (WorldSurface.cover_cells; cover_image gone).
SideFalloff's ground() and accent() ports are deleted; tests/test_cover_bin_readers.py forbids reading cover.bin's texel
layout outside CoverCells and the codecs. The trees' edge pull port is PERF.94 (side dressing reads the baked field).
Gate passed; needs a bake (every field tile redraws).
