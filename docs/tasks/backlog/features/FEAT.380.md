---
id: "FEAT.380"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.380 — Figures behind walls and roofs as stencil silhouettes (everyone in plain view)
## Goal and scope

The rule "everyone in the player's room remains visible" (decisions, line 154) is served today by clearing the line
camera to player only: whole wall sides swap to a see-through twin (`Chamber.update_wall_visibility`), roofs hide
(`map_roof.gd`), land is cut away (`world_terrain.gdshader` `cutaway`), water thins near the sight line. A mob or
character elsewhere in the room behind a wall that does not fade, a house corner or a roof edge stays hidden.

Godot 4.5+ material stencil allows a pass drawn only where a figure is occluded. Prototype: a flat, muted,
unshaded silhouette for the figures of the player's room only (never for figures in other rooms, or every mob
behind a hill shows through the land). It complements the wall fade, it does not replace it.

Owned paths: `src/runtime/render/material_library.gd` (a `silhouette_pass()` twin, cached and warmed like the others),
the figure code that sets it (`src/runtime/bodies/`, `src/runtime/world/room_mobs.gd`).

## Acceptance

- Figures in the player's room behind an opaque wall, house or roof show as a silhouette; figures elsewhere never do.
- No silhouette through water (water writes no depth) or through cut-away land (it discards).
- A decision for figures behind a faded wall side (palette_fade writes depth): skip the silhouette there or accept
  both; recorded here.
- Compatibility: if stencil does not work there, nothing changes from today.
- Draw cost: one more draw per figure surface; measured with `tools/frame_cost_probe.gd` in a crowded room.

## Validation

A/B off-screen captures on arch (`tools/verify_capture.sh`): behind a Bree house corner and behind a roof edge, with
`#mobs theory`; the user picks tint and strength from the pictures before it lands; `tools/quick_gate.sh`.

## Decisions and evidence

Study: docs/perf/godot-features-study-2026-11-27.md section 2. Open question for the user: the look (tint, strength,
outline or fill), in line with the muted Tolkien look and restrained screen text.
