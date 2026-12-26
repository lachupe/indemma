# Improving visuals track

Closing the visual gap between the live 3D world and atmospheric medieval RPG presentation (target reference: Market Square, Bree at twilight with warm amber lanterns, glowing windows, damp cobblestones, grounded half-timbered facades, and crisp contact shadows).

The first six changes have landed and await visual acceptance. Continue with the [advanced graphics epic](../tasks/backlog/features/FEAT.624.md), [lighting and shadow controls](../tasks/backlog/features/FEAT.625.md), the [living atlas](living-atlas.md) and [technique guide](graphics-techniques.md).

## Current work, 2026-12-26

Graphics now includes Vegetation and the visual side of model levels. Performance owns the laptop baseline and frame measurements. Compare the same camera, renderer, preset, time and machine before and after each change. Keep geometry, texture memory, GPU time and CPU time separate.

1. Finish the house detail slice of FEAT.633. Low skips parallax, Medium adds relief and High adds local wear. Test the actual renderer handoff at startup and after both manual and preset changes. Keep the original house paint. House Kit still owns the wider epic.
2. [World and vegetation colour](../tasks/backlog/features/FEAT.793.md). The user chose B for the world and C for vegetation, preserving the real house colours. Use neutral saturation and a single 0.92 factor for living vegetation. Keep the accepted daylight and exposure.
3. [Shire crowns](../tasks/backlog/features/FEAT.794.md). Start with the foreground group next to room 1882. The camera stands on meadow and grass, with orchards at 2184 one cell north and 2173 northwest. The split trunk resembles Orchard Apple B. Confirm placement before replacing it. The Full kit already draws the near source. The large plates also appear on seven other broadleaves in the December study. No finer apple was found in the catalogue. Test one fine-leaved crown against the current silhouette and cost before considering wider changes.
4. [Laptop trees](../tasks/backlog/features/FEAT.728.md) reached main through 864144a4b6. The player's comparison and laptop frame times are still open. Reuse the Performance session's measurements where comparable. PERF.178 accounts for the distance dial. Separately, small original instance scales can still keep excess detail, and [PERF.172](../tasks/backlog/perf/PERF.172.md) tracks generic mesh levels that switch too late. Keep the current thresholds until measured.
5. The small plants, reeds and lily fixes from Vegetation are on main. Keep the accepted heather, nettles and reeds. Check flowers, clover and banks when pictures resume. Remaining vegetation includes hedge repetition, blackthorn, hawthorn and wild rose (FEAT.736), orchard variants and the ancient giant's distant shape. Keep the existing tree-platform limbs and gate work under FEAT.660 and the thatch handover under FEAT.767.

The saved Shire and Bree comparison is in storage/graphics-abc-1225/Indemma.html. The vegetation audit is in storage/topics/vegetation-1221/audit-feat624-1226.md. Previous closed tickets stay closed.

## Topic acceptance

