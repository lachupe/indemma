---
id: "FEAT.378"
kind: "feature"
status: "superseded"
priority: "P3"
area: "feature"
renamed_from: []
owner: "unassigned"
superseded_by: "FEAT.723"
closed: "2026-12-22"
---

# FEAT.378 — Volumetric sky clouds behind Game > Graphics (study: clayjohn-style raymarch in sky.gdshader, flat layer fallback)
## Goal and scope

Depends on: FEAT.375 (sky look; builds on its `cloud_lamp*`, `scatter()` and `cloud_threshold()`).
Study: [volumetric clouds, 2026-11-27](../../../references/volumetric-clouds-2026-11-27.md).

An optional volumetric cloud look for the open sky:
- A second cloud path inside `src/runtime/world/shaders/sky.gdshader`: a clayjohn-style ray march over a shell (MIT),
  drawn in the half-res pass.
- It is driven only by `SkyDome.update()` values: cover, storm, snow, flash, lamp and drift. It reads no `TIME` and
  no `LIGHT0`.
- It is chosen by Game > Graphics… > Sky clouds: flat (default; today's layer) / volumetric, through
  `GraphicsSettings` (`sky_clouds`, `live_sky_clouds()`).
- Compatibility and the laptop preset always use flat.
- The Necromancer's Darkness and the distant flash stay as they are drawn today.
- Lightning lights the volume from inside.

Not in scope: Sunshine Clouds 2 (draws over the world, an addon, needs the compositor) or the whole of Simple Sky
(its own atmosphere, tonemap and clock); see the study.

## Acceptance

- With flat chosen, the sky draws exactly as before, at the same cost.
- With volumetric chosen, the clouds show only above the horizon, and the map view and high-ground views show no
  cloud over land.
- Cover, storm, snow, a lightning flash, day, dusk, night under the moon, and the Darkness each read as the flat
  presets do in `tools/sky_capture.gd`. The volumetric look is never darker than flat under the same weather.
- The map view and the radiance cubemap take the flat path (`volume` 0), so the map camera costs what it costs today.
- Every frame is fixed by SkyDome's values: no `TIME` in the shader.

## Validation

- `tools/frame_cost_probe.gd` at the full map on arch, rows for flat and volumetric, in the eye view and the map view.
  The study's sky-only bench: +4 to +7 ms on an RTX 3060 Ti at 1080p with the sky in view.
- `tools/sky_capture.gd` presets with both looks, off-screen.
- `tools/quick_gate.sh`.

## Decisions and evidence

- 2026-11-27, study: of the three candidates (all MIT), only a sky-shader march keeps "nothing covers the view" and
  fits SkyDome's model where every value comes from the game. clayjohn's shader is the smallest base. Numbers and the
  table are in the study note.

## Decisions and evidence (build)

- 2026-11-27: the user approved the build through the sky-look session ("Yes, hand it over"), Sky clouds flat / volumetric behind
  one Graphics setting, flat by default.
- Full preset picks volumetric; Laptop and Balanced flat; a stored file with no choice keeps its preset (as Land detail).
- Pictures, off-screen on arch (`tools/sky_capture.gd --clouds=`), flat | volumetric sheets in arch storage `feat378/p4_*.jpg` and
  `p2_sky_storm-sky-flash.jpg`: under cloud the volume averages as bright as flat (mean 133.5 against 135.8); a storm deck stays
  dark and keeps its streaks; noon and sunset unchanged; the room and low views unchanged.
- Some first shots of a capture run come out black in both looks alike (a capture timing hitch, not this change).

## Handoff / resume

Updated: 2026-11-27 (laptop session)
Commit: branch feat/378-volumetric-clouds (see the hand-over message for the SHA)
Implemented: sky.gdshader body moved to sky_dome.gdshaderinc; sky_volumetric.gdshader (half-res pass, VOLUMETRIC_CLOUDS);
SkyDome swaps the shader by GraphicsSettings.live_sky_clouds() (`clouds_wanted` for tests), sends only the shader's uniforms,
eases `volume` by presence and MapLighting's `reading`; GraphicsSettings sky_clouds key, presets, Compatibility flat; the dialog's
Sky clouds row; sky_capture `--clouds=`, frame_cost_probe `--sky-clouds=` and `--sky=`.
Validation: weather_smoke and graphics_settings_smoke pass on arch; full-map frame cost in the study note; quick_gate on arch (hand-over message).
Next action: the user looks at the volumetric clouds in the game (Settings > Graphics > Sky clouds).
Blockers / unverified: not measured on the ThinkPad's iGPU (Laptop preset keeps flat); Mobile renderer not looked at.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed 2026-11-27; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply
- the branch field was: feat/378-volumetric-clouds@5dc4e92ef
- staged by the old landing rule (an id in a commit message): a first candidate for the fingerprint check against the bake of its filing day (FIX.791 step 4)

## Refresh 2026-12-22

On main since 2026-11-27: 5dc4e92ef (old history, came over with the import aed458f614 of 2026-12-01). sky_volumetric.gdshader is on main behind Settings > Graphics > Sky clouds. Open: an independent review and the named check (tests/graphics_settings_smoke.gd).

## Superseded 2026-12-22 by FEAT.723

Retired by the user 2026-12-22: "Are volumetric clouds even working? I didn't like the way they looked. Lets disable and retire volumentric clouds for now." ADR 0527.
