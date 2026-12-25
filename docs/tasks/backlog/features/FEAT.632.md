---
id: "FEAT.632"
kind: "feature"
status: "done"
priority: "P2"
area: "presentation/graphics"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Broken stones leave uneven pockets and grounded scenery keeps legible bases in Bree daylight without a dark rim"}
topic_plan: "docs/plan/visuals-track.md"
fast_check: "Shader and lighting checks with unchanged sampler inventory"
deep_check: "Compare the same street at walking and playing distance in clear weather and rain, and toggle contact shadows in the square"
implementers: ["01a27933-e09a-7701-89c7-569e1def750d"]
landed: "3d4c274443de 2026-12-16"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FEAT.632 — Worn paving gaps and contact shadows beneath scenery
## Goal and scope

Advanced Graphics, 2026-12-15. After seeing the revised Bree paving and walking views for [FEAT.630](FEAT.630.md), the user said “Looks much better! Continue”. Preserve that direction. This follow-up tackles the two remaining issues in those pictures, rectangular patches where a slab has gone and weak daylight contact under scenery. Keep the atlas paused and all shaders within 16 declared texture inputs (ADR 0293).

Fact and owner: world.town_ground uses the shared road_stones.gdshaderinc height field for room and land. render.atmosphere in GraphicsSettings controls contact shadows (ADR 0372). Preserve the distinction between cut streets and country fieldstones (ADR 0076).

## Acceptance

- In the same Bree walking view a missing stone reads as a depression containing grit and broken stone. Preserve its position and keep intact flags, courses and fieldstones unchanged.
- Keep the surface that lights, casts shadows and displaces the parallax consistent. Avoid repeating detail or sparkling grit at play distance. Add no textures or passes.
- Compare the bases of the fountain, fence and posts with contact shading disabled and enabled. Keep the stronger treatment only if the comparison shows a useful change without a dark rim. Preserve explicit Off, Classic and renderer fallbacks.

## Validation

Capture rooms: 117089 117078
Compare daytime paving, close gaps, the junction, rain and the high view against the FEAT.630 pictures. Run shader input and material checks, lighting, graphics and architecture tests plus focused off-screen draws.

## Decisions and evidence

The old missing-slab case sets coverage to zero and the height to a fixed fraction of the joint fill. This wipes out every varying edge within that cell. Reuse the same surface noise the height function already reads.

The terrain shader uses one height field for lighting, normal slope and parallax. In a missing flag, sett or long sett, a broken corner rises above uneven soil. Fine chips fade between 0.012 and 0.06 world units per pixel. The new arithmetic reuses the four channels of one existing noise read. It adds no pass or texture fetch. The first attempt at ab2421482c left the corners too small to break the dark rectangle. The second uses a broader fracture and the finer noise channel for grit.

### Daylight contact

Compare the four contact pictures in `<storage>/visuals-poc/wear632/trial/` at 1440 × 900, room 117078, fixed camera size 9 at 12:30. Lower numbers mean darker pixels. Each reading is the mean grayscale byte in the same patch of the screenshot, with the right and bottom bounds excluded.

| Patch (x1, y1, x2, y2) | Off | FEAT.630 | Selected | Strong |
| --- | ---: | ---: | ---: | ---: |
| Gate (252,378,286,395) | 83.38 | 81.11 | 78.09 | 74.51 |
| Signpost (862,329,884,351) | 109.08 | 108.34 | 107.28 | 106.73 |
| Wall (717,247,748,262) | 96.31 | 95.26 | 93.54 | 90.67 |
| Fountain (1205,666,1300,689) | 83.50 | 81.50 | 79.02 | 76.41 |
| Bare dirt (55,500,304,631) | 117.27 | 117.11 | 116.91 | 116.77 |

Use the middle setting for Enhanced on Forward+. The gate and fountain gain more depth with very little change to open ground. The signpost gains less. The strongest setting makes the foot of the fountain too dark. A thin black seam at the fountain and stippling in cast shadows are visible even with contact shading off. These need separate investigation. Keep Classic, explicit Off and renderer restrictions. Check that clearing the override restores the Enhanced contact profile in lighting_smoke.

