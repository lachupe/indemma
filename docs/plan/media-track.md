---
status: current
checked: 2026-12-20
---
# Media track: models, bodies, mobs, pictures and effects

Goal 10 in [the goals](goals.md). The user opened this track on 2026-12-20:

> create a new track, media
> put all model requests, mapedits that need models, everything the model request lists references,
> player and mob models (mark separately, i guess)
> Put it all In this track, place your new tickets too.
> Update it, create a plan for the next steps.
> I will search for a cheaper way to render images.

Moved here from the former unfinished topics track the same day, with all their tickets and words: **Webs and spiders**, **Low-poly models**,
**Code-built models**, **Bodies and mobs**. Buildings and town houses stay aligned with the House kit track (goal 8,
FEAT.633, ADR 0384): a building model here is made for and installed through the house kit's one chooser.

## Start here

- The wish list: [docs/model-requests.md](../model-requests.md) (one row per wanted model; skill indemma-request-model).
- Making models: skills indemma-create-models (Meshy), indemma-tripo-bodies (bodies and creatures),
  indemma-picture-batches (pictures), indemma-import-meshy-kit (install), indemma-place-assets (wiring).
- Process and rules: docs/current/model-process.md; the look: close to reality, muted and worn, not photorealistic, never low-poly (ADR 0454);
  models never cut (goal about 3k, cap 4k; buildings 6k); price first, spend only on the user's word.

## State (measured 2026-12-20 from docs/model-requests.md and the records)

- Request rows: 693; open 283 (P1 69, P2 88, P3 126): 183 requested (no picture), 94 with a picture and no model, 6 other.
  262 installed (made, not all placed), 131 placed, 4 landed. 105 rows name no ticket.
- Picture sources: the local Codex image tool is out until 2026-12-22; the OpenAI API credit is used up (2026-12-20). Meshy
  draws pictures too, but the user keeps Meshy credits for models, not pictures (2026-12-20). Meshy balance 8,665 credits (2026-12-19).
- Done 2026-12-19: bridge kinds, the cobweb sheet (landed, pictures pending: MAPEDIT.1168, MAPEDIT.1219); ten procedural
  pieces (FEAT.682, gated, in the landing queue).

## Next steps (plan)

1. **Land and verify the 2026-12-19 work**: FEAT.682 after the night package (merge main, re-gate, ADR 0371 review);
   pictures of MAPEDIT.1168 and MAPEDIT.1219 at stage shots.
2. **Models from pictures we already have (no picture cost)**: the 94 rows at status `picture` (FEAT.285 Blue Mountains
   21, FEAT.412 effect icons 24, FEAT.318 desolation 12, FEAT.321 trees 10, FEAT.407 Rivendell 6, ...). Check each picture
   still fits, price the batch, the user says yes, Meshy image-to-3D. Effect icons are pictures, not models: route them to
   their ticket.
3. **Clean the wish list** (no spend): rows `requested` on done or superseded tickets (B2 below, PERF.3's 33 stand-in rows,
   PERF.34's 30 light-version rows, FEAT.126's 30 prop rows) checked against what is drawn now: superseded, pack-covered
   or kept; the 105 rows without a ticket get one or are closed. Target: every open row has a ticket and a reason.
