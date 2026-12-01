---
id: "FEAT.259"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.259 — Instance land 2: ground classes per point and textured ground and faces in frame land
## Goal and scope

Step 4 of the study's order (bake+game, M): ground classes per point (a bake plane, frame_land.bin schema 3) and textured ground in
src/runtime/world/frame_land.gd from ground_surface.gdshaderinc (grass, brush, forest floor) and mountain_surface.gdshaderinc with
assets/mountain textures (rock, scree, snow); the faces in textured rock, not today's flat debug-like colours; class borders blended along
edge_wander lines. Today the frame ground is flat vertex-coloured quads, not by room terrain (study §3).

## Acceptance

- No class border along a straight cell line for more than 1 cell.
- No debug-coloured face material in a frame.
- The bake time and size per frame are noted in the hand-over.

## Validation

preview_bake.sh with one capture of Tharbad 11530 and Ost-in-Edhil 13246 (study views); a python check of the class plane's borders;
quick_gate.

## Decisions and evidence

Source: the instance land study `storage-notes/instance-land-2026-11-12/REPORT.md` (ThinkPad worker, 2026-11-12; design calls by Fable, user asleep), its BEFORE captures
`storage-notes/instance-land-2026-11-12/captures/<room>-play.png` and `-wide.png` (1732, 1618, 1651, 11530, 11595, 7989, 13246, 37364, 37571) and its plan-view mock-ups
`storage-notes/instance-land-2026-11-12/mockups/*.png` (sketches from frame_land.bin, mockups/mockup.py: not bakes; no heights, levels or look).
Reuse (study §3): ground_surface.gdshaderinc, mountain_surface.gdshaderinc, slope_light, edge_wander, face_kinds.py families. The world
clipmap is not reusable (another lattice, world-box textures).

## Handoff / resume

Updated: 2026-11-12 (Europe/Berlin)
Commit: none
Implemented: nothing yet
Validation: none yet
Next action: after FEAT.258: the class plane in frame_land.py, then frame_land.gd's textured ground
Blockers / unverified: none
