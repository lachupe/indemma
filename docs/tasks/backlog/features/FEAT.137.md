---
id: "FEAT.137"
kind: "feature"
status: "open"
priority: "P2"
area: "geometry/landmarks"
legacy_id: "FEAT.137"
owner: "unassigned"
---

# FEAT.137 — Landmarks plan: one registry, landmarks as bake invariants, relief and water inside towns, ruins, map names

## Triage 2026-10-29

Priority P2 -> P1 2026-10-29: the user: "very important"; M2 hangs on P1. (planner, indemma-knowledge proposals/plan-2026-10-29/TRIAGE.md section 4; not contradicted by critic-tickets).

## Goal and scope

The user, 2026-10-28, on the landmarks study (FEAT.127 first pass, FEAT.129 second pass): sort the findings into quick
fixes; falls, bridges, gorges and chasms that "need to be placed where they are. Rooms and layout will have to work
around them"; "All of this need to become almost 'invariants' ... How can we do this in baking?"; "overhaul the way
instances are rendered"; ruins and architecture kits; "Make sure we place and name most important places on the
zoomed out map and minimap. Right now the rooms are selected somewhat randomly." "This appears to be very important."

The plan, merged from two independent advisers (Fable, Opus): `indemma-knowledge/proposals/landmarks-2026-10-28/PLAN.md`
(commit 7fb3d35), with `plan-adviser-A.md`, `plan-adviser-B.md` (every item with room ids and numbers),
`LANDMARKS-2.md` (561 landmarks, two verdicts each) and `tickets-2.md` beside it.

In short:
- One registry, `data/overlays/landmarks_hand.json` (horizon pieces and bake.json `named` merged in): fame tier, rooms
  or space, facts, label, status `draft`/`accepted`.
- Facts are relative hand intent the bake satisfies: summit on a named room, above, set_in, fall, deck, rift, void,
  frame relief and stand, piece, label, horizon. They compile into the solve's constraints; `verify` ships a verdict
  per landmark; a failing `accepted` fact makes the release and the gate's trial bake red. Fixed features claim their
  cells, so the layout works around them. Tests run on synthetic fixtures (rules, not map state).
- Instances stay; the overworld land carries a hill's mass, the town floor follows. Relief inside instances needs the
  world's solve over their own rooms: today such rooms get the raw Arda heightmap at their MMapper cell
  (`bake/room_heights.py:747-749`), not a solve.
- One generated ruin builder over the wall pieces; Meshy only for unique pieces, after ~2026-11-06.
- Labels from the registry by fame tier, one chooser for the minimap and the far map.

## The user's decisions (2026-10-28)

- D1: towns get relief and visible water ("Plain flat, without visible rivers is sad").
- D2: Carn Dûm ("a dream and hallucination") and Valinor ("far far west, outside of the map") keep terrain and heights
  of their own, not under the land. Dol Guldur proper is underground; the three small hidden Dol Guldur spaces are
  partly open.
- D3: Isengard is one room: an icon now, an instance later.
- D4 (relief height in a scaled instance) and D5 (moving Fornost's Old Castle, a hand space with its footprint at
  217,-28 and its portal from 3985 at 206,-13, near the ridge at 213..216,-18..-12): to be studied.

- 2026-10-28, later: "Warp point should sit at the icon. This where the city is in the world." Rivendell's warp point is
  50 cells and Tharbad's 34 cells from their icons today: FIX.307. Tharbad's true place is its icon (247,-172).
  Rivendell and Tharbad are drawn by the site view (Route V of the blend study), not rendered outside in their MMapper box.
