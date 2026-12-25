---
id: "FEAT.716"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"visual": "The named rooms, before and after from the play camera, judged by the user"}
topic_plan: "docs/plan/visuals-track.md"
fast_check: "room_materials_smoke"
deep_check: "Laptop pictures of the named rooms on Forward+ and Mobile"
implementers: ["3b786bc1-5468-50ca-bf93-782cf7ba770d", "Graphics"]
landed: "76090ff62bf5 2026-12-24"
landed_work: "32b54d64554b"
review: {"reviewer": "fresh indemma-reviewer subagent, wrote no code", "day": "2026-12-23", "sha": "d153c871e113", "verdict": "land", "check": ["room_materials_smoke", "hidden_house_side_smoke"], "remaining": "The last small round after the review (one rule for fans between open rooms) was tested, not reviewed again; not measured on the laptop", "source": "storage/topics/bree-finish/1223/ground-look-review.md", "topic": {}, "recorded_by": "8a4720e5-4b8c-5511-b19f-daf42d23a017", "landed": "76090ff62bf5 2026-12-24"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FEAT.716 — Bree's ground looks walked on from the play camera: dirt at walls and doors, worn grass, broken edges between grounds
## Goal and scope

The user, 2026-12-21: "Then finish Bree." Step 6 of the [Bree plan](../../../plan/bree-finish.md), part of [FEAT.624](FEAT.624.md). The look, in the user's words: "Not photorealistic, muted, not really fantasy. But close to reality."

Why an earlier try failed: the user on the weathered wall feet of [FEAT.703](FEAT.703.md), 2026-12-21: "I literaly either dont see a thing or dont like what was done. What was the point? Where are the visual improvement? Where is variety? Detail? Fine small differences?" A change nobody sees at playing distance is a failure here.

Outcome, one complete change of the ground's drawing, without a bake:

1. Uneven dirt and grit along walls, fences and curbs, and a worn fan at every public door, visible from the play camera. Now `frontage_wear` and `wall_grime_sides` in `terrain_body.gdshaderinc` reach about 0.95 m and are gone past a pixel of 0.28.
2. Grass and yards with patches of dry, worn and darker grass, bare spots and a rough verge beside paving. Now they are one flat colour from the play camera.
3. Two grounds meet in a broken zone of about 1 to 2 m, where stones thin out into earth and grass creeps in. Now the zone in `land_blend` is 0.3 m.

Out of scope: house walls and their materials, raised pavements and curbs (House Kit). The neighbour's true floor kind and joined wheel tracks need a bake and become a ticket of their own once this is judged.

Fact and owner: the look of a room's ground, `src/runtime/world/shaders/terrain_body.gdshaderinc`. No new facts.

## Acceptance

- At 117089, 117088, 117078 and 117711, play camera, each of the three changes is seen at once beside the picture from before, without being told where to look.
- No straight colour edge between two rooms with open sides in those places.
- A secret door gives no outward sign. A closed side without a wall gets no dirt stripe.
- Paths, exits, water, snow, rain, caves and interiors look as before. One country room (117097) is also shown, because grass changes everywhere.
- No new shader variant. GPU time before and after is recorded on a street and on open grass, and the laptop's floors do not get slower (Shaders track, FIX.575).

## Validation

Capture rooms: 117089 117088 117078 117711 117097

Same pose, hour and weather, before and after, Forward+ and Mobile. `room_materials_smoke`, the shader input and compile checks.

## Decisions and evidence

- What draws the ground now, with lines: `<storage>/topics/bree-finish/STREET-STUDY.md`, section 3.
- One change instead of three tickets: the same shader, the same pictures.

## Handoff / resume

Updated: 2026-12-22, Europe/Berlin
Commit: feat/bree-ground-716 @ 03c3a2e0aecfa254e6e4749cdccd8cf68acca820, pushed, not handed over for landing
Implemented: all three parts, only under an open sky. Dirt along real wall and house runs from the kerb's foot, a worn fan at public doors. Dry, damp and bare patches in grass, earth and sand. A broken join of 1.8 units between grounds.
Rework after the review (`<storage>/topics/bree-finish/ground-review.md`), findings 1 to 5: (1) a wall run that does not carry on ends 1.5 units inside the room, ragged; (2) a way secret on either face gives no gap and no fan (`DiscoveryPolicy.secret_either`); (3) wear fades out over 4 units toward the open land along the wandering edge, not between rooms; (4) the smoke counts walls, bare sides, fans, both kinds of secret, carried and stopped ends, all above 0, and fails without fix 1 and without fix 2 (shown by local reverts); (5) only a near marsh keeps a join crisp. Low items taken: grit at joins, a footprint's wear only where it blends with the land, fan fading at the room's lateral sides.
Checks: room_materials_smoke with the map (991 checks), shader_compile_smoke (headless, language only), shader input, colour space, table, fact owner and file size tests pass. ground_field_smoke passed on the first version, not rerun.
Cost: `RoomAttach.frontage` runs on the main thread, one unsplit call inside the budgeted `room.attach` step of a room's build. 389 rooms: median 0.14 to 0.35 ms, p99 1.0 to 2.7 ms, worst 2.8 to 7.2 ms (before to after, measured with other jobs running; an earlier run before the last saving gave worst 3.0 to 3.5 ms).
House fronts moved up to the lanes (MAPEDIT.1490, feat/house-cities-1221): a front inside the cell is a smaller street rect and a larger house rect, not another field. Dirt reads its walls from the baked edges, starts at the side of the room's rect, and its kerb depth scales with the rect and narrows with the lane. Their rect spec is not applied on that branch, so this is not tried on their data. Must follow there: the house walls must be drawn on the room's own size; that branch says they still stand 8 m from the cell's centre, and until then the dirt lies at the rect's side, away from the wall. Then rerun room_materials_smoke and look at 117088 and 117089.
For the House Kit: `StreetDressing` still opens its pavement at some ways secret only from the far side; its file, not changed here.
Next action: judge the pictures, order ready and not sent in `<storage>/topics/bree-finish/ground-order.txt`
Blockers / unverified: no picture taken, no GPU time measured, Mobile and Forward+ compile not run. Left: a third wall run on one side is dropped; pavement foot may differ between two neighbouring rooms; bridges, rooms aloft and the barrow mound stay unweathered; rects beyond the baked 7.2 m reach; rooms closed to blending end on the cell line, and gravel and cobbles across a side are drawn as sand and flags (both need a bake). 117089 has no door in the map data. The black specks on yards were not investigated.

## Order of landing 2026-12-22

PERF.179, then PERF.191 (hand-over for the 22:00 bake, 76d710a063), then this branch merges main. Conflicts expected in soak, ice and shoulder: keep PERF.191's soak. built_floor and bed_floor keep the same ground in rooms of water. Before landing also: cheaper wall search per room (median 0.35 ms against 0.14, worst 7 ms on a loaded machine).

## Handover 2026-12-22

03c3a2e0ae reviewed and reworked, no picture taken (the user: "skip more screenshots for now"). Waits for PERF.179 and PERF.191, then merge main and a cheaper wall search. The look by the user is still owed before landing.

## Merge, wall search and review 2026-12-23

feat/bree-ground-716 @ bde0b4452b: PERF.179 and PERF.191 merged, the wall search reads each side once. Fresh review at high effort: run the tests, no fault found in the ground, the search or the secrets (<storage>/topics/bree-finish/1223/ground-merge-review.md). Nothing has run in Godot yet and the gain in time is not measured. Decided by the Graphics session: a way secret on either face never gets a worn entry, also with Discovery off, by this ticket's line 'A secret door gives no outward sign'. tests/hidden_house_side_smoke.gd in package bake2 expects an entry when only the inner face is secret and Discovery is off; it changes with the merge. Next: the test batch after bake2, merge main with the prepared resolution, one picture for the user before landing.

## Ready for the user's look 2026-12-23

feat/bree-ground-716 @ c2543c16f0, main be9342e04f merged. room_materials_smoke, hidden_house_side_smoke, ground_field_smoke, architecture_smoke, scripts_compile_smoke and shader_compile_smoke on three renderers passed (the last four on fab165dcb1). Wall search per room: median 0.18 ms, worst 0.6 to 0.9 ms (0.25 and 0.8 to 0.9 before the cheaper search, 0.09 and 0.2 before the ticket). Reviews: <storage>/topics/bree-finish/1223/ground-merge-review.md, ground-last-review.md. Pictures ordered (shots/ground-atlas-order.txt). Owed before landing: the user's look, GPU time, merge of the newer main, landing gate.

## The user's decision 2026-12-23

The user, 2026-12-23 about 21:17, in the Graphics session, after the before and after pictures: "2 sure, land"

## Independent review 2026-12-23 · d153c871e113 · fresh indemma-reviewer subagent, wrote no code

- reviewer: fresh indemma-reviewer subagent, wrote no code
- day: 2026-12-23
- sha: d153c871e113
- verdict: land
- check: room_materials_smoke, hidden_house_side_smoke
- remaining: The last small round after the review (one rule for fans between open rooms) was tested, not reviewed again; not measured on the laptop
- source: storage/topics/bree-finish/1223/ground-look-review.md
- recorded_by: 8a4720e5-4b8c-5511-b19f-daf42d23a017

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
