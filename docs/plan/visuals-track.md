# Improving visuals track

Closing the visual gap between the live 3D world and atmospheric medieval RPG presentation (target reference: Market Square, Bree at twilight with warm amber lanterns, glowing windows, damp cobblestones, grounded half-timbered facades, and crisp contact shadows).

The user, 2026-12-13: "Damn, how can we get game graphics closer to what we see here? What do we really miss?" -> "Please, add new track - improving visuals. And do a POC enabling your 1."

## Gaps measured against the target (2026-12-13)

1. **No post-processing pipeline**: `MapLighting` leaves Godot's `Environment` on default Linear tonemapping, with no Glow/Bloom, no color grading, no SSR on wet streets, and no clear-sky atmospheric depth haze.
2. **Flat, over-bright ambient and disabled indirect shadows**: `MapLighting` uses a near-1:1 sun/ambient ratio (`0.74` vs `0.62`) and high night ambient floor (`0.38` / `0.34`); `SSAO`, `SSIL`, `SDFGI`, and `land_light = natural` are all off by default, leaving props ungrounded and shadows flat grey.
3. **Uniform matte materials**: `palette.gdshader` hardcodes `ROUGHNESS = 0.94; SPECULAR = 0.15` across every building, roof, timber, and prop mesh, while `side_piece.gdshader` and `cover_clutter.gdshader` disable specular completely.
4. **Town lighting lacks warm/cool split**: Outdoor streets lack clustered warm lantern pools and dusk/night emissive building windows against cool twilight sky light.
5. **Architecture, grounding, and framing**: Bree mixes detailed Meshy character/building models with bare flat room walls, untextured geometric primitives, axis-aligned dirt/cobble seams, minimal wall-base clutter, and a steep cardinal default camera that hides facades and grazing specular reflections.

## Order

Each slice is one ticket and one branch, gated and pictured before the next builds on it. No slice may regress Mobile or Compatibility readability or exceed frame budgets on low-end GPUs (every expensive Forward+ effect stays gated behind `GraphicsSettings`).

| # | Ticket | What | Needs a bake |
|---|---|---|---|
| 1 | FEAT.609 | Lighting and post-processing pass: AgX tonemapping, subtle HDR bloom, Forward+ SSAO/SSR, sky-driven natural ambient and land light, and subtle aerial depth haze (with a live toggle in `GraphicsSettings`) | no |
| 2 | FEAT.610 | Warm local town lighting and dusk/night emissive building windows (clustered non-shadow lantern pools on Forward+, emissive window masks driven by daylight) | no |
| 3 | FEAT.611 | Unlock PBR roughness and specular response in `palette.gdshader` (per-material roughness/ORM maps or procedural micro-roughness, sky radiance grazing on slate, stone, timber, and iron) | no |
| 4 | FEAT.612 | Town architectural silhouettes, hero props, and wall-to-ground grounding (Bree half-timbered facades with plinths, overhanging upper storeys, gables/dormers, raised curbs, wall-hugging stalls/barrels/carts, textured hero fountain) | yes (layout/props where placed) |
| 5 | FEAT.613 | Town ground macro-variation, organic road/plaza borders, and puddle pooling (moss/damp/wall-grime noise, curved road transitions, low-spot puddles in `terrain_body.gdshaderinc`) | no |
| 6 | FEAT.614 | Oblique 3/4 town camera framing and diagonal default yaw (~35-45 deg pitch, ~25-35 deg yaw so facades, lanterns, sky rim, and grazing specular reflections show cleanly) | no |

## How to verify

Capture the same fixed rooms (Bree Prancing Pony Square `117078`, Bree street `117089`, Old East Road outside Bree `117097`) across day (`12.5`), twilight (`20.0`), rain/wet twilight (`20.0` + `rain`), and oblique 3/4 angles (`orbit:30:0.65:34` and `orbit:0:0.7:46`) through `tools/capture_console.gd` on Forward+, comparing baseline vs. enabled side by side and measuring GPU frame time via `tools/render_probe.gd`.
