---
id: "PERF.33"
kind: "perf"
status: "done"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted land, water, doors list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# PERF.33 — ground cover as precomputed textures: a pack of variations instead of the live cover shaders
Depends on: PERF.1 (the load test tour)
## Goal and scope

The ground cover and its clutter (cover_ground.gdshaderinc, cover_clutter.gd, place_cover.gd) are worked out live in shaders and code. Idea (the user, 2026-11-21): run the shaders offline to make variations (field, clover, a trail from south to west...), code the wanted combination as parameters, hash them to a stored texture, and only apply it in play. To weigh: how many combinations the map really uses (at most one per room, ~29k), the pack's size (a 256 px texture compressed is ~64 KB: 29k would be ~1.9 GB, so variations must be shared), the seams between rooms, and what the land bake (LandBake) already does at run time.

## Acceptance

- The replaced or new pieces in use; the looks at least as good (pictures, the user's eye).
- Per tour view: build time per room, nodes, draw calls, triangles and GPU ms before and after.

## Validation

The load test tour (PERF.1) before and after, on the ThinkPad and on arch; quick gate.

## Decisions and evidence

A design call for a Fable adviser before any code: count the map's combinations first.

## Discussion of 2026-11-21 (the user and Claude)

Two ways, both with the trails and roads as a layer of their own on top (today's road shader limited to its strip, or
road texture strips along the line), so a trail never needs a texture of its own:

1. **Shared centre pieces, shipped, with a live seam shader.** One texture per cover combination, keyed by the
   combination itself, never the room's id: the room's cover code without the trail (base kind, state, accent, edges,
   whatever else the code holds; e.g. field + thicket + worn). Two rooms of the same key share it; where a key has a few
   variants, a hash of the position picks one, and a turn or mirror hides repeats. The seams are blended live in a band
   along each side only: own texture against the neighbour's along a noisy, wandering line (no grid lines), 2-4 reads
   there and one in the middle, far cheaper than today's per-pixel work. Disk: the number of distinct keys x ~64 KB.
2. **Per room, computed in play, memory only.** When a room is built, its finished cover with exact seams is computed
   once into a texture (as LandBake does for the land) and kept while the room lives. Nothing on disk; ~256 KB a room
   at 256 x 256 uncompressed, ~75 MB for ~300 built rooms; the cost paid once per room instead of every frame. Shipping
   such textures for every room instead would be ~1.9 GB (29k x ~64 KB): not that.

Today's shader: every pixel reads the room's code and looks up dozens of rows in the cover tables (cover_codecs.gd,
the cover_tables texture since FIX.572): BASE 31 kinds, STATE (tint, desaturation, char, dry plants), ACCENT 25 kinds
(layer, far tint, strength, mask scale, density), LAYER 28 picture layers, ROAD 15 surfaces x 4 conditions, FLOOR,
PEOPLE (paving), ROCK, ROCK_TINT 8, WARP, PATCH, FADE, CROP_ROW, EDGE 4; then mixes picture layers with noise. That
mixing per pixel is what both ways compute ahead.

First step: count the distinct cover codes (without the trail) the map really uses; that decides how big way 1 is.
Then the Fable call between the two (or both: way 2 near, way 1 far). The user: "a rather great almost last
optimization".

## The count (2026-11-21, data/world/cover.json of the current bake: 19,106 rooms with a cover record)

Distinct keys (trail and road left out), and how many keys cover half, 80 % and 95 % of the rooms:

| key | keys | 50 % | 80 % | 95 % |
|---|---|---|---|---|
| everything: all base kinds, accents, state, variant, desolation, patch | 5,650 | 139 | 1,829 | 4,695 |
| without desolation | 4,128 | 112 | 923 | 3,173 |
| without desolation and patch | 2,931 | 47 | 429 | 1,976 |
| main base kind + accents + state | 1,467 | 12 | 83 | 573 |
| main base kind + state | 138 | 6 | 21 | 48 |

With base shares rounded to 0.1 it is 6,596; with the region mix 12,381 (that one splits nearly every room). The most
used: grass growing 713 rooms, leaf litter 559, grass 410, gravel 333, tall grass growing 300, grass with bushes 263.
Desolation has 1,751 distinct values on its own.

Reading: a long tail. The ground underneath (main base + state) is a tiny set, 138 keys; accents, desolation and patches
make the tail. So way 1 fits as layers: the ground from a small shipped set (~140-600 textures, ~10-40 MB at 64 KB),
accents and desolation drawn over it as their own cheap layers (as the trail is), or the tail done by way 2 in play.

## Paired with PERF.15

The full Fable review of the floor's shader (PERF.15) decides this ticket's way with it: the review weighs the shader
as it is against the ground worked out ahead. The user, 2026-11-21: "main plus state is actually real strong"; the
fear is load times and GPU memory, not disk. With main ground + state: 138 textures, ~6 MB at 256 px (~100 MB at
1024 px) as one texture array read at the start; a room carries one index (cover.bin already holds a code per room).
Rooms without cover (10,885 of 29,991): indoors 2,823, tunnels 2,012, caverns 1,904, water 1,630, city 1,042,
underwater/shallows/rapids 267 by design; ~1,200 outdoor ones (forest 352, field 346, road 256, ...) most likely in
instances or local spaces, not checked. Later: cave floors in the same scheme with a cave kit and baked cave systems;
city keeps its kits; indoors and water stay special (the user).

## Clarification and code check, 2026-12-08

The user clarified: "To have possible combinations of textures precalculated and shader would just load a room
shader-type-number and land this texture, plus do the corner magic as today" and "Bake would be offline procedure,
preparation before runtime". This restates the shared-combination option above; it is not a request merely to repack
the existing 28 source textures, and an existing texture array is not a reason to reject it.

[Code and feasibility check](../../../perf/rendering-proof-2026-12-07.md), section 10: cover_read ranks and decodes
neighbouring mixtures per pixel; gs_ground samples several layers and scales; the current LandBake still compiles and
evaluates the large producer in play. A small runtime shader indexing offline composite material data can remove both
material evaluation and compiled graph complexity. GPU-ms and compile-time savings are not yet measured.

A fresh read-only census of the current baked cover data finds 19,067 records: 122 dominant-base/state keys, or 138
including variant; 4,652 exact-base/state/variant keys; 9,919 with accents, patch and desolation; 17,007 with region.
These are input-key counts, not a finished texture census. Shared recipes, independent route/spatial masks and a small
edge/corner consumer are a viable direction to evaluate; preserve height-based seams, fine detail, sharp barriers,
weather and steep-face appearance. The shader-type number should index texture data, not create a shader per recipe.
Include normal/height channels and mipmaps in residency estimates. A 256-square room-wide texture alone may lose
close-up detail. The earlier count is historical and its memory estimates need the chosen imported formats.

No implementation or new design approval is claimed. PERF.15's assigned owner and the required advisory review stand.
The user's intended offline preparation and the evidence were sent through the shared performance channel.

The follow-up [rendering map](../../../perf/land-shader-map-2026-12-08.md) diagrams the eight world rings, runtime cache,
separate floor renderer and proposed offline consumer. It distinguishes includes, compile-time variants and actual
overlay passes. The user reports a >16-texture shader failure on a Radeon Pro 5300M Intel Mac; the exact backend/error
was subsequently found in newer main's FIX.996: Vulkan timed out after compiling, while Compatibility crashed in its
driver translator. The separate Compatibility binding-budget problem still needs runtime verification. Count bound
images, sampler states and array layers separately, include engine bindings, and validate
the replacement on that Mac. A local road overlay is a candidate; a full terrain redraw for each material layer needs
its own bandwidth/draw-cost comparison.

## Handoff / resume

Updated: 2026-12-08
Commit: ticket only
Implemented: nothing yet
Validation: code paths checked; current input-key census recorded in the linked study; no replacement shader timed
Next action: PERF.15's owner evaluates the offline recipe consumer with the advisory review, then paired views and tour
Blockers / unverified: resulting look, exact recipe set, imported memory, cold compile time and runtime GPU saving

## Refresh 2026-12-22

Check the premise first: the full land shader this wants to replace is gone. The land and its cover are baked into levels and read from them, there is no second drawing in play (docs/current/performance.md, docs/current/ground-and-ways.md). What is left to gain is the cost of making those levels.

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted land, water, doors list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
