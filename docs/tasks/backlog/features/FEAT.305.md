---
id: "FEAT.305"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
stage: "gate"
branch: "fix/mouth-hills-305"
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

## Option 2 built (2026-12-02, fix/mouth-hills-305)

- The knoll is one shape, mouth_land.knoll_lift(), in place of the hump stamp and the pocket's body for a hill (lay_once(): no stamp for a
  hill, the terrace only as wide as its opening, the walls at the hill frame's own top + UNDER_LAND): a round crest just wide enough to
  hold the pocket's walls (middle KNOLL_MIDDLE 0.5 behind the front, crown KNOLL_CROWN 0.6), then a cosine skirt sized by the grade
  (knoll_skirt(): steepest KNOLL_STEEP 1.4 a unit, mean about 42 degrees), lengthened round the outline by a noise (KNOLL_WARP), half as
  long before the face (the opening's own face); under the floor it goes on at KNOLL_STEEP (no wide fill of a hollow beside).
  HILLS_ON_FLAT = True.
- Rule test (tests/test_mouth_relief.py Hill.test_a_hill_on_flat_land_is_a_small_rounded_knoll, made-up flat land, three keys): height
  at most the frame's top, UNDER_LAND, crown and crag; no step behind the walls steeper than KNOLL_STEEP; no level top; footprint no
  wider than crest and grade need, under 22 x 16.
- Read-only lays on the landed world (main 925d2c9e6; land as shipped, so the mouths' own earlier raises stand in it), height x along x
  out over the door's floor, raise > 0.05 units; the old hill path (HILLS_ON_FLAT switched on, stamp + body) -> option 2:
  - 880 S: 5.9 x 16 x 20 (a box: walls 5 high, a sheer drop behind) -> 5.4 x 18 x 16
  - 13045 S: 4.6 x 16 x 16 -> 4.6 x 16 x 12 (relief to its west already)
  - 12836 S (MAPEDIT.574): unlaid "would tear the land" -> laid, 4.7 x 22 x 14 (seat 2 units into the room, 4 along)
  - 118877 E: not a hill: the bake lays it as a bare opening (not "alone on flat land" by flat_round() on its land), so this switch
    does not touch it. Forced through the hill path it would be 5.3 x 14 x 12. Its "portal box" (FIX.548's failed verification) is
    the bare opening's look, a separate question: should a hillside way take the knoll instead of the bare opening wherever its land
    is this low (the census: land behind 1.8 / 1.9)?
  The ticket's earlier 5.0 x 24 x 20 counted the stamp's whole outline on older land; on today's land the old path measured as above.
- Unverified: pictures (trial bake through the coordinator, then the laptop's captures of 880 S, 13045 S, 12836 S); the map-wide count
  of hillside ways now laid as knolls (HILLS_ON_FLAT applies to every hillside way judged alone on flat land).

## Handoff / resume

Updated: 2026-12-02 CET
Commit: fix/mouth-hills-305 (option 2, HILLS_ON_FLAT = True)
Implemented: knoll_lift() for hills, the switch on
Validation: unit tests (mouth, entrance, bare suites) green on the test machine; read-only lays above
Next action: trial bake (coordinator) and pictures of 880 S, 13045 S, 12836 S; decide 118877 E (bare opening vs knoll)
Blockers / unverified: pictures; map-wide effect
