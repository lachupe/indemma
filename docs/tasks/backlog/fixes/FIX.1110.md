---
id: "FIX.1110"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "ad0a4f8f5752 2026-12-12"
closed: "2026-12-16"
---

# FIX.1110 — Compatibility colour space: cover_clutter, cave_formation and road_surface through colour_space.gdshaderinc
## Goal and scope

Three shaders hand-converted sRGB colours to linear instead of calling `colour_space.gdshaderinc`:

- `src/runtime/world/shaders/cover_clutter.gdshader` ran its own `clutter_linear(COLOR.rgb)` unconditionally, double-darkening clumps under Compatibility (`OUTPUT_IS_SRGB`).
- `src/runtime/world/shaders/cave_formation.gdshader` ran `pow(COLOR.rgb, vec3(2.2))` unconditionally, double-darkening cave formations under Compatibility.
- `src/shared/world/shaders/road_surface.gdshaderinc` ran `pow(..., vec3(2.2))` inline on `street_stone_srgb(stones_kind)` and dwarven tiles even though `world_terrain_body.gdshaderinc` works in sRGB and calls `to_output()` once at the end. Route that darkening through a named `srgb_tone()` helper in `colour_space.gdshaderinc` while keeping `street_stone_srgb()` as the single owner of stone colours, preserving the exact user-tuned Forward+ look.

Route `cover_clutter.gdshader` and `cave_formation.gdshader` through `colour_space.gdshaderinc` (`to_output(COLOR.rgb)`), keep `road_surface.gdshaderinc` in sRGB, and add `tests/test_shader_colour_space.py` forbidding hand-written sRGB/gamma curves outside `colour_space.gdshaderinc`.

Fact and owner: new: shader.colour_space (owner `src/shared/world/shaders/colour_space.gdshaderinc:to_output`)

## Acceptance

- `cover_clutter.gdshader` and `cave_formation.gdshader` include `colour_space.gdshaderinc` and call `to_output(COLOR.rgb)` with no custom linear/gamma conversion.
- `road_surface.gdshaderinc` calls `srgb_tone(street_stone_srgb(stones_kind))` and `srgb_tone(vec3(0.60, 0.59, 0.57))` via `colour_space.gdshaderinc`, keeping `street_stone_srgb()` as the single colour owner and preserving the exact tuned look.
- `tests/test_shader_colour_space.py` passes and forbids `pow(..., vec3(2.2|2.4|...))` and sRGB transfer constants outside `colour_space.gdshaderinc`.
- `tests/test_shader_inputs.py`, `tests/test_fact_owners.py`, and `shader_compile_smoke` (forward_plus, mobile, gl_compatibility) pass.

## Validation

`python3 -m unittest tests.test_shader_colour_space tests.test_shader_inputs tests.test_fact_owners`; `GATE_JOBS=1 tools/quick_gate.sh shader_compile_smoke`; `tools/handover_check.sh`.

## Decisions and evidence

Surfaced by the 2026-12-12 rendering audit (`<storage>/perf/render-audit-1212/ALL-TIERS-PROPOSAL-FOR-REVIEW.md`, T2.3.3). User approved implementation 2026-12-12; Coordinator aligned (`e26d5f`) to land in the post-v0.2.0 update under a dedicated FIX ticket.

## Handoff / resume

Updated: 2026-12-12 CET
Commit: fix/compat-colour
Implemented: cover_clutter, cave_formation, road_surface routed through colour_space.gdshaderinc; shader.colour_space fact + test_shader_colour_space.py added.
Validation: pending gate
Next action: run GATE_JOBS=1 tools/quick_gate.sh and hand over
Blockers / unverified: none

### Closed 2026-12-16
Closed on the user, 2026-12-16: "Yes, do as you said, close and put stuff on acceptance tab." Nothing to see in the game (test, tool or absorbed); see storage/branch-review-1216/topics-audit.md.
