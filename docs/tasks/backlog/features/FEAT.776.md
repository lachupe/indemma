---
id: "FEAT.776"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Orcish caves house kit"
track: "House kit track"
verification: {"judgement": "an independent review reads the new Goblin-town layout against the room words and finds each exit and size as the words say"}
topic_plan: "self"
fast_check: "place_by_hand.py check on goblin-town.json"
deep_check: "independent review of the layout"
implementers: ["Orcish caves house kit", "a80945aa-f17b-526d-8a11-8388f20be118"]
stage: "in-progress"
branch: "feat/wall-pieces-on-rock-776-1226"
worktree: "mume3d-orc-hall"
stage_note: "see State 2026-12-26 10:05"
assignment: {"session": "a80945aa-f17b-526d-8a11-8388f20be118", "name": "Orcish caves house kit", "machine": "archalpha", "worktree": "mume3d-orc-hall", "branch": "feat/wall-pieces-on-rock-776-1226", "started": "2026-12-26T09:03:16Z"}
---

# FEAT.776 — Orc caves reshaped: Goblin-town, the Zaugurz caves, the Old Orc Caves and the smaller orc places (look, layout, insides)
## Goal and scope

Request: the user, 2026-12-25: "Lets start a side kick of our house kit session, this time for new orcish caves as well as their zaugurs caves and some others." "do the looksmaxxing on the new orcish caves!" "Do the layout replaning, do a study on everything, do tripo images for inspiration. Then, plan how to do internals, how to reuse cavern, caves, wall kits, mines, undergrounds etc. Take it as a well grounded reshaping of our existing orcish world."
Outcome: the underground orc places look like orc places and follow their room texts. In scope: Goblin-town (280 rooms), the Zaugurz caves (34), the Old Orc Caves (51), the smaller orc places listed in the study, tunnels 115540-115546.
Not in scope: Moria, the Dol Guldur camp and the outposts above ground (House kit), the Troll Caves and Troll Warrens (a later round).
Child of FEAT.302. Packages use FEAT.214 (dressing by who holds the cave), FIX.1689 (tool marks), FIX.1676 and FEAT.754 (joins), FEAT.753 (orc parts), FEAT.186 (stepped ways), FEAT.262 (water).
Constraints: ADR 0095, 0136, 0479, 0490, 0494; hidden rooms and doors stay hidden; no archways.

## Acceptance

- The user has chosen: lift the Great Hall or not, which rooms may grow, how wide the Burrow is, and whether building goes ahead of the order of 24 December.
- One sample (the Great Hall with its dome and dressing) is accepted by the user before the rest is built.
- Each package of plan.md lands with a before and after picture of the same view.

## Validation

Matched pictures of the 14 views in the study's today run, judged by a fresh reviewer and the user. `goblin-town-check.py` shows no overlap and no wrong direction for the layout that is built.

## Decisions and evidence

See the study: indemma-knowledge `readings/orc-caves-2026-12-25/` (README.md, plan.md). Proposals there are not decided.

## Handoff / resume

Updated: 2026-12-25 CET
Commit: none in mume3d; study on indemma-knowledge main 1b3afcd
Implemented: study only
Validation: none
Next action: judge the pictures of today and the concept pictures, then ask the user the questions of plan.md one at a time

## The user's answers, 2026-12-25

Question 1, lift the Great Hall two levels (83 rooms) or keep it (43 rooms): "I guess we shall try. Draw me a diagram?" Question 2, may the quarry, the lakes, the treasure chamber and the troll lair grow to two or three rooms across: "yes". Question 3, the main tunnel as tight as the text or wider for the camera: "wider". Still open: whether building goes ahead of the order of 24 December.

## Note 2026-12-25

Diagram of the Great Hall lift and all ten concept pictures: https://claude.ai/artifact/4jEA9ndHop1dBWXgBujf2A (private to the user). User on the lift: 'I guess we shall try'. Books read; lore.md section 2.2 now quotes them (keep/references/tolkien on arch, not in git). Next: the user's look at the diagram, then the order question.

## Note 2026-12-25

User 2026-12-25, after being asked whether orc caves may go before the 24 December order: 'You do what you need to do to get NOC done'. So Goblin-town (NOC) is built now, ahead of that order, and the open layout details of Goblin-town are decided by this session and recorded here. The other orc places keep waiting.

## Note 2026-12-26

