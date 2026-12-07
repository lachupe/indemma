---
id: "PERF.15"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: ["FEAT.343"]
owner: "Bake reshaping"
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

Updated: 2026-11-21
Commit: ticket only
Implemented: nothing yet
Validation: none
Next action: refine, then measure with the tour
Blockers / unverified: the tour (PERF.1)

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
- A GPU step in the release bake (slice 5).
