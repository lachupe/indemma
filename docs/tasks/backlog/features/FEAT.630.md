---
id: "FEAT.630"
kind: "feature"
status: "done"
priority: "P2"
area: "presentation/graphics"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Straight but uneven stone courses, soft shoulders, wet material differences and contact below buildings and props in matching Bree views"}
topic_plan: "docs/plan/visuals-track.md"
fast_check: "Shader and graphics smoke tests plus matched Bree street view"
deep_check: "Compare dry and wet ground, junction, wall and prop bases at play distance and close, including distance fade and renderer fallbacks"
implementers: ["01a27933-e09a-7701-89c7-569e1def750d"]
landed: "ab49e17c3c61 2026-12-16"
visual_proof: {"landed": "ab49e17c3c61 2026-12-16", "pictures": ["<keep>/finds/after-pictures/FEAT.630/9df3c7041d97097a548d7bb86ce09a560844b60fc6edf95345958f940182569a-2026-12-19-117078-play-north.png", "<keep>/finds/after-pictures/FEAT.630/323ff38f4c65650cfa2a70571e7fc3622818362901f8423d4f54da65525c2a22-2026-12-19-117078-play-south.png", "<keep>/finds/after-pictures/FEAT.630/81b0cf90c167920dac43b88118c0815a1a097e18d78b95baf997fb2c8a10c5f3-2026-12-19-117078-overview.png", "<keep>/finds/after-pictures/FEAT.630/798574cfd43c92a168e63e5c08a2f3195ba32c4ed501843fd40665a5e54eb203-2026-12-19-117078-close.png", "<keep>/finds/after-pictures/FEAT.630/06eccc7b1f68fc011a8035181ac12b4e475a8c97c8ef2d924bade00bc945684e-2026-12-19-117089-play-north.png", "<keep>/finds/after-pictures/FEAT.630/10c0fcc2546c8b2f56c3aa593c98f11beee0da418850025030d93b669339c9d5-2026-12-19-117089-play-south.png", "<keep>/finds/after-pictures/FEAT.630/796d709f52ca774b90e585694e614cacee42a46f13c2bbdb31fc02d586319111-2026-12-19-117089-overview.png", "<keep>/finds/after-pictures/FEAT.630/17815487d28393ce3f68a412bad628759a612db253a71afdcdd76ff47c7c0e45-2026-12-19-117089-close.png"], "scope": "e7b3bc5660d7b0cba46bad6ff77e8b9ed64065ddccc35d76bf3b90fde1d8036f", "condition": "Straight but uneven stone courses, soft shoulders, wet material differences and contact below buildings and props in matching Bree views", "head": "4f5aab19aeafeeb2743d05c18a6aaffc008c9e26", "reason": "yes: in 117089-close and 117078-close the paving runs in straight but uneven courses with varied stone lengths and no repeating wave across the rows; the shoulders into the dirt are soft (117078-close). Only a faint far-distance shimmer band in 117089-play-south, not waves in the courses"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FEAT.630 — Hand-laid town paving without repeating waves in the courses
## Goal and scope

Advanced Graphics, 2026-12-15. “Can you make cobblestones look a bit more realistic? This sinus wave kinda bites me.” Follow-up, “And please, continue with you list of next items”. Carry the four changes through the same street scene. The atlas stays paused. The user asked about shader size and the 16-input cap.

Bree's example is a flagstone street. Flags and setts use the same course function for the room and open land. Several sine terms move consecutive rows in step. The existing per-stone differences in length, tilt, chips and cracks don't break that rhythm. Keep the distinction between cut town paving and round country stones (ADR 0076), the installed grain and Fine ground (FEAT.629), and the input limit (ADR 0293).

Fact and owner: world.town_ground in terrain_body.gdshaderinc uses road_stones.gdshaderinc for the shared height field and road_line.gdshaderinc for the road footprint. render.atmosphere in GraphicsSettings controls contact shadows.

## Acceptance

- At play distance and close, town stones sit in mostly straight courses. No shared rolling wave, ruler-straight grid or second pattern over the scan. Show individual worn edges and dirt in the joints.
- At road junctions fade the ruts before the nearest branch changes. Feather road shoulders into the surrounding earth or turf and leave room for dirt by building bases. Preserve exits and road widths.
- In the rain, distinguish smooth stone tops, rougher joints and wet earth. Keep standing water and frost separate.
- Keep shadows close to the bases of walls and props. Respect the existing Contact shadows switch and renderer limits. Preserve a clear figure without dark halos.
- No new texture inputs, passes or controls. Keep every renderer variant within 16 declared texture inputs.

## Validation

Capture rooms: 117078 117089
Use the Bree square, wheel tracks at the junction, paving at play and walking distances, rain and an overview. Compare the same cameras with Enhanced enabled. Check shader inputs, shader_compile_smoke, room_materials_smoke, graphics_settings_smoke, lighting_smoke and architecture_smoke.

## Decisions and evidence

Baseline 9b2813d3a3 includes the scanned grain layer. The earlier wave came from a common displacement of up to 0.87 of a course along the street plus a periodic change in course height.

- Interpolate the same four lattice values on either side of every cell boundary. The vertical displacement stays within 0.21 of a course. Its slope along the vertical coordinate is between −0.42 and 0.42, so the resulting coordinate always increases. Stone height, dirt, shadows, surface normals and parallax all use the same positions. A first look at e01fdce529 exposed short pieces split into slivers. The revised cut reserves at least half the course height for each piece.
- For two arms at equal distance the smooth union sits a quarter join radius inside the nearer arm. Fade wheel marks across this overlap so changing arms cannot cut a rut in half. At a track meeting paving the track continues across the boundary and fades on the paved side. This avoids drawing small setts on one side and large flags on the other at the same crossing. The shoulder varies with existing noise.
- Use the existing earth, gravel and stone weights for wet roughness. Stone crowns catch light, grit and joints stay rougher, and rut water can pool. Keep frost and snow last. No extra texture samples. The response is inferred from material and relief because the installed pack has no roughness channel.
- Enhanced uses a shorter SSAO radius with more local detail and a modest contribution in direct light. This applies to visible contacts throughout the scene. The existing Contact shadows switch and renderer limits still control it. Classic resets the direct-light contribution.
- The shader input inventory matches the baseline across 45 variants per renderer, 135 rows total. The room land shader declares 5 inputs on Forward+ and Mobile, 3 on Compatibility, with 4, 4 and 2 reachable. Peaks are 16, 16 and 15 respectively. This count excludes engine-owned textures. The world bake reaches 16 on Forward+ and Mobile and the sampled world variants also reach 16 on Mobile. No extra texture allocation or pass. Instruction and compilation costs are separate from sampler counts.

### Matched views and costs

Forward+ at 1440 × 900 with Enhanced and Fine ground enabled, 40 settling frames and 72 viewport GPU samples per camera. See `<storage>/visuals-poc/paving630/` for the capture scripts, the input comparison (`inputs.py`), logs and same-named PNGs. Compare `before/` with `revised/` at ceab010598. The intermediate `after/` still shows the slivers.

| View | Before, median / p95 ms | Revised, median / p95 ms |
| --- | ---: | ---: |
| square, 117078 | 7.41 / 13.76 | 7.05 / 14.11 |
| close, wheel tracks | 7.63 / 13.93 | 7.50 / 13.32 |
| paving, 117089 | 8.66 / 13.88 | 8.90 / 13.97 |
| walk, close paving | 9.68 / 9.83 | 9.59 / 9.90 |
| rain, 17h | 8.75 / 14.38 | 9.30 / 14.57 |
| overview | 8.64 / 17.20 | 9.30 / 17.92 |

The common wave has gone. Joints stay visible and the ruts taper at the T-junction. The road now wears into the paving instead of meeting a smaller pattern of setts at the exit. A few missing flags leave conspicuous rectangular pockets of dirt. The raised faces remain distinct in rain. Direct-light occlusion is subtle in this daylight view. The extra `contact-off` and `contact-on` pair at the fountain measured 7.01 / 12.26 and 7.66 / 12.87 ms. These include the full cost of the existing effect.

Live draws, memory pressure and weather particles vary. No stable speedup follows from these short runs. Startup reported 3.4 GB in Godot in both captures, process memory 6.3 and 6.8 GB. The land bake shader compilation logged 3.9 seconds on the existing version and 34.2 seconds with changed shaders. The cached baseline and newly compiled shaders do not isolate the cost of the change. Both captures reported 22 ObjectDB instances at shutdown. They completed without shader errors.

The room floor, world bake and sampled terrain all drew with the Mobile and Compatibility renderers, 28 and 82 seconds for the three-shader jobs. See the `terrain-mobile` and `terrain-gl_compatibility` logs. Lighting smoke passed 341 checks and the shader input suite passed ten tests.

## Handoff / resume

2026-12-15 Europe/Berlin. Ready for the worker gate on feat/handlaid-paving-dec15. First look and independent verification remain open. Check moving-camera stability, additional road styles and lower-end hardware separately. These comparisons used the desktop GPU.

## Verification 2026-12-19: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/FEAT.630/9df3c7041d97097a548d7bb86ce09a560844b60fc6edf95345958f940182569a-2026-12-19-117078-play-north.png
- <keep>/finds/after-pictures/FEAT.630/323ff38f4c65650cfa2a70571e7fc3622818362901f8423d4f54da65525c2a22-2026-12-19-117078-play-south.png
- <keep>/finds/after-pictures/FEAT.630/81b0cf90c167920dac43b88118c0815a1a097e18d78b95baf997fb2c8a10c5f3-2026-12-19-117078-overview.png
- <keep>/finds/after-pictures/FEAT.630/798574cfd43c92a168e63e5c08a2f3195ba32c4ed501843fd40665a5e54eb203-2026-12-19-117078-close.png
- <keep>/finds/after-pictures/FEAT.630/06eccc7b1f68fc011a8035181ac12b4e475a8c97c8ef2d924bade00bc945684e-2026-12-19-117089-play-north.png
- <keep>/finds/after-pictures/FEAT.630/10c0fcc2546c8b2f56c3aa593c98f11beee0da418850025030d93b669339c9d5-2026-12-19-117089-play-south.png
- <keep>/finds/after-pictures/FEAT.630/796d709f52ca774b90e585694e614cacee42a46f13c2bbdb31fc02d586319111-2026-12-19-117089-overview.png
- <keep>/finds/after-pictures/FEAT.630/17815487d28393ce3f68a412bad628759a612db253a71afdcdd76ff47c7c0e45-2026-12-19-117089-close.png

## Independent review

Reviewer: session 01a27bd1-c990-7730-b2b5-88691f389d0b, 2026-12-15. Judged SHA: ab49e17c3c. That is the landed commit. Verdict: PASS before the bake; first look, motion and lower-end check stay open. Original: status board, message 46896d941c22, from the reviewer.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
