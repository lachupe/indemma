---
id: "FIX.325"
kind: "fix"
status: "done"
priority: "P2"
area: "review/bake"
legacy_id: "FIX.325"
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.325 — BAKE.15 — Delete the runtime paths the bake made obsolete: Source.COARSE, the detail-noise branch, noise.py's claim
## Goal and scope

Draft BAKE.15 of FEAT.133 (indemma-knowledge `proposals/review-2026-10-28/bake/tickets.md`; extends FEAT.86 item 4, MAP
D2/D3, FIX.171): the client kept a second ground model (`GroundHeight.Source.COARSE`, height.bin bilinear "when there is no
fine grid") and the land's detail noise (LandHeight, world_terrain.gdshader), which the bake took over (`detail_baked`,
height_fine.bin ship in every bake), and a missing fine grid fell back silently.

## Done (branch fix/bake15-obsolete-paths)

- `WorldSurface.load_file()` requires world.json `height.detail_baked` and the fine grid (`load_fine()`), and refuses
  otherwise with `error` set, as for a schema mismatch; `bind()` no longer sets `detail`.
- `GroundHeight`: `Source.COARSE` and its bilinear branches (`land_at_point()`, `lattice()`, `has_grid()`, the near texture)
  are deleted; a surface without a fine grid is no land (`NONE`). `SAMPLER` stays for tests.
- The detail noise is deleted: `LandHeight.land_height_far()` is the surface's height (its `classes`, `mask`, `noise`,
  `detail`, `footprints`, `near_rooms()`, `footprint_calm()`, `sample*()` go), world_terrain.gdshader's `detail` uniform,
  `noise_at()`, `near_rooms()`, `sight_near()`, `footprint_calm()` and the footprint uniforms, GroundTextures' footprint
  calm and WorldTerrain's proxy, and the walker's read-back of the noise texture (one GPU read-back less).
- `bake/noise.py` says it owns its definition (docstrings only: the bake's code key is unchanged).
- Tests: ground_height_smoke parts b and d expect the refusal (a world folder without height_fine, or not detail_baked,
  sets `error` and builds no ground); part e restores the real fine grid; ground_model_fixture_smoke's made-up surface gets
  a fine grid; path_walk_smoke and portal_icons_smoke lose the checks of the deleted helpers.

## Left

- `native/band_body/src/terrain.cpp` holds no copy of the detail noise (its `swell` is the room relief's), so nothing
  there to delete; the ticket's "C++ twin" claim does not hold on 7a9e0526f.
- `bake/arda.py`'s second lattice is not a seeded variant of noise.py's: changing it changes the Arda read's numbers
  (a bake output change), so it waits for a release batch.
- The sight mask's `g` channel (WorldTerrain.update_sight()) fed only the deleted calm; it is still written.
- No look at the mountains (no visual change expected: on shipped data `detail` was 0 already).

## Acceptance

- `grep -rn 'COARSE\|detail_baked' src native` finds only the load-time requirement (and the comments naming it).
- ground_height_smoke part d: a world folder without height_fine.bin sets `WorldSurface.error`, no ground built.
- native_bands_smoke passes.

## Handoff / resume

Updated: 2026-10-29 (Europe)
Validation: room_fingerprint --kit 0 of 3005 rooms differ against main 7a9e0526f; space_dump --all 0 differences;
settle_input, arrow_census and ledge_input byte-identical to main's; the bake's Python code keys equal main's (no trial
bake needed: no bake code changed). quick_gate with the touched tests: see the report.

## Closed 2026-12-11 (Track C triage)

Verified on origin/main: GroundHeight.Source is {NONE, SAMPLER, FINE} (src/shared/map/height/ground_height.gd:7), no Source.COARSE; world_surface.gd requires detail_baked (acceptance 1). The ticket's own record lists the deletions as done; bake/arda.py's second lattice stays a release-batch matter named in its Left section.
