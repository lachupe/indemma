---
id: "FEAT.377"
kind: "feature"
status: "done"
priority: "P2"
area: "water/render"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close all of this", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.377 — Water reflections: screen-space reflections on the rivers' and lakes' water, a Graphics switch
## Goal and scope

The user, 2026-11-27 (session on Godot plugins): Indemma's own water stays (baked reaches, per-room flow, the clearing round the
character), but screen-space reflections are wanted on it, behind a graphics switch since they cost GPU time; the web build does
not matter for now.

Our water is see-through (`blend_mix, depth_draw_never`) and Godot's Environment SSR reflects on opaque surfaces only, so the
reflection is ray-marched in the water shaders themselves from the screen's colour and depth (technique after marcelb's MIT
"Transparent SSR Water Shader", github.com/marcelb/GodotSSRWater; written anew, credited in the include).

Owned paths: `src/runtime/world/shaders/water_ssr.gdshaderinc` (new), `water_reach.gdshader` (rivers, lakes, the rooms' sea
reaches), `water_surface.gdshader` (the sheet over a room under water), `GraphicsSettings` (`water_reflections`: off / low /
high; presets laptop off, balanced low, full high), `GraphicsDialog` (row "Water reflections"), `WorldTerrain` (hands the global
`water_ssr` each frame, so a change shows at once), the capture console's `#water` and `#stats` gpu_ms.

Joined with FEAT.376 (foam, bed light, coast surf; merged into this branch, lands with it): one row Graphics > Water, Plain / Low /
High, stored as [indemma] `water`. Plain: the water alone (`water_detail` 0, no reflections). Low: FEAT.376's looks and reflection
rays of 16 steps reaching 8 cells. High: the same, 32 steps reaching 16 cells (the user, 2026-11-27: "reach further", so far shores
show in open water). Presets Laptop Plain, Balanced Low, Full High. The row stands after Shadows and Tree shadows (the light rows).

Not covered: the world's own painted sea and lakes past the rooms (`world_terrain.gdshader`, unshaded and opaque) and the sea
round an instance (`sea_surround.gdshader`, opaque): an opaque pass cannot read the screen copy, which is made before the
transparent pass; they keep their look. The rooms' sea reaches (Gulf of Lhun, tidal Lhun) do reflect.

## Acceptance

- With Water reflections on, banks, trees, houses and figures by the water show mirrored in it at a glancing look (the
  character's eyes); the map camera looking down sees next to none (Fresnel, held under the old sky share of 0.22).
- Where the ray misses or leaves the screen, and with the switch off, the water shows the `water_sky` colour as before.
- The reflection changes colour only, never ALPHA: the bed and swimmers show through the water as before; the clearing
  in front of the character (water_surface) stays.
- Switching in Game > Graphics > Water shows at once, no restart; Compatibility draws no reflections (its note says so) but keeps
  FEAT.376's looks.

## Validation

Gate on arch (worktree indemma-waterssr, be66a3677: the code as it lands but FEAT.376's last constants and ticket text):
`tools/quick_gate.sh graphics_settings_smoke shader_compile_smoke shader_warmup_smoke sea_colour_smoke sea_beyond_smoke
instance_sea_smoke`: 8 of 9 green; sea_colour_smoke red on "west of River Lhun 104394 is the sea: water false, mask false", red the
same on main b92e3aa82 (tests/run_all.sh --no-cache sea_colour_smoke in a main checkout), not this branch. Logs:
arch:~/mume/storage/tmp/indemma-gate-3497725. 67 Python modules green. Bake: none needed (shaders and runtime scripts; the gate
says "godot code changed: unknown until probed" for world_terrain.gd, which only hands two shader globals).

Pictures, off screen on arch (capture console, 1920x1080, noon): arch:~/mume/storage/water-ssr/r1 (first look), r2 and r3 (lakes
298 and 11864, four bearings, 4- and 16-cell rays), r4 (sea 104394 and the Gulf 110559 at four bearings, river 104369; Plain / Low
/ High). Seen: banks, trees, a house and boulders mirrored softly at a low look; with the long rays the far tree line across open
sea mirrored too; the map view unchanged (no reflection looking down); the bed and swimmers show through as before (ALPHA
untouched). Low and High look alike at these distances.

Cost: see Decisions (per-pass GPU profile).

## Decisions and evidence

- Reflection written as EMISSION (light from the lit screen copy, linear) with the same share taken out of ALBEDO, so it does
  not get lit a second time and darkens with the night with the scene it mirrors.
- The march is skipped where the Fresnel share is under 0.03 (looking down), so the map view costs next to nothing.
- Rays: steps grow with the square of the distance (fine near a bank's foot, coarse far out), a jittered start, four halvings to
  refine a hit, fades at the screen's edge, over the ray's last quarter and for rays turned back to the camera.
- Not covered and why: the world's painted sea and lakes past the rooms (world_terrain, unshaded, opaque) and the sea round an
  instance (sea_surround, opaque) draw in the opaque pass, before the screen copy exists.
- Cost on arch (RTX 3060 Ti, 1920x1080, the full map, noon). Whole-frame GPU time is unreadable there (the GPU is shared with the
  other sessions' jobs; it sat at the shared pace, ~15.3 ms, whatever the setting), so per pass from Godot's --gpu-profile, Plain /
  Low / High alternated four times per view in one run (arch:~/mume/storage/water-ssr/r5; main the same views: base5):
  | view | screen copy (new) | transparent pass: main / Plain / Low / High |
  | river 104369, eyes | 0.23 | 0.59 / 0.82 / 1.08 / 1.23 |
  | sea 104394, eyes   | 0.23 | 0.44 / 0.73 / 0.94 / 1.11 |
  | lake 298, eyes     | 0.19 | 0.39 / 0.66 / 0.77 / 0.81 |
  | lake 298, map      | 0.23 | 0.19 / 0.30 / 0.34 / 0.34 |
  So the reflections cost up to about 0.26 ms (Low) and 0.4 ms (High) per frame in an eye view over water, next to nothing from
  the map camera; the screen copy (~0.2 ms) is paid on every setting, Plain too, because the shader declares the screen texture.
  The main-to-Plain rise of the transparent pass (+0.1 to 0.3) is FEAT.376's code plus a busier GPU in that run (its opaque pass
  ran ~15 % slower than in the main run too): read across runs with care.
  A follow-up could spare Plain the screen copy: a shader variant without the screen texture, swapped in on Plain.

## Handoff / resume

Updated: 2026-11-27 CET
Commit: feat/water-ssr (FEAT.376's feat/water-foam-caustics-swell merged in up to f301bbff5)
Implemented: see Goal.
Validation: see Validation.
Next action: the coordinator lands feat/water-ssr (FEAT.376 and FEAT.377 together; no bake).
Blockers / unverified: sea_colour_smoke red on main too (FIX.676: west of River Lhun 104394 is land again, needs a bake): the
landing waits on the user's word (fix the land first, or land past the known red).

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed 2026-11-27; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply
- the branch field was: feat/water-ssr@a957e79c9
- staged by the old landing rule (an id in a commit message): a first candidate for the fingerprint check against the bake of its filing day (FIX.791 step 4)

## Refresh 2026-12-22

On main since 2026-11-27: a957e79c9 (old history, came over with the import aed458f614 of 2026-12-01). "The landing waits on the user's word" is over. Open: an independent review and the named check (tests/shader_compile_smoke.gd).

## Closed by the user, 2026-12-25

> Close all of this

Source: in chat to Orga Small, 2026-12-25. Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
