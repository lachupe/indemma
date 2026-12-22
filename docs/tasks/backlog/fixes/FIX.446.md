---
id: "FIX.446"
kind: "fix"
status: "done"
priority: "P2"
area: "rooms/client"
renamed_from: []
owner: "unassigned"
closed: "2026-12-17"
---

# FIX.446 — Client leftovers: secret cover, unbaked slab, city and gate decided at runtime, loosened tests, stale records
## Goal and scope

A group of small client and record items from the Fable reviews, none worth its own ticket.
- FIX.434 S11 is half landed: the bake writes `secret_faces` (side_portals/side_frame/side_compose), the client never shows the cover, so about 370 sides hidden from one face show an open doorway from the hidden face (Tharbad 11532 north). The client hangs the bake's cover toward the named face.
- The unbaked plank placeholder (door_leaf_dispatch.gd) still draws a grey slab: make an unbaked face a red in the door census (UNBAKED ratchet 0) and a logged warning, no slab.
- The city class is not counted by the old_builder ratchet; count it (only falls). The runtime re-derives "the city's own sides" from terrain (side_pieces.old_builder) beside bake/side_city.own_keys; read the baked table instead.
- Tests loosened where a rule was dropped: upper_storey_town_smoke belfry `<=` back to `==` (or the reason stated); a bake test for the wall-top parapet height rule (see FIX.441); the new `drop` owned reason in side_unlisted_ratchet needs a count row that only falls.
- Land or drop origin/fix/old-builder-ratchet-0311 with the three unaccounted small_room sides named (they fall at FEAT.210 anyway).
- Re-look at 12917, 12926, 2426, 5532 (FIX.429/430/432) on main's bake off-screen: close what the rebake fixed, hand the rest to P2.2 with the listing row. Set stale records right: FIX.392 and FIX.417 were landed (b75047637, pkg-1110c) yet read open; MAPEDIT.531 lacks a Handoff section.
Phase 1 of docs/current/plan-landscape-2026-11.md.

## Acceptance

- A secret face from the hidden side shows wall; unbaked faces are 0 in the census; the listed tests restored; the records match main.

## Validation

A smoke on a made-up two-room map for the cover; door census UNBAKED=0; task_index check.

## Decisions and evidence

Source: storage-notes/reviews/fable-bugs-mapedits-bake-2026-11-11.md findings 3, 5, 7, 10-12; fable-render-land-plan-2026-11-10.md A2, A3, A7; fable-bake-review finding 7. Owner Follow up.

## Handoff / resume

Updated: 2026-11-11 (Europe/Berlin)
Commit: fix/door-look-comments (the SHA in the hand-over)
Implemented: (1) the secret cover was already landed (FIX.434 client, 434cc0eb5: FaceCover reads the bake's `secret_faces`); added tests/face_cover_made_up_smoke.gd (made-up two-room side, fast tier). (2) door_leaf_dispatch.gd: the "model not installed" plank is gone; such a face logs a warning and counts UNBAKED. (3) upper_storey_town_smoke: the belfry key/floor storeys were already `==` town_floor; the one `<=` left is a bound with its reason stated. (4) side_unlisted_ratchet: `drop` is a counted row (46, only falls); FIX.392 and FIX.417 already read done; MAPEDIT.531 has a Handoff section.
Validation: face_cover_made_up_smoke, door_leaf_dispatch_smoke, doors_smoke, upper_storey_town_smoke green. face_cover_smoke (map tier) is red on main too: 104781 north (cover hedge) found, the doorway hangs a thicket, not the found leaf branches.
Next action: not done here: the city's own sides, FIX.441's parapet check, origin/fix/old-builder-ratchet-0311, the re-look at 12917/12926/2426/5532; the 104781 north found-leaf gap.
Blockers / unverified: none

Capture rooms: 11532, 12917, 12926

## Verification 2026-12-01: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> UNSURE: only 11532 was captured; its north shows a closed arched door, but a grey slab leans beside it, which may be the placeholder slab, and the handoff says the city sides, parapet check and re-look at 12917/12926 were not done.

Look at: Tharbad 11532 north from both faces (hidden face shows no doorway, the leaning grey slab), and rooms 12917 and 12926, which were not pictured.

Pictures:

## Closed (2026-12-17)

Every leftover is done or gone on main 1a36bd05f7:
- Secret cover from the hidden face: FaceCover was replaced by WayObject, the one side drawer (FIX.794): WayObject.filling() shows the
  face's COVER for a secret face that is shut and not found and has a cover row; the bake writes the face states
  (side_portals.shared(), `secret_faces`); tests/test_secret_faces_rows.py and tests/secret_owner_smoke.gd hold it.
- Unbaked slab: door_leaf_dispatch.gd is deleted (FIX.794); WayObject.filling() draws NOTHING for a row with no leaf. The bake gives
  every door a leaf: 0 of 5756 door records in today's edges.json.gz lack one; the doors census holds `a_door_no_leaf` at 0
  (tests/doors_census_ratchet.json, tests/test_doors_census.py). The grey block left is a cover's stand-in only where a wall pack is
  not installed.
- City class and the old builders: tests/side_drawer_ratchet.json `old_builder_share_max` 0.0 (tests/side_drawer_ratchet_smoke.gd);
  tools/side_drawer_census.gd: the old builders' classes are deleted; a city's own sides are the bake's (bake/side_pieces/side_city.py).
- Loosened tests: the belfry and the `drop` row were done in the 11-11 slice; the parapet rule has its bake test
  (tests/test_battlements.py, FEAT.322; FIX.441 done).
- origin/fix/old-builder-ratchet-0311: no longer on origin; the share it ratcheted is 0.
- Re-looks: FIX.429 and FIX.430 done; FIX.432 has its own state (the outside of 5532 now a mouth in raised land, FIX.1173).
- Records: FIX.392 and FIX.417 done, MAPEDIT.531 has a Handoff. 104781 north: leaf thicket, found_leaf branches in the edge table
  (WayObject.leaf_kind() shows the found leaf).
