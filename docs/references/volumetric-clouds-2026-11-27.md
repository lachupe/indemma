Retired by ADR 0527 (FEAT.723): the game no longer draws volumetric clouds; this study is kept as history.

# Volumetric sky clouds: three candidates compared (study, 2026-11-27)

Study, then built as FEAT.378 (branch `feat/378-volumetric-clouds`; see "Built" at the end). Written beside FEAT.375 (sky look, branch `feat/375-sky`), which
reshapes `sky.gdshader` with a scattering model and lit clouds; this note is fitted to that branch.

## Short answer

Volumetric clouds are possible, but they are an extra for strong GPUs, not an improvement for everyone.
- Recommended: **clayjohn's approach** (ray-marching in the sky shader, at half resolution). Write it into our own
  `sky.gdshader` as a second cloud path, driven only by `SkyDome.update()` values, behind **Game > Graphics… >
  Sky clouds: flat / volumetric**.
- The default stays **flat**, which is today's layer (or FEAT.375's version of it).
- **Not Sunshine Clouds 2.** It draws real 3D clouds in front of the world, which breaks the rule that nothing may
  cover the view. It is also an addon, and it uses Godot's compositor, so it does not run on Compatibility.
- **Not Simple Sky as a whole.** It brings its own physical atmosphere, tonemapping and clock, and those overlap
  FEAT.375. Its cloud lighting tricks (silver lining, powder effect) are worth borrowing if the volumetric path
  looks too flat.
- Wait for FEAT.375 to land first, then build on its `cloud_lamp*`, `scatter()` and `cloud_threshold()`.

## Comparison

| | Sunshine Clouds 2 (bonkahe) | clayjohn volumetric cloud demo | Simple Sky Volumetric Clouds (shindev) |
|---|---|---|---|
| Licence | MIT (David House, 2025) | MIT (Godot Engine contributors) | MIT (rlsl0422, 2026) |
| Godot 4.7, Forward+ | Yes: store lists 4.5-4.8, store page last updated 2026-06-09; ran in the 4.7.2 bench. Forward+ and Mobile only (RenderingDevice compute) | Made for 4.2 (`config/features`), sky shader API unchanged; ran in the 4.7.2 bench. Any renderer that runs sky shaders (Compatibility: no half-res pass, see below) | Made for 4.7.2, Forward+ only; ran in the bench. v1.0/v1.1 are flagged unstable |
| How it draws | `CompositorEffect` (pre-transparent) with 3 compute passes, reads the depth buffer. Real 3D volume in the world, can be flown through. Clouds can be painted in the editor (mask texture), plus point "effectors" | `shader_type sky`, `use_half_res_pass, use_quarter_res_pass`: ray-marched shell (54-96 steps, 7 light samples) between two spheres, 3D Worley/Perlin textures and a 2D weather map. Only in the sky, behind everything | `shader_type sky`, `use_half_res_pass`: physical atmosphere (Rayleigh, Mie, ozone) and ray-marched clouds (36 steps, 4 light steps), 3D noise `.res`, weather map, its own tonemap and exposure |
| Size | ~14 MB addon, ~10 scripts, 6 GLSL files, editor dock | 265-line shader + 3 textures | 607-line shader + 3 noise `.res` + controller script |
| Clock | Driver and wind run on their own clock | `TIME` inside, replaceable (`_time_offset` exists) | `custom_time` uniform, falls back to `TIME` |
| Sun | Tracked `DirectionalLight3D` | `LIGHT0_DIRECTION` / `LIGHT0_COLOR` | `sun_direction` uniform |
| Joins `SkyDome` | Badly: a second system beside the sky, with its own lights, clock and painted density | Well: rewrite it to read `cloud_lamp`, `cloud_offset` and `cloud_cover` instead of `LIGHT0` and `TIME` | Partly: uniforms fit, but its atmosphere and tonemap would fight FEAT.375 and our colour handling |
| Readability | **Fails**: clouds stand between the map camera and the ground, and cover high ground | Passes: sky only, nothing below the horizon | Passes in our use (camera height pinned to ground) |
| Measured GPU (see Cost) | +5 to +7 ms eye view, +3 ms map view | +4 to +8 ms eye view, +0.3 to +4 ms map view | +3 to +6 ms eye view, +0.3 to +1.3 ms map view |

## Can MUME weather drive it? (for the recommended sky-shader path)

All of it, from values `SkyDome.update()` already computes:
- **Cover**: `cloud_cover` sets the coverage threshold of the weather map. FEAT.375's `cloud_threshold(cover)` keeps
  the flat and volumetric looks agreeing on how much sky is clear.
- **Storm**: more density, plus a darker base through `cloud_shade` and a lower `cloud_lamp_light`. The drift
  speed (`STORM_DRIFT`) already moves `cloud_offset`.
- **Snow**: `cloud_shade`'s snow tint, as today.
- **Lightning from inside**: add `flash` to the in-scattered light of each step, weighted by density. Thick cloud then
  glows from within, which the flat layer can only fake. A distant strike stays the horizon glow it is today.
- **The Necromancer's Darkness**: keep it as the flat shroud drawn over the clouds, as today. It is a different
  substance, and drawing it flat keeps it cheap.
- **Time of day**: `cloud_lamp` (sun by day, moon by night), `cloud_lamp_color`, and the sky colour behind the
  clouds from `scatter()` or the hand gradient. No `DirectionalLight3D` is read.

Nothing would run on the shader's own clock. The march's jitter must be hashed from the pixel, not from `TIME`.
Captures stay exact.

