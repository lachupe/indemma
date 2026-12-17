# What each graphics technique buys us

[Living atlas](living-atlas.md) · [First place study](prancing-pony-art.md) · [Lighting controls](../tasks/backlog/features/FEAT.625.md)

These are relative costs and tests to try. The visual treatment should also work on the cheaper presets. An expensive effect earns its place when it changes something a player can recognise while moving.

## Lighting and shadows in Graphics

| Control | What to look for | What to lower first |
|---|---|---|
| Atmosphere | Enhanced gives highlights a softer roll-off, glow around bright lights, outdoor haze and softer sun shadows. Forward+ also lights nearby lamp pools | Classic reduces work. Explicit choices for contact shadows, reflections and terrain can still be active |
| Terrain lighting | Natural uses the sky and sun. Map uses more even relief shading | Map if terrain lighting is too heavy |
| Sun shadows | Compare the eaves above the white plaster and the threshold. Sun shadows describe the depth of the porch | Try two cascades for less shadow rendering, Near for tree shadows, then turn sun shadows off |
| Contact shadows | SSAO compares nearby depths on screen. Watch the bases of the fountain and posts with sunlight unchanged | Relatively inexpensive. Keep if it helps objects touch the ground. Check for dark halos |
| Surface reflections | SSR tries to reflect scenery visible elsewhere on screen. Wet stone can still catch local lamp highlights with SSR off | Disable before sacrificing important shadows if reflections are barely visible. Water has its own quality control |
| Screen bounce | SSIL approximates light returning from nearby visible surfaces. Try it where pale plaster faces a shaded wall | High GPU cost. Toggle while orbiting to check for shifts at the screen edge |
| World bounce | SDFGI estimates light transport through a coarse representation of the surrounding world. It can include surfaces outside the camera view | High GPU and memory cost. Leave off on constrained machines. Check leaks and cutaway roofs before keeping it |

With World bounce on, **Block light leaks** can darken corners too much, **Bounce skylight** can tint stone blue, **Bounce strength** sets the returned light and **Ambient fill** sets the remaining even illumination. Test one at a time. Both bounce controls are opt-in. Applying a preset restores its lighting defaults. Minimum and Laptop use Classic. Balanced and Full use Enhanced. Mobile keeps the tone and glow but skips the four screen and world effects. Compatibility uses Classic and Map.

## Thirteen techniques from the graphics assessment

### 1. Baked sky visibility and indirect light · proposed first experiment

Estimate how much sky a static point can see. A patch under an eave receives less sky than the middle of the square. A second experiment could capture the colour of light returning from a nearby wall. Visibility alone does not model colour bounce. Keep sunlight and moving lamps live. Check gaps at tile boundaries, thin roofs and changed doors. The cost moves towards building, storing and invalidating the data.

### 2. Contextual material weathering · extend existing materials

Put splashes below a drain, soot above a hearth and wear at the centre of a step. Keep sheltered plaster dry. Use slope, exposure, distance to a contact and repeated use as inputs to colour and roughness. Test after rain and in snow. Avoid repeating a noise pattern or spending another texture input for every cue.

### 3. Terrain and object contact blending · extend existing ground treatment

Compare the bottom of the fence, the stone basin and an embedded post. Soft dirt against the fence, a damp mineral ring under the basin and compressed soil at the post should differ. Drive the transition from the real footprint. A dark stripe drawn around every room exposes the grid. Check the effect while fading a wall and moving between tiles.

### 4. Distance-dependent artistic shading · accepted direction, prototype pending

As the camera retreats, reduce the contrast of paving joints, group crowns and hold the broad band of the road. Compare a moving approach with a still survey. A ring of discolouration that follows the camera fails the test. Start by reusing the existing distance and filtered detail signals. See the [experiment](living-atlas.md).

### 5. Anti-aliasing and temporal stability · comparison needed

Take a slow sideways walk beside the fence. Inspect shingle edges, cutout leaves, stippled wall fades and bright points on wet stones. Compare better texture filtering and coverage first, then temporal accumulation. Judge both shimmer and trails behind the moving figure. Additional samples use bandwidth. History buffers cost memory and must reset on large jumps.

### 6. Vegetation translucency and wind · extend existing foliage

Look towards the sun across a hedge. Thin leaves should glow softly at their edges while the trunks remain solid. Give a whole crown a slow shared sway and leaf tips smaller movement. Keep roots anchored. Test transitions to distant clusters and whether moving shadows cost more than the visible motion warrants.

### 7. Regional colour grading · proposed

Use the same neutral stone, sky and traveller in Bree and the Barrow-downs. Try warm plaster and ochre in one, cooler stone and pale grass in the other. Start with regional materials, then try a subtle grade on the world. Keep the HUD and gameplay colours stable. A cheap colour transform can still be wrong if crossing a boundary causes a flash.

