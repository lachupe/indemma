---
id: "MAPEDIT.1416"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
landed: "65489570f3c4 2026-12-22"
landed_work: "65489570f3c4"
asked_user: "2026-12-24 65489570f3c4 70a970f6501e2cb5 the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1416 — Heights the room texts contradict: 33 outdoor pairs drawn the other way round (gr-1 against the layout)

## Request

Request: FEAT.563 step 2 (the user, 2026-12-08: "Something that helps to validate, expand and add details on the map"). The group reading gr-1 says one room is above another; today's land draws the pair the other way round.
Rooms / stable keys: the 33 pairs in the table below (MMapper ids).
Expected result: each confirmed pair stands the way its words say (a land hint or a hand elevation on the higher room); a pair where the reading is wrong is dropped with its reason.

How the list was made: tools/readings_contradictions.py compared gr-1's `above`/`below` relations (confidence 0.7 or more)
with the resolved layout and the land's solved heights (tools/land_compile.py, h_rel) of 2026-12-08: 1,322 judged, 975
agree, 33 reversed (below), 36 level. The full report, with the level pairs, the 10 "wall in the words, open exit on the
map" pairs and the 62 contradictions the reader named itself: indemma-knowledge
readings/gr-1-2026-12-08/contradictions.md. Most gaps are one height step (1.5 m); the pairs with a size in the words
("almost thirty feet", "far below") are the ones worth doing first.

## Cases to check

Each row: read both rooms' words, decide, and say so in the comment (decide from the reading; do not ask the user about
single rooms).

| room | name | question |
|---|---|---|
| 13621 | A Steep Hillside | The words put it above A Narrow Valley (13620): "a rocky, steep slope down to a narrow valley". Drawn: solved 3.0 m lower. Raise it, or is the reading wrong? (Dunland, conf 0.7) |
| 14515 | Small Rise in the Plains | The words put it above Between Two Gently Sloping Hills (14500), almost thirty feet: "almost thirty feet high, ending abruptly in an almost vertical drop". Drawn: solved 1.5 m lower. Raise it, or is the reading wrong? (Eregion, conf 0.9) |
| 14870 | A Crumbling Hill | The words put it above A Track along a Stream (14946): "a gentle slope leading down to the track below". Drawn: solved 3.0 m lower. Raise it, or is the reading wrong? (Eregion, conf 0.9) |
| 12706 | Top of the Grassy Hill | The words put it above Grassy Slope (12705), slightly: "not a lot higher than this slope". Drawn: solved 1.5 m lower. Raise it, or is the reading wrong? (Eregion, conf 0.7) |
| 13131 | Green Hills | The words put it above Path Leading Down (13132): "begins to head down a gentle slope into a valley". Drawn: solved 1.5 m lower. Raise it, or is the reading wrong? (Eregion, conf 0.7) |
| 21192 | A Besieged Forest | The words put it above An Unnatural Blight (21191): "There the land slopes downwards into a dark, sickly smelling hollow.". Drawn: solved 1.5 m lower. Raise it, or is the reading wrong? (Fangorn, conf 0.7) |
| 20975 | A Forested Ridge | The words put it above Grove of Rowan Trees (21075): "To the west a rocky slope leads up to a ridge". Drawn: solved 1.5 m lower. Raise it, or is the reading wrong? (Fangorn, conf 0.7) |
| 21042 | Dark Forested Enclave | The words put it above Eerie Oppressive Dale (20993): "the ground slopes gently down toward a small ditch". Drawn: solved 1.5 m lower. Raise it, or is the reading wrong? (Fangorn, conf 0.7) |
| 20962 | Crowded Ash Trees | The words put it above Ash Trees Rising above the Hornbeam Forest (20945), quite a few feet: "off a cliff, vertically, quite a few feet downwards". Drawn: solved 3.1 m lower. Raise it, or is the reading wrong? (Fangorn, conf 0.7) |
| 18437 | Beginnings of a Ridge through the Plains | The words put it above Valley below the Ridge (18446), a dozen yards: "The ridge above is steep for a dozen yards or so". Drawn: solved 1.6 m lower. Raise it, or is the reading wrong? (Rohan, conf 0.7) |
| 115114 | Densely Packed Forest | The words put it above Scum-covered Pool of Depression (115121): "the forest floor slopes perilously downward to the north". Drawn: solved 1.5 m lower. Raise it, or is the reading wrong? (Southern Mirkwood, conf 0.7) |
| 15957 | The High Hill | The words put it above The Sloping Hill (15934): "The hill slopes upward to your west". Drawn: solved 3.0 m lower. Raise it, or is the reading wrong? (the Ancient Broken Road, conf 0.7) |
| 15624 | Broad Ravine | The words put it above River Bruinen (15614): "down to the Bruinen in the south". Drawn: solved 9.0 m lower. Raise it, or is the reading wrong? (the Ancient Broken Road, conf 0.7) |
| 7050 | Bruinen Moor | The words put it above Bruinen Moor Hollow (7029): "dips below the level of the hills around". Drawn: solved 6.6 m lower. Raise it, or is the reading wrong? (the Ettenmoors, conf 0.7) |
| 101743 | On the Top of a Hill | The words put it above Grassland in Front of a Hill (101718): "The nearest slope is nearly vertical". Drawn: solved 1.5 m lower. Raise it, or is the reading wrong? (the Gladden Fields, conf 0.7) |
| 101728 | Hill Overlooking a Trail | The words put it above Woody Hills (101730): "quite flat, compared to the tall hill that stands westwards". Drawn: solved 9.0 m lower. Raise it, or is the reading wrong? (the Gladden Fields, conf 0.7) |
| 16269 | Cloudcapt Mountains | The words put it above Cloudcapt Mountains (16385), far: "this mountain is far lower than the three". Drawn: solved 1.5 m lower. Raise it, or is the reading wrong? (the Lorien Surroundings, conf 0.9) |
| 16901 | On a Flat Hilltop | The words put it above By a Hillside (16682): "the side of the hill that rises to the north". Drawn: solved 1.5 m lower. Raise it, or is the reading wrong? (the Lorien Surroundings, conf 0.9) |
| 16436 | Climbing a Steep Ridge | The words put it above Atop a Low Ridge (16266): "west of here it descends into a saddle". Drawn: solved 1.5 m lower. Raise it, or is the reading wrong? (the Lorien Surroundings, conf 0.7) |
| 17003 | Top of a Small Hill | The words put it above Rolling Plains (16975): "slants from the summit of a small hill in the north". Drawn: solved 1.5 m lower. Raise it, or is the reading wrong? (the Lorien Surroundings, conf 0.7) |
| 16358 | A Crumbling Ridgeline | The words put it above On a Blasted Ridge (16357), a little: "The ground is a little lower here". Drawn: solved 1.5 m lower. Raise it, or is the reading wrong? (the Lorien Surroundings, conf 0.7) |
| 101715 | Sparsely Wooded Hills | The words put it above A Small Coppice at the Hillside (101761): "in the east a steep slope leads down to a patch". Drawn: solved 2.1 m lower. Raise it, or is the reading wrong? (the Northern Anduin Vale, conf 0.7) |
| 8885 | Corner of a Slope | The words put it above Rolling Fields (8799): "A sharp incline rises up from the flat surface of the southern fields.". Drawn: solved 4.1 m lower. Raise it, or is the reading wrong? (the Northern Anduin Vale, conf 0.7) |
| 5522 | Along the Ridge | The words put it above The Mitheithel (5524), far: "a precipice drops into the river far below". Drawn: solved 1.0 m lower. Raise it, or is the reading wrong? (the Old East Road, conf 0.9) |
| 5928 | Dry Plateau | The words put it above Bald Hills (5911): "The ground gains altitude to the north". Drawn: solved 1.6 m lower. Raise it, or is the reading wrong? (the Old East Road, conf 0.7) |
| 6546 | A Forested Ridge | The words put it above Rising Evergreen Forest (6545): "below you espy a path winding down the cliff-face". Drawn: solved 3.0 m lower. Raise it, or is the reading wrong? (the Old East Road, conf 0.7) |
| 5846 | Small Hill in the Pine Forest | The words put it above Dim Pine Forest (5847), somewhat: "to the north it rises somewhat to climb a small hill". Drawn: solved 1.5 m lower. Raise it, or is the reading wrong? (the Old East Road, conf 0.7) |
| 106282 | A Shaded Forest | The words put it above Old Forest Road (105937), far: "Far below, down an uneven slope". Drawn: solved 3.0 m lower. Raise it, or is the reading wrong? (the Old Forest Road, conf 0.9) |
| 1323 | Hill Overlooking the Road to the Grey Havens | The words put it above Road to the Grey Havens (114503): "travelling north and west would take you down to the road". Drawn: solved 3.5 m lower. Raise it, or is the reading wrong? (the Road to Grey Havens, conf 0.7) |
| 1378 | Among Long Grass | The words put it above A Fast Flowing River (1381): "steep slopes reaching down to the water". Drawn: solved 1.5 m lower. Raise it, or is the reading wrong? (the Road to Grey Havens, conf 0.7) |
| 120272 | Rocky Hills | The words put it above Greenway (120275): "Below to the west, the long line of the Greenway". Drawn: solved 4.9 m lower. Raise it, or is the reading wrong? (the Road to Tharbad, conf 0.7) |
| 2334 | Outside the Old Windmill | The words put it above Thin Forest (2335): "Standing on the highest hill in the area". Drawn: solved 1.5 m lower. Raise it, or is the reading wrong? (the Shire, conf 0.7) |
| 6156 | Forest South of a Tower | The words put it above An Old Farm Field (6157), slight: "There is a slight decline in the terrain to the east". Drawn: solved 1.5 m lower. Raise it, or is the reading wrong? (the Trollshaws, conf 0.7) |

