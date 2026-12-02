---
id: "FEAT.361"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
stage: "user"
stage_note: "no room to photograph; tests/code on main, nothing to look at: tick Done (shots-no-room-verdicts-1201)"
proven: "2ee3a12a30ec 2026-12-02 test_count_bands.py,test_place_walls.py"
---

# FEAT.361 — Miniature wall detectors as bake-verify warn bands (FEAT.360 classes a-d into data/count_bands.json)
## Goal and scope

The four miniature classes of `tools/place_walls_census.py --miniatures` (FEAT.360) as report-only warn bands of data/count_bands.json
(ADR 0137, bake/count_bands.py): `miniature_land_sides`, `miniature_door_bare_side`, `miniature_closed_across_way`, `miniature_plate_no_room`,
each over the rows with no held reason. The census prints one band line a class (bands()); tests/test_count_bands.py reads the tool as a user
of its rows. land_sides narrowed to what the side pass itself holds (below). Owned paths: tools/place_walls_census.py, tests/test_place_walls.py
(class Miniatures), data/count_bands.json (the four rows), tests/test_count_bands.py (USERS).

## Acceptance

- The four rows judge the census's unnamed counts, report only (warn past base, never fail); `--json` gives `unnamed` too.
- land_sides counts a land side only where its LINE stands on the footprint by the side pass's test (bake/side_miniature.py held_keys()), and
  never a land course's gate (course_gate()) or a tree room's canopy (kept()); synthetic rule tests for each.

## Validation

`python3 -m unittest tests.test_place_walls tests.test_count_bands`; tools/quick_gate.sh plain on arch.

## Decisions and evidence

Counts on main 29ac3eb2d's shipped world (491 miniatures; FEAT.360's 1269/124/682/11 were the world before batch D), all rows / unnamed:

| class | before | after narrowing | band base (unnamed) |
|---|---|---|---|
| land_sides | 35 / 35 | 7 / 7 | 7 |
| door_bare_side | 77 / 23 | 77 / 23 | 23 |
| closed_across_way | 77 / 1 | 77 / 1 | 1 |
| plate_no_room | 0 / 0 | 0 / 0 | 0 |

land_sides was too wide: it tested where a key's PIECES stood (footprint grown by 3 units), the side pass tests the side's LINE. 24 of 35 were
land sides meeting a portal's cell at a corner whose band crowds that corner (house-107236: 107235 north and south, Misty Woodland; house-2897
103030 north; camp-in-the-rolling-hills 117818 north); 3 were the land course's gates laid on purpose (Birch Gate 10332 east, 13935 south,
18170 east: portal piece `course`, FIX.569); 1 a tree room's canopy (house-7360 98646 west, crowns). The 7 left are fences and walls standing
inside the footprints round Hobbiton's road (road-to-the-hill 2427, 2428, 2432; a-mill-yard 2427 south; east-road 2422 east): 60-100 % of
their pieces on the footprint itself, real.

Reported rooms against the classes (the Fable adviser's check: a band must match what the user sees):

| ticket | room / side | miniature | class |
|---|---|---|---|
| MAPEDIT.615 | 3952 north (Fornost, in place, scale 0.091) | a-space-in-fornost-1 | none: the north way is kind `open`, which closed_across_way does not test (opening, drawn, model only); it would be held `tiny` anyway; the pieces on the line are neighbours' (3953/3954, 3949/3950). The rock band of the ticket gives no own-side row now |
| MAPEDIT.765 | 13228 east / 13236 west (gap 7.0); 13235 west (gap 7.3) | dunlending-hut (portal) | door_bare_side, held `city` and `interface`: named, outside the band. 13227 (west hut) has kit walls |
| MAPEDIT.840 | 21446 east into 21921 | hythe-on-the-celebrant (portal) | none: 21921's north and south carry kit walls in the place census; possibly fixed since 11-15, needs a picture |
| MAPEDIT.1150 | 9175 (cellar on the Flimsy Hut 9174's rect) | flimsy-hut (in place, 0.438) | none: its sides are held `twin` (place census: reason twin N/E/W, twin gap S): nothing laid by design of the twin rule |
| MAPEDIT.751 | 117141 west | none (land room; the tower portal 117249 is north) | none: a land side (block course 0.1-0.8 tall), outside the miniature classes |
| MAPEDIT.407, 411 | 11426 S/W, 11432 S/W | none (land) | none: land sides |
| MAPEDIT.641, 677, 690 | 117289 E, 118019 E, 5245 S | none (land) | none: land sides |
| MAPEDIT.745, 750 | 5444 S; 5443 N/W/S | none (the Stoor village, a town, no miniature) | none: place census `course`, gap 0 (FEAT.360: 750 not reproduced) |

Clean miniature with no open ticket: house-107236 (the Huge, Rotten Trunk 107236, Old Forest Road; MAPEDIT.63 done): no row after the
narrowing; before it, 2 land_sides rows (the corner sides above).

Detector gaps (reported rooms no class catches): 3952 north (a way of kind `open` in a miniature is never tested for a wall across it), 9175 (a
cellar held as its hut's twin lays no walls), 21921 (nothing found; picture needed), and the whole fix/walls-2 group 407, 411, 641, 677, 690, 745,
750 plus 751: land or town rooms' no-exit sides drawn walkable. None of the four miniature classes can see those; they need a land detector
(the walkable-sides census FIX.496, or the place census's course_gap with a height test).

## Handoff / resume

Updated: 2026-11-28 (CET)
Commit: see the branch tools/feat361-wall-bands
Implemented: four report-only bands, bands() in the census, land_sides narrowed to the side pass's own test (line, gates, canopy), rule tests.
Validation: tests.test_place_walls Miniatures and tests.test_count_bands green; quick_gate plain on arch (see the hand-over).
Next action: land (tools only, no bake). tests/test_count_bands.py's USERS line also changes on tools/cave-shell-census: keep both tools.
Blockers / unverified: the gaps above are new tickets' matter, not this one's.

Filed by the laptop coordinator 2026-11-26 (batch D plan, after D5). The four miniature classes of `tools/place_walls_census.py --miniatures` (FEAT.360; (a) land side along a footprint, (b) door with a bare side, (c) closed piece across a way, (d) plate cell with no room) become warn-band checks in the bake verify per ADR 0137: bands in data/count_bands.json read by bake/count_bands.py, counting only rows with no held reason. Bands set from the batch D bake (expected: (a) ~29, (b) ~22, (c) ~5, (d) 0 unnamed) with a small margin; a rise warns, (d) above 0 warns. Remainders are FIX.663. Depends on batch D landing.

## Verification 2026-12-02 (B6 miniatures session, code read on main 925d2c9e6)

In main: `bands()` in tools/place_walls_census.py (the report-only band lines, FEAT.361) and the miniature rows in
data/count_bands.json. The branch tools/feat361-wall-bands is gone because it landed. Nothing left to build. The user closes it on the
acceptance page.