### 8. Local volumetric light and mist · proposed

A narrow shaft through a canopy or dusty opening can reveal the depth of air. The ordinary distance haze in the baseline is a different effect. Limit the volume and number of overlapping lights. Check the same view at night, at survey distance and on low settings. Remove the effect if it hides exits or the player. Potentially high GPU cost.

### 9. Dynamic global illumination · existing experimental World bounce

Move from the square into the inn. A bright courtyard can contribute light to an interior even when the courtyard leaves the screen. Check for abrupt lighting changes during streaming, dark patches under cutaways and glow through walls. Measure peak memory as well as GPU time. Use this as a reference for cheaper baked lighting.

### 10. Screen-space indirect lighting · existing Screen bounce

In the same view, keep the receiver visible and pan the bright source off screen. Watch the warm tint recede. This limitation makes SSIL easiest to judge in motion. Compare it alone, with world bounce and with both off. The costs and apparent brightness need not add linearly.

### 11. Parallax occlusion · selective extension of existing stone relief

View a wall at a grazing angle. A height field can make the face of a stone seem to hide the joint behind it. The outer silhouette stays flat. Reserve extra texture samples for nearby rough masonry and fade them at distance. Use geometry where the silhouette or walking surface actually changes.

### 12. Depth of field · photography candidate

In a composed photograph, focus on the hanging board and let distant roofs soften. During travel a player needs the figure, nearby exits and distant landmarks together. Keep the play view sharp. Test blur only in a dedicated photographic view, including halos where foreground fences meet the background.

### 13. Ray tracing · deferred comparison

A ray query could test a reflection whose source is off screen. Before planning a renderer change, demonstrate a recurring problem at the actual playing distance that existing lighting and reflections cannot solve. Assess platform support, scene updates, memory and a fallback first.

## Reading the evidence

December 15, Forward+, 1280 × 800 at full scale. Under `<storage>/perf/quick/graphics-dec15-run1/`, compare `base.png` with `shadows.png` (sun off), `ssao.png` (contacts off), `ssr.png` (reflections off) or `ssil.png` (screen bounce on). Compare `wet.png` with `wet-no-ssr.png`. Use `road.png`, `inn.png` and `settings.png` as context. Weather particles and ambient motion differ between frames. The shader settings changed as requested. Strongest difference here was sunlight under the eaves. Rainy street reflections changed little at this angle. Independent GPU timing is outstanding because other work overlapped the run.

For a reproducible check, hold the route, camera, scale, hour and weather fixed. Wait for shader warm-up and streaming. Measure a baseline, one change, then the restored baseline. Record the median and slow frames, GPU pass times and peak memory. Repeat in reverse order. Discard comparisons whose baseline drifts more than the supposed improvement.

## Isolated lighting repeat

On 2026-12-15 the [lighting controls](../tasks/backlog/features/FEAT.625.md) were exercised through Graphics at f2f3a2fc2f on Forward+ at 1280 × 800, full scale, Natural lighting. The run used an off-screen window, the shipped world, and a dedicated capture slot after the atlas run finished. Each switch got 52 settling frames followed by 96 viewport GPU measurements. Before and restored refer to the unchanged view with the original setting. Each entry gives median / p95 in milliseconds. Use these comparisons for the pictured scene only.

| View and change | Before | Changed | Restored |
|---|---:|---:|---:|
| Pony Square 117078, contact shading (SSAO) off | 6.01 / 11.71 | 5.93 / 10.69 | 5.85 / 11.30 |
| Same view, reflections (SSR) off | 5.85 / 11.30 | 5.61 / 9.97 | 6.11 / 11.38 |
| Same view, sun shadows off | 6.11 / 11.38 | 5.20 / 12.14 | 5.67 / 11.26 |
| Same view, screen bounce (SSIL) on | 5.67 / 11.26 | 5.93 / 6.93 | 5.66 / 11.26 |
| Wet street 117089, reflections off | 6.43 / 11.44 | 6.19 / 10.34 | 6.53 / 11.49 |

Keep sun shadows for the porch and the shaded side of buildings. Disabling them reduced the median by 0.47–0.91 ms here, though the slower frames got worse. For this street try reducing reflections first. Even in rain the lamp pools look similar at the tested angle and switching reflections off saved 0.24–0.33 ms on the median. Contact shading fell within the variation of the surrounding baselines. Recheck the tails before generalising, particularly screen bounce.

See `<storage>/visuals-poc/atlas626/lighting1/` for `base.png`, `shadows.png`, `wet.png`, `wet-no-ssr.png`, the other settings and their restored views. The parent folder contains `lighting.gd` and `launch.sh`. The console confirmed active effect states. There were no shader errors. Godot reported 22 ObjectDB instances at shutdown. These measurements do not establish the cause of the warning or the cost on other rendering methods.