4. **Pictures, once the user's cheaper route is chosen**: the code-built pieces still drawn in code (FEAT.660: pictures of
   every built model, the user keeps the good ones; 2026-12-19 covered ten), then the Kenney/Quaternius replacements that
   need new models (FEAT.676 step C: corn, lilies, bedroll, bucket, horse, backpack/sack/pouch, open chest, hand axe,
   scimitar, White Ship, waterwheel, mannish tent), FEAT.687 (pb07 and pb29 remade from full-resolution pictures, not Tripo's 1024 px views), then the map edits waiting on a
   model (B below) by importance.
5. **Bodies first among creatures** (Tripo, 25k credits): FEAT.661 player bodies (landed 2026-12-20; user decisions open), then FEAT.662 mobs and smobs; FEAT.675
   animations on the new bodies.
6. **Kits**: FEAT.671 Moria walkway kit (census of Moria walkway rooms first), FEAT.242 troll kit, FEAT.253 Numenorean kit,
   FEAT.151 ruins; building parts stay with the House kit (FEAT.683 the doorless burned farmhouse ruin).
7. **Effects and textures**: FEAT.674 weather particles, FEAT.649 stone pictures, FEAT.375 sky, FEAT.376 water.

## Tickets

### Props, buildings, bridges and kits (open, or with open rows)

- FEAT.67 [open, P2] Room borders: land-shaped edges, gaps at exits, density, terrain bands, accents | 27 rows: 24 installed, 1 rejected, 1 placed, 1 other
- FEAT.120 [open, P2] The Great Causeway of the Road of the Smiths as a dwarven viaduct: span models (straight, corner, ru | 6 rows: 2 requested, 2 installed, 1 placed, 1 picture
- FEAT.124 [open, P2] Bridges: turns (L shape), narrower, longer, arched, and models from their words | 11 rows: 6 placed, 4 installed, 1 requested
- FEAT.126 [open, P2] Props from the room readings: one source, read in depth, every kind drawn or decided | 30 rows: 30 requested
- FEAT.137 [open, P2] Landmarks plan: one registry, landmarks as bake invariants, relief and water inside towns, ruins, ma | 23 rows: 11 installed, 8 placed, 2 requested, 1 superseded, 1 picture
- FEAT.151 [open, P2] Ruins and architecture kits: one RuinBuilder (damage profiles, cell-crossing runs, broken kit varian | 16 rows: 10 installed, 4 superseded, 2 requested
- FEAT.170 [open, P2] Rooms up in a tree and tree-top outposts: a tree model one climbs into, as an instance's way in | 2 rows: 1 requested, 1 installed
- FEAT.172 [open, P2] An L-shaped house as an instance's way in, along two sides of a room (a stable yard's buildings) | 2 rows: 1 picture, 1 placed
- FEAT.177 [open, P2] A village instance's way in drawn as a village entrance at the room's side, with a village icon, not | 2 rows: 1 requested, 1 placed
- FEAT.178 [open, P2] Models wanted: one list of buildings and icons the map needs but has no model for | 55 rows: 24 requested, 14 installed, 8 placed, 4 superseded, 3 picture, 2 other
- FEAT.200 [open, P1] Settlements: cities and villages as icons that own their walls, gates and entrances; one classificat | 17 rows: 12 installed, 3 landed, 1 other, 1 requested
- FEAT.212 [open, P2] Caves as one rock shell from the bake: chambers and passages on a wandering outline, no cell walls | 16 rows: 16 requested
- FEAT.230 [open, P1] Model seats: the land shaped to a whole model's level pad (Weathertop's crown, towns, Rivendell) | 1 rows: 1 picture
- FEAT.243 [open, P2] Dark orc camp set: black tent, hides on poles, crooked stake wall and gate, skull poles, log benches | 3 rows: 2 installed, 1 requested
- FEAT.255 [open, P2] Landmark models over a group of rooms: one model draws several rooms, walked on and under (the Great | 1 rows: 1 picture
- FEAT.282 [open, P2] A proper model for the Weathered Narrow Bridge (118738) and narrow rope or plank bridges | 2 rows: 1 placed, 1 installed
- FEAT.285 [open, P2] Blue Mountains halls as one place: levels, sculpted mountains, mines under the city, one dressing | 90 rows: 68 installed, 21 picture, 1 placed
- FEAT.304 [open, P2] A better city gate model: a gatehouse that sits in the ring line and reads solid from the play camer | 1 rows: 1 requested
- FEAT.407 [open, P1] Rivendell's house kit: white stone and pale wood walls with porches, balconies and vines; white tile | 11 rows: 6 picture, 5 placed
- FEAT.412 [open, P2] Effects as icons at lower right only (text beside the important ones), named on hover and click; the | 24 rows: 24 picture
- FIX.484 [open/gate, P2] Instance culture mannish picks a town house for mud huts (12864) and the Dunlending encampment packa | 1 rows: 1 requested
- FIX.892 [open, P2] A rock's top stacked over its foot draws no rock: the cell's land should rise from the foot to the t | 1 rows: 1 requested
- PERF.29 [open, P3] doors, ways up and down and openings as models | 6 rows: 3 placed, 3 requested
- PERF.34 [open, P2] PERF overview: the performance programme, findings, decisions and the ticket map | 30 rows: 30 requested
- FEAT.671 [open, P2] Dwarven cavern walkway kit (Moria): narrow stone walkways, platforms and pillars as a kit, aligned w (2026-12-19 batch)
- FEAT.682 [open/gate, P2] Procedural pieces replaced by models: stone blocks, crystals, beehives, nests, cocoons, rubble, corp (2026-12-19 batch)
- FEAT.683 [open, P2] Burned farmhouse ruin as a House kit house type (a ruin with no door) for ruined Mannish farmhouses (2026-12-19 batch)
- FEAT.143 [open, P2] Special archways (FEAT.97 kind 3): spec choosing the looks, generated placeholders first, Meshy afte
- FEAT.242 [open, P2] Troll kit: five pieces and a taller doorway for troll-built rooms
- FEAT.253 [open, P2] Numenorean kit completion: corner, pillar, pilaster, blind arch, weathered wall, door leaf
- FIX.1118 [open, P1] A cave crystal formation stands on open ground at Rocky Hills (113543); flat untextured stone blocks

### Map edits waiting on a model

- MAPEDIT.31 [open, P3] Hall of Lore, Moria: black marble columns and the fountain with a statue in the middle | 1 rows: 1 requested | waits-on-model; model-plan; request-rows
- MAPEDIT.66 [open, P3] Angmar citadel: a complete rework as the Witch-king's seat, not a regular city; the skull over the g | model-plan
- MAPEDIT.193 [open, P2] where is the sarcophagus? It is mentioned in the description. It's an important piece of room and us | model-plan
- MAPEDIT.195 [open, P2] Room 554 may be an instance: its room name says 'in a tree'. Give it a proper model as an instance e | 1 rows: 1 requested | waits-on-model; model-plan; request-rows
- MAPEDIT.198 [needs-verification/shots, P2] The room description literally says- LITTERED with decaying corpses of animals and bones etc. We hav | 1 rows: 1 requested | waits-on-model; model-plan; request-rows
- MAPEDIT.211 [open, P2] ticket for a better model for this up the tree room type | 2 rows: 1 requested, 1 installed | waits-on-model; model-plan; request-rows
- MAPEDIT.229 [needs-verification/shots, P2] actually if possible place like L shaped house in the norther west corner of the room? wide one west | 2 rows: 1 picture, 1 placed | request-rows
- MAPEDIT.231 [open, P2] this is an instance! Place it into an instance and make it look like white tower from the outside. L
- MAPEDIT.315 [open, P2] this room seems to have LOTS of history and tapestries | 1 rows: 1 requested | waits-on-model; model-plan; request-rows
- MAPEDIT.325 [open, P2] East Gate of Moria: 16435 behind the gate sits higher on the mountain's slope; the gate model at 80%
- MAPEDIT.354 [needs-verification/shots, P2] and turns out its some ruins of some village or even town | 2 rows: 2 installed | request-rows
- MAPEDIT.356 [open, P2] this seems to be a massive nest, not a watchtower | 1 rows: 1 installed | model-plan; request-rows
- MAPEDIT.362 [needs-verification/shots, P2] and again, to the south ius not a cottage, but a small village or city like settlement | 1 rows: 1 installed | request-rows
- MAPEDIT.485 [open, P2] actually this whole room may be replaced by the model we use for the gateway. I mean, make it bigger
- MAPEDIT.519 [open, P2] why is this village round? Is it actually? | 1 rows: 1 installed | model-plan; request-rows
- MAPEDIT.524 [open, P2] Greenway temple (MAPEDIT.363 follow-up): the footing is a flat grey slab sticking out beyond the tem
- MAPEDIT.530 [open, P2] Eregion: Alkarambar 12344 and Sanctuary of the High Daedeltir 12345 become an instance behind a fine | 1 rows: 1 picture | waits-on-model; model-plan; request-rows
- MAPEDIT.616 [open, P2] this room should be styled as a balcony | 1 rows: 1 requested | request-rows
- MAPEDIT.640 [needs-verification/shots, P2] the descritpion suggest walls of logs, i.e. quite village like house | 1 rows: 1 installed | request-rows
- MAPEDIT.668 [open, P2] we need a model of dunadan mansion for this and other similar places | 1 rows: 1 installed | model-plan; request-rows
- MAPEDIT.669 [open, P2] entrances, openings etc job is done, but there is no archway. Missing states ther eshould be one, bu | 1 rows: 1 requested | waits-on-model; model-plan; request-rows
- MAPEDIT.672 [open, P2] this should be ruins of a citadel. | 1 rows: 1 installed | model-plan; request-rows
- MAPEDIT.683 [open, P2] This whole place is a castle, ruined castle, with rubble and castle walls. I assume of numenor origi | 2 rows: 1 requested, 1 installed | model-plan; request-rows
- MAPEDIT.684 [open, P2] we also need a ruined numenor floor, add this to the land and floor tickets | model-plan
- MAPEDIT.706 [open, P2] some sort of ruined fort with an entrance, numenorean, would be nice to have | 1 rows: 1 installed | model-plan; request-rows
- MAPEDIT.714 [open, P2] this room should be this battlement when we finish battlements | model-plan
- MAPEDIT.715 [open, P2] this room should be this battlement when we finish battlements
- MAPEDIT.719 [open, P2] we need a path or a valley leading to a proper icon of a village on the other side, replacing curren | 1 rows: 1 requested | waits-on-model; model-plan; request-rows
- MAPEDIT.726 [open, P2] we need better entrances for instances leading down. Actually I asked for ruins of a citadel - gener | 1 rows: 1 installed | request-rows
- MAPEDIT.739 [needs-verification/shots, P2] Hmm, room name suggests the hobbit settlement is down there, below. Place an icon of the hobbit vill | 1 rows: 1 installed | model-plan; request-rows
- MAPEDIT.761 [needs-verification/shots, P2] Where is out L generated model for the causeway??? | 1 rows: 1 picture | waits-on-model; model-plan; request-rows
- MAPEDIT.815 [parked, P2] addition, render a "trunk" a tree hull and place it in the middle. There may be no paved road of cou | 2 rows: 1 installed, 1 requested | waits-on-model; model-plan; request-rows
- MAPEDIT.837 [needs-verification/shots, P2] 16947 west: the mill, use the mill model on the border of its two entrance rooms | 1 rows: 1 placed | request-rows
- MAPEDIT.840 [open, P1] 21446 east: the miniature has no walls, make it an instance; its place is right | 1 rows: 1 placed | request-rows
- MAPEDIT.842 [open, P2] 108027 west: a hollow oak trunk lying on the ground, its open ends in two rooms | 1 rows: 1 placed | model-plan; request-rows
- MAPEDIT.875 [needs-verification/shots, P2] why is north some strange model?
- MAPEDIT.890 [needs-verification/shots, P2] north needs a huge tree icon
- MAPEDIT.906 [needs-verification/shots, P2] a better, much better icon of the city is needed! | 1 rows: 1 placed | model-plan; request-rows
- MAPEDIT.964 [needs-verification/shots, P2] black altar in this room (and a few similar) is very important! we need a model and central east pla | 1 rows: 1 placed | request-rows
- MAPEDIT.999 [needs-verification/shots, P2] ok, i got it. to the east is actually a literal rockspire, we need to replace the model | 1 rows: 1 installed | model-plan; request-rows
- MAPEDIT.1019 [open, P2] mmm, landmarks, this needds to be much, much higher and special | 1 rows: 1 installed | waits-on-model; model-plan; request-rows
- MAPEDIT.1023 [needs-verification/shots, P2] this is a mill, working one, place the model, entrance west
- MAPEDIT.1098 [open, P2] elven bed is like 0.5m long | model-plan
- MAPEDIT.1130 [needs-verification/shots, P2] we had a ticket and started working on the actual midieval signs and billboards and posts. We shall  | model-plan
- MAPEDIT.1147 [open, P2] The Last Bridge 5549 drawn by its own model again: shorter, turned, east bank raised, the room below
- MAPEDIT.1168 [needs-verification/shots, P2] this bridge needs a better model | 1 rows: 1 placed (2026-12-19 batch) model-plan; request-rows
- MAPEDIT.1219 [needs-verification/shots, P2] we need better, much better models of the cobwebs | 1 rows: 1 placed (2026-12-19 batch) waits-on-model; model-plan; request-rows
- MAPEDIT.1222 [open, P2] we got to replace this bedrolls with better models | model-plan
- MAPEDIT.1223 [open, P2] this is a barn, not a city. We need better inner kits | 1 rows: 1 requested | waits-on-model; model-plan; request-rows
- MAPEDIT.1230 [needs-verification/shots, P2] the house here is not proper thing, this are ruins. add some rubble and ruined walls or something li | model-plan
- MAPEDIT.1235 [needs-verification/shots, P2] big, blakc altar is missing or should be more prominent | model-plan
- MAPEDIT.1244 [needs-verification/shots, P1] the door of the southern model stands like 1m in front of the house
- MAPEDIT.1267 [needs-verification/shots, P2] this is not a chrone, this is a chair! | 2 rows: 2 requested | waits-on-model; model-plan; request-rows
- MAPEDIT.1272 [needs-verification/shots, P2] now that there is a model to the north, the exit 1n. This room and room E N suggest the the building
- MAPEDIT.1299 [open, P1] well, this is an instance with two entrances, but right now it looks iglz. replace it with ONE icon,
- MAPEDIT.1316 [open, P3] something, unseen mobs, need an extra model | model-plan
- MAPEDIT.1320 [needs-verification/shots, P1] 93651 Inside a Small Stone Building (the sentry box on the Road to Tharbad): Stonewatch_Tower, not a
- MAPEDIT.1419 [open, P1] no exit north. its fully sealed. Who intalled who model
- MAPEDIT.1459 [open, P2] 707 A Hunting Cabin: draw it as a cabin (a hut or cabin model), not an open floor ringed by a natura
- MAPEDIT.1476 [open, P1] Three bridge models short of 2.5 m clearance over the room below now that the roadway is measured (5

Done or superseded map edits whose request rows are still open (wish-list clean-up, step 3):

- MAPEDIT.6 [done, P1]  | 1 rows: 1 requested | ticket done but rows still open
- MAPEDIT.131 [done, P1] this seems to be a ruin of an old building. So, both cottages north and sort of north east should be | 3 rows: 2 installed, 1 requested | ticket done but rows still open
- MAPEDIT.254 [done, P2] south is a village, not a tower. Needs its own icon. This gate icon is also quite silly - it stands  | 1 rows: 1 requested | ticket done but rows still open
- MAPEDIT.268 [done, P1] this whole place should be an instance, it takes too much space on the map! Entrances are this room, | 1 rows: 1 requested | ticket done but rows still open
- MAPEDIT.387 [done, P1] make this an actual instance and a cottage i guess | 1 rows: 1 other | ticket done but rows still open
- MAPEDIT.417 [done, P1] remove the old shacks spread around in the city, north is a house, normal, may be even specially ren | 1 rows: 1 requested | ticket done but rows still open
- MAPEDIT.476 [done, P2] north room, the instance, does not need walls. I would actually remove the cottage house and replace | 1 rows: 1 requested | ticket done but rows still open
- MAPEDIT.478 [done, P2] this room has a roof of the underlying house drawn on top of it, it interferes with this rooms rende | 1 rows: 1 requested | ticket done but rows still open
- MAPEDIT.497 [done, P2] and give the rooms some roof look? | 1 rows: 1 requested | ticket done but rows still open
- MAPEDIT.515 [done, P2] i doubt this room has saurons redeye murals. Pick something different or remake the mural for this r | 1 rows: 1 requested | ticket done but rows still open
- MAPEDIT.539 [done, P2] south lacks proper entrance and instance icon | 1 rows: 1 other | ticket done but rows still open
- MAPEDIT.558 [done, P1] there needs to be a village icon like exactly between this and geometrically southern room! | 2 rows: 2 requested | ticket done but rows still open
- MAPEDIT.611 [done, P2] or actually dont squeeze it into southern room. There is enough space. Question is though, why the w | 1 rows: 1 requested | ticket done but rows still open
- MAPEDIT.619 [done, P1] we need battlement models or room handlers. There should be smallish walls and embrasures or this te | 2 rows: 1 picture, 1 installed | ticket done but rows still open
- MAPEDIT.729 [done, P2] the stair is specified - cracked stair with missing steps. We have some similar model, | 1 rows: 1 requested | ticket done but rows still open
- MAPEDIT.764 [done, P2] double palisade to the noth. No gate or exit in the first palisade | 1 rows: 1 requested | ticket done but rows still open
- MAPEDIT.814 [done, P1] right now this instance has two entrance, both separate, even thouigh standing back to back. Make it | 3 rows: 2 installed, 1 requested | ticket done but rows still open
- MAPEDIT.944 [done, P1] i guess this instance 1s makes this a huge 3 floor building. this is not quite right. its a small st | 1 rows: 1 requested | ticket done but rows still open
- MAPEDIT.946 [done, P2] the gate south needs to get proper palisade gate | 1 rows: 1 requested | ticket done but rows still open
- MAPEDIT.973 [done, P2] the apparently default HUGE stone gate is used there instead of the palisade gate | 1 rows: 1 requested | ticket done but rows still open
- MAPEDIT.1046 [done, P2] only the icon is not clear, may be this tunnel like cave? with two entrances? A tunnel? | 1 rows: 1 other | ticket done but rows still open
- MAPEDIT.1050 [done, P1] actually also a tunnel, place this tunnel like cave icon between the rooms | 1 rows: 1 other | ticket done but rows still open
- MAPEDIT.1089 [done, P1] west needs to be a proper entrance | 2 rows: 1 requested, 1 placed | ticket done but rows still open
- MAPEDIT.1125 [done, P2] do we even have a hobbit wall, entrances and culture?! We need one! | 1 rows: 1 requested | ticket done but rows still open
- MAPEDIT.1180 [done, P2] there got to be 4 windows looking out | 1 rows: 1 requested | ticket done but rows still open
- MAPEDIT.1182 [done, P2] i think the archway in this room is supposed to stand south and be collapsed by the debris. there us | 1 rows: 1 requested | ticket done but rows still open
- MAPEDIT.1198 [done, P2] i bet we had something better in mind for the cottage south. right now there is just one house hangi | 1 rows: 1 requested | ticket done but rows still open
- MAPEDIT.1269 [done/fixing, P2] this frozen pool needs a way better texture or model | 1 rows: 1 requested | ticket done but rows still open
- MAPEDIT.1301 [done, P2] we need a stone house model, smaller one, placed closer to the room border south | 1 rows: 1 requested | ticket done but rows still open
- MAPEDIT.1302 [superseded, P2] the fireplace to the north is BROKEN. we need a proper model and no fire in it. | 1 rows: 1 requested | ticket done but rows still open
- MAPEDIT.1399 [done, P1] comooon, make this wall one wooden palisade and gate. as in the movie! override the bushes here | 1 rows: 1 requested | ticket done but rows still open
- MAPEDIT.1435 [superseded, P1] hmm, i think i didn't get all the models. No windows | 1 rows: 1 requested | ticket done but rows still open

### Player bodies (marked apart)

- FEAT.661 [landed, live, needs-verification; P1] Replace the broken player bodies with new Tripo bodies: all 37 bodies of the 12-19 pick installed (main a2508980ca). Review hold 2026-12-20 waits on the user: replaced bodies leave the release or stay as NPC bodies (FEAT.110 rule), seven arm spans outside their bands (pb19, pb20, pb24, pb26-28, pb38), Tripo credits per batch (only readable in Studio) | goals.md Bodies and mobs
- FEAT.687 [landed, live, needs-verification; P2] pb07 and pb29 remade from single 1536 px fronts (main a2508980ca): pb07 lips and pb29 eyes pass; pb29 has no tusks: the user decides accept or remake | goals.md Bodies and mobs
- FIX.1311 [landed, live, needs-verification; P1] Second face on the back of the head: 24 bodies remade with the side views in the right slots (a2508980ca); pb10 right fingers and pb02 thumb mended in Blender, tools/blender/finger_weights.py and install --fingers (228987f6d9). Evidence: storage/reports/ext-review/20261220-153839-c72d5f/ | goals.md Bodies and mobs
- FIX.1317 [landed] Fingers stayed open in the game's clips: the retarget now turns each hand's roll and finger lines to the library's at rest (ed07cd6012); open: how weapons sit in the hands | goals.md Bodies and mobs
- FEAT.110 [open, P2] Player bodies remade in Tripo Studio from the picked portraits | goals.md Bodies and mobs / Low-poly
- FEAT.89 [parked, P3] Finger rigs for player bodies (trial parked)
- FEAT.131 [open, P2] Body variants: cubs and orc/troll proportions on shared Tripo bodies
- FEAT.675 [open/fixing, P2] Review the animations: clip sources, how they look on the new Tripo bodies, what to replace
- FEAT.659 [open, P2] No low-poly models left: every low-poly model the game draws (old kits, trees, bushes, bodies) repla | low-poly umbrella (also lists bodies)

### Mobs and creatures, webs and spiders (marked apart)

- FEAT.662 [open, P1] Replace the bad mob and smob models and add the missing ones with new Tripo bodies | goals.md Bodies and mobs
- FEAT.513 [open, P2] Corpse models: most creatures have no corpse model
- FEAT.270 [open, P2] Fresh corpses: a killed mob or player lies as its own model in its death pose
- FEAT.509 [open, P3] Rename the made-for library models after the mobs they were made for (after pool membership as data)
- FEAT.139 [open, P2] Unusual creatures: swarms, lights and mist as effects; plant fighters, slugs, walking trees and uniq
- FEAT.191 [open, P2] Stationary mobs that look like things (a supermob tree): a prop from afar, the live figure when obse
- FEAT.65 [open, P3] Procedural creature motion: spring bones and IK for tentacles, tails, wings and legs
- FEAT.69 [open, P2] Dragons breathe fire: the breath clip with a fire effect, linked to the dragon's fire wall
- FEAT.100 [open, P2] MUME data for animations: delayed-action starts and ends, mob specials, dodge and bash
- FEAT.658 [open, P2] Webs, cocoons and spidery places: webs, cocoons and spider lairs drawn as they are, one topic over t | goals.md Webs and spiders (topic)
- FEAT.193 [open, P3] Mirkwood webs that engulf an exit: the exit is blocked until burned | goals.md Webs
- FEAT.453 [open/gate, P0] Cave and tunnel surfaces from the game's words: mixed surfaces in one hollow, earth and burrows, gra | goals.md Webs (7b, B2 webs)
- MAPEDIT.1219 [needs-verification/shots, P2] we need better, much better models of the cobwebs | 1 rows: 1 placed
- MAPEDIT.1316 [open, P3] something, unseen mobs, need an extra model

### Old kits, code-built, textures, effects and icons

- FEAT.674 [open, P2] Weather effects: replace the Kenney particle textures (rain, snow, lightning) and improve the weathe (2026-12-19 batch)
- FEAT.399 [open, P1] Retire the Kenney and Quaternius kits: replace what the game still draws, delete the dead files | goals.md Low-poly
- FEAT.676 [open/gate, P1] Retire remaining Kenney and Quaternius models: runtime ground dressing, weapons fallbacks, dead Natu | goals.md Low-poly
- FEAT.660 [open, P2] No code-built stand-in models left: every model made in code is pictured and judged; the good ones a | goals.md Code-built (topic)
- FEAT.113 [open, P1] Bushes: the Kenney bushes replaced by the Meshy rustic set and the Quaternius megakit | goals.md Low-poly
- FEAT.321 [open, P2] Tree kit looks smoothed and blobby: improve or replace the forest tree models | 12 rows: 10 picture, 2 installed | goals.md Low-poly
- FIX.1201 [needs-verification/live, P2] Full trees chosen mid-game: the rooms already drawn (and cached) keep the light low-poly trees | goals.md Low-poly
- FEAT.507 [open, P2] Asset usage audit: which models ship but are unused, where an old model is used though a newer gener | goals.md Low-poly
- FEAT.649 [open, P2] Marble, granite and basalt pictures on built floors, walls and props
- FEAT.174 [open, P3] Covered floors as a ground texture: what the reading says covers the floor (flowers, rugs, leaves, m
- FEAT.428 [open, P2] Asset atlas: a picture for every installed piece, so a scene picture can be matched against our mode
- FEAT.458 [open, P2] Logo and icon: the game's mark for the window, launcher, start screen and desktop entry
- FEAT.375 [open, P2] Sky look: scattering model, shaded clouds, horizon haze, sun and moon glow (ideas from Sky3D and Sky
- FEAT.376 [open, P2] Water looks: foam at banks and round things in the water, faint caustics on shallow beds, Gerstner s
- FEAT.192 [open, P3] Weather on the ground (water, snow) shown dynamically, not as a prop
- FIX.1098 [open, P2] Temple column texture variants carry a stale image UID (Temple_Column_3 low variant)
- FIX.745 [needs-verification/shots, P2] tools/blender/meshy_finish.py defaults to flat shading and 256 px textures; the house rule is smooth
- PERF.33 [open, P2] ground cover as precomputed textures: a pack of variations instead of the live cover shaders

Not media: FEAT.672 and FEAT.673 (narrow decks' walkable width, crowds on small floors) are layout work; the sound
tickets stay in the Sound track.
