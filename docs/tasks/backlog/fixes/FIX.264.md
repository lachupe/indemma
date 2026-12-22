---
id: "FIX.264"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.264"
owner: "unassigned"
closed: "2026-10-24"
---

# FIX.264 — Flat smooth stretched faces on the mountain slopes (8187 A Dangerous Road)
## Goal and scope

The user, 2026-10-23, at 8187 A Dangerous Road (screenshot near the player): "The strange flat surfaces". Big flat, smooth
faces with stretched, streaked texture stand in the slopes behind the trail: sheer planes, not rock.

Owner: bake-go (the mountain repairs session), ahead of FEAT.95: the user, 2026-10-23, "Fix the mountain issues asap
inbetween two steps". Pictures: the coordinator's notes folder, user-8187-river-aqueduct.webp and user-8187-flat-faces.webp.

## Acceptance

- No large flat planes on the mountain slopes: cliffs read as rock (broken, textured), not stretched smooth sheets.
- The texture does not stretch on steep faces (no vertical streaks).
- A census of such faces over the mountains before/after (count and places).

## Validation

Desktop: off-screen captures before/after at 8187 (the two views of the user's pictures); the map tier's ground, water and
height tests; one release bake by the coordinator.

## Decisions and evidence

- Found (2026-10-23, desktop storage/tmp/fix263): the land's walls (a step of more than 4 units between two points 2 units apart)
  round 8187: 360 points square, 20633 before the mountain rounds (69c03f197, rebaked), 28577 on main (+38 %); over 12 units 373
  and 516; 1200 points square 108731 and 133245. Almost none lie on a cut (cuts.bin: 1146 and 1150). They hug the mountain rooms'
  rects: mountains round 3's falls (4f2cde251, FALL_REACH 0.15..0.4 cells: a 9-20 unit drop over two or three points, a sheer
  plane) and the rect skirt (SKIRT 0.06..0.35). Beyond ring 0 the land is drawn every 4 or 8 points, so such a wall is one
  smooth slanted sheet with the picture stretched down it: the user's "strange flat surfaces" (ms_facing() only mends ring 0).
- Fix (fix/263-264-mountain-banks): the falls come in over 0.9 cells (FALL_REACH 0.15, 0.9, 1.4, 2.3) and their faces are broken by
  the crags' noise (FALL_CRAG 4 units, strongest half way down); the skirt over 0.7 cells.
- Trial 1 (5c51a76b7): the wall census barely moved (28577 to 28283 at 360 square), and the streaks stayed. The pictures, not the
  walls, made the user's "flat surfaces". Three causes, each shown by an off-screen capture against main at the merge (acd3f3028)
  on the same world (desktop storage/tmp/fix263, sheets sb-, sr-, sl-*, crop3.jpg at near-n):
  1. The land bake (main, 2026-10-23, the laptop's frame cost): ring 0 draws its colour from textures baked from above in square
     chunks; on a face steeper than about 30 degrees those texels are drawn out down it, the chunk's or level's edge a straight
     outline across the rock. Only a cut's face (ms_facing()) was laid live. Fix: a steep face (the smooth normal's or the
     drawn triangle's) is laid live too (world_terrain.gdshader, LAND_SAMPLED).
  2. A room's ground (room_colour(), pictures by world_xz) kept 55 % on rock and a room of water all of its colour: on a sheer face
     inside the room's cell the room's picture streaked, its cell's outline a straight edge, and a river room's colour climbed the
     bank's wall in teal (since the marsh release's world). Fix: on a sheer face a room keeps CLIFF_ROOM_SHARE, a water room too.
  3. The rock's projection followed the smooth normal past ring 0 (ms_facing() is ring 0 only). Fix: ms_projection(), the drawn
     triangle's facing for the projection only, in every ring (the light keeps the smooth normal: no facets).
  After all three the wall at near-n reads as one rock face with its strata, no stripes, no teal; above-w/e and near-s unchanged
  elsewhere.

## Shipped-world check (2026-10-24)

Main d1161d94e's data/world (desktop storage/tmp/fix262g/main r8187-near-n, near-s, eyes; sheets s-8187-near-*.jpg):
partly. The wall behind the trail now reads as rock with strata, no vertical streaks (before: streaked). Still smooth: the
mounds by the player (near-n foreground, eyes) are big smooth planes with straight ridge lines (one a triangular facet), and
the eyes view's near ground is a smeared, blurry face (the land bake's resolution near the camera). The census of faces
not run. Left open for the user's look.

- 2026-10-24, the user on the captures (https://claude.ai/artifact/NNwU7aqfAjhgomJn84EpGA): "The mountains are also okayish." Closed; the smooth planes on the mounds by the player stay for the mountain look work (FEAT.91 packages 10 and 14).

## Handoff / resume

Updated: 2026-10-23
Commit: fix/263-264-mountain-banks fc74f1300
Implemented: the three shader fixes (record); the falls over 0.9 cells with crags, the skirt over 0.7 cells (bake)
Validation: captures against main at the merge on the same world (sb-, sr-, sl-*, crop3.jpg) and trial 3 (t3-*.jpg); gate as FIX.263
Next action: the coordinator's release bake (lands with FIX.263)
Blockers / unverified: the steep faces laid live cost the laptop some frame time on mountain views (LAND_SAMPLED), not measured;
the wall census barely changed (28577 to 28338): the walls along mountain rooms' rects stay, now drawn as rock
Proposed TODO / changelog text: FIX.264: no streaked flat faces on the mountains: a steep face takes the rock live (not the land
bake's top-down texels), a room's ground and a river's colour stay off sheer faces, and the rock is laid by the drawn triangle's
facing in every ring.