User 2026-12-26, asked what comes next: 'Ok, start workers to finish noc, but then also start work on other orcish places too?' So the other orc places no longer wait. Five jobs run, briefs in <storage>/topics/goblin-shape/round-1226: 1 slits above openings (FEAT.754), 2 Great Hall light, stray frames, doors, 3 slave pits 9427 and chasm by 9459, 4 layout faults of the other places, 5 dressing of the Zaugurz outpost, Old Orc Caves, Urughash caves and mine. On the pictures with the six new models: 'But overall - looks nice'; one fault, a mural over the props before it, fixed on feat/orc-instruments-776-1226 @ c033fb9972, pictures of the fix not yet seen.

## Note 2026-12-26 (round)

Landed with nb2256 (main ca7a9daceb): the Goblin-town caves. On feat/orc-round-776-1226 @ 944f0c84c5, not landed: six orc models placed, wall paintings colour only rock, great red fire light in the Great Hall (9322), 50 props in 30 other orc rooms, no archway object in rooms the cave shell draws (built halls keep theirs), eight layout specs for other orc places (not applied). In work: rock over cave openings (feat/cave-openings-754-1226), then the slave pit (9427) and the chasm (9459). Under review; gate and pictures running.

## Note 2026-12-26 (handed over)

feat/orc-round-776-1226 @ 1d25f62609 handed to Bake maintenance on the board: needs a bake and the store push of six models. Review: storage topics/goblin-shape/round-1226/review-round.md, findings fixed. Before and after pictures taken of 34 views. Open: rock over openings (FEAT.754), buried wall pieces, slave pit 9427, chasm 9459.

## State 2026-12-26 10:05

Waiting on the bake: feat/wall-pieces-on-rock-776-1226 @ da20c549c8 (six orc models, dressing, 8 layouts, firelight, pieces hung on the drawn cave rock, joined with fix/bugfixing-joint-1225j). Merge gate exit 1: ruff fixed after it, cave_faces_wait_smoke green on rerun, way_models_walk_smoke red on three house fronts that Bug fixes expects the bake to clear (FIX.1748). Not landed, on branches: feat/orc-dress-2-776-1226 @ b751b251fb (273 rows in 94 rooms, not seen in the game); feat/orc-layout-2-776-1226 @ be0fa7269e (Warm Ledge 8618, watchtower 15333; Godot layout check timed out, still to run). In work: slave pit 9427 and chasm by 9459, feat/orc-pit-chasm-776-1226. Open: the gap over the forge 8618/8620, which the cave shell must own; pictures of the baked places.

## Slave pit and chasm 2026-12-26

Built on feat/orc-pit-chasm-776-1226 @ 0298e0fcae, pushed, not gated, not reviewed, not baked, not seen in the game. 9427 has a round pit 3 deep before its south wall; 9458 N, 9459 N and 9456 N and E end at a sheer drop. Offline: holes 0, folds 0. To do before landing: rim more broken, the thin dark cracks and stripes in the chasm's walls explained, figures on the pit's steep side, merge with the openings branch (same mesh.py) and holes and folds measured again, independent review.

## Further orc places, 26 December