- The instance-blending study (`indemma-knowledge/proposals/landmarks-2026-10-28/blend-adviser-B.md`, commit b502274):
  one "site" fact per instance (the world rectangle it stands for and a map of its rooms onto it, fitted on the entrance
  and the icon's door); D4 answered "keep true height" (instance rooms are already full size; only miniatures scale);
  D5: the Old Castle is a separate hand space beside the city, not nested; proposed shape: the King's Road ruins and the
  castle one instance, the city its own (keeps MAPEDIT.34), one shared site, the castle's icon to the ridge cell 212,-25;
  Bree-hill +12..18 over the road on the free cells 214..216,-77..-75; one filler rule for forest, field, hill and marsh
  round rooms in the world and inside instances; seeing outside from inside by the site view. Open for the user: the
  Fornost shape, Bree-hill's height, the Bree prototype.

- 2026-10-28, the user on the blend study: "this rectangle is exactly the icon. Usually a room, sometimes a few. Though
  portals may be different story - sometimes they are just 'an image' on the wall. There you dont have much terrain,
  instance is then a cave or so." The site is the icon's own rectangle, not a larger world box. Fornost: "I need to see
  it first. I am quite sure the old castle has to be an instance in the general picture, but possibly fornost and the
  ruins may be put into one instance and the old castle is the sub-instance." Rivendell and Tharbad: "won't fit into
  their space", so no "render outside" (Route W). Tharbad "is between its gates. 4 of them, plus the undergrounds
  entrance": its icon rectangle is what those rooms enclose. Bree-hill +12..18: to be seen. The Bree prototype: go
  (step 1 offline in indemma-knowledge/proposals/landmarks-2026-10-28/bree-prototype/).

- 2026-10-28, Bree prototype step 1 (`mume3d-knowledge/proposals/landmarks-2026-10-28/bree-prototype/`, 790bd2f): the
  step limits allow a walked hill of about +7..+9 over the road; inside, the town's floors carry the outside hill
  (3.9..15.0, Bree-hill +7.5 against +9.0 outside, both checks pass); the descriptions alone give +1.4. The user: hill
  option A (walkable, about +9), and 118170 "Field North of Bree-hill": "raise it a bit". Step 2 (throwaway branch
  proto/bree-hill, trial bake and captures) to show it.

- 2026-10-28, Bree prototype step 2 (branch proto/bree-hill 2bf5a3ee5, kept as the reference; trial bake
  storage/tmp/bree-proto/trial3, verify 0 FAIL; captures ~/mume/storage/captures/bree-proto-2026-10-28/ before/after).
  Outside: a walkable hill under today's limits is about +8 over 3.5 cells (crest 13.2 at 214,-75, road 4.9), a broad
  gentle rise, no distinct summit. Inside: floors carry the hill (Bree-hill +8.4, inside and outside agree within 0.1).
  Lessons: (1) `above` hand statements were met by lowering the road: use `at` floors; (2) the "free" cells round the
  icon hold miniatures (Combe, the field of pipe-weed, a dirt road); (3) inside, the street climbs but the houses stay
  at the old level ("house on the right side is almost below street level"): buildings must stand on the floors, the
  biggest missing piece of the instance overhaul; (4) the user: "the bree hill is not to be seen on the map ... it's
  there to the north, like a few rooms away? But at the same time it is in the city? ... So the bree Hill is not even
  close to the actual icon." The hill must stand at the icon, not cells away; with the icon's own dome
  (FIX.308: icons carry no terrain, no plinth). The user: "move on".
- **2026-10-29 (the user):** P1: seed the 25 tier-1 entries ("yes, seed them"). P3: yes to the spec's three numbers -- fall
  drops from the words at a tenth of the feet, a drop of 1.6 for every hand waterfall reading (one rule), deck clearance
  by kind (1.5 most decks, 3 high arches, 0.6 rope and sagging decks) ("yes, by kind").

## Phases (PLAN.md, two workers at a time)

P0 decisions, tickets, `landmark_heights.py` reads hand storeys (S); P1 registry and verdicts on the shipped land (M);
P2 quick fixes as one data batch with FEAT.130's next release (M); P3 fall and deck rules (M); P4 void pockets, Moria
first (M); P5 label chooser (M); P6 ruin builder (M-L); P7 relief inside instances (L; runtime half after FEAT.130 P3);
P8 rifts and claims (L; after FEAT.130 step 2); P9 frame tiles with water, Rivendell first (L); P10 accept entries per
batch (S); P11 Meshy unique models (M).

The per-place drafts (`tickets-2.md`), to become MAPEDITs as their phase comes:

- T0 (FEAT, class C1) — Relief inside local spaces: a space draws its own rooms' heights
- T-C3 (FEAT) — Chasms and pits under spans: a void below the bridge room
- T-C4 (FEAT + MAPEDITs) — Water steps the bake does not draw
- T-C5 (decision) — Hidden spaces: Angmar, Valinor, the Halls of Awaiting, Dol Guldur 2..4
- T-TOOL (chore) — landmark_heights.py reads the hand layer and names nested floors
- T1 (MAPEDIT) — Bree-hill and the town's relief
- T2 (MAPEDIT) — Weathertop, the Weather Hills and Amon Sul
- T3 (MAPEDIT) — Imladris: the valley, the front look, the cataract, the House's bank
- T4 (MAPEDIT) — The Barrow-downs: ridges, dike, Great Barrow, five barrows, saucer, dell
- T5 (MAPEDIT) — The Hill of Hobbiton
- T6 (MAPEDIT) — Caras Galadhon, Cerin Amroth and the talans
- T7 (MAPEDIT) — Tharbad: relief inside the town, the causeway, the Greyflood bridge
- T8 (MAPEDIT) — Fornost: the castle hill, the dike, the towers, the walls
- T9 (MAPEDIT) — Isengard: ring wall, Orthanc, the dike, the Crack, the east arm
- T10 (MAPEDIT) — Dol Guldur: the massif, the Rockspire, the cone, the caves, the camp
- M-items: the remaining misses, three lines each, batched per area
- Props list for FEAT.126 (class C6, no land change)

## Phase specs (2026-10-28)

Written for Sonnet workers, anchors checked on main at 311c46313; no separate tickets, this record holds them:
- P1, the landmark registry and its verdicts on the shipped land: `indemma-knowledge/proposals/landmarks-2026-10-28/specs/P1.md`.
- P3, the fall rule and the deck rule (needs P1): `indemma-knowledge/proposals/landmarks-2026-10-28/specs/P3.md`.
- P5, one place-label chooser for the minimap and the far map (needs P1 step 6): `indemma-knowledge/proposals/landmarks-2026-10-28/specs/P5.md`.

### P5 hand-off (2026-10-29, branch feat/feat137-p5-labels, not landed)

Steps 1-3 done, one commit each (PlaceLabels chooser; minimap uses it, old path deleted; far map PlaceLabelView). Step 4 (threshold tuning) waits for the user's look at
`storage/captures/labels-p5/` (minimap-*-c5/c20-before/after.png, far-before/after/far-whole.png). Spec corrections: the space record keeps name_by under
`record["found"]` and the hand's entry under `record["hand"]` (not `name_by` at top level); `choose()`'s `project` takes the candidate (the far map hangs a displaced
place at its icon, `stand`, the minimap at its MMapper `cell`); SteadyLabel got `max_scale` (its clamp of 3 made far labels invisible); the height source is
`layout.ground.at()` (architecture allowlist forbids `WorldSurface.height_at` in app). Tier 2/3 on the far map are only unit tested; `world_capture --view=...orbit:size`
does not zoom out inside an instance.

## Instances study: towns and cities (2026-10-28)

The user: "About instance findings on cities - place them into the landmark tickets or link". From
`indemma-knowledge/proposals/instances-2026-10-28/INSTANCES.md` §1 (per space) and `tickets.md` (I1, I10-I12); facts are
drafts in `facts.json`. The other instance items are FEAT.146.

- **Storey unit (I1, blocks loading the drafts):** the readers wrote 1 storey ≈ 3 units, the hand layer and
  `reading_facts.json` use 4.6. Decide one unit (the study proposes 4.6), convert the `by_units` facts written at 3, and
  orient or drop the 349 `above` facts whose order is unresolved.
- **Bree-hill:** "approximately four hundred feet tall" (117065); the town covers only its flank, the crest runs through
  Westhill, Hill Road climbs about 2 storeys; the north slope (Sapo's Smial 119462, Oak Hill Road, Shady Grove 119752)
  is drawn flat; Placid Pond and Slow Creek are the lowest ground; Guard Tower 4 storeys. I8 pilot (town on a slope).
- **Hobbiton:** 18068 "the highest point for leagues", about 8 units over the foot (low confidence); Bag End and
  Bagshot Row in the south flank under terraced gardens; Maggot's Under the Barn and Barrel's Tunnel belong at -1.
- **Caras Galadhon:** the ring climbs from the gate to the crown (about 2 storeys, no number in the text); the fountain
  stream runs under the Graceful Bridge 21966 to the Deep Fosse; the Great Talan rooms are drawn at x 416..419 but
  belong up the mallorn at 22009; the gate platforms belong on the wall.
- **Ost-in-Edhil:** plaza +1, citadel 4 storeys with the Observatory 13322, wall 3 storeys; the garden district steps
  down in three levels to the harbour; the river chute "some thirty feet below" the street (3-4 storeys, not 2); the
  Mirdain halls underground in the bluff but drawn at 0. I8 pilot (stacked city with a river chute).
- **The Grey Havens:** Harlond falls a storey to its quays; Forlond's west edge is a sea cliff with a fall into the ocean;
  Avallone on a plateau with a 2-storey stair to its harbour, but drawn in open water; the wall "some twenty feet high"
  (about 3 storeys against the place reading's 1).
- **Rivendell (I10, P9 first case):** the valley is "several hundred feet" deep (90-140 units) against 2 drawn storeys;
  the Bruinen is a chain of falls (great cataract, 8028, 8029 → 8030 with the hidden cavern 103420); the Graceful Bridge
  8035 is drawn 9 cells from its water room 7988; the house's upper floors are 12 cells north of the ground floor.
  A larger frame with river frame tiles; FIX.307 moves its warp anchor to the icon.
- **Tharbad (I11):** the text's order is north gate, Main Street, the stone bridge 11530 over a west-flowing Greyflood
  between the East and West Gate arches, south gate; the map draws the river south of the south gate, the rooftops
  north of the wall and the underground east of the east wall. River channel a storey under the streets, rooftops
  +1..+2, tunnels to -4; the stated drops are listed in INSTANCES.md.
- **Fornost (I12, D5):** the city, ruins and Old Castle fit one instance of about 36 × 30 cells, the castle a
  sub-instance by its drawbridge (as the user said); the west cliff "about a hundred yards straight up" with the castle
  on top (3851); the cellar pool 4017 → grating 4020 → Small Pond 3852 is a clean fall of about a dozen feet; the
  northern quarter and the gate tower stacks are drawn out of place.
- **Fornost's outside, 2026-10-30 (FIX.308, branch feat/rivendell-valley-icon; the user: "our fornost model should
  take 2 rooms and include old castle plus outside ruins or so", "Square from the start"):** one tile over (217,-28) and
  (218,-28), space:fornost-erain's model (thing building:fornost-tile: Hi3D v3.0 from four pictures, remeshed, stretched
  to 2:1): the Old Castle on its hill by the south gate (the user: "Old castle is placed closer to the entry gate"), its
  drawbridge west, the pond under its cliff, the double-gated gatehouse with the room over the passage (the user), the
  stream through the east wall, the ruins north-west behind the palisade. The Old Castle's own icon is hidden (its way in
  `look` none, inside Stony Hill's cell); the land is cut under the tile (`footing` cut, level by `model_rim`). T8's
  horizon item: the horizon's keep and city (data/landmarks.json, on the instance's MMapper cells 24..32 north) now stand
  on the tile's cells, the keep on the castle's (217,-28), the city on the town's (218,-28); the gate walls' fitted line
  (y -27.6) is kept. D5 for the outside: the castle stays its own instance, drawn in the city's tile. Left of T8: all of
  the interior (castle floor over the city, the switchbacks, Deadmen's Dike, tower storeys, cellars, the old wall, the
  mound) -- it needs T0. Next for the outside (the user: "If moving land beneath fornost, then we should do it on proper
  land"): the level tile sat sunk under the Downs on its north side; draping it at load bent it ("completely distorted");
  the land itself is to carry a level pad under the two cells at the tile's ground, the Downs' slope meeting its north
  edge, a hand land statement the bake reads (land_hand.json has summits, ridges and lakes, no pad yet), then a trial
  bake and captures. The Coordinator governs baking (the user, 2026-10-30): the pad ("pads" in land_hand.json, LP.1 over
  216.5..218.5,-28.5..-27.5 at the tile's rim ground, eased over a room) and its trial bake wait on its answer. The
  horizon's city and keep name the instance's rooms as `inside` (their old boxes), so nothing of them is chosen from
  the town's own streets; horizon_smoke checks the tile placement.
  2026-10-31: the tile and the pad dropped (the user: "get the terrain right ... then we will have to consider how to
  place city icons"; "throw away the generated model"): the land carries the castle's granite hill (LH.6, Stony Hill its
  foot), the castle and the town are icons of the kit on their own cells (FIX.308, "The land to the lore").

## Acceptance

- The registry exists, the bake enforces `accepted` facts, and the class rules (falls, decks, stand rules, per-space
  solve) are in.
- Each draft above is a MAPEDIT/FEAT, done, or closed with a reason; D4 and D5 answered.

## Validation

Per phase: rule tests on synthetic fixtures, a trial bake with `verify`, the user's look at the places.

## Decisions and evidence

Extends FEAT.127 and FEAT.129 (studies), FEAT.126 (props; C6 pieces), FEAT.55 (outdoor height field). Coordinates with
FEAT.130 (miniatures final steps) on `heights.json`, `laid()` and `planes_region`.

- 2026-10-28, filed from the night's studies: FEAT.146 (instance items I1-I9, I13, I14; I1 is above), FEAT.141
  (exits and openings, its package 8 covers town and legend-home fronts).
- 2026-11-11: the landmark registry has 26 entries, all draft and label-only; the kinds ruin/falls/gorge/peak compile to nothing visible. Icons ruin, temple, inn, waterfall, bridge, gorge are added and chosen by the registry's kind and tier; `place.kind` ruin/temple/inn/tower with a named place promotes drafts for the user to accept. Done in FEAT.228 (phase 7 of docs/current/plan-landscape-2026-11.md). Source: storage-notes/reviews/fable-reading-v2-application-2026-11-11.md R10 and section 5 item 14.

## Handoff / resume

Updated: 2026-10-29
Branch: feat/feat137-p1-registry (not landed)
Implemented: P1 steps 1-6 (spec specs/P1.md): the `landmarks` layer in bake/hand_layers.py (FACT_KINDS, LANDMARK_STATUSES,
LANDMARK_KINDS, landmarks()); bake/landmarks.py (verdicts, `python3 bake/landmarks.py WORLD [--registry F] [--json OUT] [--strict]`);
verify.py verify_landmarks() called at the end of verify_fine(); quick_gate.sh step 1b (a registry-only change is checked against data/world
--strict, skipped without height_fine.bin); data/overlays/landmarks_hand.json with 26 `draft` entries (25 tier-1 + the Glanduin falls, tier 2);
src/runtime/map/landmark_registry.gd (LandmarkRegistry: entries(), entry(), labels()) with tests/landmark_registry_smoke.gd. P1 changes no land.
Validation: each step passed its quick_gate line. Step 3's `--auto` gate ran 293 of 297 tests: the 4 reds (barrier_preload_smoke,
entrances_smoke, great_gates_smoke, found_fresh_smoke) are map-state tests untouched by this branch; the trial bake was skipped by the gate because
of them and not run by hand, so only `world_bake.py --verify data/world` (ok, "landmarks: 0 accepted hold, 0 not") was run for step 3.
Census on data/world (landmarks with a measured fact; the 23 others are label-only, n/a):
    LM.weathertop        draft     present   
    LM.caradhras         draft     present   
    LM.bruinen           draft     too small 
    LM.glanduin-falls    draft     present   
  Weathertop present on the shipped land: crown 11.33, ring max 11.37 (inside the 0.05 slack), mean 5.65; LANDMARKS-2 saw 10.45 and a 18.36
  ridge at 247,-66, which lies outside the radius-5 ring. Bruinen falls 15666 -> 15667: step drop 0.37 against the 3.0 wanted, not a curtain
  (the study: +0.17). Glanduin 12354 -> 12353: step drop 1.499, a curtain, so `present` against 1.5 (the study's floors 2.27 and 1.27 differ by 1.0;
  the water step is the bake's own measure). Caradhras `uses: LH.3` present.
Next action: the integrator runs the trial bake (the gate skipped it) and lands; then P3 (fall/deck rules; add landmarks_hand.json to
tools/gate_auto.py BAKE_FILES then, see the comment there), P5 (labels).
Blockers / unverified: the trial bake; the wanted drops for the Bruinen (3.0) and the Glanduin (1.5) are my choices (the study gives feet, not units).
Proposed TODO / changelog text: none

### P3 fall half hand-over (2026-11-03, branch feat/feat137-p3-falls)

Falls F0-F2 done (the registry's fall facts and every hand waterfall reading in the story and the water stage, the reach map, the lip
banks); Bruinen 8.0 and Glanduin 3.0 present, Dimrill 8.3. The user said yes to the Bruinen let-down (4-7 below the falls, fields 2.6-4.8)
and accepted the falls with R1 one over the ceiling (the dip in 12158, FIX.362). Left for later: 5 rooms of water still named on reaches with no points (12583, 12667, 110683, 110719, 11902);
At the Basin 100982 stands 4.79 beside the Bruinen top's water at 6.72 (water about 2 over that bank); the deck half D0-D3.

## The houses below their streets: cause found and fixed (2026-11-29, Cities Icons, branch feat/bree-hill-1129)

The 10-28 prototype's "house on the right side is almost below street level" was not Bree data: a building nested in a
town's instance frame (each Bree house, office and garden is its own space, parent space:bree) ignored where it stands.
tools/found_gd/layout/layout_placement.gd stand() gave it the frame's level 0 instead of its front room's floor; realised rooms
skipped their own hand `elevation` (storeys.gd group_lifts()); ground_height.gd entrance_lift() subtracted a hand line from
its building-mates. Seen again in package s1129b (17 indoor rooms at 0 beside streets at +4; An Old Garden 120170 and A
Cluttered House 120171 sunk to -2.6, a lower deck under Westhill Way 117674, failing the side check). Fixed at the source
for every town instance (2d3379b82): a building stands on its street's floor, a room with a hand line on that line;
tests/instance_hand_floors_smoke.gd states the rule. Proven offline with the package's map and new edges: every Bree room's
frame floor equals its line, side frames 0 failures.
