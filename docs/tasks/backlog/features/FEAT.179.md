---
id: "FEAT.179"
kind: "feature"
status: "open"
priority: "P2"
area: "water/render"
renamed_from: []
owner: "unassigned"
---

# FEAT.179 — One water: the river sheets and the land's painted water drawn as one body, depth-shaded (no blue film, one colour)
## Goal and scope

The user, 2026-11-01, looking at release 2026-11-01b (104369 River Lhun, 297 Nan Duin): "the water is still just patches of blue
film", "water has 2 colours in the river". Water must read as one body of water: one colour family per water body, shaded by
how deep it is, soft at the shore, with no painted blue film beside or under the river sheets.

Findings (mume-9b, 2026-11-01, read of the shaders, step 1 confirmed at 104369 with the sheets hidden:
~/mume/storage/water-review-1101/split/104369-sheets-hidden.png):
- Two systems draw water at once. (1) The reach sheets, src/runtime/world/shaders/water_reach.gdshader: already depth-shaded from the
  scene depth (hint_depth_texture; shallow olive -> deep slate, opacity 1-exp(-clarity*thickness), wet band, flow streaks, foam).
  (2) The land's own painted water, src/runtime/world/shaders/world_terrain.gdshader (water_color 0.243/0.310/0.341, deep_sea_color, the
  baked water mask with a noise "wander" of the edge, ~line 1399): a flat blue paint. The blotchy light-blue patches are (2)
  showing past or under (1); the dark river is (1). Two colours by construction.
- Confirmed: with the reach sheets hidden, the blotchy blue with pale islands (lower left at 104369) stays: it is the world land's
  own sea/lake paint past the rooms (deep_sea_color, its mask's wander), and the trees standing in it are the world's trees on
  that paint, not the rooms' props. The rooms' river beds under the sheets are a flat grey-green.
- The tidal Lhun and the Gulf are sea reaches (water.json `sea`, FIX.271): sea_color, a third colour.
- water_surface.gdshader (sheets over a room at the bottom of water, MapTerrain) is a fixed-alpha film (0.38-0.7), no depth.
- So "(a) provide depth for the shader from the bake" is not needed for the reaches: the depth texture gives it per pixel. A baked
  per-cell depth (water sheet level minus bed, from water_sheet.bin and the bed) is only worth it for the land paint (2) and for far
  LODs where the depth texture is coarse.

## Plan (to price before starting)

1. Capture the two systems apart at 104369, 297, 900 (hide=water vs land paint) to confirm which pixels are which.
2. One owner per pixel: where a reach sheet covers, the land paints its bed (no water colour); the land paint keeps only the far
   water no reach sheet reaches, in the SAME depth colour ramp (deep_color etc. as shared global uniforms, one palette).
3. One water palette (shallow/deep/sea/marsh) in water.gdshaderinc, read by water_reach, water_surface and world_terrain.
4. water_surface.gdshader takes the reach shader's depth shading (it is a film today).
5. Optional, after: screen-space refraction (SCREEN_TEXTURE offset by the ripple normal) and sky/SSR reflection.
Renderer: Forward+/Mobile only; Compatibility is not a target (decision 2026-11-01): a feature that does not work there gets a
switch, nothing more.

## Acceptance

- At 104369, 297 and 900 the river and its lake read as one water of one colour family, deeper darker; no blue film patches.
- No water colour painted on land outside the water (the user's rule of 2026-10-18 holds).
- Tests guard rules, not looks: water_level_agreement, waterfront, water_depth smokes stay green.

## Validation

Off-screen captures before/after (tools/world_capture.gd, the 15 sites of storage/water-review-1101/) shown to the user; map tier once.

## Decisions and evidence

Screens: ~/mume/storage/water-review-1101/index.html (main vs release 2026-11-01b). Filed by mume-9b from the user's review.

## Handoff / resume

Updated: 2026-11-01, Europe/Berlin
Commit: none
Implemented: nothing
Validation: none
Next action: price steps 2-4 (step 1 done at 104369)
Blockers / unverified: 297 and 900 not split yet
