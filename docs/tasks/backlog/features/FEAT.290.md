---
id: "FEAT.290"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
closed: "2026-11-27"
---

# FEAT.290 — Land cover drawing 2: the bake's cover map and the land shader reading it
## Goal and scope

Linked: FEAT.288 (phases 0 and 2: codecs, the 28-layer ground array), FEAT.196. Phases 1 and 3 of the land-cover design
(knowledge repo: proposals/land-cover-render-2026-11-15/DESIGN.md sections 4-6, 10, 13): every outdoor room's ground drawn by its
own words. Phase 1: `bake/cover_stage.py` (planes stage, after the paint) writes `cover.bin` + `cover.json` from the lc-3 reading
(`data/overlays/readings_land.json.gz`); elf lands in `data/vocab/cover_areas.json`. Phase 3: the land shader reads it
(`src/shared/world/shaders/cover_ground.gdshaderinc`, `ground_surface.gdshaderinc`, `world_terrain.gdshader`, `land_paint.gdshaderinc`).

## Acceptance

- A room's ground is its words' kinds (base A/B with share, state tint, accents as tinted patches; `few` a small sure patch).
- No words: neighbours' ground, then the area's usual ground for the terrain, then the terrain default.
- Crops one whole field per farm room, never on roads, built ground or water; no snow written; elf lands' bloom bit.
- The game decides no ground kind: no reader of paint_classes.bin, no noise-zone grass choice (tests/test_cover_forbid.py).
- Forward+, Mobile and Compatibility shaders compile (Compatibility draws the flat cover colours).

## Validation

tests.test_cover_stage (rules on made-up rooms), tests.test_cover_codecs, tests.test_cover_forbid, shader_compile_smoke (headless,
Forward+ and Compatibility under xvfb), one preview_bake --steps=land --then=capture, quick_gate, handover_check.

## Decisions and evidence

- Fill order neighbours -> area (same terrain) -> terrain default (the brief: "then the area's usual ground"); base rows under
  confidence 0.4 count as no words; crops only from rows of 0.7+.
- Elf lands: Lorien, Rivendell, the Grey Havens, Eregion, Ost-in-Edhil (Lindon and the Woodland Realm listed; no such area on the map).
- paint_classes.bin stays a bake file (the crags' stony weights, the planes stage's rock footprints and gravel bars) with no game
  reader; manifest kept "world", not loaded. Its removal and a home for the gravel bars' look: follow-up.
- Mountain samplers into the array (design section 10 phase 3 row) deferred: they draw rock pictures, they decide no ground kind.
- The 28-layer ground pack (FEAT.288) was never pushed to the store: installed locally from storage/tmp/cover-textures/pack with
  the import's slices 2 x 14; the landing must push the ground pack.

## Handoff / resume

Updated: 2026-11-16 03:20 CET
Commit: see git log of feat/cover-stage (pushed)
Implemented: phase 1 (bake/cover_stage.py in the planes stage after the paint; cover.bin/cover.json; manifest inputs/outputs; rule
tests) and phase 3 (cover_ground.gdshaderinc reads cover.bin; ground_surface draws the cover's layers by height blend, state tint,
accent patch tints with a sure `few` blob; paint_classes reader, noise-zone grass, brush/stony grounds deleted from src/;
tests/test_cover_forbid.py).
Validation: python unit tests green (cover_stage, cover_codecs, cover_forbid, lean_land, code_stages, bake_manifest, paint_stage,
store_check, file_sizes, bake_layering); shader_compile_smoke ok headless, Forward+ and Compatibility (before the last small
GDScript move of the faces/cover binding into WorldSurface.bind_faces_and_cover()). One quick_gate ran before that fix round: its
python reds are fixed; terrain_smoke failed 4 checks on closed side bands (corner FIELD sides), not yet checked against main.
PREVIEW PENDING, MORNING (coordinator: no preview tonight). Planned: tools/preview_bake.sh --steps=land
--then=capture:104521,10043,101783,117759,101677,107471,1866,5804 (heath, grain, thistles, clay, sand, forest floor, cobbled road,
nettles on cracked earth).
Look (2026-11-16): look reworked on feat/cover-look, preview pending a slot. The flat paint came from cover_layer_base(): hand colours
in sRGB numbers used as linear (too light) times strong kind tints (clay 1.35/0.55, ash 0.42 with burnt 0.45 and char 0.35 = near black,
dry grass, moss), accents mixed toward c*tint at up to 0.8, and cover_read()'s wander drawn from fine noise (a jitter on the cells' lines,
the quilt). Now: cover colour = the layer's picture mean (bake/cover_codecs.py LAYER_MEAN, muted by LAYER_CHROMA) times a tint capped near
1 (TINT_CAP, STATE_CAP, ACCENT_CAP); accents grained and held inside the ground layers' light range; cells weigh 1 on their square
falling off over COVER_EDGE units at a point wandered by COVER_WARP's turned value-noise sweeps; a short ground array is a loud error
(CoverCodecs.checked_ground()) and gs_layer() guards past-the-array layers. Rule tests: tests/test_cover_look.py.
Next action: shader_compile_smoke (Forward+, Compatibility), then the preview capture above, then quick_gate once (check terrain_smoke against main), handover_check.
Blockers / unverified: the look (no capture yet); frame cost unmeasured on the ThinkPad; the 28-layer ground pack is installed only
in this worktree (from storage/tmp/cover-textures/pack, import slices 2 x 14) and must be pushed to the store with the landing.