The declared and reachable texture counts match FEAT.630 for all 135 shader and renderer combinations. Peaks are 16 on Forward+ and Mobile, 15 on Compatibility, excluding engine inputs. The room land shader declares 5, 5 and 3. All ten shader input tests pass.

### Views and cost

Compare `<storage>/visuals-poc/paving630/revised/` with `<storage>/visuals-poc/wear632/trial2/` at 504b4d9f63. Forward+ Enhanced, 1440 × 900. Each camera settled for 40 frames before 72 GPU samples. Figures are median / p95 viewport milliseconds.

| View | FEAT.630 | Revised |
| --- | ---: | ---: |
| Square | 7.05 / 14.11 | 8.57 / 16.59 |
| Paving | 8.90 / 13.97 | 7.86 / 9.45 |
| Walk | 9.59 / 9.90 | 10.44 / 10.88 |
| Rain | 9.30 / 14.57 | 7.76 / 19.16 |
| Overview | 9.30 / 17.92 | 8.46 / 17.63 |

Fine ground Off at the walking camera gave 7.73 / 8.78 ms. Restoring it gave 8.43 / 9.67 ms. The same setting varies more between runs than the walk median changed. Watch the slower square and rain tail on lower-end hardware. Terrain compilation took 35.6 seconds in the revised run. The capture harness still reports 22 ObjectDB instances at shutdown. No shader errors in either Bree run.

In walk.png compare the exposed soil to the left of the player and the broken corner on the right. The original slab outline remains visible. In the 90-frame zoom from size 6 to 24 the camera saved every tenth frame. The street stays readable in the sampled views and fragments recede. This sampling cannot rule out individual frames of shimmer. The flat yard behind the hedge is outside this change.

The focused GPU probe in `<storage>/visuals-poc/wear632/draw.gd` drew the room land, world terrain bake and sampled terrain shaders on both Mobile and OpenGL Compatibility. Each renderer passed 22 checks. The probe renders height, stone coverage and edge as RGB at 320 × 256 for each of seven layouts, first intact and then with wear.z set to one. Against ab49e17c3c, 11 control images matched byte for byte per renderer and only three changed. Broken flag, sett and long sett fields retained roughly 22%, 11% and 12% stone coverage respectively. Both probes used the desktop GPU. The earlier full Compatibility run timed out. These checks cover the affected shaders only.

## Handoff / resume

2026-12-15 Europe/Berlin. Ready for worker gate on feat/paving-wear-dec15, stacked on feat/handlaid-paving-dec15 at ab49e17c3c. The user liked the earlier pass. Include both once in the next eligible stage 8f bake. This follow-up still needs a first look and independent verification. Check motion and lower-end hardware separately.

## Retake 2026-12-19

The verifier could not answer from the pictures (tools/verify_tickets.py apply): the Bree cobbles in 117089-close and 117078-close show scattered single dark stone-sized spots that still read as small rectangles, and lamp posts and the fountain cast daylight shadows, but from this high camera neither the depth/unevenness of the pockets nor a contact shadow (or a dark rim) at the bases can be judged
Missing view: 117078 at low eye height, close to the fountain and the lamp post by the long house, looking across the paving in daylight
Capture plan: 62b2afcba4d3ccbe57b88cf25ac96d46e9d23505a46c8046bc206e768c7df337

## Independent review

Reviewer: session 01a27bd1-c990-7730-b2b5-88691f389d0b, 2026-12-15. Judged SHA: 3d4c274443. That is the landed commit. Verdict: PASS before the bake; first look, motion and lower-end check stay open. Original: status board, message 46896d941c22, from the reviewer.

## Retake 2026-12-24

The verifier could not answer from the pictures (tools/verify_tickets.py apply): no picture shows 117078 at low eye height looking across the paving in daylight; all eight pictures are top-down/overhead views, so the requested walking-level view of worn paving gaps and daylight contact shadows is absent
Missing view: 117078 at low eye height, close to the fountain and the lamp post by the long house, looking across the paving in daylight
Capture plan: 9cc4a57bf81fc096f22788b13215d5e4e50d28aad3cc9977b3bfac70c1f18c1f

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
