---
id: "FEAT.634"
kind: "feature"
status: "done"
priority: "P2"
area: "presentation/graphics"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Street flags look smaller against the same person and buildings, with distinct joints and relief."}
topic_plan: "docs/plan/visuals-track.md"
fast_check: "Compare the flag dimensions and unaffected layouts, check shader inputs"
deep_check: "Bree at walking and playing distance, square, rain, zoom and GPU terrain draws"
implementers: ["01a27933-e09a-7701-89c7-569e1def750d"]
landed: "a280824d171e 2026-12-16"
visual_proof: {"landed": "a280824d171e 2026-12-16", "pictures": ["<keep>/finds/after-pictures/FEAT.634/f7dc49d1248a198904600bd7de3c76cd4f19d011f10c92c2ff324667caafeb15-2026-12-19-117089-play-north.png", "<keep>/finds/after-pictures/FEAT.634/4afd803239bc8af8616911f59f84b5024cbf21c34c46a190c11e216a18b67c6f-2026-12-19-117089-play-south.png", "<keep>/finds/after-pictures/FEAT.634/7ba72557c799bf8f00abcfb2ae3b4e7901827e38e274b98e3d41c2ad9fe13cf8-2026-12-19-117089-overview.png", "<keep>/finds/after-pictures/FEAT.634/cb7a71972f5c183619b1fed4518e1a2d309821b511359eee9237ff1f18b6ce71-2026-12-19-117089-close.png", "<keep>/finds/after-pictures/FEAT.634/7c21ec7eb964f07e9278e92fe8c463b32ae6df046311dc35e550d48c7715c878-2026-12-19-117078-play-north.png", "<keep>/finds/after-pictures/FEAT.634/44d42d870c35239b799a735743db044d14eb7a4db30f505caf930cd8d29a0709-2026-12-19-117078-play-south.png", "<keep>/finds/after-pictures/FEAT.634/063b567c9b67faea7c9d007117043b46bffda100357388c8db4f24ef149f308d-2026-12-19-117078-overview.png", "<keep>/finds/after-pictures/FEAT.634/0339749e778a0ce4aa324ece5aac8f659055f97de1168c60f2c93093204ffdf3-2026-12-19-117078-close.png"], "scope": "022f3d76159a4cb58968b91fd290fb90e1859e20c1d263217f1e3b823f049701", "condition": "Street flags look smaller against the same person and buildings, with distinct joints and relief.", "head": "4f5aab19aeafeeb2743d05c18a6aaffc008c9e26", "reason": "yes: in Bree 117089 (117089-close) and 117078 (117078-close) the street flags are small against the figure (about four flags to its height) and the lamp posts, with clear joints and some relief; the overviews show the same fine paving against the houses"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FEAT.634 — Scale town paving to people and buildings
## Goal and scope

Advanced Graphics, 2026-12-15. The user on the FEAT.632 walking image: “the stones seem too big, compare to the person and the houses. They are usually smaller.” The user also requested a detailed handover for another model attached through the new tools. See ADR 0385. This follows the hand-laid courses in [FEAT.630](FEAT.630.md) and the broken corners in [FEAT.632](FEAT.632.md).

The reported floor in Bree 117089 is terrain 3, floor 0. A paved road crossing this floor uses the floor flags, even though its road style is 3. Changing only the 25 × 20 cm setts would miss this picture. The starting flag dimensions are 64 × 46 cm before splitting and jitter, compared to the 1.7 m figure. The same layout also draws marble, tile and dwarven land cover.

Fact and owner: world.town_ground in terrain_body.gdshaderinc selects a layout. road_stones.gdshaderinc owns the dimensions and relief, shared with the world via land_way.gdshaderinc.

## Acceptance

- Smaller street flags are visible at the same camera and resolution against the unchanged figure, lamp, gate and house. Keep the hand-laid courses and broken patches.
- Match room streets and their land counterparts, including broken flags. Scale joints, wear and parallax with the stone. Preserve specialty floors, existing smaller setts and country stones (ADR 0076).
- Preserve Fine ground, zoom readability, street widths and the texture input limit (ADR 0293). Check the material with and without rain.

## Validation

Capture rooms: 117089 117078
Compare walk, paving, square and zoom with FEAT.632. Draw room and both world paths on Mobile and OpenGL. Check the underlying stone fields against their parent for the unaffected layouts. Run the shader input, room materials and shader checks.

## Decisions and evidence

The implementation at `c432587b15` uses 58% of the earlier length and width. A nominal street flag is now 37.1 × 26.7 cm before jitter and splitting. This gives about 6.4 courses per 1.7 m laid on the ground, previously 3.7. The relief depth falls from 6 to 3.48 cm. Cell indices and masks use the smaller world spacing. Local distances and pixel footprint convert back to the original flag proportions for the shared wear calculation. The surface grain and damp patches stay world anchored. Tile, marble and dwarven land cover still request the original slab layout. Existing sett and fieldstone dimensions are unchanged.

The same walking view now puts several flags between the player's boots and the lamp plinth. The gate and building remain readable over a more finely divided street. The oblique view also exposes the existing untextured yard behind the hedge. The finer joints still carry substantial contrast at size 24. Inspect them in motion on target hardware. The sampled frames alone cannot rule out aliasing.

| Forward+ view | Previous median / p95 GPU ms | Smaller flags median / p95 GPU ms |
| --- | ---: | ---: |
| Walk | 10.44 / 10.88 | 9.07 / 9.59 |
| Paving | 7.86 / 9.45 | 7.00 / 19.97 |
| Square | 8.57 / 16.59 | 7.44 / 8.44 |
| Rain | 7.76 / 19.16 | 7.01 / 8.86 |

The revised walking view measured 8.59 / 18.72 ms with Fine ground off, 9.61 / 9.83 ms after restoring it. The slower paving tail and differences between repeats warrant a longer isolated run before making speed claims. Terrain variant compilation took 30.5 s versus 35.6 s previously. Startup memory was 7.3 versus 6.9 GB, including 3.4 GB attributed to Godot in both runs. Cache and streaming conditions vary. Both capture logs report 22 ObjectDB instances at shutdown. The shader inventory matches the parent in all 135 combinations. The ten input tests passed. No added samplers, texture fetches or rendering passes.

The focused probes in `<storage>/visuals-poc/scale634/draw.gd` passed 23 checks per renderer on Mobile and OpenGL Compatibility using the desktop GPU. Both drew terrain_land, world_terrain_bake and world_terrain_sampled. In a 3.2 × 2.56 m patch the number of grid cells including partial edges rose from 38 to 103, with 10 rows instead of 6 before individual splits. The seven original layouts matched the parent byte for byte in height, face coverage and edge images at both wear extremes. The new street variant differed from the old slab in both cases. This focused test leaves the earlier full Compatibility timeout, low-end hardware, room-to-land travel, other culture floors in game and independent visual verification open.

## Handoff / resume

### Start here

This is the detailed pickup for the **Improving visuals track**, requested by the user on December 15. Use the board handoff to find the tested commit, then check the current branch and ticket stages. Read [Advanced graphics](FEAT.624.md), [shared acceptance](../../../plan/visuals-track.md#topic-acceptance) and the [technique guide](../../../plan/graphics-techniques.md). The user wants an expressive, living, hand-painted atlas of Middle-earth. The current task is ordinary in-game rendering. **Atlas work is paused by the user.** There is no video task.

- [FEAT.625 lighting controls](FEAT.625.md) and [FEAT.629 scanned ground detail](FEAT.629.md) are on main. Keep the existing Graphics controls and catalogue texture lifetime. Do not revive the discarded global cache. Earlier atmosphere, lamp, material, facade, terrain and camera work still needs whole-scene acceptance.
- The user liked [FEAT.630 hand-laid courses](FEAT.630.md) at `ab49e17c3c` and requested more work. [FEAT.632 partial stones and contact shading](FEAT.632.md) at `3d4c274443` followed. The user spotted oversized flags in that follow-up. FEAT.634 corrects scale. Do not count the earlier positive reaction as acceptance of the later versions.
- The three paving changes are on successive branches. The coordinator asked that the first two stay frozen. Check `git merge-base --is-ancestor <tip> origin/main` after fetching and check the board for review and package status. The newest branch includes both ancestors. If still pending, coordinate a single stage 8f bake and independent review of the whole stack. No separate worker bake. For any further edits use a fresh branch from the verified baseline. Avoid changing the shared checkout.
- Treat the camera, player and real architecture as references. Keep roads straight enough to read yet uneven at the joints. No periodic displacement. Do not stretch the entire ground texture to change a stone. Keep the same world location through cell selection, edge masks, shading and parallax. The changed spacing necessarily redistributes individual missing stones.

### Reproduce the comparisons

Use the shipped world in an isolated off-screen run. Follow current slot and package rules. The scripts and original PNGs are scratch evidence under `<storage>/visuals-poc/`. Inspect the script before reuse and give a new trial its own output directory. Capture console fixed step 30 Hz, Forward+ Enhanced, 1440 × 900, scale 1, hidden HUD for the matched views. Repeat with the normal HUD to check readability. A 40-frame settle precedes 72 viewport GPU readings per view. Recheck the live settings and rendered material (especially floor kind and maps) in the log. NPCs and streaming vary.

| Question | View and evidence |
| --- | --- |
| Do the stones fit the person? | Clear 12:30, `#view walk:117089:orbit:32:0.42:6`. Compare `wear632/trial2/walk.png` and `scale634/revised/walk.png`. Use the figure's boots and the lamp plinth. Compare `simple.png` and `restore.png` for Fine ground. |
| Does the street fit the building? | `#view street:117089:orbit:28:0.59:14`, same folders, `paving.png`. The new `facade.png` uses 12:0.39:16. Check the gate and thresholds, and the change to dirt. `rain.png` uses the street view at 17:00. |
| Do the joints shimmer? | `scale634/ground.gd` runs a 90-frame size 6 → 24 zoom from walk. Check `zoom10.png` through `zoom90.png`. Repeat slowly in both directions with rotation and observe intervening frames before declaring motion stable. |
| What did SSAO change? | `#view near:117078:orbit:44:0.48:9` and `#view start:117078:orbit:28:0.60:22`. In `wear632/trial/` compare `contact-off.png`, `contact-old.png`, `contact-on.png`, `contact-strong.png`. FEAT.632 records the sample regions. Use `wear632/first.gd` for the four-way test. |

### Recommended next feature — cast shadows

First isolate two symptoms. The stipple behind the figure, lamp and signpost and the thin black seam under the fountain survive switching Contact shadows off. Their causes are unproven and could differ. The moderate SSAO profile helps the gate. The strongest trial crushed the fountain foot. Keep that evidence separate from the cast-shadow test.

1. Reproduce in a new scoped ticket using the previous two cameras. Hold everything except **Sun shadows** fixed. Capture On → Off → On with Contact shadows off, followed by the same comparison with contacts on. Check actual `sun.shadow_enabled`, `environment.ssao_enabled` and the selected light path. Measure still edges and the same slow orbit. A seam that remains with both off calls for inspection of geometry and materials before tuning light.
2. Follow `GraphicsDialog.picked` through `src/runtime/app/main_menu.gd` to `src/runtime/render/map_lighting.gd`. Inspect `set_sun_shadows`, `lay_cascades`, `shadow_reach`, `shadow_for_height` and `refresh_lighting`. If the stipple tracks the sun, compare two versus four cascades at fixed scale, then the active shadow filter, blur and bias separately. Inspect caster opacity and fade state on the figure and post. Check low sun, overhead sun and camera movement. Reject floating feet, doubled edges, new wall leaks, and sudden changes at split distances.
3. For a persistent fountain seam inspect the actual drawn basin, its ground intersection and underside from two angles. Start with `data/props/rules.json` and the `fountain_basin` entry in `src/shared/rooms/nature_kit.gd`. Verify which mesh is present before editing anything. Check another prop on a slope. Avoid a room-specific offset or painted shadow.
4. Keep affordable fallbacks. `GraphicsSettings.lighting_for` and `apply_lighting` own the effective options. Classic and explicit Off must survive preset changes and reopening Graphics. Check Balanced and Full at the same internal scale first, then at their actual costs. Report GPU median, p95, memory, startup and remaining artefacts separately. Test Mobile and Compatibility on the paths they support. Use ADRs 0293 and 0372.

### After shadows, in suggested order

- **Bree surfaces and composition.** Inspect the abrupt bare yard and rectangular patches behind the hedge in the wide shots. Identify the ground owner and check the current bake and the building boundary first. Keep dirt, grass, thresholds and roads distinct. Compare the gate in both travel directions. Coordinate with [FEAT.633 city kit](FEAT.633.md). [ADR 0382](../../../adr/0382-build-the-prancing-pony-at-bree-scale-and-use-its-look-across-bree.md) supersedes the earlier Pony model-retention instruction. The five rooms stay at town scale. The building is a style reference. Proofread [Bree](../../../plan/bree-art.md) and [the Pony](../../../plan/prancing-pony-art.md) against room descriptions before dressing. Keep real entrances and sightlines. Work in focused rounds with room for player observations.
- **Evening lighting and materials.** Compare clear noon, damp dusk and night. Guide the eye to the entrance with selective window light and restrained spill. Preserve actual darkness, carried light, readable routes and the player's silhouette. Check material scale, wet crowns and rougher joints before adding reflection cost. Use one controlled change per comparison. See FEAT.624 for the later bounce, sky visibility, vegetation and water experiments.
- **Only when the user resumes atlas work.** [FEAT.626 optional terrain trial](FEAT.626.md) is already present. Start outside Bree at 117097. Keep it in the main world beyond bird’s-eye distance. Keep real 3D height, occlusion and picking. Strengthen roads, trails, rivers, settlements, forests and plains from actual terrain. Retain colour and detail with restrained ink and paper. Check the transition both ways, including entry into Bree. [Living atlas](../../../plan/living-atlas.md) records the first trial. [Rivendell](../../../plan/rivendell-art.md) records the private reference, High Moors 7491, the gorge and the limited height samples. Preserve the drops, shelf and hidden valley. Measure what the existing height data can express before proposing extra points.

## Verification 2026-12-19: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/FEAT.634/f7dc49d1248a198904600bd7de3c76cd4f19d011f10c92c2ff324667caafeb15-2026-12-19-117089-play-north.png
- <keep>/finds/after-pictures/FEAT.634/4afd803239bc8af8616911f59f84b5024cbf21c34c46a190c11e216a18b67c6f-2026-12-19-117089-play-south.png
- <keep>/finds/after-pictures/FEAT.634/7ba72557c799bf8f00abcfb2ae3b4e7901827e38e274b98e3d41c2ad9fe13cf8-2026-12-19-117089-overview.png
- <keep>/finds/after-pictures/FEAT.634/cb7a71972f5c183619b1fed4518e1a2d309821b511359eee9237ff1f18b6ce71-2026-12-19-117089-close.png
- <keep>/finds/after-pictures/FEAT.634/7c21ec7eb964f07e9278e92fe8c463b32ae6df046311dc35e550d48c7715c878-2026-12-19-117078-play-north.png
- <keep>/finds/after-pictures/FEAT.634/44d42d870c35239b799a735743db044d14eb7a4db30f505caf930cd8d29a0709-2026-12-19-117078-play-south.png
- <keep>/finds/after-pictures/FEAT.634/063b567c9b67faea7c9d007117043b46bffda100357388c8db4f24ef149f308d-2026-12-19-117078-overview.png
- <keep>/finds/after-pictures/FEAT.634/0339749e778a0ce4aa324ece5aac8f659055f97de1168c60f2c93093204ffdf3-2026-12-19-117078-close.png

## Independent review

Reviewer: session 01a27bd1-c990-7730-b2b5-88691f389d0b, 2026-12-15. Judged SHA: a280824d17. That is the landed commit. Verdict: PASS before the bake; shimmer in motion, room-to-land travel and a low-end run stay open. Original: status board, message 680d767e58d3, from the reviewer.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
