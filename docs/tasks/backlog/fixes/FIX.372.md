---
id: "FIX.372"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.372 — River and course water: the stair-stepped edge, and the chequerboard where a course meets room water
## Goal and scope

Two looks of the water that FEAT.197's courses and far rivers show, found on the off-screen captures of the rivers
bake (arch storage/edge-continuity/rivers/b7 to b11: lhun-low, lhun-high, brandywine-high, greyflood-high). Both are
rules, not places: any hand course (data/overlays/rivers_hand.json) and any far river (bake/arda_rivers.py) shows them.

1. The dark water's edge runs in square steps of about half to one cell, along any course or river, the user's
   "very pixelated". The labels are not the cause: water.bin labels are smooth at the fine grid (8 points a cell; a
   printed # . map of the Brandywine course shows the edge moving 1-2 points a row). The class paint was graded
   (land_codecs.river_paint(), bake/arda_rivers.py grade_class(), planes_faces.py) and the light-blue river colour
   beside the water is smooth now, but the dark outline stayed: it is the depth test of the flat water sheet
   (src/runtime water_reaches.gd, a mesh of fine quads) against the land mesh, so it follows the land mesh and the
   flat bank plateau at the sheet's level. Not traced: the land mesh's own level of detail.
2. A chequerboard of light and dark squares of about one cell at the join of a course and room water (River Lhun
   104303 NE course, x 72-74, y -47..-46; the sea apron beside it). Baked data does not alternate there: labels,
   sheet levels (the course's first reach joins its room's reach within SAME_LEVEL, 0.3), bed (no wet point under
   SHEET_BED) and the class blue are continuous. The suspect is client side: the terrain shader's per-point level
   texture (water_level_near), the ownership blend (world_owned: surface-owned cells x <= 70 only) and the owned
   cell's mask_hold (src/runtime/world/shaders/world_terrain.gdshader around lines 1400 and 1578), where room water
   (owned, level known) and the far sheet (class paint only) meet on a cell edge.

## Acceptance

- A hand course or far river of any direction has an edge that does not step by cells on the high and low
  off-screen captures; a rule test on the bake's water shape (edge points off the true line within 0.15 cell)
  or on the shader's inputs, not on a place.
- Where a course leaves room water (any room, sea apron or river) one water surface shows, no alternating squares.
- The water verdict census (bake/water_verdict.py census) does not rise; labels unchanged unless the user says
  the banks may change.

## Validation

Off-screen captures on arch (tools/world_capture.gd, MUME_WORLD_FINE=<bake dir>, orbit low and high) at 104303,
2590 and 11272 before and after; census against tests/water_verdict_ratchet.json; the shader/mesh tests.

## Decisions and evidence

The user (2026-11-05, through the coordinator): gentle sloped banks, not steep cuts; fix as seen, no play-test. Third item added by the
coordinator: an open course end with no water beyond (RV.15 110879 W, RV.21 12181 E) tapers out instead of stopping in a cut.

Causes found (2026-11-05, captures arch storage/edge-continuity/fix372/before and diag-nowater, probes on rivers/b12):
1. The steps are the land mesh's, not the labels': near the character the sheet's edge is smooth; past ring 0 (192 units) the land is
   drawn at 8 then 16 units a vertex, and the bank was a flat shelf (bed held at the sheet less 0.3, land 0.1-0.2 over it for a cell),
   so a coarse vertex read only wet or dry and the shore snapped to its quads. With the water sheet hidden the land's river paint has a
   smooth edge. The trench: surface_rivers.finish_rivers() cut a course's land to 0.35 a unit out to 12 units and left the land beyond
   standing as a wall; the bank rule's raise beside a course stood over lower land fell back at 45 degrees (a levee).
2. The chequerboard: the course's last reach (2358, 0.0) and 104303's sea reach (2359, 0.0) touch only after the planes stage grows the
   room's water to its plate's line; water_bake.merge_levels() ran before that, and the planes stage's join skips pairs with no drop,
   so two sheets at one height were drawn over each other. Besides, the sea's sheet hid itself in every cell with no room
   (FIX.298's deep sea beyond), so in the course's roomless cells it came and went cell by cell.
3. Open ends: a course's water ran at its full half width (COURSE_HALF 2.6, not its `width`) to the line's end, a round cut.

The rules (bake/valleys.py, one module, one slope): beside a river where no room is the land stands at most valleys.SLOPE (0.15) a unit
over the water out to REACH (32 units), then steepening to 45 degrees over FADE and meeting the land by LIMIT (72 units): no wall; used by
finish_rivers() (profile()), the bank rule's raise beside a course (banks.settle(gentle=...)), a last cut beside course water after it
(cut(), planes stage) and the far rivers' coarse carve (carve_sides()), all off the land within ROOM_KEEP cells of a room's (the Misty
courses among rooms keep their shape). A course's water keeps COURSE_HALF (its `width` raised R1 ledge by 36 at RV.5's cliff); an end with no room, no lake and no river or sea paint 1.5-3 cells round it narrows to TAPER_LEAST over TAPER_RUN.
Reaches side by side at one level get a join (a step of no drop, water_model.join_level()), each keeping its own look (a vertex takes
its own water's); the client's deep sea beyond needs the land's own sea in that cell (WaterReaches.cell_beyond()).

Found while fixing (the user, 2026-11-05, on a picture of the Lhun: "The river is still too far away ... they need to flow somewhere or
rather from somewhere"; "the river and its continuation" in one colour):
4. The far rivers were wiped out round every mapped area: the planes tiles paint the class blue anew from their own water's labels, and a
   far river has none (the Lune 23 cells off RV.12's end, every far river 5-11 cells off its course). The land stage keeps the far
   rivers' own blue (arda_rivers.far_blue(), far_rivers.bin, a field of the bake's state so stage 2 has it) and a tile paints the most of
   its water's blue and that (planes_faces.py). After: 1.1-1.3 cells at RV.7, 8, 11, 12, 13, 16, 17, 19, 20; 1.8-4.0 at RV.9, 10, 14,
   15, 18, 21 (then joined: 8).
5. The steps of the dark edge were the courses' own polylines (the router's cell-by-cell points, straight edges with corners):
   hand.read_hand_rivers() gives every reader a centripetal Catmull-Rom curve through the hand's points (smooth_line(); a canyon keeps
   its line). The client's coarse-ring rule (ring_height(), land_under()) stays: the sheet's shore is the fine land's at every ring.
6. One colour: the land's river paint (far rivers) is the sheet's deep colour (world_terrain PALETTE river_color = water_reach deep_color,
   held by tests/water_shore_smoke.gd); a join keeps each reach's look, so a course out of the tidal Lhun stays a river.
7. Rooms of a space have no plate in the surface: the gentle bank and the open-end test read every room the bake places (the surface
   inputs' room_cells, arda_cache.room_cells()); RV.5 (8555/8556) had its whole stream tapered and its hollow filled as a pit (R1 ledge
   101). The bank lets the land down by valleys.CUT_MOST (3) at the most, a safety.
8. The ends short of their river (the user: "why not fix this?"): the far river is held off every room (NEAR_ROOMS to FULL_ROOMS), so
   an end drawn beside a room stopped 1.8-4 cells off it. bake/course_joins.py, in the land stage before any reader: an end not drawn
   into a room (none within HELD 0.75) and not fed by a lake, with the far river's blue within JOIN_MOST (5) cells and no room's cell
   within CLEAR (0.7) of the join, runs on INTO (0.5) cells into it, the hand's points curved again; RV.9, 10, 11, 14, 15, 18, 21.

## Handoff / resume

Updated: 2026-11-05 CET
Commit: see the hand-over (branch fix/372-river-looks)
Implemented: items 1-7 above
Validation: trial bake arch storage/fix372/c1 (census within the ratchet), captures arch storage/edge-continuity/fix372/before and
after (7 views), tests/test_valleys.py, water_shore_smoke, sea_beyond_smoke, quick_gate --auto
Next action: land (arch's integrator)
Blockers / unverified: the rooms' own water edges (the Greyflood's and the Brandywine's room rivers) keep their cell-line shape (not in
this fix); the far rivers' paint beside a course shows as small dark patches where it is wider than the course's water

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed on main: a3db02974 (2026-11-05) names it; nothing reopened it (ticket cleanup 2026-12-01)

## Track C triage 2026-12-11

Judged maybe-covered by the Track C triage: later work (landed commits named in the survey, <storage>/tmp/survey/trackc/CLOSE-REPORT.md) probably fixed it, and only a picture or live look can show it. Moved to needs-verification for the verifier's pictures; the rooms come from the record.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: ticket note: landed a3db02974 (2026-11-05) names it; owner files moved to bake/land/