Orc places measured twice: by the rooms' words and, at the user's wish ("Check places where orc mobs are known to be, just in case"), by recorded mobs (knowledge readings/orc-caves-2026-12-25/mob-census.txt). In work: outposts (orkish, hidden, blackened), holds (dilapidated hut, Ettenmoors barracks, small dens), the troll caves with goblins in 18 rooms, seven homes found only by mobs (savage-garden, concealed-fort-in-the-rock, small-cave-5, entering-a-damp-chamber, ruins-of-a-building, smelly-chamber, dirty-cave, and the wolf-rider's den a-wolf-den), four models (forge, anvil, alarm bell, rack), and a study of Moria's orc quarters (120 rooms with orcs seen, 145 named in words).

## Orc places round, 26 December 14:10

feat/orc-places-776-1226 @ 1c25643812 (on dress-3 358960903c): outposts, holds and dens, troll caves, homes found by mobs, four new models. Proofread row by row by the main session; 418 readings and props tests green. Open: model_stand_ins.json for the four models (needs one Godot run after the package), store push of the four models, independent review, landing gate, pictures after the bake. In work: job 27 forges and racks plus rock check, job 28 Goblin-town's rest, FEAT.799 Moria. Rule faults filed: FIX.1899, FIX.1901, FIX.1902, FIX.1903.

## Burnt outpost 111721: no arch (user, 12-26)

Asked whether to leave out the natural arch or build it as rock, the user answered "Leave natural", then "Stand stand the trophies": no arch, the trophies stand along the cliffs. Five rows on feat/orc-places-776-1226 @ d027fc4fef.

## Order changed by the user (12-26)

The user: "Well, dressing is fine, we need the walls, layout, room scales etc done right first. This need to be outside of moria first". Furnishing stops where it is; next are walls, layout and room scale of the orc places outside Moria, Moria's after them.

## Scale study of the orc caves (12-26)

Study of 18 orc cave places (360 rooms, 197 to change): storage topics/goblin-shape/round-1226/scale/study-caves.md. Decided by the session on its recommendation, to be judged by the user in pictures: a narrow tunnel is 4 to 5 m wide (today 7, or 15 with a stair), a low roof 2.2 to 2.6; Goblin-town's cave 9417 keeps its cell. Building: job 36 sizes, roofs, vaults and rock walls (feat/orc-shape-776-1226), job 37 narrow ways and chamber rule in the cave shell (feat/cave-narrow-ways-776-1226). First sample for the user: emyn-nu-fuin-2. Outposts and troll caves: study job 35 runs.

## Sizes and roofs of 18 cave places built (2026-12-26)

Branch feat/orc-shape-776-1226 @ 483d32f99d, pushed, not baked: room sizes, roofs, vaults and rock walls of the orc caves outside Moria by the words of their rooms (study scale/study-caves.md in storage/topics/goblin-shape/round-1226). The Nether Route's hold is back up one storey so 112166 down to 112167 meets. 631 tests OK. Open: overlay_check lets floor pieces stand only up to 8 units from a room's middle, so in halls wider than one cell wall pieces stop short of the wall (limit should come from the room's own size); chamber and narrow-way rows wait for the cave shell change (job 37); 71 rooms of outposts, holds and troll caves follow.

## Walls of the orc camps and holds (2026-12-26)

Branch feat/orc-walls-776-1226, pushed, not baked, no Godot smoke yet. Orc rooms that name no stuff: timber above ground, orcish_hewn cut rock under it (36 rooms; 11 with stated stone keep it). 10 silent rooms of the camps got their people by hand; the wild mountainside 111715 to 111719 and 112379 did not (ADR 0231). A room's own dressed stone is not outvoted (115532 Stone Guard House and five others). orkish-outpost gets its palisade ring (13 rooms). Underground water is a hollow unless its words say built (98 rooms lose a built kit, map-wide). A town gate hangs its leaf on the town's side (12 ways, 111721 among them). Open: hidden-orkish-outpost is a house by record, so no ring though 114101, 114113, 114116 name a palisade; big camp ring by ring_course; smokes wall_kits, forest_portal, masonry_rule after the package. test_way_shapes (way_shapes.json missing from the props step's key) fails on 1a8e4a26f6 too.

## Outposts, troll caves, narrow ways (2026-12-26 evening)

feat/orc-shape-776-1226 @ 56cd43beade8, pushed: sizes and places of 15 outposts, holds and troll caves (29 rooms with the user's own words kept whole; Luminous Cave 118907 4x4 cells), the wall rules and main b067bc51a2 merged in; 1,804 tests, one failure mended after. feat/cave-narrow-ways-776-1226 @ a3521a1e18, pushed: narrow ways 4 to 5 wide (238 rooms), a passage with a stair keeps its width (666), rooms named as places are chambers (154, after a found refresh). Folds 14 over the limit 9 on the new map: job 42 joins all cave work on feat/orc-caves-776-1226 and mends them. First pictures after nb1226 found FIX.1923 to FIX.1928.

## Orc camps: walls and scale

feat/orc-shape-776-1226 @ 781fa1802e: palisade round the big camp and its barracks with one south gate (bree-west timber stands in), barracks 2x1 and 2x2, Small Ledge 0.5x0.5, burnt outpost cliffs and a path climbing 2 to 8. Checked: no two rooms overlap, no way but the south gate crosses the line on the ground floor, no cliff on an exit. Not baked or seen. Open: 111713's two levels, step 111718-111544.

## Handed over 2026-12-26

feat/orc-land-776-1226 @ 746e279b72, NEEDS BAKE. Gate red on props_smoke only (2 models awaiting the store push, 7 tree checks of main, FEAT.794). After the bake: pictures (emyn-nu-fuin-2 first), then Moria's walls, layout and scale. Follow-up: FIX.1938.

## Note 2026-12-27

The user, 2026-12-27, on the palisade of the orc camps: "keep it, may be make a copy and tweak the texture a bit". The log palisade stays; the orc camps get a copy of Palisade_Run_Village with a tweaked texture. No new model, no credits.

## Note 2026-12-27

2026-12-27: the orc camps' palisade copy is on feat/orc-palisade-776-1227 @ 0955878322 (also carries fix/orc-two-rows-776-1226), for the package after nb2-1226. Rule: side_families.json `palisade`, by the people most of the place's rooms belong to. Side stage on the kept nb2 inputs: 48 keys, 205 runs change model, nothing else differs (Orkish Outpost with its barracks, the camp in the rolling hills 117803 to 117946). 129 ring and family tests OK. Open: landing gate, and the store push of props/meshy-orcish/Palisade_Run_Orc (2 files, on arch in mume3d-orc-depths), which the gate on the rented machine needs first.

## Note 2026-12-27

nb2-1226 step 8y: fix/orc-nb2-8y-1227 @ 8f82fcc5f2 handed to Bake maintenance. A climb whose rock is out of reach stands free (ADR 0408) at both ends; a long stair keeps its whole footprint in its room. 598 cave frames: 19 faults before, 0 after, 24 way ends differ. Landing gate and Godot smokes not run. After the bake look at 109733, 9461, 115753/115782.

## Note 2026-12-27

Palisade branch feat/orc-palisade-776-1227 @ 25fdd40199: independent review done, its findings fixed. The camp in the rolling hills is the smugglers' (rooms 117928, 117934, 117944, 117945 now men's), so only space:trail-in-the-camp takes the orc palisade. Waits for nb2-1226 to land, then store push, landing gate, PLEASE LAND (needs a bake).

## Note 2026-12-27

Palisade branch feat/orc-palisade-776-1227 @ 25fdd40199: independent review done, its findings fixed. The camp in the rolling hills is the smugglers' (rooms 117928, 117934, 117944, 117945 now men's), so only space:trail-in-the-camp takes the orc palisade. Waits for nb2-1226 to land, then store push, landing gate, PLEASE LAND (needs a bake).

## Note 2026-12-27

nb2-1226 gate, props_smoke (shackles of 14167): fix/orc-nb2-hung-1227 @ 943dc0ab2f to Bake maintenance, client only. Hung pieces were pushed back in map units instead of room units. Of 250 hung pieces in shell rooms 33 were off, 13 left with other causes: 9246, 20786, 96192, 105637, 113402, 114085, 117201, 118524, 119281, 121128, 122293. exact_hand_smoke (38152, 38186, 107797, 110155, 118513, 119701) and murals_smoke (37083, 38150) fail on nb2's world with and without it.

## Note 2026-12-27

nb2-1226 gate, exact_hand_smoke: fix/orc-nb2-hand-1227 @ c2e6800a94 to Bake maintenance, client only. Six hand-hung pieces had no rock behind them in the narrower caves: 38152's mural and 38186's three torches come down under the ceiling, 118513's two torches go to the nearest rock. 107797, 119701, 110155 are not hung and are no longer asked for rock behind. After landing look at 38152, 38186 (torches now low, about 1 over the floor), 118513, 14167.

## Note 2026-12-27

PLEASE LAND feat/orc-palisade-776-1227 @ dfd8146951 sent to Orga Small for the second bake: gate passed on vast-9950x. Still open: rock versions of orc-centre-burning-village (38150) and dunland-centre-crude-map (7881), import waits for a free machine; then pictures of 38186, 38152, 118513, 14167, Trail in the Camp.

## Note 2026-12-27

Rock versions of the burning village (38150) and the crude map (7881) named and released: fix/orc-rock-pictures-776-1227 @ 84fa0ac7f4, gate passed, handed over for the second bake with the palisade branch.

## Note 2026-12-27

Hung pieces on the drawn rock: fix/orc-hung-on-drawn-rock-776-1227 @ 87722fab48, client only, gate passed, handed over. The earlier list of 13 pieces off their wall was measured against the coarse room map; against the drawn rock 9 torches were buried beside passages and 8 pieces stood in open passages with no wall behind. Open, low: cave_wall_art.gd:65 can still take a 14 unit seat with no wall for a picture.

## Note 2026-12-27

Landed on main at 049c22b380: hung pieces on the drawn rock (87722fab48).

## Note 2026-12-27

Slave pit (9427) and chasm (by 9459) handed over 27 Dec: feat/orc-pit-chasm-776-1227 @ d1fb713daa, for the bake after nb3. Review: storage/topics/goblin-shape/round-1227-mouths/PIT-REVIEW.md. Look at 9427, 9456, 9458, 9459 after it.

## Note 2026-12-28

Orc pit: both rock faults cured at the cause on feat/orc-pit-rim-776-1228 @ 78cf3eead2 (merged with main): turned faces 115 and 148 to 0, the chasm's south-east corner closed. Running: comparison of all caves (job orc-pit-identity-1228), review. Open: gate, pictures. Notes storage/topics/house-kit-1228/ORC-PIT.md.
