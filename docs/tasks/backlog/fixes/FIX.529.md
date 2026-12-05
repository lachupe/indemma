---
id: "FIX.529"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "7a69e032b429 2026-12-04"
stage: "shots"
branch: "fix/lane1-small"
stage_note: "test-only by the verify backlog's reading 2026-12-04 (nothing a room picture shows): python3 tools/verify_tickets.py prove FIX.529 on a main checkout with a Godot slot"
prove_by: "shader_compile_smoke,test_tangent_free_shaders.py"
---

# FIX.529 — palette_fade shader needs tangents; code-built meshes have none (render warning spam)
## Goal and scope

The user, 2026-11-15, from the game's console:

```
WARNING: Attempting to use a shader (res://src/runtime/world/shaders/palette_fade.gdshader) that requires tangents with a mesh
that doesn't contain tangents. Ensure that meshes are imported with the 'ensure_tangents' option. If creating your own meshes,
add an `ARRAY_TANGENT` array (when using ArrayMesh) or call `generate_tangents()` (when using SurfaceTool).
     at: _geometry_instance_add_surface_with_material (servers/rendering/renderer_rd/forward_clustered/render_forward_clustered.cpp:4281)
```

repeated many times.

Why: palette_fade.gdshader writes NORMAL_MAP (line 22-24, inside `if (use_normal_map)`). In Godot a shader that writes NORMAL_MAP
anywhere needs tangents on every mesh it draws, whatever the uniform says at run time. Code-built meshes (SurfaceTool / ArrayMesh
without ARRAY_TANGENT: kit wall pieces, WallPieces.build(), roofs, plates) have none. So each such surface warns. Where the normal
map is on, its shading is wrong too (no tangent frame). Users of the shader: map_roof.gd, palette.gd, map_lighting.gd,
shader_warmup.gd, palette.gdshader.

Class fix (AGENTS.md principle 1), one of:
- every mesh the game builds in code goes through one helper that calls generate_tangents() (needs UVs) or adds tangents. A test
  forbids `SurfaceTool.commit()` outside that helper;
- or the normal-map path is a separate shader variant (palette_fade_nm) used only for meshes that have tangents (imported with
  ensure_tangents). palette_fade itself never writes NORMAL_MAP.

Pick by cost: generate_tangents() on every built mesh costs build time and memory; the variant costs one more shader to warm up
(shader_warmup.gd).

## Acceptance

- A run through a few areas (towns, caves, walls) prints no "requires tangents" warning (a smoke that counts them over a walk of
  the test rooms, 0).
- Normal-mapped surfaces still shade as before where the meshes have tangents.

## Validation

The smoke; quick_gate.

## Decisions and evidence

Cause read from the shader and Godot's rule; the meshes that trip it not listed yet.

## Handoff / resume

Updated: 2026-12-03 CET
Commit: branch fix/lane1-small
Implemented: palette_fade already wrote no NORMAL_MAP on main; the other palette shaders (palette, palette_both,
palette_cutout, palette_canopy) still did, and the canopy's crown_vertex wrote TANGENT/BINORMAL. Source fix: the shaders
stop needing tangents. palette.gdshaderinc mapped_normal() lays the normal map with a frame read from the screen (the
derivatives of VERTEX and UV, a cotangent frame) and writes NORMAL; crown_vertex bends only NORMAL. Every mesh, built in
code or imported, draws without the warning, and a normal map shades with a right frame on code-built meshes too.
tests/test_tangent_free_shaders.py forbids NORMAL_MAP, BENT_NORMAL_MAP, TANGENT, BINORMAL, ANISOTROPY in every
.gdshader/.gdshaderinc (ratchet 0; red on main: palette.gdshader:30 and four more).
Validation: test_tangent_free_shaders; shader_compile_smoke (headless, and xvfb Forward+); quick_gate.
Next action: land; at the trial look, a normal-mapped model (a Meshy tower) shades as before.
Fable's review (2026-12-04): the frame is signed by the determinant (dot(along_x, across_y)), as rock_relief_uv()
does, so it is right whichever way dFdy runs; the frame comes from the mesh UV, the map is read at the parallax uv
before any branch. No warning-count smoke (the headless renderer never prints the warning); the trial picture of a
normal-mapped model stays owed.
