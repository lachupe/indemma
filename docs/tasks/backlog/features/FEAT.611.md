---
id: "FEAT.611"
kind: "feature"
status: "open"
priority: "P2"
area: "presentation/materials"
renamed_from: []
owner: "unassigned"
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
Commit: feat/visuals-poc
Implemented: Ticket filed.
Validation: none yet
Next action: Start after FEAT.609/FEAT.610.
Blockers / unverified: none
