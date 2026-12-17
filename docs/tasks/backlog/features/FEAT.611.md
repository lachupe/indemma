---
id: "FEAT.611"
kind: "feature"
status: "needs-verification"
priority: "P2"
area: "presentation/materials"
renamed_from: []
owner: "unassigned"
landed: "5909c3f711c1 2026-12-13"
asked_user: "2026-12-16 5909c3f711c1 b3fc50d07d6e9265 the user decided 2026-12-16: \"Yes, do as you said, close and put stuff on acceptance tab.\" (features and the board fixes to the acceptance page)"
stage: "user"
branch: "feat/visuals-356"
---

# FEAT.611 — Visuals 3: PBR roughness and specular variation in palette.gdshader
## Goal and scope

Third slice of the [Improving visuals track](../../../plan/visuals-track.md). Stop flattening every building, roof, stone, timber, and prop mesh to uniform chalky matte (`ROUGHNESS = 0.94; SPECULAR = 0.15` in `src/runtime/world/shaders/palette.gdshader`, and `specular_disabled` in `side_piece.gdshader` / `cover_clutter.gdshader`).

- Pass per-model roughness/ORM maps where models supply them (Meshy assets) and derive subtle micro-roughness/specular variation by material kind (slate roofs, wet stone, timber, wrought iron, plaster) for kit pieces.
- Tune `palette.gdshaderinc` saturation preservation so slate, dark timber, warm plaster, and mossy stone retain natural material separation instead of collapsing into one flat hue.
- Respect ADR 0293 (stay at or under 16 texture inputs on every renderer).

Owned paths: `src/runtime/world/shaders/palette.gdshader`, `src/runtime/world/shaders/palette.gdshaderinc`, `src/runtime/world/shaders/side_piece.gdshader`, `src/runtime/render/material_library.gd`.

Fact and owner: `render.materials` (`src/runtime/render/material_library.gd`).

## Acceptance

- Roofs, wet stones, iron fixtures, and timber surfaces exhibit physically distinct roughness and grazing sky/lamp specular highlights without looking plastic.
- Texture sampler budget remains within ADR 0293 on Forward+, Mobile, and Compatibility.

## Validation

- `tests/material_library_smoke.gd`, `tests/material_kinds_smoke.gd`, and before/after Bree captures.

## Decisions and evidence

- 2026-12-13: Filed as slice 3 of `docs/plan/visuals-track.md`.

## Handoff / resume

Updated: 2026-12-13
Commit: feat/visuals-356
Implemented: Passed authored `base_roughness` and `base_metallic` through `Palette.shade()` / `SHARED_PARAMETERS`, added `palette_pbr()` in `palette.gdshaderinc` (material-kind roughness/specular separation for slate, shingles, thatch, stone/paving, iron/timber/plaster, plus sky-exposed rain wetness via existing `cover_map`/`cover_land` with zero extra samplers), enabled PBR output in `palette.gdshader` and `palette_both.gdshader`, enabled gentle specular in `side_piece.gdshader`, registered `render.palette_pbr`.
Validation: `material_library_smoke.gd` (54 checks), `architecture_smoke.gd` (46 checks), Forward+ Bree captures (0 shader errors).
Next action: Land `feat/visuals-356` via Coordinator.
Blockers / unverified: none
