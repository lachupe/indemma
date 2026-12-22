---
id: "FEAT.210"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
closed: "2026-11-26"
---

# FEAT.210 — Small rooms and miniature villages: their sides from the bake (FEAT.67 S3.4 step E, split out)
## Goal and scope

Split out of FEAT.67 S3.4 by the user (2026-11-08 13:15, via the Discussions session): step E of
storage-notes/p22/S34-PLAN.md. Small rooms (hand-shrunk rooms and miniature villages in the world frame, ~1700 sides) get
their hedges, fences and walls from the bake on the room's own side (S3.4 Q7: the hedge moves from the edge of the room's
square to the building's side; the strip between is open ground), so the client's per-room side builders stop drawing them.
Owned: bake/side_compose.py corners_of() from found.json rects/realised (no refresh), stretches; entrances on the room's own
side in room units; storey tags for miniature storeys; delete S3.3's `building` list and framed_here()'s place test.

## Acceptance

- Census: small no_record ~730, opening ~210, aloft ~19 -> 0; small `bake` sides move onto the room's side.
- One drawer per side; ratchet lowered to the measured share + 0.005.

## Validation

Captures before/after: a miniature village of houses, a miniature tower cut open at storey 1, 117057 Forsaken Inn south,
118156 Farmer's House north. tests.test_side_compose, side_one_drawer_smoke (small assertion), side_drawer_ratchet_smoke.

## Decisions and evidence

- Needs FEAT.67 S3.4 step B's storey tags and S3.3's kits; one bake worker at a time.
- Plan: storage-notes/p22/S34-PLAN.md section 6 step E (Opus, ~1 day as planned there).
- 2026-11-10: tests/side_drawer_ratchet.json old_builder_share_max was raised 0.0305 -> 0.0307 for rooms pkg-1110b (61de55de5) made smaller
  than their cell (decided for the user by the Fable advisor). At this ticket's landing, drop old_builder_share_max to the measured value
  (about 0) in the same branch. No further FEAT.210-class rise without the user.
- 2026-11-10 (Fable decision 3, B2 MAPEDIT.537-544, ea7b20319): raised again 0.0307 -> 0.0311 (18 rooms drawn in half their cell by design),
  and tests/side_unlisted_ratchet.json small_room is 901. At this ticket's landing all of them drop back to their measures in the same
  branch: old_builder_share_max (0.0307 and 0.0311 rises, to about 0) and small_room (901, to its measure).
- 2026-11-11 (Fable plan, docs/current/plan-landscape-2026-11.md): phase 2, right after the bug fixes (FIX.442-446, FIX.437-441). Order matters because FEAT.226 stamps land around plates and old-builder sides FEAT.210 and FEAT.216 remove; FEAT.210 step E and the FEAT.216 no-plate seat land before any landform capture is judged. Half-cell squeeze map edits (551, 549) wait for it (bugs review finding 3). Source: storage-notes/reviews/fable-bugs-mapedits-bake-2026-11-11.md finding 3; fable-render-land-plan-2026-11-10.md B1.5. Also in scope: delete the cliff_side land_scale clamp (FIX.370) with step E.

- 2026-11-10 (P2.2 FEAT.210 worker, Opus) measure on main cc3ab2702 (tools/side_drawer_census.gd --old, every side, closed or a way, the old
  builders may decide): FEAT.210 3575 (closed 962, ways 2613), P1.8 128, city 1568 (not counted); old_builder share 3703 of 119964 = 0.0309.
  FEAT.210 by the small room the side touches: realised miniatures in the world 1603 (closed 419), miniatures realised into a frame 1104
  (closed 491), half-cell rooms of the world 417 (closed 19), hand-shrunk 19, the B2 rooms (Ost-in-Edhil, a frame) 43, a full room's side
  facing a small one with no small room in the edge key 389. The world's small rooms: 680 (realised 531, half-cell and other rects 149).
