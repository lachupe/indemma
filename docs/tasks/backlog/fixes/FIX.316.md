---
id: "FIX.316"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
legacy_id: "FIX.316"
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.316 — Bug sweep 2026-10-28: the bugs a static review found in the bake, the rendering and the MMapper branch

## Triage 2026-10-29

Priority P2 -> P1 2026-10-29: MS-1 is a security hole on the loopback frontend port. (planner, indemma-knowledge proposals/plan-2026-10-29/TRIAGE.md section 4; not contradicted by critic-tickets).

## Goal and scope

Request (the user, 2026-10-28): "Analyse bake and rendering code of mume for bugs. Try to work discretely - analyse,
found a bug, write it down", then "add a ticket for the bugs found in the session".

A static review read the code without running it (no Godot, no bakes, no tests): 9 reviewers over 9 slices of the bake
and the client's rendering at main e23a405a6. It found 28 bugs: 9 medium, 19 low, none high. The [archived client report](#decisions-and-evidence)
lists the failing inputs, fixes and coverage per slice. The line numbers are e23a405a6's. "confirmed" means the reviewer traced a concrete input through the code to the wrong
result; "likely" and "possible" need a reproduction before a fix. WB-2 and PS-2 were checked again by hand and hold.

A second sweep read the code the mapper branch `db/frontend-protocol-impl` (36265ebe) adds over upstream: 39 bugs,
1 high, 19 medium, 19 low, in the section of their own below.

### Medium: fix first

