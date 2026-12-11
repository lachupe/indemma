---
status: current
checked: 2026-11-11
---
# Landscape and instances plan, November 2026

One ordered plan from the Fable reviews of 2026-11-10 and 11 to the landscape (hills, canyons, land cover) and to
instances (caves, buildings, landmarks, icons). Sources are in `storage-notes/reviews/` (bake review, render and land
plan, bugs and map edits, land and canyons reading, reading v2 extraction and application, the user's reading brief) and
storage-notes/coordinator/FABLE-DECISIONS-1111.md (planned or outside the repo). Task records hold the detail; this page holds the order. Where this page
and a record disagree, the record's newest decision wins; report the conflict.

Owners: **P2.2** is the bake session; **Follow up** is client and map edits; **coordinator** runs the readings (the
ThinkPad runs the paid passes). One bake worker at a time; one combined bake per block; a phase that needs a bake says so.

## Rules this plan keeps

- The bake decides every look once; the client places, hides, opens and changes door state. Well-grouped data arrives so
  the bake reads simply: readings become objects (hill, perch, trench, fall, cave system, footprint, site) before any stamp.
- Floors never move, with one escape: a trench or fall object re-solves its own members' floors once.
- Land cover comes only from the reading. Hand layers always win over generated objects.
- No second system beside the first: each phase deletes the client path it replaces, and a contract test forbids it.

## User decisions of 2026-11-11 (recorded in the records named)

| Decision | Recorded in |
|---|---|
| Canyon runs are dug as one gorge, floors re-solved once | FEAT.227 |
| Halls and temples stand on a level plinth the land meets | FEAT.228 |
| New icon kinds: ruin, temple, inn, waterfall, bridge, gorge | FEAT.228, FEAT.137 |
| Group reading on Opus, $100 total budget for the whole reading | FEAT.225 |
| The full land reading runs once as lc-2 in 2-3 days, after the trial | FEAT.225 |
| Hills before canyons | FEAT.226, FEAT.227 |
| A cave way on flat ground gets a hump, preferably a rock formation | FEAT.224, FEAT.226 |
| Land cover only from the reading | FEAT.196 |
| Forest rooms are in the v2 reading | FEAT.225, FEAT.196 |

## Phases

### Phase 0: bug fixes now (P2.2 and Follow up; bake: the packages already queued)

Order inside the phase follows the 11-11 routing: FEAT.222 (landing), vacated cells, block 2, water block, door names, stated floors.

| Work | Owner | What changes on screen |
|---|---|---|
| FEAT.222 (landed or landing) | P2.2 | as its record |
| FIX.442 vacated cells become plain land; then redo MAPEDIT.528, 530, 531 (Sluice) in one batch | P2.2, then Follow up | Alkarambar and the Dark Plunge leave no hollow or bare hedge; the Sluice sits with its village |
| Block 2: FIX.437 (11214 west side), FIX.438 (11932 north), FIX.439 (11814 ruined walls too low), FIX.440 (Dunland village in timber and earth), FIX.441 (wall tops and earth crest as low parapets) | P2.2 | the missing and low sides close; a village interior takes its culture's kit |
| Water map edits and rows: MAPEDIT.547, 548 via FIX.444 (readings by the coordinator, then bake) | coordinator, P2.2 | the dry ford is dry; 13155 has a floor at the bank |
| FIX.443 door names and exit kinds in the edge bake (iron gate, grate, portcullis, trapdoor) | P2.2 | Tharbad's Warehouse gate is iron; no grey slab for a trapdoor |
| FIX.444 stated floors (MAPEDIT.536, 545) | P2.2 | Ost-in-Edhil's plaza streets are cobbles, the jetty planks |
| FIX.445 bake process (stale data inputs, portal keys) | P2.2 | none; a data edit now asks for a bake and a cave mouth keeps its look |
| FIX.446 client leftovers (secret cover, unbaked slab, city class in the ratchet, loosened tests, re-look 12917/12926/2426/5532, stale records, the 0.0311 ratchet branch) | Follow up | secrets stay wall from the hidden side; no grey slabs |
| Look-decisions B and C (the user's pending look decisions; the coordinator brings them in game terms, checked against main first) | coordinator | as decided |

Bake: one release bake per block (edge bake included for FIX.443); FIX.445 and FIX.446 need none or ride along.
Stop producing new half-cell squeeze edits (MAPEDIT.549, 551) until FEAT.210.

### Phase 1: FEAT.210 small rooms and miniature villages (P2.2)

With FEAT.67 S3.4 step E, FEAT.216 (no-plate seat, 12917, 12344) and the city class counted. Bake: release bake, plus the
edge bake. On screen: miniature walls and hedges stand on the room's own rectangle, buildings sit on the ground, the old
builder's mixed look is gone. At landing, the ratchets that rose (old_builder_share_max, small_room 905) drop to their
measures. Judged before any landform capture.

### Phase 2: Reading v2 (coordinator; runs alongside phases 0 and 1)

- **S0, code, no model, no bake (Sonnet worker, 1-2 days).** bake/surface/land_compile.py (planned or outside the repo): the L0 map facts (relative height
  field, upper and lower roles) and the L2 neighbourhood compiler (trench runs, hill bodies and ridge lines, waterfall
  pairs, cave systems with mouths, forest patches, buildings, instance entrances) into features.json (planned or outside the repo) and room_land.json (planned or outside the repo)
  with `status: computed`. Can start now; lands with no bake. Nothing changes on screen.
- **S1, the lc-2 run (ThinkPad, Sonnet low, about $35).** Wait 2-3 days after the trial; one full run covering outdoor,
  water and forest rooms, floor for indoors; dry run (about $0.10) first. Estimate before submit; stop over 1.5x.
- **S2, group and area readings (Opus, about $45).** Only groups whose open questions words can answer; then area readings.
  The whole reading stays inside the $100 budget. L2 is recompiled as `computed+read`.
No bake until a stage reads the layer. Owner: FEAT.225.

### Phase 3: hills with FEAT.224 (P2.2 with Opus design, then Sonnet; needs one trial bake and one release bake)

FEAT.226: `landform_field` stamps hill crests along exit lines, perches (upper room on a raised stand), closed-side faces,
and the cave-mouth hump (rock formation preferred) with the edge record `mouth` (FEAT.224). Deletes CaveHole, CaveMouth.rises,
model_footing's land tests, the miniature scale clamp and the faceless class. Closes FIX.375, 376, 370. On screen:
Greenway rolls, closed sides read closed, cave mouths on flat ground sit in a hump or rock (5533 west, River Bottom).
Needs the phase 0-1 fixes and Reading v2 S0 to S2.

### Phase 4: canyons with waterfalls (P2.2; one trial and one release bake)

FEAT.227: a canyon run is one trench (floor re-solved once, two rims, open ends), MAPEDIT.76 fixed at its source,
crevices and gullies from the reading's sides, waterfalls as top-and-foot pairs (19 map pairs, 60 fall rooms). On screen:
Deep Canyon walled, Canyon Trail over its canyon, a fall with a visible drop. Hills must have landed and looked right.

### Phase 5: land cover (P2.2 with a non-bake skin worker; one release bake)

FEAT.196: the cover map (cover.bin (planned or outside the repo)) from the reading's cover rows and patch objects, the ground shader by cover and month,
rock-face families per region, scree. Cover only from the reading. Skins that need no reading may start earlier on a non-bake
worker. On screen: fields as fields, heath on downs, the forest floor, "dense trees" as dense (MAPEDIT.559).

### Phase 6: caves set, instances, landmarks and icons (P2.2 and Follow up; one release bake)

FEAT.228 with FEAT.212 (cave shell opening at the mouth records) and FEAT.137 (registry promotion): footprints and plinths
(Tharbad temple floors level, MAPEDIT.530/524), a `site` per space written by the bake, complexes, special buildings,
and the icon kinds ruin, temple, inn, waterfall, bridge, gorge. Hand-placed entrances (MAPEDIT.539, 557) become `site` overrides.

Acceptance cases:
1. The Prancing Pony in Bree is one enterable special building with an interior plan.
2. Ost-in-Edhil is one complex with stacked storeys (MAPEDIT.537/538/540/541/544).

## Bakes at a glance

| Phase | Bake | Reading |
|---|---|---|
| 0 | one release bake per block (edge bake for FIX.443) | water rows by the coordinator |
| 1 | release plus edge bake | none |
| 2 | none | S0 code; S1 about $35; S2 about $45 |
| 3 | one trial and one release | reads S2 |
| 4 | one trial and one release | reads S2 |
| 5 | one release | reads S1 cover |
| 6 | one release | reads S2 groups |

## Open points

- Which room was the "Top of a Tree" the user saw; no room of that name is on today's map (FEAT.225).
- The height unit of `h_rel`: 4.6 units a storey as the hand layers, or 3 (FEAT.146 I1).