## Cover detail (2026-11-16, branch feat/cover-detail, on feat/cover-look)

The user: flat textures do not tell what the ground is ("crops are not a yellow square"); recognition from shape and 3D detail.

- Fields: the bake gives each crop room a row direction (bake/cover_stage.py row_step(): along the road or river beside it, else the core's
  longer axis, else one of four by the room's hash), written in cover.bin's base texel R/G bits 5-7 (6-bit step over half a turn;
  KIND_MASK 31 for the kinds; bake/cover_codecs.py header) and in cover.json as `rows` (degrees). The land shader draws furrow rows
  (cover_ridge(): the crop's ridge layer and tint, straw when harvested, on the ridges; tilled soil between; box-filtered by the pixel).
  CROP_ROW table per crop kind (spacing 0.9-1.2, orchard none).
- Near pieces: src/runtime/world/cover_plan.gd (CoverPlan, pure) plans crops on the ridges' middle lines, accent plants where the shader's
  patch mask holds (cover_finish()'s mask ported: same noise image, absolute coordinates, integer hashes for the `few` blob), tufts by the
  ground's kind; src/runtime/world/cover_clutter.gd (MapWindow hook) plans chunks on workers, sets them on the ground in 2.5 ms slices,
  keeps them off paths (paint g), water (classes, reaches), steep ground, a room's middle and cells with built floors or footprints,
  draws one MultiMesh per mesh per 2x2-cell chunk. Models: lcplants_* where installed (batch lcplants-1116), else kit pieces, else
  procedural clumps (cover_clutter.gdshader). Accents with no model (requests in docs/model-requests.md): wildflowers, clover, thistles,
  roses, weeds, bracken, thorns.
- LAND_DETAIL_SCALE (bake/cover_codecs.py, generated to CoverCodecs and the shader include): every outdoor detail size and spacing times
  it; densities per 100 square detail units.
- The accent masks and the cells' wander are now read on the absolute world point (they stayed with the window's origin before).

Validation: tests.test_cover_codecs, tests.test_cover_stage (row rules, row bits), tests/cover_plan_smoke.gd (rows straight, inside the
plot, plants inside the shader's patches, counted accents, off water and paths), shader_compile_smoke headless + xvfb Forward+ and
Compatibility; captures against the cover-look preview (rows and pieces drawn, +~25 draw calls, +~25k primitives).
PREVIEW PENDING (coordinator): tools/preview_bake.sh --steps=land --then=capture:117759,10043,5804,101783,104521,101677,101947,104624,104577,110645,110429

## Outcome 2026-11-21 (coordinator close-out)

Landed on main 11-16/17: phase 1 (bb7cc0fdc and before), phase 3 (bb7cc0fdc), the look (f0c0f8d72, 25189411f, 6227e1ae4),
cover detail (4b218f8b8, 33077f005), regional grounds (0561aeea7, 235253a55), variety back (61c4d1139); the ground pack with the
28-layer array is in the store (233533a83). The record still said stage fixing with the 11-16 worker as owner: nothing of the
acceptance is open in code, so it goes to the user's look.
Follow-ups, not part of this ticket (file when taken up): paint_classes.bin removal and a home for the gravel bars' look; the
mountain samplers into the array (deferred, design section 10); models for the accents with none (docs/model-requests.md); the
cover's frame cost on the ThinkPad (FEAT.300's laptop numbers).
