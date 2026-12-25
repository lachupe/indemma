---
id: "FEAT.376"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close all of this", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.376 — Water looks: foam at banks and round things in the water, faint caustics on shallow beds, Gerstner swell on the open sea
## Goal and scope

Borrow three cheap looks from Godot Asset Store water plugins into Indemma's own water shaders (the user, 2026-11-27, in the
Godot plugins session: keep our water system, borrow looks, adopt no plugin). Screen-space reflections are a separate
session (water-ssr) and are not touched here.

1. Foam along the banks and as a collar round anything standing in the water (rocks, pillars, posts, someone wading), from
   the scene's depth behind the reach's sheet; carried by the existing flow map on rivers; a surf that comes and goes with
   the swell on the sea's water and on the world sea's coast.
2. Faint caustics on shallow beds, fading with depth, distance and night (new global `water_sun` from MapLighting).
3. Gerstner-style swell for the sea (`sea_waves()`, used by every sea: world, round an instance, rooms' sea, sheet over a
   sunken room): sharp crests, broad troughs, caps where the trains crowd the water (the Jacobian), not at height alone.

Paths: `src/shared/world/shaders/water.gdshaderinc`, `water_reach.gdshader`, `world_terrain.gdshader`,
`src/runtime/render/map_lighting.gd`, `project.godot` (shader global).

## Acceptance

- Muted Tolkien look, readability first: foam pale grey-green, broken, slow, never a ring all round, fading with distance;
  nothing shimmers (the reason an earlier edge foam was taken out, 2026-10-18 "calmer water").
- Caustics only by day, only on shallow beds, near the camera; none at night, under rock or past the rooms' side.
- No line of foam where the world's sea meets the rooms' sea (the open side stays one water).
- Compiles on Forward+, Mobile, Compatibility (`shader_compile_smoke`).

## Validation

`tools/remote_gate.sh feat/water-foam-caustics-swell shader_compile_smoke shader_warmup_smoke sea_colour_smoke sea_beyond_smoke
instance_sea_smoke`; off-screen pictures of a river bank, a lake shore with something standing in it, the Gulf of Lhun coast and
the deep sea, by day and night, judged against the acceptance.

## Decisions and evidence

- Licences (checked 2026-11-27): Stylized Water Shader (EmacE Art) is under its own proprietary "EmacEArt Asset License":
  ideas only, nothing copied. Ocean3D Lite is MIT (Justin Schroeder, github.com/Ocean3D-Org/ocean3d-lite); the Gerstner
  method is the textbook one (GPU Gems 1 ch. 1), reimplemented and credited in a comment, no code taken.
- No vertex displacement: the sea sheets and the terrain's sea have too few vertices and meet the land and the rooms' sea at
  fixed edges; the Gerstner profile is in the shading (colour at the point the water was carried from, one fixed-point step).
- Not behind a graphics switch: the three cost a few noise reads a pixel on the water only.

## Handoff / resume

Updated: 2026-11-27 CET
Commit: feat/water-foam-caustics-swell 154a3012f + this note; merged into FEAT.377's feat/water-ssr (lands with it, never alone)
Implemented: bank/collar foam and shallow-bed caustics (water_reach), coast surf (world_terrain), Gerstner sea_waves() with
Jacobian caps, shader globals water_sun (MapLighting) and water_detail (FEAT.377's Graphics > Water row: Plain 0, Low/High 1).
The user, 2026-11-27: "make it more visible and also hide it behind a graphics switch"; joint row with the reflections.
Validation: arch, 154a3012f: shader_compile_smoke, shader_warmup_smoke pass (earlier: sea_beyond, instance_sea pass;
sea_colour_smoke's data check "west of River Lhun 104394 is the sea" red on main too). Pictures arch:~/mume/storage/waterlooks/
{before,after2}: foam a pale broken rim along every bank (A Bend 900, Iron Bridge 238), muted; faint surf on River Lhun 104394's
east shore; caps move with the Gerstner crests.
Next action: none here; FEAT.377's hand-over carries it.
Caustics (f301bbff5): a debug capture showed water_sun 1 at noon and the river beds about 2 units down, so the pattern lived
only in the band under 1.6 at the banks, under the foam; now it reaches 2.5 (fading from 1.2). Pictures after3: a faint web of
light across A Bend in the Tributary 900 at noon, none at night; shader_compile_smoke passes.
Blockers / unverified: a cap cut by a straight line where the rooms' calm sea meets the deep sea's strong waves (also on main);
no picture of water_surface or sea_surround.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed 2026-11-27; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply
- the branch field was: feat/water-ssr@a957e79c9
- staged by the old landing rule (an id in a commit message): a first candidate for the fingerprint check against the bake of its filing day (FIX.791 step 4)

## Refresh 2026-12-22

On main since 2026-11-27: a957e79c9 (old history, came over with the import aed458f614 of 2026-12-01). Foam, caustics and the swell are in the water shaders. Open: an independent review and the named check (tests/shader_compile_smoke.gd).

## Closed by the user, 2026-12-25

> Close all of this

Source: in chat to Orga Small, 2026-12-25. Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
