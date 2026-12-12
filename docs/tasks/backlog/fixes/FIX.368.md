---
id: "FIX.368"
kind: "fix"
status: "done"
priority: "P2"
area: "runtime"
renamed_from: []
owner: "unassigned"
landed: "46d28616f76b 2026-12-04"
stage: "user"
stage_note: "verified by shots 2026-12-07: yes: past the rooms at 104303 the river valley (the dark water running north-east) has green and olive banks, with no pale white mottled sand band along it (104"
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

## Fix (UI Fixes, 2026-12-04, wide2/ui-fixes)

The 2026-11 fix (sand by height only where the sea is near) read "near" from the sea mask's mip 3: a 4-cell block, filtered between
blocks, full sand from 12 % sea. At 104303 the mask holds the Lhun's lower reach, so the valley four to eight cells up from the mouth read as
coast (the laptop's lhun-valley-b, 2026-12-04). Now mip 1 (about a cell) and sand from a quarter of sea: the height band's sand stands
within about a cell of the sea; the sea's own beach is the classes' coast term, unchanged. Game only (bake/stale.py: fresh).
Pictures for shots: 104303 at orbit:200:1.1:60 (the laptop's view b) and one Gulf of Lhun coast.

## Capture (2026-12-04, verify backlog)

Rooms from this record's own evidence, for tools/verify_tickets.py capture.

Capture rooms: 104303 (the Lhun valley up from its mouth: no sand band)

## Verification 2026-12-07: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/FIX.368/2026-12-07-104303-play-north.png
- <keep>/finds/after-pictures/FIX.368/2026-12-07-104303-play-south.png
- <keep>/finds/after-pictures/FIX.368/2026-12-07-104303-overview.png
- <keep>/finds/after-pictures/FIX.368/2026-12-07-104303-close.png

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (46d28616f7 2026-12-04 FIX.368: the record (cause and fix, pictures for shots)); not re-verified by picture.
