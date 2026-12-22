---
id: "MAPEDIT.73"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.73"
owner: "unassigned"
closed: "2026-11-02"
---

# MAPEDIT.73 — The fix10 walk of main baa487dbc: 101929 squeezed into 101918, the orc camp's towers over their rooms, the kennels in their cells, the camp a town, the canyon floor 115322-115327, the dark keep east of 115363

## Request

The user's words (2026-10-18, walk of main baa487dbc), verbatim:
- D: "101929 - this up room somehow still sits with a arrow and outside of the map. How comes? Didn't we execute a job, which moved all such rooms to the map? In this case this room is special, it is "the highest vantage point" of the area. I guess it should be squeezed in 101918, to the southern border and raised higher above terrain."
- E: "115524 this room should be right above 115525 this room. 115523 ... right above 115477. 115518 ... right above 115517. same with 115513 and 116615, 115505 and 115506"
- F: "Why are 115527 and 115528 miniature squeezed in one room? One south of 115481 and west of them is free"
- G: "Both icons on fifth screenshot should be actual towers,city or village - city better" (115251 Trail before a Bloody Gate)
- H: "115322 115323 115324 and 115325 115326 115327 is one canyon floor. First part is somewhere on the map, but incorrectly. In general they should be placed right in the canyon, like south and down from 115303 and all the way south from there."
- I: "115363 east of there must be a castle icon with high tower."

## Edit and acceptance

Spec: `tools/place_by_hand/fix10.json` (one apply); heights: HS.28-HS.32 in `data/overlays/heights_hand.json`; A044's lines for 115322-115327 taken out of `tools/place_by_hand/arrows.json`.

| room | before (frame, cell, storey) | after |
|---|---|---|
| 101929 Top of a Huge Boulder | world (484,-104) 0, 3 cells east of 101918 | world, south quarter of (481,-103) [1 x 0.25], HS.28 5.0 over 101918 (got 5.0) |
| 101918 Sharply Rising Plain | (481,-103) whole cell | north 3/4 of its cell |
| 115322 Garbage-strewn Canyon | (516,-147) storey -1 (A044 shift) | (516,-148) 0; meets 115358 W and 115321 E; HS.31 under 115303 (got 7.1) |
| 115323 Deep Canyon | (516,-148) -1 | (516,-149) 0, under Natural Bridge 115356 (`over`, HS.29, got 7.1) |
| 115324 Deep Canyon | (516,-149) -1 | (516,-150) 0 |
| 115325 Sloping Canyon Floor | (516,-150) 0 | (516,-151) 0 |
| 115326 Under a Stone Bridge | (516,-151) 0 | (516,-152) 0, under Stone Bridge 115363 (`over`, whole cell, HS.30, got 4.0) |
| 115327 Dead-end | (516,-152) half cell with 115363 | (516,-153) 0, whole cell |
| canyon floor | 7.2 to 12.3 | HS.32 one level: 5.9 to 6.1, banks about 12.5 to 13.2 |
| 115517 Ground Floor of a Guard Tower | keep:mume:16052553 at (505,-173) | patch frame (509,-173) 0, south of 115516 |
| 115518 In a High Guard Tower | keep storey 1 (505,-173) | (509,-173) 1, over 115517 |
| 115519-115522 Wooden Platforms | keep storey 1, (506..509,-173) | (510..513,-173) 1, whole cells (round 2) |
| 115523 Inside a Wooden Guard Tower | keep storey 1 (510,-173) | (514,-173) 1 (round 2; round 1 stretched it over 115477) |
| 115524 In a Wooden Guard Tower | keep storey 1 (511,-173) | (515,-173) 1, over 115525 |
| 115506 Guard Tower | house:mume:12808689 stairwell miniature north of 115505 | (515,-166) 1, over 115505 |
| 116615 In a Broad Guard Tower | house:mume:3708183 stairwell miniature | (509,-166) 1, over 115513 |
| 115527 Warg Kennels | house:mume:16729221, 0.22-scale miniature in 115480's cell | (511,-173) 0, south of 115480 |
| 115528 Pungent Stable | the same miniature | (510,-173) 0, south of 115481, west of 115527 |
| patch:mume:15320792 (the camp behind the Bloody Gate) | icon gate | icon town (walled town) |
| cave:mume:5892487 (115420 Rough Cavern, east of 115363) | icon cave | icon dark_tower (the dark keep: castle with a high tower) |

Rejected spaces: keep:mume:16052553, house:mume:12808689, house:mume:3708183, house:mume:16729221.
Undo: drop tools/place_by_hand/fix10.json's lines (evidence tag) from data/overlays/spaces.json, HS.28-HS.32, restore A044's six lines in arrows.json and apply it.

Why D (101929): the arrows job (arrow census of 2026-10-10, tools/place_by_hand/arrows.json) moved only ways the census draws as an arrow. 101918 up to 101929 is a way up on one storey three cells aside, which the census classes "touch"/"step_reach" (a level step, no line), so it was never on the job's list; the client draws an arrow for it anyway.
Why F: the house rule (MapBuildings) made the two roofed rooms a house; their cells (510,-173) and (511,-173) were taken by the guard tower keep fitted west of the gate, so the house fitted no free cell and was drawn as a 0.22-scale miniature inside 115480's cell.
Why H: arrow census A044 shifted the canyon part [0, -7, -1] into free cells a storey down; the bake then dropped 115325-115327 back to storey 0 (no storey reason), so the floor was half under, half on the land, one cell north of the canyon.

## Round 2 (the user's look at main 5c170e093, 2026-10-19)

- 3 (101929): "a tick more hight": HS.28 7.0 (got 7.0; 14.1 over plains about 7 to 11, every side C); no vegetation, `ways` down a ladder,
  rock boundaries west, south and east, materials bare red rock (not inspected whether the open ground reads them). The cairn: not done.
- 4: "Just place them naturally, they fit": the wall walk 115518-115524 on whole cells (509..515,-173) storey 1, 115521 (above the Gate)
  over 115477, 115518 over 115517, 115524 over 115525; no stretch, no half cells.
- 5 ("It can literally be at the canyon floor"): the gorge under a bridge with a grid room under its deck has its bed at that room's floor
  (surface_bake.gorge_features()); across 115324 the land is the floor (5.9 to 6.4) between the walls (12 to 13 west, 8.3 east).
- 6: the dark keep's footprint 10 units a side (was 16): 1.6 times smaller.

## Result and handoff

Geometry acceptance: every compass exit of the rooms named meets in its frame (place_by_hand check: the 11 left are frame crossings into portals, and the up/down pairs side by side on one storey, as before).
Found refresh: completed (fix10 worker): run + accept 7 placed (the rejected spaces, the canyon caves' anchors), bake-input, release bake, run again 0 entries; found_fresh_smoke ok.
Visual acceptance: not inspected.
Status then: needs-verification (the user's eye).

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