- Plan (steps on feat/210-small-rooms, one landing with one bake):
  1. The bake lays the WORLD's small rooms' sides (bake/side_small.py): FrameGeometry.world_moved() exports each moved room's scale (a sixth
     column); coarse_bodies.drawn_at() gives a small room its rectangle and scale; stretch_of() takes the small room's own side where the room
     across stands on the cell line (S3.4 Q7: the strip between is open ground); side_pieces.run() lays such a side as a full room's in room units
     (a side 1/scale long and deep over the land grown by 1/scale about the side's middle, side_small.Scaled) and shrinks every piece back; its
     ways and the T7/T8 checks at the scale; the entrance row's along in the room's own units (side_small.room_units()); KitFace gives the
     world's small rooms kit facts; SidePieces.framed_here() frames their openings. Frames' small rooms stay excluded (world["small"]).
  2. Frames' small rooms (miniatures realised into an instance, 1104 sides; the B2 rooms) and the world's small rooms off storey 0: side_frames
     lays them through side_small at the row's scale; storey tags for miniature storeys (a tower cut open at storey 1). Then delete
     world["small"], side_frames.small_rooms(), small_kit_sides(), side_small.small_twin(), the listing's small_room reason, side_pieces' B10
     `unframed_openings_left`, side_portals' `keep`, KitFace's frame exception.
  3. P1.8 faceless (128): the bake lays accent rocks, scree or a bank on the header's `faceless` sides (side_bodies, a foot line), so the
     header's `faceless` list and SidePieces.faceless go.
  4. Client deletion: SidePieces.old_builder() keeps only OLD_CITY/OLD_NO_BAKE (OLD_SMALL, OLD_FACELESS, small_side(), small_room() deleted);
     RoomBorders.faces_miniature() and the scale cases in room_borders.gd, and every build_side() path only small or faceless sides reached;
     architecture_smoke pattern forbidding OLD_SMALL/OLD_FACELESS/small_side; census old_share_count() -> 0.
  Acceptance: FEAT.210 3575 -> 0 and P1.8 128 -> 0 old-builder sides; tests/side_drawer_ratchet.json old_builder_share_max 0.0311 -> the
  measure (0) + 0.005 at most; side_unlisted_ratchet small_room 905 -> 0 (the reason deleted); no T0-T9 failure; captures before/after of
  117057 Forsaken Inn south, 118156 Farmer's House north, the Fields of Combe miniature village (118073), a half-cell room (2433 Road to the
  Hill) and, after step 2, a B2 room and a miniature tower at storey 1.

## Handoff / resume

Updated: 2026-11-11 (Europe/Berlin), FEAT.210 worker, listing rows: READY FOR LANDING, one ratchet row for a decision
Branch: feat/210-small-rooms (pushed). Merged origin/main 86e0b5f1a (perf/bake-speed-3: side_frames fork pool; merged cleanly, no conflict).
Listing rows (preview sides at the merge + fixes, $SCRATCH/preview-mume3d-210): aloft_unlaid 2 -> 0, emptied 1 -> 0, no_destination 20 (ratchet 19).
- aloft_unlaid (9212:west|, 9212:east|; FEAT.210): 9212 (a tree house) and 9211 under it are now drawn on one rectangle, so 9212's sides became
  twins of 9211's kit walls; side_compose.canopy_twin() refused a kit twin, the kit stood at 9211's floor and no leaves at the platform. Now a tree
  room's side whose twin is a kit wall is its own canopy (test_side_compose Stacked).
- emptied (116924:north|116937:south, a ruin course between two half-cell rooms; FEAT.210): the bridge 116924's way (bridges_of()) stood on its
  cell's middle, 12 units wide, over its half cell's north side, and cleared the course. Now side_small.bridge_box() puts it on the room's own
  rectangle, as wide across the deck in proportion as a full room's (a full cell unchanged) (test_side_pieces T9 half cell).
- no_destination 20 > 19 (18548:east|; FEAT.210, NOT a map edit): per-key listings, main's code on the shipped data (reproduces 19) against the
  branch: the one new key 18548:east| was small_room on main. 18548 is the upper room over 18534 (up/down) on one rectangle at one drawn floor
  (stand 1 unit apart, under DECK_APART), so by FIX.411's rule they are one room's sides: 18548:east| is the twin of 18534:east|, a void way out
  "no destination" (an exit to a room the map lacks, with a door). The same side, by design open; it moved out of small_room (882 -> 3).
  Not raised here: the coordinator decides (raise 19 -> 20 at the landing, small_room falling 905 -> 3 beside it, or ask for a change).
