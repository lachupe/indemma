---
id: "FEAT.691"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "House kit"
verification: {"visual": "The replacement occupies the existing socket once and aligns to the entrance. No stray platform, hidden route or terrain clash. Keep the existing icon when a fit is unproved."}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Measure transformed mesh bounds, entry, scale and terrain against the original socket including a steep valley rejection."
deep_check: "After approval compare approach, selection, entry and return at Bree. Assess Rivendell independently before any switch."
implementers: ["01a290a3-bbc2-75e1-8f13-df40e1108778", "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House Kit", "House kit"]
stage: "in-progress"
branch: "feat/city-miniatures-1224"
worktree: "mume3d-bree-line-1223"
assignment: {"session": "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "name": "House kit", "machine": "archalpha", "worktree": "mume3d-bree-line-1223", "branch": "feat/city-miniatures-1224", "started": "2026-12-24T10:34:54Z"}
---

# FEAT.691 — Fit city miniatures to existing entrances and local terrain
## Goal and scope

House Kit chat, 2026-12-20. “Make a proper plan, create the tickets and start working on the root causes in Bree.”
Fit city miniatures to existing entrances and local terrain. See [goal 9 and its verification order](../../../plan/house-kit-track.md#prototype-roadmap).
Depends on FIX.1293 and user review. Cases include MAPEDIT.1477.
Capture rooms: 117097

Fact and owner: edge.portal_faces in bake/edges/portals.py.

## Acceptance

- The replacement occupies the existing socket once and aligns to the entrance. No stray platform, hidden route or terrain clash. Keep the existing icon when a fit is unproved.
- Preserve other cities and the Fornost entrance. No rollout or release from this work.

## Validation

Fast check — Measure transformed mesh bounds, entry, scale and terrain against the original socket including a steep valley rejection.

Deep check — After approval compare approach, selection, entry and return at Bree. Assess Rivendell independently before any switch.

## Decisions and evidence

[ADR 0439](../../../adr/0439-house-kit-prototype-uses-one-building-plan-and-measured-supports-acros.md) applies.
The prototype at 204b121891 separates roofs and restores ground openings. It still shows coarse rear surfaces and uncovered special plots.
Each linked player report needs separate evidence. A passing fixture alone leaves visual acceptance pending.

## Handoff / resume

2026-12-20 CET. Local prototype only. Start with the focused check above. Keep open through independent review and user recheck.

## Study and coverage checkpoint, 2026-12-21

The user reaffirmed external views and fixing ordinary buildings everywhere as core goals. The available surface hands Bree to GemStand. The separate outer plan has 3329 pieces including gables over both earth homes and cannot replace the site yet. Prototype 36f28a68d1 includes every declared entrance in the detached site's approach list. Recheck both sides at 117097 and 117063, then 11214 and 11603. One drawn site, no extra portal, no false passage. Verify gate and hedge, ditch and crossings separately. Preserve Fornost at 3373.

## All cities, 24 December 2026

The user: "What about the cities miniatures outside? walls, buildings?" State read from data/overlays/gems_hand.json, layout_hand.json and the crowns: only Bree's miniature is drawn from its own houses (47 of 47 crowns carry a small form; Fornost 0 of 15). Its enclosure there is the general hedge; the stone and timber walls beside the two gates (FEAT.739) are not confirmed in it. Fornost and Tharbad are composed of general pieces, Grey Havens, Caras Galadhon and Ost-in-Edhil are one bought model each, the Beorning village and the orc camp a stock icon. Plan of House kit: each city gets its real houses and its real wall, gates and towers in small, Fornost first after the bake of 24 December, the others as the last step of their own work. Entrances stay where they are.

## Note 2026-12-24

Later, not in this branch: a house level of detail for the miniatures. The far step saves only 9 to 22 percent of triangles because houses are 80 to 90 percent of them. A far house form (walls and roof only, no timber, quoins or marks) past the draw reach is the next saving. Measure Bree and Fornost before and after.

## Note 2026-12-24

Fornost's small town does not land with the Bree branch (coordinator, from the pictures: the new front was a pale toy wall with posts, worse than today's gatehouse at 3373; the user ordered Fornost's exterior at 3373 preserved). The work is kept on feat/fornost-miniature-1224. A second try needs: (1) the old gatehouse as the town's front at today's size, i.e. gem.fornost-town's curtain gate p1_gate_arch (7.38 by 6.5 native, wall height 4.5 m) and both round towers p1_tower_intact at tower_height 6.5 m on the cell's south side, joined to the small wall with no gap, slit or double wall; (2) stone and roofs in the kit's real materials (numenorean-ashlar), not the flat pale grey of the small wall; (3) the Old Castle row gem.fornost-old-castle untouched; (4) the covered-face question at 3373 north falls away: ADR 0504's described-openly function answers no there because the word 'archway' is in neither OPEN_KINDS nor NAMED_OPENINGS, and nothing is changed; (5) a made-up row stood through GemStand for pictures, since the baked world has no settlement row for Fornost until a bake.

## The user on the bought city models, 2026-12-25

On the icons of Grey Havens, Lórien and Ost-in-Edhil, each one bought model: "Grey Havens, Lórien, Ost-in-Edhil / Their ready models looked too smeared". They are to be replaced by small forms of our own houses and walls, cut to their sockets. The same day: "Last one I saw had parts of it hanging, have you applied the gem cutting part of the special objects topic? Bree and esp. rivendell need some really special approach." Work: city-icons-1225/ in the House kit folder.

## User decision 2026-12-26: rebuild the thin miniatures

The user, 2026-12-26: "I think some miniatures are too low poly and need a reshape", then chose "All but Bree: Hold those five branches, rebuild six models worst first; Bree lands as is". Four of the five had already landed at 09:20 that day (Havens, Lorien, Vale, Rivendell, in v0.4.2), so they are replaced on top of main and only feat/dunlending-small-1225 @ 48e2aacc13 is held. Order: Vale (Ingrove), Havens Forlond and Harlond, Rivendell, Lorien, Dunlending. LOD0 triangles without ground before: Vale 278, Forlond 390, Harlond 668, Rivendell 1026 (all), Lorien 1490, Dunlending 1290; Bree about 16200. Way: the real houses' small forms (tools/house_lab/small_form.py), as Bree does.

## Correction 2026-12-26, evening

integration/seven-towns-1226 @ af05ac3485 supersedes feat/bree-small-from-town-1225 (Bree there 18553 triangles at LOD0) and already improves the others, still thin: Vale 2732, Forlond 2848, Harlond 2894, Rivendell 2634, Lorien 3904. The rebuilds start from that tip. Dunlending is on its own held branch.

## Rebuilt miniatures, 2026-12-26 late evening

All six built and pushed, not seen by the user, not reviewed, not gated, not landed. LOD0/LOD1/LOD2 triangles: Vale 19237/4838/298 (feat/vale-dense-1226 @ 8ea296b7c9), Forlond 13471/3641/282 and Harlond 16362/4236/292 (feat/havens-dense-1226 @ aca3087150), Rivendell 13380/2852/300 (feat/rivendell-dense-1226 @ beee88a82b), Lorien 18146/4364/294 (feat/lorien-dense-1226 @ cdf7ba06f9), Dunlending 7969/1832/296 (feat/dunlending-dense-1226 @ 13cde8eb40, replaces the held branch). All pass their own tests and the two measures of test_plant_levels. Open for the user: a look at pictures; Lorien's great mallorn trial (6.568 high against 5.126, files on arch in storage/miniatures-1226/great-mallorn); Dunlending's four and Rivendell's four differences from the real place (storage/miniatures-1226/*.md).

## User's choice from the pictures, 2026-12-26

The user saw old and new side by side (storage/miniatures-1226/pictures/) and chose: "Your picks: Prepare Vale, Havens, Rivendell; redo Lórien's crowns; keep today's Dunlending". So: Vale (hedge thorns softened first), Forlond, Harlond and Rivendell go to review, gate and hand-over after integration/seven-towns-1226. Lorien: crowns redone and shown again, with and without the great mallorn (recommended to the user, not separately decided). Dunlending keeps the nine-piece village of the game: feat/dunlending-small-1225 and feat/dunlending-dense-1226 are not landed. Rivendell's terrace posts and tree feet are to be checked against the game's terrain before landing.

## Vale, Havens, Rivendell reviewed, 2026-12-26

feat/towns-dense-1226 @ 6fbf9e22a2 combines the three. Independent review (storage/miniatures-1226/review/findings.md): land after fixes; its one blocking finding, Rivendell's bridge end open from below, is fixed with a test that failed before. Stale counts in gems_hand.json corrected. Left open, not blocking: unused add_elven_hall/add_spire/STEEP in havens_small.py, unused level 0 branch of living_wall in small_greenery.py (remove after Lorien lands, then regenerate), Havens door and rebuild tests are weak. Still to do: rebase on House Kit's SHA, .import files, provenance record, landing gate, PLEASE LAND. Lorien: new crowns on feat/lorien-dense-1226 @ c79e13fe34, the user is choosing with or without the great mallorn.

## All four combined, 2026-12-27

feat/towns-dense-1226 @ 01feb326df: Vale, Havens, Rivendell, Lorien (great mallorn, the user's choice). Reviewed; Python tests green on arch; far_levels_smoke green (1,104 checks), with Lorien's new row flag levels_by_side that keeps its old level distances. Waits for House kit's final SHA after nb2-1226, then: rebase, tests again, .import files, provenance record, one quick_gate --landing, handover_check, PLEASE LAND. After landing: look at all four and Bree in the game, Rivendell's seat, Bree's loading time (MAPEDIT.1541).

## Rivendell seen in the game, 2026-12-27

Four off-screen captures of feat/towns-dense-1226 @ 01feb326df from 7492 (storage/miniatures-1226/afar/game): the new model is drawn, sits on its shelf, nothing floats in these views. In the game the roofs are olive green and darker than in the Blender pictures the user judged; the Blender script read the vertex colours as linear, so its pictures of all six models were too pale. Shown to the user, asked whether the green roofs stay.

## Green round Rivendell, 2026-12-27

The user: "About rivendell - it could be way greener around, right?" Words of 574 outdoor rooms round it: 344 name green growth; the river banks "a green meadow" (6967), the moors "thick vegetation" (6943, 6972), firs (7489); the high tops heather, some sparse (120218). regions.json gives the Ettenmoors (327 of the 574) region angmar: bleak_highland, vegetation 0.35; only 4 rooms are area Rivendell (elven_vale, 1.5). In 256 rooms near it cover.json draws 39 as gravel. The region as the cause of the bare look is likely, not tested. Proposed, not decided.

## The user's choice for Havens and valley, 2026-12-27

The user: "Do both / Bigger Havens joined to gate and sea, and a greener valley; the others land first". feat/towns-dense-1226 @ f2047fa9e4: Vale, Rivendell, Lorien; the Havens merge is reverted, Python tests green on arch, waits for House kit's final SHA. In work: feat/havens-bigger-1227 (from 01feb326df) and feat/rivendell-green-1227 (from main). Both need a review, a bake and a look by the user.

## More words of the user on the valley, relayed 2026-12-27

Board message ed794c58f321 from 01a2b484 (House kit) quotes the user: "Also not satisfied with south valley, lack of terrain north, lack of actually some better terrain around in general. This is a very green place, isn't it?" It asks the outside to match the inside: wooded south descent, green river bowl, north pine slope, bare rock at the falls. House kit holds the full-size instance; the outside is feat/rivendell-green-1227.

## Green valley, part 1 made, 2026-12-27

feat/rivendell-green-1227 @ 4ce27e7b60: 31 rows in growth_hand.json, 117 cells turn to grass and thicker bushes; 234 Python tests green on arch; no bake, no picture yet. Cause: the ground vote in cover_stage.py gives grass half the weight of heather and gravel; NOT the Angmar region, as I first told the user. Part 2, land shape: eight height rows proposed (HS.847, 848, 854, 878, 889, 902, 983, 987), asked of the user. HS.65 (7487) is left out: raising it goes against the user's words of 2026-12-25, "the drop from high moors to the valley shouldn't be as dramatic as now".

## Gate run on the three towns, 2026-12-27

Landing gate on 7fe1d3abf7 (arch job miniatures-gate-1227): red. Our four findings (3 ruff, one copied LEVEL_HEIGHT) are fixed at 4b086eb9c3cb3e2261d9d3cee1842457915f3c75, models regenerated with identical geometry. Left red, not our files: small_town_smoke, props_smoke, warm_kinds_smoke, test_house_drawers_ratchet; told House kit (c5fe8cb2ebec). Waits for House kit's base after nb2. The user is asleep (coordinator, d0466dee3896): the eight Rivendell heights reverse a decision of the user and stay unasked-for until the user answers.

## Merged with House kit's finished Rivendell base, 2026-12-27

feat/towns-dense-1226 @ 87256ed7a0 = integration/rivendell-finish-1227 @ f088a0c377 plus Vale, Rivendell, Lorien; no conflicts. Town, gem, data and provenance tests green on arch. Red and known to House kit: test_house_drawers_ratchet (5432, 5438, 5440, 110116). Landing gate: arch job towns-gate-1227. Next: read it, handover_check, hand over to Bake maintenance after House kit's base (address asked in a6d27abacf8d). Needs a bake. Havens and the green valley are not in it.

## Gate held for House kit's green base, 2026-12-27

feat/towns-dense-1226 @ 2236e99f95 has integration/rivendell-finish-1227 @ 8dae99b9b6. Town, gem, data and provenance tests green on arch. Arch job towns-gate-1227 was stopped in the queue, never ran: House kit's base is still red (its message 891e157521d0) and will change. The red GLB modules there are float noise around zero on the rental. Next: House kit sends the green SHA, merge, one quick_gate --landing on arch, handover_check, then PLEASE LAND to Bake maintenance (29a42101-26b3-5da6-908d-7615aaec9d97), dependent on House kit's branch, needs a bake.

## Landing gate read, 2026-12-27 07:10

Full gate on 2c8bd1a120 (arch job towns-gate2-1227): FAILED, 30 of 33 smokes, 129 of 130 Python modules. Red: face_rows_smoke, small_town_smoke, walk_ground_smoke, test_house_drawers_ratchet, all bake_reds; the smokes name the same rooms as House kit's own gates on d86b7fe51a and dde5fdf965. Then dde5fdf965 merged without conflicts: feat/towns-dense-1226 @ 9369108853b7b3272adf0cf55e3c40f18727bfe8, pushed, NOT gated itself. handover_check there refuses only for the missing gate record; main 27155dae67 has no stored result either. Asked Bake maintenance (f35cb3e7ac0e): take it on this evidence, or gate again first? Nothing started until the answer. Needs a bake and House kit's base.

## Handed over, 2026-12-27 07:27

PLEASE LAND feat/towns-dense-1226 @ c6bd138cbc51cb5d821fa6a0bddc299d3fe78edc to Bake maintenance (Vale, Rivendell, Lorien; needs a bake). Contains integration/rivendell-finish-1227 @ 94bd9b43e4 with main c7a5ea6b09. No gate of its own: Bake maintenance takes it with the package gate (fa18a203eef2). Town, gem, fact and provenance tests green on arch; no smoke run on this merge. After the bake: the four bake reds must be green; look at the three towns in the game.

## Havens, green valley and heights for the next normal bake, 2026-12-27 09:40

The user, 09:10: "Just pass to normal bake and check results after its done" (asked about the eight heights and a trial bake with the Havens). Taken as yes to all three without a trial bake; said so to the user. feat/havens-valley-1227 @ ad3d0bdd3dc672bba618d025644ca1e4c2491c70 = c6bd138cbc + bigger Havens (077471d01f) + green valley (4ce27e7b60) + heights. Fresh review (storage/miniatures-1226/havens-valley-review.md): greenery and cover code land; heights softened: HS.902 21.7, HS.983 22, HS.848 23, HS.889 27.5; kept HS.878 15.5, HS.854 18.5, HS.987 27.5, HS.847 25. Bake maintenance (c39440cc1609): bake 2 runs with towns-dense, this goes in the next one. Next: tests on arch (jobs valley-tests-1227, valley-smokes-1227); after bake 2 lands, merge main, one landing gate, PLEASE LAND to Bake maintenance.
After bake 2 check in the game: Vale, Rivendell, Lorien, Bree (loading time, 117097). After bake 3: both Havens (cave mouth 104383 against Harlond's quay, path to Forlond's gate, dry strip under Harlond's lighthouse), verify_pits at 7142, ladders 6961-6964 and 7032-7045, entrance at 101155, and name the steeper walks to the user (their words of 2026-12-25 on HS.65).

After bake nb3 (main e741f3eda2, 2026-12-27 18:33) Vale, Rivendell, Lorien and Bree were pictured off screen on arch at hour 13 (rooms 104493, 7492, 21821, 117097; pictures in storage/miniatures-1226/landed, sent to the user). All four stand complete. Seen: Rivendell sits well on its cliff but the land round it is still bare (feat/havens-valley-1227 greens it); from 7492 at eye level rocks hide the hall; two houses of Bree stand north of its base plate and its north side has no hedge; the Vale's square base shows as a plain rim. Time from the jump until everything was built and settled, on arch, one run: Rivendell 8.1 s, Lorien 11.8 s, Bree 14.4 s. That is the whole neighbourhood (Bree 286 rooms), not the miniature alone; when Bree's miniature itself appears was not measured. feat/havens-valley-1227 @ 62c517f87b is merged with that main; its landing gate runs as valley-gate-1227.

2026-12-27 19:00: feat/havens-valley-1227 @ 62c517f87b handed over to the coordinator for the next bake. Landing gate passed on arch (5 smokes, 42 Python modules, no reds), handover_check ok. The solved land has not been tried in a bake.

## Towns blend into the land 2026-12-27

The user: "Bree miniature does not blend with terrain outside color wise, does it?" and chose "All with a base / Bree, Vale, Lórien; I check the Havens, Fornost and Tharbad for it too". The Havens and Tharbad have no base; Fornost's ground follows its own walls and stays.

Change (branch feat/towns-blend-1227): the ground of each town is its own surface "TownGround", painted like the baked land and drawn without the room's building tint (RoomTone.kit_surface); it ends in an uneven line at the town's edge. Bree keeps its model-built hillside. Lórien's bank and moat carry the old darkening in their own colours.

Evidence: before and after at landed/towns.views (storage/miniatures-1226/blend, blend2). One fresh review (Opus): no broken drawing path; its test gaps were closed with tests/test_small_ground.py and tests/town_ground_smoke.gd.

Known: without its base the Vale model is 9.3 wide, so LOD1 starts at a closer distance; claude/mapedit-homestead-ingrove-1227 (14.67 wide) should cure it and should land together. Rain and snow were not looked at.

## Roads, gates and bridges, 2026-12-27/28

The user, after the blend pictures ("Change something"): "Bree: roads do not lead into the city; eat gate is missing, bridge is missing; north side is nor covered by the green bush wall", "ingrove: gate is missing; houses and trees now lost detail and look too plain; no road leads into ingrove?", "Lorien: there is an island with the moat around and ON this island we place another island with another moat; no bridge to the actual lorien city?" Then: "Your last Bree drafts lack cover from the south now. Cover it with green wall from all sides, really".

This replaces, for the hedge only, the gem row's "The north is open to Bree-hill" (the user, 2026-12-25): the houses still climb the hill and the green wall now closes behind them. `gems_hand.json` is unchanged, so its reason text still says the north is open; correct it with the next change that bakes anyway.

All of it is in the three models, no bake needed: Bree has cart roads through both gates, the stone East Gate with its tower north of it (120214, 120219), the humpback bridge over the dike (117068) and a green wall on every side open only at the gates; Ingrove has an open brush gate in the west (104493 "good-natured inhabitants leave the gates open") and a cart lane to the Old Forest Road; Lórien lost its own moat, is 1.36 times larger so that it fills the island in the land's own fosse, and has a white bridge without pillars (21954) to the road.

## Note 2026-12-28

User 2026-12-28: “Surprises me that the valley is not green enough. High Moor suggests it is not an arid desert as well.” Earlier screenshot e741f3eda2 predates greenery. On 6bd69ee953 in the 7 by 7 box centred at 7492, 24/40 rooms have grass or tall grass first, previously 7/40. 7492 now tall grass 0.661, heath 0.339 and whole undergrowth. Check actual look in looks-1228/havens. 7497 thick heather now votes 60.2% gravel from neighbours, 39.8% heath, patchy undergrowth. Preserve rocky cliff 7495, boulders 7496 and exposed streambeds. Distinguish dense low heath on the open moors from the greener sheltered valley.

## Note 2026-12-28

Visual check after the green pass, 7492 nb4 terrain, storage/miniatures-1226/looks-1228/havens/rivendell-{near,wide}.png. Still too pale: scattered bushes over broad beige foreground patches, weak distinction between damp valley and drier ridge. Keep this open. Prioritise continuous heath and bramble cover on the approach and stronger meadow greens along water, keep cliffs exposed.

## Note 2026-12-28

User 2026-12-28 asked for much greener High Moors and valley today. feat/green-moors-1228 @ 8f4101bc92, reviewed, gate PASSED 180 s on 57462a6cf2. 27 lush High Moors, Bruinen and approach patches, thicker brambles and regional cover. Shared tint within colour model limits. Bake request 3f97ac00eea3. Compare 7492 near and wide after bake with storage/miniatures-1226/looks-1228/havens.

## Miniatures handover 2026-12-28

State at 14:00, session House kit miniatures (local_5791a506). Nothing below is on main yet. **Handed over** - Bree, Ingrove, Lorien (roads, gates, bridges, green wall): feat/towns-blend-1227 @ 29bc7f5e08, in bake/nb5-1228. - Fornost and Tharbad (ground, streets, Fornost's cobbled road to its gate): feat/old-towns-1228 @ e4338b946d, in bake/nb5-1228. Gate 6 of 6 Godot tests passed. - White mallorns in Lorien turned gold: fix/white-mallorns-1228 @ 4734a653e7, no bake, PLEASE LAND with the coordinator (b6a35731466a), not landed. For release 0.5.1. **Not handed over: Forlond's track to its gate** - feat/forlond-track-1228 @ 8b4a873b8a, worktree mume3d-old-towns-1228, clean and pushed. Contains the two bake branches above and feat/havens-streets-1228. - User, 12-28: "Join roads, then land / I join the roads of Fornost and Forlond to their gates, then land all"; then on the picture: "Last screenshot - colour of the track does not fit". - Cause: the game tints a miniature as a house unless its material is named TownGround (room_tone.gd). The track is now such a surface (havens_small.write_town), and starts on the real ruts at their width. 15 of 15 Havens tests pass; the colour is NOT yet seen in the game. - Picture job on arch: forlond-shots2-1228 (views forlond-gate, forlond-top), waiting for the rented machine. Result: newest storage/rented/results/feat-forlond-track-1228-*/pics. Earlier, dark one: laptop storage/miniatures-1226/looks-1228/roads2/forlond-gate.png. - Needs a bake: imported_pieces.json changes size, which step 8t records. Not for nb5 or 0.5.1. **Next, in order** 1. Look at the Forlond picture: the strip must match the meadow (about 139,143,96 in the picture; the dark one was 96,101,57). Show it to the user. 2. After nb5 lands: merge main, tools/store.sh pull FIRST, then rebuild havens_small on data/world (until then it was built with edges.json.gz of arch storage/readings/havens1579), run test_havens_small_landmarks, provenance --record, landing gate with far_levels_smoke, town_ground_smoke, havens_gates_smoke, handover_check, PLEASE LAND for the next bake. 3. After nb5 lands: --check bree_small, vale_small, lorien_small, fornost_small, tharbad_small on the new world. Bree's and Fornost's fail by design when the land under the road moved: rebuild those. 4. Look in the game at Bree, Ingrove and Fornost. For MAPEDIT.1572 take 9545:pose:7565:83.68:695.16:0:45.8, fov 40, measure the gap to 9545's south edge and tell the Homestead session (local_69aa8aa0). **Open** - Bree loads slowly: the user said "Yes, after release". Measure, then bring cause and proposal before changing anything. - Harlond: a boulder at 104383 and a dry sand strip. Rivendell spots not looked at: 7142, 6961-6964, 7032-7045, 101155. - The olive roofs of Rivendell: asked, never answered; they stay. - The Dunlending village keeps today's model (user). - havens_small.py is missing from the fingerprints of Fornost and Tharbad, which use its MeshBuilder. - Remote branches of this session to delete after nb5 lands: probe/towns-mallorn-1228, merge/old-towns-nb5-1228. **Pitfall**: a worktree's data/world can be from an older bake. Fornost, Tharbad and Forlond were first built on one, and Forlond's track lay under the grass. Run tools/store.sh pull before building a miniature.

## Miniatures handover 2026-12-28

Forlond picture taken at 8b4a873b8a (arch storage/rented/results/feat-forlond-track-1228-1228-132633-3928783/pics): the track has the colour of the meadow and lines up with the real ruts. A faint pale break of about half a unit remains where the two meet. Sent to the user, no answer yet. Step 1 is done but for that answer; go on with step 2 after nb5 lands.

## Note 2026-12-28

Dry strip by Harlond's lighthouse and quay end: one dry half-cell of natural coast at x 60..60.5, y -76..-76.5, no room there. Proposed for the next bake, not trial-baked: add {"cell": [60, -76]} to coast.carve in data/world/bake.json; check first whether the gem footprint protects the cell. Boulder at 104383 is the watery cave's approved mouth (MAPEDIT.125): look after the bake.