- Show the affected place at normal gameplay distance and during continuous zoom. Preserve player visibility, routes, discovery and landmark identity. A readable still with a popping or obscured transition fails.
- For the [3D atlas](living-atlas.md#keeping-the-atlas-in-3d), compare terrain depth, silhouettes and picks at the same pose. Check the [Rivendell gorge and shelf](rivendell-art.md) in profile and from above. Separate existing terrain faults from changes caused by the atlas.
- Compare matching light, weather, camera and renderer settings. Explain the visible difference, GPU and memory trade-offs and fallback. Separate estimates from measurements.
- For place changes, link the proofread zone and location briefs, decisions, room evidence and whole-place captures. Track unresolved player observations separately from approved changes.
- For controls, change an effect and reopen Graphics. The displayed value and resulting environment must agree. Changing presets must not leave an undisclosed expensive effect active.

- In Tharbad and Ost-in-Edhil, follow a street across the last detailed room to the adjoining land. No bare rectangles, sudden loss of surface detail or repeated steps reveal the room grid.
- Follow a natural bank from above and at a low angle. The land silhouette and waterline agree through bends and under bridges. Painted edges over square geometry fail.
- Straight built quays, retaining walls and paving retain their alignment. Floors, exits, bridge clearance, water levels at crossings and room selection remain usable from both storeys.

- At a building, weather the exterior finish and ground from the placed frontage and public openings. Missing exits alone must leave no marks. Preserve room-facing finishes and hidden entrances. [House Kit](house-kit-track.md) supplies walls, supports and joins. [Land improvement](land-improvement-track.md) owns natural cover, fields, slopes and route shaping. [FEAT.703](../tasks/backlog/features/FEAT.703.md) tests this boundary on the local prototype under ADR 0439.

## City ground and water

The user assigned this work to graphics on 2026-12-15. Start with [ground and relief](../tasks/backlog/features/FEAT.259.md), then [riverbanks and water](../tasks/backlog/features/FEAT.260.md). Agree on the shared bank edge before building either mesh. Test the general rules on both cities. Do not hide defects with buildings, fog, vegetation or a shorter draw distance.

The Prancing Pony screenshot belongs to the inn layout repair (FIX.1172), outside this comparison. The [ruined buildings west of Cobblestone Street](../tasks/backlog/mapedits/MAPEDIT.580.md) are a separate placement request. Judge the exposed ground independently of what eventually stands on it.

### Repeatable views

Use these capture console views at hour 13, Forward+, 1280 × 800. The December 15 development captures at `d6cc41207c` locate defects. Repeat on the implementation base and candidate with matching weather and zoom. Include a normal play view and a continuous zoom through each changed edge.

```text
@hour 13
tharbad:11530:orbit:25:0.91:72
greyflood:11595:orbit:55:0.71:42
bluff:13246:orbit:25:0.88:65
ost:13303:orbit:315:0.92:90
river:13375:orbit:40:0.95:75
```

## Original baseline, 2026-12-13

The following gaps describe the starting point of FEAT.609 (lighting proof of concept).

### Gaps measured against the target

1. **No post-processing pipeline**: `MapLighting` leaves Godot's `Environment` on default Linear tonemapping, with no Glow/Bloom, no color grading, no SSR on wet streets, and no clear-sky atmospheric depth haze.
2. **Flat, over-bright ambient and disabled indirect shadows**: `MapLighting` uses a near-1:1 sun/ambient ratio (`0.74` vs `0.62`) and high night ambient floor (`0.38` / `0.34`); `SSAO`, `SSIL`, `SDFGI`, and `land_light = natural` are all off by default, leaving props ungrounded and shadows flat grey.
3. **Uniform matte materials**: `palette.gdshader` hardcodes `ROUGHNESS = 0.94; SPECULAR = 0.15` across every building, roof, timber, and prop mesh, while `side_piece.gdshader` and `cover_clutter.gdshader` disable specular completely.
4. **Town lighting lacks warm/cool split**: Outdoor streets lack clustered warm lantern pools and dusk/night emissive building windows against cool twilight sky light.
5. **Architecture, grounding, and framing**: Bree mixes detailed Meshy character/building models with bare flat room walls, untextured geometric primitives, axis-aligned dirt/cobble seams, minimal wall-base clutter, and a steep cardinal default camera that hides facades and grazing specular reflections.

### Order of the first six experiments

Each slice is one ticket and one branch, gated and pictured before the next builds on it. No slice may regress Mobile or Compatibility readability or exceed frame budgets on low-end GPUs (every expensive Forward+ effect stays gated behind `GraphicsSettings`).

| # | Ticket | What | Needs a bake |
|---|---|---|---|
| 1 | FEAT.609 | Lighting and post-processing pass: AgX tonemapping, subtle HDR bloom, Forward+ SSAO/SSR, sky-driven natural ambient and land light, and subtle aerial depth haze (with a live toggle in `GraphicsSettings`) | no |
| 2 | FEAT.610 | Warm local town lighting and dusk/night emissive building windows (clustered non-shadow lantern pools on Forward+, emissive window masks driven by daylight) | no |
| 3 | FEAT.611 | Unlock PBR roughness and specular response in `palette.gdshader` (per-material roughness/ORM maps or procedural micro-roughness, sky radiance grazing on slate, stone, timber, and iron) | no |
| 4 | FEAT.612 | Town architectural silhouettes, hero props, and wall-to-ground grounding (Bree half-timbered facades with plinths, overhanging upper storeys, gables/dormers, raised curbs, wall-hugging stalls/barrels/carts, textured hero fountain) | yes (layout/props where placed) |
| 5 | FEAT.613 | Town ground macro-variation, organic road/plaza borders, and puddle pooling (moss/damp/wall-grime noise, curved road transitions, low-spot puddles in `terrain_body.gdshaderinc`) | no |
| 6 | FEAT.614 | Oblique 3/4 town camera framing and diagonal default yaw (~35-45 deg pitch, ~25-35 deg yaw so facades, lanterns, sky rim, and grazing specular reflections show cleanly) | no |

### How to verify the first six experiments

Capture the same fixed rooms (Bree Prancing Pony Square `117078`, Bree street `117089`, Old East Road outside Bree `117097`) across day (`12.5`), twilight (`20.0`), rain/wet twilight (`20.0` + `rain`), and oblique 3/4 angles (`orbit:30:0.65:34` and `orbit:0:0.7:46`) through `tools/capture_console.gd` on Forward+, comparing baseline vs. enabled side by side and measuring GPU frame time via `tools/render_probe.gd`.