AT THE LANDING BAKE: tests/test_side_listing.py and side_one_drawer_smoke read the SHIPPED side_pieces.bin (faceless 120, small_room 882): red until
the landing bake replaces it; both pass on the preview but for no_destination above.
Step 4 (client deletion) done: SidePieces.faceless and its header read, OLD_SMALL, OLD_FACELESS, small_side(), small_room() and the small check in
framed_here(); RoomBorders.faces_miniature() (and SidePlan's `faces_miniature` fact), land_level_side()/land_neighbour()/faces_inner_land()/touches()
and the rim's miniature reach in build_land_border(); old_builder() answers only OLD_CITY/OLD_NO_BAKE/OLD_NONE. CliffSide.land_scale() keeps only
its upper bound (the 0.25 floor, FIX.370, is gone: it served only baked land rooms of miniatures). Architecture: retired_side_deciders forbids
OLD_SMALL, OLD_FACELESS, small_side, faces_miniature in src/runtime. Census old_share_count() counts any class but city/no_bake (0 now).
Ratchets: old_builder_share_max 0.0311 -> 0.005 (measured 0 of 119964), small_room 905 -> 3, `faceless` out of owned.
Preview (sides, head 0ff8b6953 + step 4): census --old FEAT.210 288 -> 0, P1.8 0, city 1548; side_one_drawer_smoke and side_drawer_ratchet_smoke pass.
Step 3 (P1.8 faceless, 134 sides / 119 keys) done for the whole class: a slope of raised land (ridge 73, escarpment 43, hand 3) that closes a
side by its steepness alone, with no cut face, now gets accent rocks (crag/rockfall on a ridge, rockfall/boulder_field on an escarpment) and
scree along the slope's foot line (side_bodies.lay_foot(), foot_line(): where the land first turns unwalkable from the room); a hand slope so
(`foot` on its record) and a blocker/forest/marsh side whose pieces all fell on such a slope (retried once as a foot) the same. The dead
lay_land() is gone. A foot whose rocks all fall is named `foot_unlaid` (side_unlisted_ratchet row 0), never a list; the header's `faceless`
list and side_frames' copies are deleted, with tests/test_side_faceless.py and side_faceless_ratchet.json. `faceless` stays in
side_unlisted_ratchet's `owned` only for the shipped file of before the landing's bake: remove it at the landing (step 4).
Validation (preview sides at fcd315024+, $SCRATCH/preview-mume3d-210): side pass 0 failures T0-T9, listing faceless 119 -> 0, foot_unlaid 0;
census --old P1.8 134 -> 0, FEAT.210 286 -> 288 (113272:east|113276:west, a drawn way in Antti's cottage frame: kit_client, the client's
small check; step 4), city 1518; side_one_drawer_smoke and side_drawer_ratchet_smoke PASSED; python test_side_*, test_coarse_bodies,
test_edge_kinds OK. Captures: storage/tmp/preview-mume3d-210/capture/{549,1473,38006}-{play,wide}.png. Measures: storage/tmp/feat210/
census_step3.{txt,json}, old_step3.tsv. The client still reads `faceless` (empty now) in SidePieces: step 4 deletes it.
Step 1 (the WORLD's small rooms, see Decisions) is complete; its state note is in git history (16f22dfa4).
Step 2 (frames' small rooms) done for the whole class:
- side_frames.storey_rooms() keeps a room drawn smaller than its cell with its rectangle and `scale` (the row's), storey_world() sets
  world["scales"], so side_pieces.run() lays its sides through side_small at that scale, as the world's; world_storeys() passes a world room's
  scale too. KitFace gives a frame's small room its kit facts (the frame exception deleted; the edge bake writes kit_a/kit_b for them).
- Class fixes found on the way: side_small.Scaled reads a frame's water rooms and pits on the real ground (side_water.closed_at(); T9 at Ost-in-
  Edhil 13293:south); a small room's kit corner posts stand at its scale (side_kits.lay_posts(scales)); a kit wall whose end a way runs beside
  without crossing (a small room's door by the corner of the room it opens into, Bree 117674 by 117719's north wall) lays its end modules as half
  walls (side_kits.split_near()) instead of leaving the wall to the room (kit_in_way stays 0).
- Deleted: world["small"], side_frames.small_rooms(), small_kit_sides(), side_small.small_twin(), the listing's small_room row (a small side the
  bake lays empty keeps the why "small_room": 297's two hedge sides in the river), side_pieces' B10 unframed openings, side_portals' keep (a way
  touching a frame's small room is split into its faces as any), KitFace's frame exception, lone_face's and canopy_way's small checks.
Tests: test_side_frames (a frame's small room's kit walls on its rectangle at its scale; a world room off storey 0 drawn small), test_side_small
(scaled land reads the frame's water), test_side_kits (half walls beside a way at the wall's end); old-rule tests (a small room keeps its own) removed.
Validation (preview edges,sides at 006dbb091, sides again at c4662b317, $SCRATCH/preview-mume3d-210): side pass 0 failures T0-T9, land and frames;
listing small_room 461 -> 2, kit_in_way 0. Census (--old): FEAT.210 1155 -> 286 (3575 on main), P1.8 134, city 1518; client_drawn 175 of 38967
(684 after step 1). side_one_drawer_smoke and side_drawer_ratchet_smoke PASSED on the preview; python test_side_*, test_coarse_bodies,
test_edge_kinds OK (425); quick_gate PASSED.
The 286 left: 283 ways (231 open ways with nothing on the line, 36 Portal ways (into homes under a way-in model, or open), 14 fords, 2 doors) and
3 closed sides (a palisade ring's side 13235:north, two twins at Ost-in-Edhil storey -2), every one a side the bake decided as a full room's
(nothing to lay, or held by another key): only the client's SidePieces.small_side()/small_room() check, which runs before the bake's answer,
still sends them to OLD_SMALL. Step 4 deletes it (then FEAT.210 -> 0).
Captures (off screen): storage/tmp/preview-mume3d-210/capture/ (13250 Ost-in-Edhil B2, 1699 Grey Havens Elven Village, 5639 Last Bridge
Fortress second floor at storey 1, 17501 End of the Ventilation Shaft; play, wide). Measures: storage/tmp/feat210/census_step2.{txt,json}, old_step2.tsv.
Fix (2026-11-10, short worker): a small room's way with a wall across it. Hobbiton 2433's house is 2429 (door south to 2428: the kit arch, open) with 2430 (2426 north|2430 south: a SECRET door, walled: right); no piece blocks a non-secret way there. The class found on the bake: two rooms drawn on one rectangle or line (twins, 96168/96169, 102650/102652, 9601 by 9606 ...), the closed twin laid its kit wall or course across the other's way (side_small.in_way() only kept a small side out of its own rooms' ways). Now a way on the side's own line and stretch counts too (crosses(); on_own() skips a twin's way through the side's own doorway), a small room's way is as low as its scale (shrink_ways() h, T3 checks it), test tests/test_side_small.py Ways. Way census (scratch waycheck): 29 small ways blocked -> 0 by T3 (5 left in the looser box: land/body courses beside the line).
Next action: land (coordinator), with a decision on no_destination 19 -> 20 (18548:east|, above).

Ratchet to drop at this feature's landing (2026-11-10): tests/side_unlisted_ratchet.json small_room was raised 886 -> 901 for B2 (MAPEDIT.537-544, Ost-in-Edhil's half cells and shaft gallery). The earlier 885 -> 886 was for FIX.414's revert. When rooms drawn smaller than their cell get their own sides, lower small_room to the new measure.
small_room was raised again 901 -> 905 for B3 (MAPEDIT.549-552, the Dunland village at 13228; the user's decision 2026-11-11). Drop it back with the rest.
