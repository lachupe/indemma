---
id: "FIX.335"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-01"
---

# FIX.335 — Elostirion's roof view stands at sea level: the surround's terrain was set on the first window only (ARCH.14)
## Goal and scope

elostirion_roof_smoke went red on main at 66de0f89d (ARCH.14 tail): the roof's look-out view stood on the land plane at
sea level, 8.3 under the tower's foot. ARCH.14 replaced InstanceSurround.front_height()'s reach up the tree
(`_window.get_parent().world_terrain`) with a `terrain` field the explorer set once in `_ready()`, on its first window;
but StartupWatch makes a new MapWindow for every map, so the window that draws had no terrain and front_height() was 0.
Paths: src/runtime/world/world_terrain.gd, src/runtime/app/map_explorer.gd, src/runtime/world/instance_surround.gd.

## Acceptance

- The surround of every window a map load makes has the world terrain: WorldTerrain.configure(), which every map load
  calls with its new window, sets `window.surround.terrain`; the explorer's one-off set is gone.
- elostirion_roof_smoke green.

## Validation

elostirion_roof_smoke, instance_surround_smoke, architecture_smoke, hooks_smoke green on the branch (2026-11-01).

## Decisions and evidence

Bisect over the night's landings: a973f7fd7 green, 66de0f89d red. An instrumented run showed the explorer's set landing on
one InstanceSurround and front_height() asked on another, with terrain null.

## Handoff / resume

Updated: 2026-11-01 CET (integrator)
Commit: branch fix/fix335-surround-terrain
Implemented: the terrain is set per window in WorldTerrain.configure().
Validation: the four smokes above green.
Next action: none
Blockers / unverified: none