## Edit and acceptance

Batch / shared handoff: <IDs or link; owner/worktree>
Fact and owner: <the hand row this edit writes and the tool that owns it, e.g. room.hand_position: tools/place_by_hand.py>
Map identity: <when relevant>
Authoring frame / displayed frame: <when relevant>
Edit / owned layer entries: <before → after; reason/evidence>
Undo: <script/diff/journal and this ticket's touched entries>
Undo restores: <before values; if the journal undoes only the batch, retain a per-ticket inverse>
Dependencies / unresolved choices: <IDs or none>

Check direction first, then passages, overlaps, frame crossings and miniature
entrances. Keep the source grid separate from float layout, compare arrows and
exemptions before/after, and do not overwrite the game's live overlay. One named
place may be a hand exception; new heuristics/contracts or rebakes are separate scope.

## Result and handoff

Geometry acceptance: <expected result met, outstanding issue or not checked>
Focused checks / batch quick gate: <shared report link; relevant verdicts>
Found refresh: <not needed, pending or completed; designated writer/shared evidence>
Visual acceptance: <not inspected, requested off-screen or user accepted; named view>
Branch / SHA / dirty paths: <shared handoff link or record>
Status / next action / blockers: <per-ticket result>

Reuse the batch's deduplicated checks, one gate and one handoff/landing. Keep this
ticket's evidence, undo and visual status distinct; headless green alone is not done.

## Decision 2026-12-11 (mapedit-decide-1211)

No question needed (2026-12-11): the ticket's own rule says decide each pair from the reading, never ask the user about single rooms; the follow-up is held by FEAT.582 and FEAT.563. Stays open as worker work.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
