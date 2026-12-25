---
id: "FEAT.375"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close all of this", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.375 — Sky look: scattering model, shaded clouds, horizon haze, sun and moon glow (ideas from Sky3D and Skydome)
## Goal and scope

Make our own sky (`SkyDome`, `sky.gdshader`) look better by borrowing techniques from the Godot Sky3D and Skydome
plugins, without adopting either (no addons). Everything SkyDome drives stays: MUME hour, SkyModel sun and moon,
weather, Darkness, flashes, presence/exposure fade, the flat backdrop below the horizon, haze. The shader keeps no
clock of its own. Muted colours, readability first, Compatibility renderer, colour_space.gdshaderinc, radiance 32.

Owned paths: `src/runtime/world/shaders/sky.gdshader`, `src/runtime/render/sky_dome.gd`, `tests/weather_smoke.gd`.

## Acceptance

- Clear day: the sky is brighter and whiter towards the sun and a little dimmer opposite it (a scattering model), with
  no cyan halo, no rim and no new hues: MapLighting's zenith and horizon stay the palette.
- Twilight keeps the muted colours (no lavender sky); a pale band of thick air lies along the horizon.
- Clouds have lit edges towards the sun, shaded bodies on the far side of billows, a silver lining before the sun,
  and take the horizon's colour far away; at night a bright moon lights them faintly; under the Darkness nothing does.
- Map view, storm, Darkness and under-roof views unchanged in readability.

## Validation

`tests/weather_smoke.gd` (new checks: no air at night, clouds lit by the sun by day and the moon at night, none
under the Darkness); `tools/remote_gate.sh feat/375-sky`; off-screen `tools/sky_capture.gd` before/after on arch.

## Decisions and evidence

- Licences: Sky3D (https://github.com/TokisanGames/Sky3D) is MIT: its Rayleigh/Mie phase functions, simple optical
  depth and atmospheric scatter are adapted in sky.gdshader with the copyright lines. Skydome
  (https://github.com/gamesnotdeveloped/godot-skydome) is MPL-2.0 (file-level copyleft): no code copied, only ideas
  (a wide warp of the cloud pattern, forward-scatter lining, horizon air band), in our own words.
- The model's colours are not used directly: its sky at a direction is divided by the model's own gradient (horizon
  square to the sun to zenith), and only the softened brightness and a whitening near the sun are applied to the
  hand gradient. A first try with the model's tint gave a cyan aureole and lavender twilights (captures round 1).
- Cloud light is one extra look-up of the pattern a step towards the lamp (2 texture reads): Beer-law shade from the
  cloud in the way, a lit edge where the cloud thins towards the lamp. 5+2 reads per pixel against 3 before.
- Captures (arch, `~/mume/storage/feat375/before`, `after1`, `after2`, `after`): noon, dawn, dusk, sunset, night with
  moon, cloudy, storm, Darkness, stars, moon-full; map views unchanged.
- Cost (perf train 2026-11-28, Full, Mobile, 3 runs): 8a809f9d6 → b969d08f1 median frame 40.4 → 48.4 ms, GPU 0.5 → 5.5 ms; p99 not up.
  Report: ~/mume/storage/perf/train-2026-11-27/report.md.

## Handoff / resume

Updated: 2026-11-27 CET
Commit: see branch feat/375-sky
Implemented: scattering-shaped sky, horizon band, limb-darkened sun, wide moon glow, lit and shaded clouds.
Validation: weather_smoke green on arch; gate below.
Next action: Coordinator lands (no bake needed: shader and runtime script only).
Blockers / unverified: not seen on the Compatibility (web) renderer itself; the shader uses only GLES3 functions.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed 2026-11-27; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply
- the branch field was: feat/375-sky
- staged by the old landing rule (an id in a commit message): a first candidate for the fingerprint check against the bake of its filing day (FIX.791 step 4)

## Refresh 2026-12-22

On main since 2026-11-27 (old history, came over with the import aed458f614 of 2026-12-01): `scatter()` stands in src/runtime/world/shaders/sky_dome.gdshaderinc. "Coordinator lands" is over. Open: an independent review and the named check (tests/weather_smoke.gd).

## Closed by the user, 2026-12-25

> Close all of this

Source: in chat to Orga Small, 2026-12-25. Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
