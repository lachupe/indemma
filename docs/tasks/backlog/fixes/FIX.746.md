---
id: "FIX.746"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.746 — Map tier red on main: 36 tests fail with every file present (found by the FEAT.440 release-checkout run, 2026-11-30)
## Goal and scope

36 map-tier tests are red with every library file present: they failed the same way in a release checkout and in a
library checkout of feat/asset-split-440 (main 27fa88dcd plus that branch; tests/run_all.sh --no-cache, 2026-11-30), so the
asset split did not cause them. No map-tier result of main was stored to compare with (tools/gate_results.py main-get:
none in the last 200 commits). Listed here so they are not lost; nothing is fixed in this ticket yet. Five share one
script error (`Invalid access to property or key of type 'String' on a base object of type 'Dictionary[String,
Dictionary]'`): likely one cause.

| test | first error (library checkout) |
|---|---|
| camera_keep_out_smoke | SCRIPT ERROR: Invalid access to property or key of type 'String' on a base object of type 'Dictionary[String, Dictionary]'. |
| ceilings_smoke | ERROR: FAIL: Round 34285 every wall piece stands on the floor: ["34286 DoorLeaf at 0.26", "34286 DoorLeaf/DoorHeap at 0.26", "34302 DoorLeaf at 0.25", "34302 DoorLeaf/Doo |
| chasm_smoke | ERROR: FAIL: From the rim at the play angle the turn below across the void (60842) is seen: 7% of its floor |
| door_ways_down_smoke | ERROR: FAIL: 12926's trapdoor opens |
| dressing_ratchet_smoke | ERROR: FAIL: The share of the Blue Mountains not in the complex's dressing stays under the ratchet (0.1304, at most 0.105) |
| exit_lines_smoke | SCRIPT ERROR: Invalid access to property or key of type 'String' on a base object of type 'Dictionary[String, Dictionary]'. |
| figures_ground_smoke | ERROR: FAIL: an elf in 8264 (behind) stands stairwell |
| first_person_smoke | ERROR: FAIL: 32 is inside the room |
| forest_filler_smoke | ERROR: FAIL: Every open cell one or two from a lit seed with no voter nearer is in the band; 1 are not, for example ["(559, -90) (1 from (558, -90))"] |
| fornost_ruins_smoke | ERROR: FAIL: 3933: the gate stands between two towers |
| found_equivalence_smoke | ERROR: FAIL: the shipped layers: every space laid out is equal, field by field: ["space:a-bear-s-cave-in-the-ridge", "space:a-bear-s-den", "space:a-breezy-treehouse", "sp |
| found_fresh_smoke | ERROR: FAIL: found.json holds the rules' 1226 spaces as they find them now (40 turned down by a shipped layer): ["space:dum-khazdul differs", "space:abandoned-dwarven-min |
| found_live_area_smoke | ERROR: FAIL: the rules' answer for a few spaces, found.json's for the other 1: 1225 |
| great_gates_smoke | ERROR: FAIL: the terrace stands a storey over the Threshold: 5.79 |
| ground_edges_smoke | ERROR: FAIL: A room and a footprint stand apart only across a side a fact faces; these do not: ["7268 north (Dense Grove (7268)) / space:a-lonely-hill, 2.69 apart", "7267 |
| hand_edits_hold_smoke | ERROR: FAIL: The Great Hall (97411): the hand placed table:feast, the room's props are ["chair", "torch", "column", "torch", "gem_chandelier", "banner"] |
| height_invariants_smoke | ERROR: FAIL: every plate's floor reads exactly at its centre: 1 off of 18588 [[0.602, "101676"]] |
| input_routing_smoke | ERROR: FAIL: entering the game sends the level request once, as a quiet command: [] |
| instance_cache_smoke | SCRIPT ERROR: Invalid access to property or key of type 'String' on a base object of type 'Dictionary[String, Dictionary]'. |
| lava_smoke | ERROR: FAIL: 116600's lava lies just over its floor everywhere: 6 of 7 places do not |
| orcish_set_smoke | ERROR: FAIL: An orc hold's chest is orc_junk_heap |
| placement_contract_smoke | ERROR: FAIL: Every placed thing is within 0.05 of at() or its footing's rule: 367 off, ["8107 Props/boulder SLOPE: y -0.603, at() + lift -0.444", "8107 Props/boulder3 SLO |
| readings_places_smoke | ERROR: FAIL: Every room the layer gives a masonry is drawn in it (2 are not: mume:16061405 Escape Route (18094): worked, the layer's hewn; mume:5540404 Escape Route (1765 |
| rectangles_smoke | ERROR: real: beside(16085, east) is [], not ["16173"]: 16085 stands the east half of its own cell (375, -112, 0) |
| redhorn_pass_smoke | ERROR: FAIL: Every step along the road is walked (4.6 at most, the bake's rough_step_max): ["15266-15269 4.9", "15267-15275 4.9", "15275-15276 4.8"] |
| region_smoke | ERROR: FAIL: Areas with no region: somewhere else (1 rooms) |
| room_lamps_smoke | ERROR: FAIL: Every lamp of the layer is a room's: 408 of 405 |
| room_mobs_smoke | ERROR: room 117641 (Guard Watering Hole): mob 0 does not stand on the ground: 0.031 for 0.000 |
| side_one_drawer_smoke | ERROR: FAIL: Every closed side is owned by the bake, a city, an open floor or a sea cliff's face (1 are not): ["117986:north (Southern Base of Bree-hill, land) no_record  |
| stairs_smoke | ERROR: FAIL: Room 105740 (End of a Small Tunnel) climb up TUNNEL: walls inf props 9.58 spots 1.32 top 4.88 bottom 0.38 reaches 4.88, not a storey |
| terrain_smoke | ERROR: FAIL: R2c: the mask at 2 texels a cell is the rooms' cells, as before: 0 uneven, 1 wrong, 20353 of 20354 cells (628 on the land; 274 cells held in part, 24 texels  |
| town_sides_smoke | SCRIPT ERROR: Invalid access to property or key of type 'String' on a base object of type 'Dictionary[String, Dictionary]'. |
| variance_smoke | ERROR: FAIL: Rock cobble_b is not near white: albedo 0.67 |
| wall_foot_courses_smoke | ERROR: FAIL: No course under a wall's foot repeats a kit's window, band or frieze: ["2427 north Course0 kit= piece=gate look="] |
| waterfront_smoke | SCRIPT ERROR: Invalid access to property or key of type 'String' on a base object of type 'Dictionary[String, Dictionary]'. |
| ways_toward_smoke | ERROR: FAIL: The stairwells to a room beside run toward it: away ["60837 down"] |

## Acceptance

- Each test is green on main, or has its own ticket with an owner, or is moved out of the map tier by the user's word.
- A map-tier result of main is stored again (tools/verifier.sh or quick_gate.sh --record-main), so a branch can tell new
  reds from main's.

## Validation

tests/run_all.sh --tier=map on a clean origin/main; tools/gate_results.py compare.

## Decisions and evidence

- Results: `<storage>/tmp/assets440-map/results.txt` (release checkout) and `<storage>/tmp/assets440-maplib/results.txt`
  (library checkout); logs beside them. Filed by the Asset reshaping session on the Laptop Coordinator's word: list, do
  not fix.

## Handoff / resume

Updated: 2026-12-01 CET
Commit: fix/stabilize-1201
Implemented: triage of the 36; instance_cache's eviction checks made rules; wall_foot_courses fixed; FIX.761-767 filed
Validation: the runs above
Next action: the owners of FIX.761-767; a full map tier of main by the verifier (tools/verifier.sh) to store main's result
Blockers / unverified: the ~117 tests not re-run on 8aab442da

## Triage on main 8aab442da (2026-12-01, goal 3)

Run: `tests/run_all.sh --tier=map --jobs=3 --no-cache` on a clean worktree of origin/main 8aab442da (arch, GODOT_SLOT_GB=8);
results under `stab/map-main/` in the scratch folder (SCRATCH). Each red with its cause, as found:

- The five `Dictionary[String, Dictionary]` SCRIPT ERRORs (camera_keep_out, exit_lines, instance_cache, town_sides,
  waterfront) were one cause, `MapRoof.choose_covering()` asking the catalogue for a lid's place that is no room of it:
  fixed on main by FIX.744 (88bb0c1b2, after this list was made).
- instance_cache_smoke (red, 3 checks):
  - "a budget of 1 frame and 100 rooms evicts everything ... kept [\"@0\"]" and "what was evicted waits to be freed,
    hidden: 249 nodes" (> 300 wanted): map state. The world at storey 0 is pinned (FrameCache.pin(): the frames on the
    way out) whenever the instance's way out comes to storey 0, which is the map's; and 300 nodes is a count of
    today's rooms. Turned into the rule: every frame left is a pinned one, and something evicted waits to be freed.
  - "cached == fresh in the world far from the frame that was kept (95 rooms)": a rule, red. Rooms 543, 744, 760 kept
    with wall shells and long-side pieces hidden (walls `00,p0,...`) where a fresh window shows them (`10,p1,...`):
    the window built ahead by the reach and then shown keeps side visibility from before. Not small: filed (below).
- The full tier was stopped after 9 tests (the machine's 3 Godot slots shared with other sessions' gates: 5 minutes'
  wait a test, some 3 hours for the tier); the rest of the 36 run by name (`stab/map-main2/` there). Green
  in the full run's part: camera_keep_out (FIX.744), ground_model, local_spaces, ground_audit, catacomb_entrance, float.
- ceilings_smoke (red, rule): door leaves over the floor ("34286 DoorLeaf at 0.26", 34302 at 0.25, 750 at 0.35: every
  wall piece stands on the floor), and round 37246 a hall of 13 rooms every one crowned (the crown over the hall's
  middle alone: crowned < hall_rooms).
- placement_contract_smoke (red, rule): 367 placed things off at() or their footing's rule, boulders on SLOPE footing
  sunk 0.4-1.4 below at() + lift (8107 Props/boulder*).

Result of the 36 on main 8aab442da: 6 green now (camera_keep_out, exit_lines, waterfront by FIX.744; input_routing,
room_lamps, variance), 30 red. Every red guards a rule (none asserts a count, room list or golden but instance_cache's
two eviction checks above), so none is removed; each is on a ticket:

| ticket | owner | tests |
|---|---|---|
| FIX.761 | coordinator (runtime) | instance_cache (cached != fresh) |
| FIX.762 | coordinator (found layer) | found_equivalence, found_fresh, found_live_area |
| FIX.763 | block B7 | placement_contract, room_mobs, redhorn_pass, terrain, forest_filler |
| FIX.764 | block B10 | ways_toward, door_ways_down, height_invariants, ceilings (door leaves) |
| FIX.725 | block B10 | stairs |
| FIX.765 | block B5 (B4) | town_sides, side_one_drawer, ground_edges, ceilings (hall crown), fornost_ruins, great_gates |
| FIX.766 | block B9 | readings_places, lava |
| FIX.767 | coordinator | hand_edits_hold, orcish_set, figures_ground, first_person, region, rectangles |
| FIX.639 | (its owner) | chasm |
| FIX.537 | (its owner) | dressing_ratchet (ratchet not raised) |
| this branch | - | wall_foot_courses: fixed (a way's own piece, DoorArch.WAY_PIECES, is not stood on courses of itself) |

Not re-run: the ~117 map-tier tests green on 11-30 (the full tier was stopped, see above); the verifier's next map tier
is the check for new reds.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed 2026-12-01; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply
- the branch field was: fix/stabilize-1201
- staged by the old landing rule (an id in a commit message): a first candidate for the fingerprint check against the bake of its filing day (FIX.791 step 4)

### Slice lava (2026-12-02, fix/lava-746, UI Fixes)

lava_smoke (116601, 116613): the cause was not the build order (RoomBuild.begin attaches the cave field before LavaPool.build).
The sheet sampled the floor every 2 units, and the cave field's floor every 1 unit (CaveRoomField.STEP), so between two sheet
points a step of the shell's floor left the lava 0.9 over the floor at one probe and 0.003 over it at another. The sheet now
lays its points at the field's own step where the room has one. lava_smoke: ok, 200 checks.

### Slice found and forest (2026-12-03, fix/maptier-746b, UI Fixes)

found_fresh, found_equivalence, found_live_area: not stale data. Since FIX.664 the rules give each space `family_read` (what its
words said, for the matcher) and `family_by`. FoundLayer.renamed() left `family_read` out of the file, but renamed_entries() (a
load's spaces and the found tool's reference) carried it on, so 40 spaces read as changed after every refresh. One list,
FoundLayer.MATCHER_ONLY, now leaves the matcher's fields out on both paths; `family_by`, which nothing read, is gone.

forest_filler: the band was right. Cell (559,-90) is beside five Mirkwood seeds on the ground storey, where a room or
footprint takes it, and one (108052) a storey up, where it is free; ForestBand.settle() asks "open" on the storey of the seed
that settles the cell. The test asked it on each seed's own storey; it now asks the settling seed's.
All four found smokes and forest_filler_smoke: ok on main 932113188 plus this branch.
### Slice buildings (2026-12-03, fix/buildings-746, UI Fixes)

buildings_smoke: 2427 East of Hobbiton's read archway (props reading rr-7, `x:north` archway; neither room's words name one)
stood in the way into the smial 2431 and reached 0.25 into its turf, which never lifts (MapRoof.lift()). A hobbit's hill or
a house model is its own front with its own door (Settlements.turf_house(), MAPEDIT.907: no wall, no doorway); EdgeWays now
gives its way no arch either. NEEDS BAKE (the edge table): preview bake edges,sides for 2427/2431, buildings_smoke ok
(nearest piece 0.15 under a lid). Left, not failing the smoke: "Bake miss: room 87 side east" (87 End of the Worn Trail, the
ornate archway east into the tower 758), a separate edge-table miss.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: slices 581316a522, 36ff915506 landed; 36-test list predates Dec rewrites; recheck map tier