| ID | Where | Bug | Sure |
|---|---|---|---|
| WB-2 | `tools/water_bake.py:1495` | The marsh code rebinds `other_rects` inside the window loop: from the second window on, open sides' and sea sides' water ignores the neighbouring rooms' rects, and a sea apron can let a land room down to the sea. One name per list fixes it. | confirmed |
| BC-1 | `bake/story.py:288-326` | A hand `storey 0` statement (mstorey 0) is undone by the group rule that runs after it: the room stays on its layout storey and heights.json lists the statement as not held. | confirmed |
| SS-4 | `tools/surface_bake.py:307-310` | Tile ramps reach 40 points into a core, but a neighbour tile is solved only within 24 points of an object: plates and corridors there are blended with up to ~13% of the old grid. | confirmed |
| SS-2 | `bake/surface_tile.py:26-51` | The quick tile cache (`--surface-cache`) digest leaves out the code, recipe constants and plate/bridge fields: stale tiles are reused after a change (quick bakes only). | confirmed |
| TR-3 | `src/runtime/world/shaders/world_terrain.gdshader:640-648` | Ring 0's textureGather corner read assumes 8 near texels a cell; without height_fine.bin (the coarse fallback) the near land is drawn in 8-unit steps beside a smooth CPU height. | confirmed (path) |
| PS-4 | `tools/planes_faces.py:1012-1034` | Outside a tile's window a hand course's level is read from its carved bed and carried downstream: the water steps down ~1-1.5 units at every tile seam, and the "same bytes for any BAKE_JOBS" promise breaks. | likely |
| SW-2 | `src/runtime/world/map_window.gd:2104-2110` | `rebuild_rooms()` retires a wanted room still at rest and never queues it again: the room stays undrawn until the next step (e.g. after a door's rebuild). | likely |
| TR-2 | `src/runtime/world/world_terrain.gd:739-747` | Graphics > Land mesh "2"/"1" changes ring 0's step on the GPU only; GroundHeight keeps RING0_STEP 0.5, so the walker floats or sinks next to faces at those choices. | likely |
| WB-3 | `tools/water_bake.py:556-559` | The bank rule lets one reach down on its own: an upstream reach can end under the reach downstream of it (water stepping up against the flow). | possible |

### Low

| ID | Where | Bug | Sure |
|---|---|---|---|
| BC-2 | `bake/story.py:283-288` | a hand `above` with storey true reads the lower room's storey before the later rules set it, and is reported held anyway | confirmed |
| BC-3 | `tools/world_bake.py:296-308` | BAKE_STOP_AFTER=story crashes a bake with --story-passes > 1, and is ignored with --no-story | confirmed |
| NB-1 | `src/runtime/rooms/band_bodies.gd:103-106` | No version handshake between libband_body.so and the GDScript twins; version() is only printed | confirmed |
| NB-2 | `src/runtime/core/fast_rooms.gd:31-37` | FastRooms.explicit() reads any value but "1"/"on"/"true" (case-sensitive) as an explicit OFF | confirmed |
| PS-2 | `tools/planes_faces_stage.py:44-52` | tiles_of() drops the block's east column X1 and south row Y0 when the span is a multiple of the tile size | confirmed |
| PS-5 | `tools/planes_faces.py:1782-1784` | a tile's blend weight never falls to 0: dist_points(ins, BLEND) caps at BLEND, so every margin point beyond the ring takes 1/9 of the tile's new land | confirmed |
| SS-1 | `bake/surface_math.py:248-261` | nearest_value pairs a distance with a different source (numpy view aliasing between the four moves) | confirmed |
| SS-3 | `bake/surface_corridors.py:38-53` | walked_pairs: a compass pair becomes a climb "updown" corridor when the up/down exit is seen first | confirmed |
| WB-1 | `bake/surface_rivers.py:162` | drain_flows reports a residual from a view already overwritten (residual = rise before the fix) | confirmed |
| BC-4 | `bake/fine_stage.py:217-227` | the fine stamp's resume key leaves out data/overlays/regions.json, which the mountains' field in the stamped state reads | likely |
| CT-1 | `src/runtime/world/land_bake.gd:184-188` | LandBake.changed() misses the chunk in flight, which is then kept stale | likely |
| PS-1 | `tools/planes_faces_stage.py:588` | join_tiles() never names a hand course's step at a tile seam, so the whole-map sheet_beds() digs its bed | likely |
| PS-3 | `tools/planes_faces_stage.py:407-414` | commit() puts a tile's planes into SOLVED and its rooms into rooms_seen before write_world(); a failed write leaves them, and a failed stash after the write marks a written tile "failed" | likely |
| PS-6 | `tools/planes_faces_stage.py:730-733` | contract() puts a plate's middle `c` back to the bake's but keeps the tile's radii `r`, made for the new core round the new middle | likely |
| RV-1 | `src/runtime/world/local_space_root.gd:156-160` | Stairwell model of a space entered up/down misses the Ground frame of a mild-miniature room | likely |
| RV-2 | `src/runtime/rooms/map_room_view.gd:557-569` | A miniature room's cave-mouth daylight is not put at the room's scale the way its lamp is | likely |
| SW-1 | `src/runtime/world/map_window.gd:1137` | switch_frame()'s cache.hold() on the frame about to be shown is wiped by put_away()'s own pin_way_out() before cache.put() trims | likely |
| SW-3 | `src/runtime/world/map_window.gd:303-308` | `overhead` is refreshed only over the views standing before the step; rooms woken from rest or shown from the cache keep a stale one and hang their ceiling over the shaft | likely |
| TR-1 | `src/runtime/world/shaders/world_terrain.gdshader:1190-1195` | Ring 0's edge vertices are snapped onto cut lines, opening notches against ring 1's discarded inner square | likely |

### the mapper branch (`db/frontend-protocol-impl` @ 36265ebe)

The code the branch adds over upstream, the MUME mapper (merge-base 6a0ae0ec, 89 files, +20.8k lines; the tests read as
evidence of intent): 39 bugs, 1 high, 19 medium, 19 low. See the [archived mapper report](#decisions-and-evidence).

MS-1 first, checked again by hand: nothing in MMapper's `src/` handles QWebSocketServer's origin authentication and Qt
accepts every origin by default, so a web page the player opens can connect to the loopback port, read the session and,
while the slot is free, drive it (cross-site WebSocket hijacking). Fix: refuse a foreign Origin, and require a per-install
token in Core.Hello before any role.

A gap between the spec and the code, not a code bug: `docs/specs/mmapper_frontend_protocol_spec.md` documents
itemCommands 7, `MMapper.Char.Abilities` and `MMapper.Log` (Session.State `log`), which no commit on any ref of the MMapper
checkout has; the branch sends itemCommands 6 (`tests/TestFrontend.cpp` pins 6). The client's MMapper.Log and abilities
features get nothing from this branch.

#### High and medium

| ID | Where | Bug | Sure |
|---|---|---|---|
| MS-1 (high) | `src/frontend/FrontendServer.cpp:418-429` | Frontend WebSocket accepts any browser page: no Origin check, no authentication | likely |
| MH-1 | `src/parser/AccountLines.cpp:227` | Account.Chars keeps `more:true` after the pager is left with q; replayed stale | confirmed |
| MC-1 | `src/parser/CombatLines.cpp:120` | A sting with a tail sentence names the whole tail as the target | confirmed |
| MC-2 | `src/parser/CombatLines.cpp:63` | A mob's room line "ready to crush your body" is read as a blow on the player | confirmed |
| MC-5 | `src/parser/CombatLines.cpp:151` | A dragon's fire breath on the player is a burning-hands spell on "you with its fiery breath" | confirmed |
| MF-1 | `src/parser/CharFollowers.cpp:356` | `label` answers other than a bare "Ok." leave the LABEL queued; the next order's "Ok." is eaten and replies shift by one | confirmed |
| MF-3 | `src/parser/CharRefused.cpp:142-157` | Move refusals read here never leave the move queue, so the next refusal gets the previous move's side | confirmed |
| MI-1 | `src/parser/ItemLines.cpp:216` | A capitalised item ("Daedeltiri robes") ends an inventory or container listing early | confirmed |
| MI-7 | `src/parser/ContainerLines.cpp:171-183` | A listing header is paired with the oldest pending LOOK of any kind, so "examine sword" steals the next container look | confirmed |
| MR-2 | `src/parser/RoomDoors.cpp:648-656` | A door command without a side makes a phantom third door when the name is shared or abbreviated | confirmed |
| MS-2 | `src/frontend/FrontendServer.cpp:586-599` | Driving frontend is stranded when the proxy session ends without it: input silently dropped, slot never offered again | confirmed |
| MS-4 | `src/frontend/FrontendServer.cpp:125-134` | MUME disconnecting keeps the replay cache, the character's effects and the ground: a frontend that subscribes before the next connect gets the last session's state | confirmed |
| MT-1 | `src/parser/TradeLines.cpp:627-631` | `prac <name>` queue keeps names whose reply was not read, so later practised lines carry the wrong skill name | confirmed |
| MT-2 | `src/parser/TradeLines.cpp:622-626` | `list` query queue is not popped by a list answered with a miss, a closed shop or no keeper, so later lists carry an old query | confirmed |
| MT-3 | `src/frontend/TradeOperations.cpp:409-419` | A trade request starts while MUME still owes the reply to an earlier line, and that reply is judged as the step's | confirmed |
| MT-4 | `src/frontend/TradeOperations.cpp:188-191` | guild.practise takes sessions left from the last table seen, which practising never lowers | confirmed |
| MF-4 | `src/parser/CharFollowers.cpp:691-698` | A `label` meant for an enemy or player is given to a follower whose name shares the word; the follower then stops matching its own lines | likely |
| MR-5 | `src/parser/RoomContents.cpp:258-264` | An object line that contains a present person's name is dropped as a person, e.g. a player's own corpse | likely |
| MX-1 | `src/parser/mumexmlparser.cpp:130-157` | XmlElementTracker is never reset at a new session; an element left open stays open forever and swallows every later element | likely |
| MX-2 | `src/parser/QuietCapture.cpp:42` | quiet `exits` and bare quiet `look` can never be captured: their reply is a room display, which the window calls other traffic and shows | likely |

#### Low

| ID | Where | Bug | Sure |
|---|---|---|---|
| MC-3 | `src/parser/CombatLines.cpp:562` | Bash lines with a lead-in put the lead-in in the attacker's name | confirmed |
| MC-4 | `src/parser/CombatLines.cpp:532` | The weather line "You don't see any more snow here." is a refused attack | confirmed |
| MF-2 | `src/parser/CharFollowers.cpp:920` | A refusal by one follower counts against every follower of the same name | confirmed |
| MI-2 | `src/parser/ItemLines.cpp:123-124` | "You remove X from Y" splits at the first " from ", so an item named "... from ..." gets the wrong item and container | confirmed |
| MI-3 | `src/parser/ItemLines.cpp:129` | "gives you" from a giver whose name has an apostrophe is not read (the stable keeper's ticket) | confirmed |
| MI-4 | `src/parser/ItemLines.cpp:103-104` | "the corpse of *an Elf* (here):" listing reads as empty: its "Worn equipment:" body closes it, and the look is never associated | confirmed |
| MI-5 | `src/parser/ItemLines.cpp:681-684` | After one item command times out, the next one is "timed out" within a second (m_started is never restarted) | confirmed |
| MI-6 | `src/parser/ContainerLines.cpp:393-403` | ContainerTracker takes the real header after "When you look inside, you see:" as an item | confirmed |
| MR-4 | `src/map/RoomFingerprint.cpp:70-81` | The fingerprint of a room with a multi-target exit depends on externalId, which the fingerprint exists to be free of | confirmed |
| MS-3 | `src/frontend/FrontendServer.cpp:706-718` | Remembering a login rewrites account.accountName before the keychain confirms, and a keychain error leaves it rewritten | confirmed |
| MS-5 | `src/frontend/FrontendServer.cpp:36-38` | The 64 KiB frame limit is checked only after Qt has buffered and decoded the whole message | confirmed |
| MX-3 | `src/parser/GameStateLines.cpp:34` | an emote ending in the innkeeper's rent sentence sets the game state to "rented" | confirmed |
| MH-2 | `src/parser/LoginLines.cpp:110` | A refusal glued behind the name prompt ends the login instead of being reported | likely |
| MH-3 | `src/parser/CharLines.cpp:55` | `stat`'s "Wimpy: 1,200." is read as wimpy 1 (comma ends the value) | likely |
| MR-1 | `src/parser/RoomDoors.cpp:672-679` | A failed `lock` for want of a key marks the door locked | likely |
| MR-3 | `src/parser/mumexmlparser.cpp:94-99` | A bare Return is not counted as a line, so its prompt closes the next look and shifts every answer by one | likely |
| MS-6 | `src/frontend/FrontendServer.cpp:863-876` | No back-pressure on output: a frontend that stops reading makes MMapper buffer every message without limit | likely |
| MT-5 | `src/frontend/TradeOperations.cpp:243-251` | inn.retire that retires on its first step (MUME already holding the player's first `rent retire`) is reported `stopped` `left the game` | likely |
| MX-4 | `src/parser/XmlElement.cpp:251-254` | plainMovementElement() turns ordinary prose into a move_in/move_out, which then hides it from quiet replies and exit looks | likely |


2026-10-29: this review read the mapper at 36265ebe (2026-10-08), which may not be the code in use (audit C2-7).
The user: "no commits anywhere lying around"; so the mapper work FIX.215, FIX.189, FEAT.58 and FEAT.42 reported as built (PromptNewlines, owner-aware item lines, Char.Consider, Room.HandRaised) is in no ref and those records are open again (audit TR-6). The spec's "Not implemented in the mapper" list (docs/specs/mmapper_frontend_protocol_spec.md, Status) names the packages.
## Acceptance

- Every finding is fixed, or closed as not a bug with the reason, under its ID in the Handoff below.
- A fix removes the source of its class, not one case: one name per list (WB-2), one cache key that hashes the code and
  every input it reads (SS-2, BC-4), one ring-0 step that GPU and CPU share (TR-2, TR-3).
- The land-changing bake fixes (BC-1, SS-4, WB-2, WB-3, PS-4, PS-2, PS-5, PS-6) go into one bake round, not one each.
- MS-1 (MMapper, high) is fixed before the frontend port is on by default for anyone else.
- This record may be split into per-area tickets when the work starts; this ID stays the umbrella.

## Validation

Before a fix, check the finding again at the current main: the line numbers are e23a405a6's. Bake fixes: the Python bake
tests of the module (`tests.test_water_bake`, `tests.test_world_bake`, `tests.test_room_heights`, ...) with a test that
fails before the fix where it is cheap, `--verify` and `bake/stage_bisect.py` on the trial bake, and the map tier
once on it before hand-over. Client fixes: the named headless smoke through `tools/quick_gate.sh`; TR-2 and TR-3 also want
a look on the real GPU. MMapper fixes: its Qt tests, built as MMapper's AGENTS.md says.

## Decisions and evidence

- Both reports are in the client repository at `3adc253a8daa`, under `docs/tasks/bug-sweep-2026-10-28/`.
  Run `git show REV:PATH` with that revision, directory and filename.
  - `report-mume3d.md` covers the client and bake.
  - `report-mmapper.md` covers MMapper (9 slices, 24 minutes, about 1.34M tokens).
- Method: one reviewer per slice, read-only, each finding written to disk the moment it was confirmed (the user's ask,
  in case the token budget ended early). Slices: bake files vs the client's readers, terrain mesh and shader, planes
  stage, surface solve, map window and presentation, water bake, room view and local spaces, bake driver and story
  kernel, native band body. 23 minutes, about 1.65M tokens.
- Not reviewed: mountain/relief/warp/area solve; the surface's whole-grid passes (blades, borders, paint, features,
  pits); room heights, settle, readings, knowledge, hand; massifs, word cliffs, land features; the client's
  map_elevation and the rest of ground_height; water rendering; room rendering (borders, doors, cliffs, sides, bands);
  shader warm-up, materials, frame cache; horizon, sky, lighting; map_terrain, ground cover, nature kit.

## Handoff / resume

Updated: 2026-10-29 (local)
Commit: branch `fix/fix316-bake-round` (8 commits over main 74d0fd447, one an item; not landed).
Implemented: the land-changing bake round, each item with a Python rule test on a made-up fixture that failed before:
- WB-2 fixed: the marsh list is `marsh_others`; `tests.test_water_bake.OpenSideInALaterWindow`.
- BC-1 fixed: a room the hand puts on storey 0 is in no group; `tests.test_story_storey ... test_storey_0_wins_over_the_group`.
- SS-4 fixed: the active tiles are the tile index's own (`tiles_of(bbox, OVERLAP)`); `tests.test_surface_tiles`.
- PS-2 fixed: `tiles_of()` loops `x <= X1`, `y >= Y0` (no change on the whole map); `tests.test_bake_speedups.PlanesTilesCoverTheBlock`.
- PS-4 fixed: `planes_faces.course_levels()`: today's water within COURSE_READ (13) points of the window, never the land under
  it outside; points past the reach take the nearest point read; `tests.test_planes_tiles.CourseLevels`.
- WB-3 fixed: `water_bake.bank_levels()` lets the reaches downstream (lower before the banks) down with a bank-lowered reach;
  `tests.test_water_bake.BanksNeverRaiseTheWaterDownstream`.
- PS-5 fixed: `planes_faces.tile_blend()` caps the distance at BLEND + 1; `tests.test_planes_tiles.TileBlend`.
- PS-6 fixed: `back_to_the_bake_middle()` reverts `r` with `c` (the tilt is the room's plane's, kept); `tests.test_planes_tiles.BackToTheBakeMiddle`.
Validation: trial `storage/tmp/fix316/trial` (bake/release.sh --run --no-push --no-found, 811 s, verify passed; 65 tiles,
none failed); a baseline of main 74d0fd447 the same way, `storage/tmp/fix316/base`, to tell this round's moves from main's own.
On the trial (MUME_WORLD_FINE, INDEMMA_HEIGHTS): 22 of 22 passed: height_invariants, great_gates, water_depth, waterfront,
sea_colour, sea_beyond, instance_sea, under_bridge, waterfalls, water_sheet, water_flume, path_rivers, bridge_arch,
bridge_deck_crowd, ground_height, ground_edges, ground_audit, place_floor, figures_ground, miniature_ground, soil_skirt,
redhorn_pass. Not run: the whole map tier.
Land diff (storage/tmp/fix316/landdiff-*.txt, compare.txt): main vs the round: 23158 points move > 0.05, 3523 > 0.5, 403 > 2;
890 cells, 181 clusters; 41 room floors move (> 0.5: one, 118997 -0.56), nearly all rooms of water let down by WB-3 (Forglanduin
and Glanduin -0.30, the Sirannon -0.17..-0.42, 8975 Rushing River -0.34, 118343 -0.34). Largest land moves, between rooms:
Misty Mountains by the Angmarian Trail (x 434..447 y -63..-40, 81 cells, +6.8/-6.9), the Redhorn Pass foot (x 366..370 y
-146..-139, -8.1/+6.4; x 362..381 y -156..-150, 3.5..5.9), Fangorn's Rising Ridge (x 354..359 y -222, +-7.8), Dunland's Misty
Mountains edge (x 331..332 y -197..-192, +4.9). Shipped data/world vs main alone (not this round): 14 clusters, Emyn-nu-Fuin
up to 10.5.
Re-trial 2026-10-29 08:15 (main e65dc449b merged; side_kinds restored, 5ead68c08): same trial path, 588 s, verify passed.
Shipped data/world vs the re-trial (storage/tmp/fix316/landdiff-shipped-vs-retrial.txt): 23153 points > 0.05, 3523 > 0.5,
403 > 2, 890 cells, 181 clusters: the same moves as main vs the round above, so main's own drift is gone and the look sees
only this round. The map tier on the re-trial: storage/tmp/fix316/maptier/.
Map tier on the re-trial (2026-10-29, storage/tmp/fix316/maptier, maptier2): 145 of 146 passed. body_scale_smoke red twice
at 6 jobs (Into the Pony: too few frames sampled at the door), green twice alone (--no-cache, --jobs=1) and green on
the shipped land: a load flake, not this round (no Bree land moves).
Next action: the user's look at the moved places; then the integrator lands the branch with the next release bake.
Blockers / unverified: which item makes each mountain move is not split (SS-4 and PS-5 are the likely ones: more tiles solved,
no 1/9 tail); the map tier on the trial.
Proposed TODO / changelog text: FIX.316: the bug sweep's eight land-changing bake fixes (WB-2, WB-3, BC-1, SS-4, PS-2, PS-4,
PS-5, PS-6), one release round.

Capture rooms: 1495

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (high): handoff says landed/fixed and names main commit e23a405a6; main commit 014d93910: Release bake 2026-10-29b: th

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: stage note: 8 land-changing fixes landed (release bake 10-29b); rest of 28+39 bugs unverified
