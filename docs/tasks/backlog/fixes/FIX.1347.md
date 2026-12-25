---
id: "FIX.1347"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "A room stated dry has no water and is a bank for a bridge"}
topic_plan: "self"
fast_check: "The made-up case of the acceptance as a rule test"
deep_check: "The ticket's rooms after the bake or in play"
implementers: ["2941fd78-ba72-4842-a59e-624eee509d69", "509f6c5f-7a9a-40b3-b8cd-0c577d46a8f3", "Big Stabilization", "Wrapping up"]
landed: "4350ccc8f3af 2026-12-24"
review: {"reviewer": "review agent ace99a8a, fresh, did not build it", "model": "claude-opus-5-6", "day": "2026-12-23", "sha": "5e8859dd10", "verdict": "land", "check": ["test_dry_ground.py", "test_hand_receipts.py", "dry_ground_smoke"], "remaining": "After the bake: no reach names 11897, the pair 11924-11897 in deck_ends, pictures of 119632, 11897 and 11924; the east end of the deck may still overhang (11897 fills half its cell)", "source": "storage/wrap-up-1222/review-FIX.1347-5e8859dd10.md on the laptop; the agent was started and its verdict entered by the builder's session Wrapping up", "topic": {}, "recorded_by": "2941fd78-ba72-4842-a59e-624eee509d69", "landed": "4350ccc8f3af 2026-12-24"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1347 — Rooms whose words say dry land or a dry bed are still laid as water, and a bridge gets no bank there
## Goal and scope

Request, the user's words:

- MAPEDIT.548, 2026-11-09, 119632 Dried-up Ford on the Stream:
  > this is a ford, dried up ford, not full blown river as it is rendered
- MAPEDIT.1338, 2026-12-01, 11897 Before a Wooden Bridge:
  > the fence south should cover the WHOLE side. The room must be like 0.5 - 1 m HIGHER and not covered by the water
- MAPEDIT.1105, 2026-11-20, 11924 Bridge across the Mitheithel:
  > the bridge needs some landing into the room it goes in. Right now it just hangs there
- MAPEDIT.1105, 2026-12-01, at 11924:
  > The terrain of the eastern room need to be raised, then the bridge will make landing on the eastern side
- MAPEDIT.1106, 2026-11-20, 11897 Before a Wooden Bridge:
  > to previous ticket. landing to this room, It should be lifted a bit, water removed and bdige got to lead to it.
- MAPEDIT.1106, 2026-12-01, at 11897:
  > Still not done, files another ticket too

Outcome:

- Give a room's water one stated answer, "dry", from the reading and from a hand line (the overlay field `water_dry`), decided by the owner of a
  room's natural terrain (`Floors.natural_terrain()`). Every reader of a room's water asks it. (Corrected 2026-12-22: asked in `water_room()`
  alone it dries the room but still gives the bridge no bank, run on a made-up ford.)
- A bank that is dry by that answer is a bank for `deck_banks()`.
- Which rooms become dry is a list to read before landing, not a word rule to trust blind.

Area: land / water. Priority: four tickets, two of them asked again.

### Symptom

- 119632 Dried-up Ford on the Stream and 11897 Before a Wooden Bridge both stand in `water.json` among the reaches, rooms and bodies.
- 119632 was wet over 50 of 64 points in the note of 2026-12-01. Its words: "this place must once have been a ford when the river was in full flow".
- 11897 is water reach 2709, kind shallow, level 1.0439, which is its own floor. Its words: "a grassy peninsula, extending into the waters of the Hoarwell".
- The deck of 11924 has no landing on 11897. (Corrected 2026-12-22: the deck stands at 2.03 and the room at 1.04, already within one step. What is
  missing is dry ground, and the pair 11924-11897 in `heights.json` `deck_ends`.)

### Cause

"Proven" means a function was run or the baked data shows it. "Read" means the code only. "Inferred" means neither.

- Proven in the data: both rooms are water bodies.
- Read: `bake/land/water_rules.py:85` `water_room()` decides by `natural` or by the terrain (SHALLOW). `readings_water.json` holds only a current's pace and waterfalls, so neither a reading nor a hand line can say "dry".
- Read: `bake/land/settle.py:322` `deck_banks()` skips a bank that is water, so the deck's end is never fitted to 11897.

## Acceptance

- Made-up case: a SHALLOW room stated dry between two water rooms has no reach, and a deck from it is fitted to its ground.
- 119632 shows a dry stony bed with at most a trickle, the road crosses it east to west, and the banks stay.
- No reach in `water.json` names 11897, and each end of deck 11924 lies within one step (2.4) of its bank.
- The list of every room that turns dry is in the ticket.

## Validation

A rule test on the made-up case above; the rooms on pictures after the bake.
Capture lines:

```
dry-ford:119632:orbit:180:0.8:30
before-wooden-bridge:11897:orbit:200:0.6:40
mitheithel-bridge:11924:side:north
before-wooden-bridge-eyes:11897:eyes:270
```

## Decisions and evidence

- Map edits: MAPEDIT.548, MAPEDIT.1338, MAPEDIT.1105, MAPEDIT.1106
- FIX.798 lists "the room's ground dry" for 11897 and waits for its picture. If that picture fails, join this ticket to it. FIX.444 had the dry ford and was closed unverified.

### Finished edits that wait for this

HS.1063 (Mapedits' package) raises 11897 to 2.0 to 2.2 over 99327. The rule holds with it and without it: without it the floor stays at 1.04 and only
the water leaves, so the user's "0.5 - 1 m HIGHER" needs that line.

### The rooms that turn dry

| room | laid as | its words |
|---|---|---|
| 11897 Before a Wooden Bridge | land | "You see a grassy peninsula, extending into the waters of the Hoarwell." |
| 119632 Dried-up Ford on the Stream | dry bed | "this place must once have been a ford when the river was in full flow" |
| 6787 Along a Sheer Rock Face | land | "a small shelf of dry land arcs around the waters" |
| 110939 Moist Grassland | land | "the river used to go through these fields at some point leaving behind a low, flat area" |
| 12595 Marshy Rise | land | "Rising above the calm surface of the surrounding water, this small island is covered with thick, green grass." |
| 11873 Marsh | land | "Rising above the water of the Glanduin Delta, this piece of land is covered with short green grass." |
| 104349 A Small Island in the River Lhun | land | "this little bank is formed of packed dirt, probably the result of a land shift" |

7658 A Washed-out Trail was laid as land already. The height solve now sees it as land too.
Not in this ticket: 3486 (its words name no dry ground), 14889 (parts the Sirannon; ask the user with the picture of 119632), 101614, 16649 and 11835
(they lie under the water beside them and need a height line first).

## Handoff / resume

Updated: 2026-12-22
Commit: branch fix/1347-stated-dry-1222, on origin/base/stab2-1222
Implemented: the field and its owner, the bake's land, the room facts, the game's readers, the facts rows
Validation: Python tests by module; the Godot smokes and the bake have not run (gate freeze)
Next action: write the layer on the merged base, run the smokes, bake, then the pictures
Blockers / unverified: see below

2026-12-22:

- The layer `data/overlays/readings_water.json` is not regenerated on the branch. On a base that holds Mapedits' package run
  `python3 tools/readings_water.py --dry-rooms-only`. Expected: `water_dry` on the seven rooms above, `water_pace` gone from those of them that had
  one, nothing else. A plain run would also change about 200 rooms' paces and falls, because the layer is older than the stored readings.
- MUME's terrain stays in the map (minimap, step cautions, flee risk) and in the layout, which runs before the owner. None of the seven rooms is a
  deck, a river under a deck or shares a map cell with another room, so the layout answers the same for them.
- What FIX.1400 may rely on: `land_trench` gets rooms whose `terrain` is the stated answer (`land_compile.dry_laid()`), so a stated-dry member has no
  water side and no brook bank; in `bake/land` a dry room's `terrain` is its land and `dry_ground` is "land" or "bed"; `landform_field.load(dir).dry` and
  `heights.json` `dry_ground` hold the record {room: {terrain, ground}}. The made-up case is in `tests/test_dry_ground.py`.
- Windows where land or water may move, a sketch on the shipped floors: the Sirannon at 119632 (13094 to 13119, 13145 and 13156, down 0.1 to 0.57);
  11898 beside 11897 (0.1); the Lhun island 104349 up to 0.10 with the trails 214, 216 and 218 beside the sea; the rooms round 6787, 110939, 12595,
  11873 and 7658.
- Only a bake proves: those levels, the look of the bed, the landing of the deck 11924 on 11897.

## Note 2026-12-23

2026-12-23 00:37, paused at the user's word. The fix is merged onto the bake package 0c5c8ab2d8 as merge/water-1347-on-bake2-1223 @ d880120877 (pushed). load_world() and side_ground.ground_of() now take the stated-dry rooms (landform_field.hill_and_dry()); the water layer is written for the seven rooms. A fresh review of the merge by reading says LAND, nothing blocking; it did not confirm that the ladder at deck 11924 over room 11897 aims at the bank (bake/ways/deck_ends.py:120 reads the raw terrain): look at it after the bake. The preflight with the rehearsal bake and nine smokes runs as job water-gate2 on the test machine; its result goes to the coordinator. A text test-merge with merge/house-b-on-bake2-1223 @ 19d19a7c0c is clean. Needs a bake; the after-bake checks are in REVIEW-15.

## Note 2026-12-23

2026-12-23, result of job water-gate2 on d880120877: NOT ready, left out of the bake2 package. Four Python modules red, all from this branch. (1) test_bake_folders: bake.shared.dry_ground is in no folder of bake/folders.json. (2) test_layout_ground_edges: its stand-in lacks water_terrain. (3) test_tiers_declared: the merge left client_scripts_smoke twice in tests/tiers.txt. (4) test_hand_field_answers: water_dry makes 60 open hand fields, the ceiling is 59; the field needs its answer in the code, the ceiling rises only by the user's word. Green: the rehearsal bake, the side rules on the last release's world, input guards, map-bound, 9 of 9 smokes (scripts_compile, dry_ground, place_floor, hand_parity, ground_field, place_cover, place_mist, sea_beyond, architecture). Next: repair the four, run tools/preflight.sh again, review the repair, then hand over for a bake.

## Independent review 2026-12-23 · 5e8859dd10 · review agent ace99a8a, fresh, did not build it

- reviewer: review agent ace99a8a, fresh, did not build it
- model: claude-opus-5-6
- day: 2026-12-23
- sha: 5e8859dd10
- verdict: land
- check: test_dry_ground.py, test_hand_receipts.py, dry_ground_smoke
- remaining: After the bake: no reach names 11897, the pair 11924-11897 in deck_ends, pictures of 119632, 11897 and 11924; the east end of the deck may still overhang (11897 fills half its cell)
- source: storage/wrap-up-1222/review-FIX.1347-5e8859dd10.md on the laptop; the agent was started and its verdict entered by the builder's session Wrapping up
- recorded_by: 2941fd78-ba72-4842-a59e-624eee509d69

## Note 2026-12-23

Combined with the bake group: merge/water-1347-on-bake153-1223 @ 240a21927b0a429b3d9275075372c6af8f33d23f, handed over 2026-12-23 for the next bake; review LAND at c1090059e0; gate red only on room_windows_smoke's three known walls. Follow-up: bake/land/knowledge.py read_here() compares a relief reading's terrain with the laid terrain, so a future water_dry room inside a relief area stops step 5h.

## Note 2026-12-23

2026-12-23 evening, replaces the note on 240a21927b (withdrawn, do not land). Now merge/water-1347-on-bake153-1223 @ 4350ccc8f3. Two faults found on the real map and cured: (1) 7658 A Washed-out Trail, stated by no line, was dried too and stopped step 5h; only the seven rooms with a water_dry line are dried now, 7658 keeps SHALLOW, and a relief reading is compared with the map's own terrain (map_terrain). The older lines here that count 7658 among the dried rooms no longer hold. (2) 104349, dried, fell out of the shuffled list of river rooms the fit of Arda draws its points from, so 2166 floors moved by over 0.3 and the way 14076-14143 became 4.81; mmapper_cells() now gives the fit the map's terrain. Proof on the real map against bf1b677627: steps 3 to 7y pass, 286 floors move, 57 over 0.3, all beside dried rooms (110939 +2.10, 6787 +1.63); 14076-14143 is 4.03; no reach names a dried room; 11924-11897 is in deck_ends. Fresh review at 4350ccc8f3: LAND (storage/wrap-up-1222/review-FIX.1347-4350ccc8f3.md on the laptop). Bake decided: first in the next bake, not in tonight's. Look after it at 7658 (sides west and north may show a hedge), 119632, 11897 with 11924, 110939, 6787, 104349, 11873, 12595.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
