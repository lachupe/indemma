---
id: "FIX.368"
kind: "fix"
status: "open"
priority: "P2"
area: "runtime"
renamed_from: []
owner: "unassigned"
---

# FIX.368 — Inland low ground drawn as shore sand: the white dried-river band in valleys far from the sea

Area: runtime: src/runtime/world/shaders/world_terrain.gdshader
Depends on: none
Owner: unassigned

## Goal and scope

The land's shader lays the shore's sand in patches on every point of land under 1.4 units (`shore_share = smoothstep(1.4,
0.3, h)` in world_terrain.gdshader), a rule meant for the sea coast. Inland valleys the ME-DEM puts near the sea's level
take it too: past the mapped rooms the Lhun's valley lies at 0..1.4 units (down to -1.6, under the sea's level and still
dry land), and a broad pale mottled band follows it, which reads as a dried-out riverbed (the user, 2026-11-04: "rivers
past the map edge ... look dried out, white"; MAPEDIT.212 item 2). About 64,600 land texels of the box (16,000 cells) lie
under 1.4 units.

Fix at the source: the sand by height only where the sea is near (the sea mask the shader already reads, `world_sea_mask`,
or a distance to it baked once), never inland by height alone. The band along the sea's own edge (`coast`) stays.

## Acceptance

- Land under 1.4 units with no sea within the shore's reach draws the land's own ground (grass, marsh as classed), no sand.
- The coast keeps its sand band (Gulf of Lhun, the Brandywine's mouth, Evendim's sea-side shores as today).
- One rule in the shader; no list of places.

## Validation

Off-screen captures before/after at River Lhun 104303 (orbit high and low, as in the study) and at one sea coast room;
quick_gate on the land's shader tests; the shader's frame cost unchanged or lower.

## Decisions and evidence

Study 2026-11-04 (ThinkPad): storage/edge-continuity/STUDY.md beside the checkout on arch, with the off-screen captures cap/all, cap/nodistant (River Lhun 104303), zoom/ (four zoom levels with --baseline), river_gaps.json and river_ends.json. Linked: MAPEDIT.212 (the Lhun's edge).

## Handoff / resume

Updated: 2026-11-04 CET
Commit: none (record only)
Implemented: none
Validation: none
Next action: build it (Sonnet, about 1-2 h)
Blockers / unverified: which inland low ground should read wet instead (marsh) is not decided; keep the classes' marsh as it is

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed on main: 279aafe9c (2026-11-04) names it; nothing reopened it (ticket cleanup 2026-12-01)