## Readability

- The dome only shows above the horizon. Below it, `sky()` draws `ground_color`, and the map camera looks down at the
  land, so a sky-shader cloud can never cover land or rooms. It is limited to "the sky behind everything" by design.
- From high ground the clouds sit at the far end of the view, behind the horizon relief and landmarks.
- Sunshine Clouds 2 is a volume in the world, so its clouds would stand in front of the land.
- Volumetric clouds also must not make the open sky darker than the flat layer does under the same weather. Check
  that with `tools/sky_capture.gd` presets side by side.

## Cost

Measured 2026-11-27 on arch (RTX 3060 Ti), Forward+, 1920x1080, off-screen
(`tools/headless_gpu_run.sh --display=xvfb`). Sky only over a flat ground plane, not the full map: the sky's cost
adds to the map's, and the test machine was busy with other sessions' jobs. GPU time per frame,
`viewport_get_measured_render_time_gpu`, averaged over 180 frames after 120 settling frames. Two runs; their ranges:

| View | ours, clear | ours, flat clouds 0.6 | clayjohn | Simple Sky | Sunshine 2 (example resource) |
|---|---|---|---|---|---|
| eye (standing, looking at the horizon) | 0.55-0.93 | 0.56-0.98 | 4.5-6.4 | 4.1-6.5 | 7.3 |
| eye, looking up 35° | 0.64-1.01 | 0.41-1.78 | 6.2-7.2 | 4.8-6.7 | 5.8 |
| high ground, 15° down | 0.72-0.81 | 0.55-1.16 | 4.9-8.2 | 2.9-5.2 | 6.1 |
| map camera, 60° down | 0.81-1.26 | 0.54-2.44 | 0.8-5.0 | 0.8-2.1 | 3.7 |

Reading:
- A volumetric sky costs about **+4 to +7 ms** on a mid-range desktop GPU when the sky is in view. On the ThinkPad's
  iGPU that becomes several times more, so it must be off in the laptop and Compatibility presets.
- The half-res pass runs over the whole screen even where land hides the sky. The map view's cost is therefore not
  zero; the spread there is mostly the shared machine.
- Fix for that: `SkyDome` sends `volume = 0` when the view is pulled back or the dome's `presence` is 0, and in the
  cubemap pass (`AT_CUBEMAP_PASS`) the shader takes the flat path. Then the map view and the radiance map cost what
  they cost today.
- The ray march should also stop early when it is opaque or a ray leaves the shell, and take fewer steps towards the
  horizon (clayjohn already does).
- Measure the real prototype with `tools/frame_cost_probe.gd` at the full map (a row with the switch on and off),
  in the eye view and the map view.

## The switch (GraphicsSettings pattern)

- `GraphicsSettings.SKY_CLOUDS_KEY = "sky_clouds"`, choices `["flat", "volumetric"]`, default `"flat"`, plus
  `live_sky_clouds()`. A row in `graphics_dialog.gd`. Presets: high may pick volumetric; laptop, low and web stay flat.
- Compatibility always reads flat (no half-res pass there, and the web build has no budget for it).
- `SkyDome` reads `live_sky_clouds()` when built, and when the dialog changes it. It sets the cloud textures and
  a `volume` uniform (0/1), eased by `presence` and the view. One shader with a uniform branch is better than two
  shaders: SkyDome's values stay one set, and sky_preview and sky_capture see both looks.
- Assets: clayjohn's `worlnoise` (32-slice) and `perlworlnoise` (128-slice) 3D textures and `weather.bmp`. Or better,
  bake our own seamless 3D noise once at the start, as `SkyDome.noise()` does for 2D, so no files are added.

## Sources read

- `Bonkahe/SunshineClouds2` (repo, `SunshineClouds.gd`: compositor effect, `EFFECT_CALLBACK_TYPE_PRE_TRANSPARENT`,
  depth access, `resolution_scale` Native to Eighth)
- `clayjohn/godot-volumetric-cloud-demo` (`clouds.gdshader`, `project.godot`)
- `rlsl0422/godot-simple-sky` (`shaders/atmosphere_clouds.gdshader`, README benchmark: MX450 1080p, Medium 26 ms a frame)
- Store pages for Sunshine Clouds and Simple Sky (Godot Asset Store)
- The bench project and its log are outside the repo (arch storage/tmp, `cloudbench-study`). It is a throwaway.

## Built (FEAT.378, 2026-11-27)

What landed differs from the plan in two ways:
- **Shape:** it marches the flat layer's own 2D pattern (cover, drift and bend) through a slab, eroded by a 32³ noise
  that `SkyDome.detail()` makes once. So the flat and volumetric looks put clouds in the same places, and no texture
  files are added.
- **Cost:** 20-30 steps with 2 looks towards the light, where clayjohn uses 54-96 and 7. That makes it far cheaper
  than the bench above.

The full-map frame-cost probe (`--sky-clouds`, `--sky=cloudy`) measured room 2169 (The Path to Sarn Ford) under
cloud, 1920x1080, on arch's RTX 3060 Ti, which was shared with other jobs. GPU ms per frame, base row:

| View | flat | volumetric |
|---|---|---|
| first person (two runs) | 18.2 / 16.7 | 20.9 / 17.7 |
| play view | 24.5 | 21.3 |
| pulled back (zoom 150) | 23.7 | 25.4 |

Reading: about +1 to +3 ms in first person, where the sky fills the upper half of the frame. In the play and survey
views the difference is within the noise.
