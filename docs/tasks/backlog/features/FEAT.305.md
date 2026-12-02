---
id: "FEAT.305"
kind: "feature"
status: "needs-verification"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
landed: "dab29d520c54 2026-12-02"
stage: "user"
branch: "fix/mouth-hills-305"
stage_note: "forced to the user without verifier pictures by the user, 2026-12-02: \"Please, force this.\" (the tickets waiting for a screenshot)"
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

## Fable 2026-12-02: hillside ways on land too low for a bare opening (Fable's decision, not the user's)

> 2026-12-02, Fable (user away): a way the reading sets into a hillside (mouth_relief.hillside()) takes FEAT.305's knoll wherever its
> land is too low for a bare opening, decided before the bare lay, one definition in mouth_relief.py shared with the census. 118877 E:
> knoll 5.3 x 14 x 12 in place of the proud square liner. Only hillside ways; other bare openings unchanged, counted. Same branch and
> trial as FEAT.305, 118877 E in the pictures; fallback if it still reads boxy or massive: the small closed rock. Liner-only restyle
> refused (a frame set into nothing fails FIX.548's acceptance).

Built on fix/mouth-hills-305 (2026-12-02): "too low" is mouth_relief.low_for_bare() (no relief_behind() in the band the mouth faces:
FLAT_LAND's 75th percentile 3.0, over the bare opening's top 2.7), asked by lay_all() before any lay (hill_first(): hillside, not shut, no
hand's site, no water room, no crawl opening) and by tools/entrance_report.py --census (low_of(), outside the laid footprint and raise).
Map-wide count on main's shipped world (925d2c9e6), ways that change:
- bare opening -> knoll (this rule): 7 (106051 W, 106433 W, 118877 E, 2034 S, 2547 N, 7285 E, 99965 E); other bare openings on land
  too low, unchanged and counted: 4 (116953 W, 120256 E, 6057 N, 7972 N).
- small closed rock -> knoll (HILLS_ON_FLAT): up to 29 hillside ways now unlaid "raised alone on flat land" (among them 13045 S, 880 S),
  and up to 5 "would tear the land" (12836 S lays; 114131 W, 118212 N, 119025 W, 8301 N untried read-only).
- Total up to 41 (over 25: picture a sample besides 118877 E, 880 S, 13045 S, 12836 S).
118877 E read-only (its own bare mound taken down to the land round it, an estimate of the land before it): bare 3.1 x 18 x 16 -> knoll
5.3 x 14 x 14, front at the floor; a neighbour's cone holds the knoll's front 4 units at 4.6 (a short level shelf beside the opening:
watch for it in the pictures).

## Knoll rejected by pictures 2026-12-02; Fable's fallback taken

The trial pictures (<storage>/caves/mouth-305/sheet.png; the Coordinator and the verifier agree): 880 S, 1967 S, 21624 N, 111814 E and
111412 W came out as big trapezoid blocks (straight sloped flanks, a flat planar face, hard edges, larger than the old mound): the
user's "still too massive" and against "nothing natural on a straight line". 118877 E read better than the proud square liner but still
as a terraced box cut. The BEFORE pictures of the small closed rock read well (a rounded rock with a dark mouth among grass).
Fallback as Fable decided ("if it still reads boxy or massive, fall back to the small closed rock, never liner styling"), on
fix/mouth-hills-305: HILLS_ON_FLAT = False again (knoll_lift() stays behind it); a hillside way on land too low for a bare opening
(mouth_relief.hill_first(): the one definition low_for_bare(), shared with the census) is `unlaid` "raised alone on flat land", the
small closed rock, before any bare opening is tried: 118877 E and the 6 others the census lists (106051 W, 106433 W, 2034 S, 2547 N,
7285 E, 99965 E). The 4 other low bare openings stay as they are (counted). Rule test:
tests/test_mouth_relief.py HillsOff.test_a_hillside_way_on_land_too_low_for_a_bare_opening_is_the_closed_rock.

## Handoff / resume

Updated: 2026-12-02 CET
Commit: fix/mouth-hills-305 (the knoll off again; low hillside ways the closed rock)
Implemented: knoll_lift() behind HILLS_ON_FLAT = False; hill_first() -> the closed rock; census count of low bare openings
Validation: unit tests green on the test machine; trial pictures rejected the knoll (above)
Next action: re-picture 118877 E (now the closed rock); a smaller, rock-like hill would be a new design (option 3 or a rock formation)
Blockers / unverified: pictures of the closed rock at 118877 E and the 6 others
