---
id: "FEAT.196"
kind: "feature"
status: "done"
priority: "P3"
area: "land/readings"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FEAT.196 — Land cover, seasons and rock faces from the rooms' words (study)
## Goal and scope

Type: study (no code; the status waits on the user's answers to the open questions).

The user (2026-11-03): open land should show crops as whole fields, green open grass, flowers covering fields, not
only a few leaves; winter barren and snowy, summer vivid and alive; taken from the room descriptions, room names and
the lore. And far more cliff skins than the mountain rock and the sand cliff.

The study: `storage/land-cover-study/STUDY.md` on the Arch desktop (beside it `study.py`, `study.json`,
`sample.txt`: every count, phrase and example room). Summary:

- Open land is 15,032 rooms (FIELD 8,881, HILLS 2,541, BRUSH 823, forest rooms touching open land 1,270, ROAD 1,517).
- A ground cover from the room's own words (description, stored reading rows, name): FIELD 80%, HILLS 54%, BRUSH 42%,
  forest edge 28%, ROAD 31%. Spread within a field area (same area, open terrain, 3 exits): FIELD 98.8%, HILLS 94.5%,
  BRUSH 96.4%, forest edge 95.7%, ROAD 89.2%; 1-11% left for area/lore defaults (table per region in the study).
- Keyword precision about 70% (40-room hand sample: moods, far views, past states). The rr-6 readings already hold
  vegetation rows for every room (grass 5,028, undergrowth 6,718, flowers 1,849, crops 464, hedges 295) and the ground
  verdict; mapping them to a closed vocabulary is the primary source, the words a cross-check.
- Taxonomy: 35 covers in 7 groups (crop 10, grass 5, flower 3, heath 1, scrub 6, barren 8, wet 2) as a base layer
  (24) plus accents (11). Rock faces: face_kinds.py's 6 families -> 11 (granite, dark rock, slate-shale, limestone,
  peat bank added; marble stays masonry), a scree apron and a colour tint from the words.
- Seasons: MMapper sends `season` and `monthName`; its seasons run a month late (winter = Afteryule-Rethe). Use the
  month (12 steps). Whether MUME descriptions change with the season is unknown (the map's text is season-free or
  hedged). A per-cover month table in the study, muted palette; snow and frost stay ground_cover's.
- Drawing: a baked cover map (as faces.bin) read by the ground shader and by the land clutter (FEAT.128's chunked
  MultiMesh, fed by the cover instead of noise). 14 new models for FEAT.178 after the 11-06 Meshy refresh (grain
  stand in 3 states, haycock, vegetable bed, orchard tree, vine rows, heather, green bracken, gorse, muted meadow
  flowers, nettles, sedge tussock, iris, elanor/niphredil, hedgerow kit); reeds, brambles, fences and walls are
  already listed there.
- Effort 58-78 hours in 8 phases (P0 vocabulary and stored-row mapping, P1 tools/readings_cover.py and its overlay
  layer, P2 optional LLM pass, P3 bake cover map, P4 ground shader by cover and month, P5 land clutter revival,
  P6 face families, P7 models). LLM pass not run: Haiku 5.5 about $1.60 ($0.80 batched), Sonnet 5.5 about $32
  ($16 batched), or about $15 batched folded into rr-8.

## Acceptance

- The user answers the open questions (STUDY.md section 6); each phase then becomes its own record linked here.

## Validation

None (study: read-only Python over the map and data files on arch, main 38ec08288).

## Decisions and evidence

Open questions (STUDY.md section 6, recommended answer first):
1. Look by MUME month, not MMapper's 4 late seasons? Recommended: month.
2. Lowland winter without a report: bare winter colours and frost only, or light climate snow in northern Eriador?
3. Cover reading: map stored readings now and fold cover questions into rr-8, a Haiku 5.5 pass now, or keywords only?
4. Crops as whole fields spreading round a farm room, or only in the room's own place?
5. Face families 6 -> 11, or a smaller step (granite, limestone, dark rock)?
6. Keep baled hay and the maize model out of the land, stooks and haycocks only?
7. Muted flower tints everywhere, or a stronger bloom in Lorien and Rivendell only?

