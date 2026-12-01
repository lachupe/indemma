---
id: "FEAT.305"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.305 — A small natural hill for caves the words set into a hillside (MAPEDIT.574): pocket body and terrace sized to the opening, not 24 x 20
## Goal and scope

A cave the reading sets into a hillside or a knoll (sites.json `set_into`; MAPEDIT.574, the user on 12836 S: "There got to be a hill, at
least small one in the northern room") stands in a small natural hill on flat land, clearly smaller and rounder than the lone mound
FIX.548 removed (the user on 118877 E: "still too massive"). Owned: bake/mouth_land.py (pocket(), terrace(), lay_all()'s hill path),
bake/mouth_relief.py (hillside(), hill_frame(), the switch).

The hill path is written and tested but switched off: bake/mouth_relief.py `HILLS_ON_FLAT = False` (fix/mouth-mass). With it off, a
hillside way on flat land (and 12836 S, a lip on the side line that would tear the land) is `unlaid` "raised alone on flat land" and the
game draws the small closed rock. Kept behind the switch: the `hill` list in mouth_seats.json, verify/laid_check taking it as a hump
(mouth_relief.as_laid()), its frame (hill_frame(): the smallest knoll model, way_cave_mouth_wide), CaveMouth.laid_value() "hump".

## Acceptance

- On flat land a hillside way's hill is a rounded knoll, no straight vertical side toward the room but the opening's own face, its
  height the opening's frame top and crag, its footprint no wider or deeper than a natural grade needs.
- Clearly smaller than today's lone mounds (below), E12 and E21 hold; then set `HILLS_ON_FLAT = True`.

## Validation

Unit tests on made-up flat land (tests/test_mouth_relief.py Hill, which switches the path on); read-only lays of 118877 E, 13045 S,
880 S; a preview bake and pictures of the three when bakes are allowed again.

## Decisions and evidence

Read-only lays on the landed world (fix/mouth-mass d374b3d2f), height x width x depth in units over the door's floor, today's mound ->
the hill path's knoll:
- 118877 E (fissure): 5.5 x 18 x 16 -> 5.0 x 24 x 20
- 13045 S (hump, a lip on the side line): 5.1 x 22 x 10 -> 6.1 x 24 x 18
- 880 S (hump): 4.9 x 24 x 16 -> 5.0 x 26 x 18
The bulk is the pocket's walls (BAND_HEIGHT 4.6 over a 3.3 opening, its body round them, BODY_SKIRT_EARTH) and the terrace's face
(FACE_LEAST over its width), not the knoll stamp: shrinking the knoll's outline at its own grade (about 45 degrees) changed nothing
measurable (patch arch ~/mume/storage/entrances-all/s16-taskB-full.patch); capping the knoll to its frame's top clipped it to the
pocket's walls, a level top.

Options (the coordinator, 2026-11-17, chose 1 for now):
1. Hills on flat land are the closed rock (HILLS_ON_FLAT False): done on fix/mouth-mass.
2. A smaller pocket body and terrace face for hills: walls at the frame's own top, the body's skirt and the terrace sized to the opening;
   needs pictures to judge.
3. A crawl-size opening for every hill (walls CRAWL_TOP 2.1, a knoll about 2.5 high): smaller, but the way's own size is not a crawl.

## Handoff / resume

Updated: 2026-11-17 CET
Commit: fix/mouth-mass (the switch and the hill path)
Implemented: the hill path behind HILLS_ON_FLAT = False
Validation: unit tests only; no bake
Next action: design option 2 with a preview bake and pictures of 118877 E, 13045 S, 880 S
Blockers / unverified: bakes forbidden on 2026-11-17 ("I will test later")
