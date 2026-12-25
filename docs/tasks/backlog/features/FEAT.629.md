---
id: "FEAT.629"
kind: "feature"
status: "done"
priority: "P2"
area: "presentation/graphics"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Roads show finer texture without seams, double joints, wet glare or interference with special floors", "scenario": "Fine ground switches off and the procedural treatment remains usable"}
topic_plan: "docs/plan/visuals-track.md"
fast_check: "Room material and shader input checks with Fine ground on and off"
deep_check: "Compare fixed Bree views, including rain, from close range through the distance fade with GPU measurements"
implementers: ["01a27933-e09a-7701-89c7-569e1def750d"]
landed: "92e12a19ff80 2026-12-15"
checked: {"scenario": {"condition": "Fine ground switches off and the procedural treatment remains usable", "landed": "92e12a19ff80 2026-12-15", "evidence": "Bree 117078 at orbit 44/0.48/9, Forward+ on 075484b83b including 487875cc48. Graphics dialog On, Off, On gave live fine true, false, true with maps bound and no material overrides by the probe. Off removed soil grain while ruts, paving joints and the figure stayed readable. Grain returned on reactivation. See <storage>/visuals-poc/ground629/coord-0dca/bree/{godot.log,on-base.png,off-base.png,restored-base.png} and scoped.gd one directory up. Independent visual review remains open."}}
visual_proof: {"landed": "92e12a19ff80 2026-12-15", "pictures": ["<keep>/finds/after-pictures/FEAT.629/0d39cc811b83345dcb1b988548a92853c55f9844df2529a323e2abaf64945c90-2026-12-19-117078-play-north.png", "<keep>/finds/after-pictures/FEAT.629/072bbb95d2620683640c00353ff172e56a54c974622596443bf721a14f28b5fe-2026-12-19-117078-play-south.png", "<keep>/finds/after-pictures/FEAT.629/8cf832e24e27238fe76cbf59039181af17e60a9f29c26433594af1516d612f59-2026-12-19-117078-overview.png", "<keep>/finds/after-pictures/FEAT.629/924d26bb2dfa7857ea43b02012227328d2df01dc79c405c3105c0fbf0b6d9139-2026-12-19-117078-close.png", "<keep>/finds/after-pictures/FEAT.629/6d4936ba87efd7c19e20555725015af8c233e3a055a224dba4e077bb6ac6787b-2026-12-19-117089-play-north.png", "<keep>/finds/after-pictures/FEAT.629/1d047b705f40be409fa18c13bc7446c76bf07905f7453c4c26a0f3937282fc42-2026-12-19-117089-play-south.png", "<keep>/finds/after-pictures/FEAT.629/eb78f4cd6fda07ea26c20a04c63b9e9cecd41f0c9e12f96952cc2a7304af8779-2026-12-19-117089-overview.png", "<keep>/finds/after-pictures/FEAT.629/5364e6008d44908ff974941ada2dd33772532907e2d3ab61e68f08ea31a69914-2026-12-19-117089-close.png", "<keep>/finds/after-pictures/FEAT.629/82eb962d16b1285740f5e417e27b892f11ff71771cbcb2188470db122795b7b3-2026-12-19-117079-play-north.png", "<keep>/finds/after-pictures/FEAT.629/d6aad6e056f244d850a48ea451e001a205b2d4311cd807b95c548dc966bbfe55-2026-12-19-117079-play-south.png", "<keep>/finds/after-pictures/FEAT.629/6a605f1e0a89109f4998ea3e94017d753d0ab0542b0a482e74a334f139674db9-2026-12-19-117079-overview.png", "<keep>/finds/after-pictures/FEAT.629/6f9c9a1cb1ede243287c9f0a957c62d1867519e6ba6babc74b67d01b6b3430c3-2026-12-19-117079-close.png"], "scope": "83febabfb4293c6acf0836842290fd230215be09d50f781c9efa1395808e7354", "condition": "Roads show finer texture without seams, double joints, wet glare or interference with special floors", "head": "4f5aab19aeafeeb2743d05c18a6aaffc008c9e26", "reason": "yes: Bree paving (117089-close, 117078-close) shows fine stones with clean single joints and no glare; the earth crossing in 117078-close has fine grain with soft edges into the paving, no seam; 117079's plank floors are untouched (117079-close). Note: the far pale dirt streets in the play views stay smooth at that distance"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FEAT.629 — Fine ground in local spaces — scanned materials on paths and paving, with a matched Bree comparison
## Goal and scope

Advanced Graphics, 2026-12-15. “Ok, lets pause the atlas work for a moment.” “What can we do with the ground shader? You proposed to use actual proper textures. Can we POC and possibly land this?”

The [advanced graphics epic](FEAT.624.md) covers both terrain and street materials. The world already uses the [ground pack](../../../../assets/ground/README.md). This trial reuses its scanned albedo, normal and occlusion maps on the room shader's earth, gravel and stone. Leave the distant atlas, land bake, layout, routes and the separate FEAT.259 instance terrain work alone. Keep the existing Fine ground switch. Preserve country fieldstones and urban paving (ADR 0076) and stay within 16 samplers (ADR 0293).

Fact and owner: world.town_ground in terrain_body.gdshaderinc. Keep the floor kinds and the road styles already chosen. Reuse the same arrays as the land renderer.

## Acceptance

- Compare the same camera and light with only the new contribution switched off and on. Fine aggregate and soil should read at walking distance without obscuring ruts, paving joints, the figure or authored tint.
- Keep sample coordinates continuous across room boundaries. Ease detail out at small screen footprints. Keep culture floors, boards, water, snow and puddles readable.
- Fine ground Off, a missing pack and Compatibility retain the procedural treatment. Avoid a new pass, second pack, per-frame loads and changes to the terrain mesh.
- Record warmed GPU times with the picture comparison before deciding whether to submit the change. The first look and independent verification stay open.

## Validation

Capture rooms: 117078 117089 117079
Run room_materials_smoke, shader_compile_smoke, graphics_settings_smoke and tests/test_shader_inputs.py. Compare dry, wet, near and pulled-back views with the same room and real Graphics states.

## Decisions and evidence

Use fine grain over the existing joint pattern so the scanned detail cannot draw a competing set of seams. Retain the existing height-derived stone relief and use the pack's normal and occlusion channels for small-scale texture. The pack has no roughness channel.

### Bree comparison, 2026-12-15

The room material shares the world pack's validated colour and normal arrays. It samples continuous map coordinates and uses the existing parallax position on stone. The grain fades from a pixel footprint of 0.035 to 0.11 map units. The land floor has five texture inputs on Forward+ and Mobile, three on Compatibility. No new pass, pack or bake.

See `<storage>/visuals-poc/ground629/ground.gd` and `run1/` beside it. In each PNG pair, `base` disables the new contribution alone and `scan` enables it. Both have Fine ground on. Forward+, Enhanced, 1440 × 900, scale 1.0, same light and camera per pair. Each reading follows 40 settling frames and measures 72 viewport GPU frames. Values are median / p95 in milliseconds from `run1/godot.log`.

| View | Base | Scan | Observation |
| --- | ---: | ---: | --- |
| square, 117078, size 22 | 6.93 / 7.01 | 7.24 / 15.48 | The bare patch by the gate has visible grit. Both wheel tracks still lead past the fountain. |
| close, size 9 | 7.23 / 12.79 | 8.03 / 13.83 | Small stones and uneven earth replace a smooth tan surface. |
| high, size 105 | 8.38 / 16.84 | 8.79 / 17.23 | Mean absolute difference per channel across the frame falls below 0.4 out of 255. |
| street, 117089, size 14 | 8.42 / 13.78 | 7.49 / 13.34 | Mineral flecks sit within the existing blocks. One set of joints remains visible. |
| rain, same street at 17h | 7.49 / 7.54 | 8.46 / 13.93 | Wet paving stays dark without a second highlight pattern. |
| inn, 117079 | 5.90 / 12.48 | 5.98 / 12.46 | The lit boards keep their finish while the outdoor stone changes. |

The Graphics picker switched Fine ground off (`close-low`, 7.13 / 12.53) and back on (`close-return`, 7.56 / 13.37). Live scene draws varied between samples. Turning only the scan off again in the square gave 7.25 / 13.20. Treat these as short observations. They cannot establish a stable speed difference or a mobile device budget. The capture exited successfully with a warning about 22 ObjectDB instances at shutdown.

The earth is the clearest improvement. Submit the material change with the existing switch. The straight cut in the ruts just below the figure and the abrupt change in paving toward the east occur in both versions. Sent those comparisons to [the road junction task](FEAT.613.md) for its outstanding visual check.

### Renderer checks

Room materials passed 202 checks on the default path and 192 on headless Compatibility. Mobile drew all 50 shaders off screen, 91 checks. The full Compatibility draw run hit the chosen 250-second limit without logging a shader error. The headless Compatibility parse passed all 91 checks. Compared all 45 file variants from `tools/shader_inputs.py` with the parent of 8314a543e0 after preprocessing and ignoring whitespace (`compare_gl.py` and `compare_gl.log` beside the capture script). Compatibility had zero changed variants. Only `terrain_land.gdshader` changed on Mobile and Forward+.

The targeted Compatibility draw passed all three checks with the real OpenGL driver (`terrain-gl_compatibility/godot.log` beside the capture script). The full suite timeout remains separate.

The first package gate rejected a global texture cache under ARCH.27. The world now hands the validated texture references to its own catalogue on configuration, including when reusing existing terrain rings. Rooms read their own catalogue during attachment. The material test checks that a second catalogue stays independent. The shader is unchanged.

## Handoff / resume

2026-12-15 Europe/Berlin. Candidate on feat/ground-material-dec15. First user look and independent verification remain open. Snow, special culture floors, a dedicated gravel road and actual mobile hardware were outside the Bree comparison.

## Verification 2026-12-19: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/FEAT.629/0d39cc811b83345dcb1b988548a92853c55f9844df2529a323e2abaf64945c90-2026-12-19-117078-play-north.png
- <keep>/finds/after-pictures/FEAT.629/072bbb95d2620683640c00353ff172e56a54c974622596443bf721a14f28b5fe-2026-12-19-117078-play-south.png
- <keep>/finds/after-pictures/FEAT.629/8cf832e24e27238fe76cbf59039181af17e60a9f29c26433594af1516d612f59-2026-12-19-117078-overview.png
- <keep>/finds/after-pictures/FEAT.629/924d26bb2dfa7857ea43b02012227328d2df01dc79c405c3105c0fbf0b6d9139-2026-12-19-117078-close.png
- <keep>/finds/after-pictures/FEAT.629/6d4936ba87efd7c19e20555725015af8c233e3a055a224dba4e077bb6ac6787b-2026-12-19-117089-play-north.png
- <keep>/finds/after-pictures/FEAT.629/1d047b705f40be409fa18c13bc7446c76bf07905f7453c4c26a0f3937282fc42-2026-12-19-117089-play-south.png
- <keep>/finds/after-pictures/FEAT.629/eb78f4cd6fda07ea26c20a04c63b9e9cecd41f0c9e12f96952cc2a7304af8779-2026-12-19-117089-overview.png
- <keep>/finds/after-pictures/FEAT.629/5364e6008d44908ff974941ada2dd33772532907e2d3ab61e68f08ea31a69914-2026-12-19-117089-close.png
- <keep>/finds/after-pictures/FEAT.629/82eb962d16b1285740f5e417e27b892f11ff71771cbcb2188470db122795b7b3-2026-12-19-117079-play-north.png
- <keep>/finds/after-pictures/FEAT.629/d6aad6e056f244d850a48ea451e001a205b2d4311cd807b95c548dc966bbfe55-2026-12-19-117079-play-south.png
- <keep>/finds/after-pictures/FEAT.629/6a605f1e0a89109f4998ea3e94017d753d0ab0542b0a482e74a334f139674db9-2026-12-19-117079-overview.png
- <keep>/finds/after-pictures/FEAT.629/6f9c9a1cb1ede243287c9f0a957c62d1867519e6ba6babc74b67d01b6b3430c3-2026-12-19-117079-close.png

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