Related: FEAT.128 (land clutter, the drawing part), FEAT.91 (faces), FEAT.126 (props from words), FEAT.174 (covered
floors as a texture), FEAT.178 (models list).
- 2026-11-11 user decisions: land cover only from the reading (this replaces Q3's "stored rr-6 rows plus keywords now"; the keyword vocabulary survives only as the checker's cross-check); forest rooms are in the v2 reading so the wood floor gets its cover and cave mouths in woods a setting. The cover comes from the lc-2 row (FEAT.225) and the patch objects of the compiler; P3 (cover.bin) and P4 (shader by cover and month) follow in phase 5 of docs/current/plan-landscape-2026-11.md. Skins that need no reading (the face families, scree apron) may run on a non-bake worker earlier. Sources: storage-notes/reviews/fable-reading-land-canyons-2026-11-11.md section 2, fable-render-land-plan B1.6. MAPEDIT.559 (dense trees, one tree drawn) waits for this.

## Handoff / resume

Updated: 2026-11-04 CET
Commit: docs only (this record, pointers in FEAT.128 and FEAT.91)
Implemented: study (storage/land-cover-study/STUDY.md on arch); the user's seven answers (below)
Validation: none (study)
Next action: build, phase by phase, "asap but not today" (the user, 2026-11-04). Start with P0 (Sonnet, 4-6 h): the
vocabulary file data/vocab/land_cover.json and the stored rr-6 vegetation rows mapped to covers, precision measured
on 100 hand-checked rooms. Then P1 (readings_cover.py, the overlay layer, regions cover defaults, contract tests on
data), P3 (bake cover map), P4 (ground shader by cover and month), P5 (land clutter revived on the cover map,
FEAT.128), P6 (face families 6 -> 11, scree apron). P2 (an LLM pass) is replaced by the cover questions in rr-8
(answer 3). P7 (models) waits for the Meshy refresh on 2026-11-06 and the user's yes on list and price (FEAT.178).
Phase plan, hours and models: STUDY.md section 5 (58-78 h in all).
Blockers / unverified: cover precision measured on 40 rooms only; MUME seasonal descriptions unknown (a check needs
Idwar in two seasons, the user told first)

## Notes for P6 (cliff faces)

- The user, 2026-11-04, on the face-skin pictures (feat91/15-walls, archived as tag archive/feat91/15-walls): "I barely
  notice any skins. There is like one overhang, which actually does add some character." The skins as a layer stay
  dropped, but a rare big overhang or outcrop on a tall face, placed by the bake with its reason (not a client skin on
  every face), is an idea for P6. The look to start from is the one overhang in storage/old-branches/pics/
  face-skins-sheet*.jpg on arch.
- Land clutter's old code is kept as tag archive/world/land-clutter for P5 (rebuild on today's main, fed by the cover
  map; findings in storage/laptop-channel/results/old-branches-2026-11-03.md section 2).

## The user's answers (2026-11-03/04)

- Q1 season clock: BY MUME MONTH (not MMapper four seasons). The user: "By month".
- Q2 lowland winter: LIGHT SNOW IN THE NORTH (northern Eriador, Arnor, round Fornost) all winter even without a report; elsewhere bare and frost. The user: "Light snow north". A MUME snow report still wins.
- Q3 cover reading: MAP THE STORED rr-6 READINGS now (keywords as cross-check); FOLD the cover questions into rr-8 (next full reread, after the grant ~11-08). No Haiku pass now. The user: "Map + fold into rr-8".
- Q4 crops: WHOLE FIELDS spreading round a farm/crop room over the open land, following land and room borders, never on roads, water or built ground. The user: "Whole fields".
- Q5 rock faces: ALL 11 families at once (add granite, dark rock, slate-shale, limestone split from chalk, peat bank), plus scree at the foot and a tint from the words. The user: "All 11".
- Q6 period farm models: KEEP OUT baled hay and maize; hay as stooks and haycocks only; "corn" in room words is drawn as grain (wheat/barley). The user: "Yes, keep out".
- Q7 flower colour: MUTED EVERYWHERE, but STRONGER BLOOM in Lorien and Rivendell (elanor, niphredil, Rivendell meadows). The user: "Stronger in elf lands".

## The user's verdict (2026-12-12)

> "close"

Closed.
