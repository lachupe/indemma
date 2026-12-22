---
id: "FIX.869"
kind: "fix"
status: "superseded"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-18"
---

# FIX.869 — Dead tangents after FIX.529: ensure_tangents in ~20 .glb.import files and the ARRAY_TANGENT carriers (imported_source, nature_kit, shader_warmup)
## Goal and scope

Fable's review of fix/lane1-small (2026-12-04, <storage>/coordinator/FABLE-lane1-small.md): since FIX.529 no shader reads
TANGENT (the normal map's frame comes from screen derivatives), so the tangents the imports and meshes still carry are
dead weight: `ensure_tangents` in about 20 .glb.import files, and the ARRAY_TANGENT carriers in
src/runtime/.../imported_source.gd, nature_kit.gd and shader_warmup.gd. Remove them, and forbid them back.

Fact and owner: "no mesh carries tangents": tests/test_tangent_free_shaders.py (FIX.529's ratchet) extended to the
imports and the mesh builders.

## Acceptance

- No .glb.import asks for tangents; no runtime mesh builder writes ARRAY_TANGENT; a test forbids both.
- Memory or import time measured before and after (a note, not a check).

## Validation

test_tangent_free_shaders, shader_compile_smoke; a reimport of the touched models (bake: check with the coordinator
whether the .import change needs a reimport in the store).

## Handoff / resume

Updated: 2026-12-04 CET

## Superseded 2026-12-17 (old bugs batch 17): the premise does not hold

FIX.529 took tangents out of the project's .gdshader files only; tangents are not dead weight in the game:
- The renderer gives every surface with normals a tangent array of its own when none is given (the RenderingServer sets
  ARRAY_FORMAT_TANGENT on it: tests/tangents_smoke.gd's header; src/runtime/core/imported_source.gd held(), which mirrors
  RenderingServer::_surface_set_data() bit for bit). Turning `meshes/ensure_tangents` off saves no memory: the surface still carries
  tangents, the renderer's arbitrary ones in place of the importer's MikkTSpace ones.
- The 21 .glb.import files that ask for them (assets/cavekit, assets/dungeonkit, assets/doors/meshy/Statuary_Door_Meshy) are models with
  no normal map in their materials (read from each GLB's JSON chunk), so the setting changes neither memory nor the picture; a reimport for
  nothing is not worth a store push.
- The "carriers" are not builders that add dead tangents: imported_source.gd decodes and mirrors what the renderer stores;
  shader_warmup.gd's FORMAT_BITS are the formats the real surfaces have (the renderer adds the tangent bit), and its TANGENT_FEATURES find
  materials that need tangents; nature_kit.gd writes none. Normal-mapped StandardMaterial3D are still drawn (MaterialLibrary.textured()
  with a normal map: room_trees.gd's deck planks, whose SurfaceTool.generate_tangents() is what that map needs), so a test forbidding
  ARRAY_TANGENT or generate_tangents() in the builders would break them.
Nothing to change; the shader rule stays with tests/test_tangent_free_shaders.py.
