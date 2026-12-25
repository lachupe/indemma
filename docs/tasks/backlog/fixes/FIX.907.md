---
id: "FIX.907"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
review: {"reviewer": "Stabilize evidence review, Sonnet worker list 00", "model": "Claude Sonnet", "day": "2026-12-23", "sha": "53801977dd", "verdict": "land", "check": ["test_leaf_seat.py"], "source": "storage/topics/stabilize-1223/verdicts-00.md; the named tests ran green on 53801977dd on 2026-12-23", "topic": {}, "recorded_by": "unregistered"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.907 — A door stands in a wall that was never laid: one owner for a face's wall, and the door's seat (475 of 1893 leaf ways)
## Goal and scope

1893 ways carry a real leaf (a door, gate, slab, thicket ... the game can shut: WayObject, src/runtime/rooms/way_object.gd). 475 of them
have no closing piece on their key in side_pieces.bin (landed main 570a0b780's world; list <storage>/wide-1203/lone-door-count.json).
The game draws their leaf alone in open land: 8044 E, 96845 N, 113317 N (pictures <storage>/dev-1204/fix833/ and its followup/).

Cause: two decisions of "this face has a wall". The ways row (src/shared/rooms/way_sides.gd rows(), `faces.*.wall`, window depth) says
`kit` with a 0.6 deep window on all three examples; the side stage (bake/side_pieces.py) lays nothing there because the facing room's way
holds the line. The leaf hangs in the window of a wall that was never laid.
By the rows' own claim on the 475: one face kit and one none 232, kit both faces 184, no wall either face 48, one-face rows 11.

Owners: the side stage (Cities: bake/side_pieces.py, side_frame.frame_stands()) and the ways rows plus WayObject (Caves:
src/shared/rooms/way_sides.gd, src/runtime/rooms/way_object.gd). One package.

Fact and owner: new `face.wall` (what stands on a face: the one fact the row and the stage both read; owner to be named in slice 1);
new `way.seat` (Fable, below), owner src/shared/rooms/way_sides.gd:rows.

## Acceptance

- One owner for a face's wall: the ways row's `wall` and window depth are read from the fact the side stage lays by (or the stage lays what
  the fact says), never decided twice. A forbid holds the second decider out.
- Fable's seat (2026-12-04, <storage>/wide-1203/lone-door-FABLE.md): a way that can be shut has exactly one seat face, first that applies:
  (1) a miniature's or instance's face, or the face it is walked through (`way_through`): the model's doorway is the frame; (2) the face
  with a wall of its own, or whose side closes; (3) the door's own face word; (4) face a. The seat's side always closes (course either
  side of the window and its frame); an unlaid seat course is a T8 failure. WayObject draws the leaf on `leaf.hinge` only; its depth-0
  board and hinge "a" fallback are deleted. A secret's cover follows the same seat.
- The measure: leaf ways with no closing piece on their key, 475 of 1893 today, reach 0 and are held there by a ratchet test (a ceiling
  that only falls).
- Doorless ways keep frame_stands() (a frame only where its side closes).

## Validation

Made-map tests per Fable's acceptance (two open land rooms with a door; a model-owned face; a walled face b; a doorless way with no course;
way_object smoke: the leaf inside the seat window). The count on the package bake's world. quick_gate. Development views of the three.

Named checks: a new test: test_door_has_wall.py (to be written by the fix: every way with a real leaf has a closing piece on its key or a model-owned seat, one owner for a face's wall).

## Decisions and evidence

- Fable, 2026-12-04 (user away): (A) keep the door and give it a seat; not (B) "no leaf where open": a shut door stops the player in MUME.
- Cities, 2026-12-04: the count above. Fable's reading "leaf on the wrong face at depth 0" does not hold for the three examples: their
  rows say kit at 0.6 on every face. The core is one owner for a face's wall; the seat rule goes on top (Coordinator).
- Related round-3 call, the user (verbatim, via the Coordinator, 2026-12-04): "open side, arrow and random exit fog for randoms" for the
  ways to rooms not across. Coordinator's reading (marked as such): such an exit opens its own side's window; where another room's wall
  stands on the very same line, that wall stays and the way is its marker (call A). A door's seat follows the same line rule.

- Fable, 2026-12-04 (user away; <storage>/wide-1203/lone-door-FABLE.md), the seat: a way that can be shut has exactly one seat face, first
  that applies: (1) a miniature's or instance's face, or the face it is walked through; (2) the face with a wall of its own or whose side
  closes; (3) the door's own face word; (4) face a. The seat's side always closes; an unlaid seat course is a T8 failure. Doorless ways keep
  frame_stands().
- Fable, 2026-12-04 (user away; <storage>/wide-1203/face-wall-FABLE.md, supersedes the first page on the owner): the owner of `face.wall` is
  the side stage, bake/side_pieces.py face_walls() at the end of after_planes (step 7), per face kit | course:<kind> | model:<space> | land |
  none, its depth and the seat; one writer bake/way_records.py set_walls() stamps faces.*.wall, window.depth and leaf.hinge into
  ways.json.gz over step 4's guesses. Forbid (b) in bake/*.py but way_records.py. Drawn check: leaf ways whose seat wall is none under
  tests/leaf_seat_ratchet.json, a model seat counting closed. Slice 2 (Caves): way_sides.gd deletions, WayObject a reader, forbids (a), (c).
- Coordinator with Caves, 2026-12-04: the row shape is exactly faces.<a|b>.wall "kit" | "course:<kind>" | "model:<space id>" | "land" |
  "none", faces.<a|b>.window.depth a float >= 0, leaf.hinge "a" | "b"; set_walls() writes no leaf thickness.

## Handoff / resume

Updated: 2026-12-04 (Cities)
Commit: none
Implemented: nothing; ticket only.
Validation: count only (read on landed main's world).
Next action: name the face.wall owner (Fable with Caves), then slice the side stage (Cities) and the rows plus WayObject (Caves).
Blockers / unverified: the seat per room is read from pictures and code, not probed.

Slice 1 (Cities, 2026-12-04, branch wide4/cities):
- Cession (Fable's open point): NOT mutual cession. 8044:east|97059:west is a way between two frames, laid as two one-face keys
  (side_portals.split()): 97059:west| lays its kit wall and door in dwarven-council; 8044:east| (rivendell-2) has a kit record whose modules
  stand nowhere clear of the way, so it was left open; the hinge defaulted to a, the empty face. Of the 475: 251 lay on both faces under their
  face keys (the count read the pair key only), 149 lay on b only (a: a cave mouth or knob, a canopy, an open way), 28 on a only, 47 one key.
- Owner: bake/side_pieces.py face_walls() (fact face.wall, docs/contracts/facts.json), from every pass's laid pieces; seat
  side_stretches.seat(); one writer bake/way_records.py set_walls() (stamp_walls() in extras(), the section marked walls_by); forbid (b).
- Demand before laying: a leaf way's kit wall that cannot stand falls back to its course with the gap (kit_way_course()); a leaf way's line
  ranks after a miniature or instance and the ring in the stretch plan. frame_stands()/unframed() stay for every way: a seat with a wall has
  a course, so they only unframe a non-seat face (Cities' reading). The seat is chosen after the passes (a split way's faces are laid in two).
- Measured on a copy of main 1f3acd700's world (side stage only): unseated leaf ways 475 (rows' guess) -> 20 (stage's seat, today's laying)
  -> 11 (slice 1); both faces with no wall 48 (rows) -> 20 -> 11; new stub courses for leaf ways 8 (5 land, 3 frames); T0-T10 0 before and
  after, frames 0. tests/leaf_seat_ratchet.json most.unseated 11; an unlaid seat course is the warning T8_seat_unlaid (10) until it reaches 0.
- NEEDS BAKE (the rows' walls, depths and hinges are stamped by the stage). Unverified: no pictures, no game run.
- Slice 2 (Caves): way_sides.gd face_of()/leaf_of() guesses go (DEPTHS moved to way_records.py), WayObject reads only the three fields,
  forbids (a) and (c), way_object smoke; a row with no stamp (no walls_by) draws no leaf, said loudly.

Slice 2 (Cities, 2026-12-04, branch wide6/cities):
- Cause of the last 11 (probe on the world copy): each had a record that closes (drystone, hedgerow, shore with the gap) in both passes and was
  laid in neither. The land pass lays no room of a frame (instance), and the frame's storey (side_frames.lay_storey()) kept a way's pieces only
  when its letter was the land's course: run() laid 34-103 pieces for 113316 E, 113327 N/E, 117674 S, 9191 S, 113329 N and the storey threw them
  away (open_ways "open"; 9191 and 113329 were `field` ways of one face, field_way() refused them). 113326 W and 113256 S ceded their whole line
  to another key (113316 E's gate stands on the same point); 112324 W, 116554 S, 116555 S lost every stone in the water; 18534 N|18826 S was a
  land pair left to "the room's kit builders" (kit_client), whom nothing asks on the open world.
- Rule: the seat face's pass lays the seat course. side_frames.seat_way(): a leaf way a storey chooses is a way it frames (a ring's way is the
  ring's gate), whatever its letter or field verdict; one the kit leaves to the client is laid kitless (side_pieces.kitless()). On the land a
  kit_client leaf way is composed as a land way (side_pieces.land_way_course()). A face that ceded its line reads its owner's course
  (side_pieces.ceded_owners(), result `ceded_to`, face_walls() as over_wall). A way's course the water took whole is the land's (its row `land`).
- T8: the warning path T8_seat_unlaid is deleted; a seat whose own record closes and laid nothing is a T8 failure. Ratchet most.unseated 0.
- Measured on a copy of the user's data/world (side stage only): unseated 11 -> 0; T0-T10 0 before and after, frames 0; unproven holds 4 -> 4.
  Seat faces now closed: 29 course, 3 land (water), 1 kit (ceded), 1 model (18534's guardpost); 46 doorless faces read their line owner's
  course (no new pieces). 23 hinges moved.
- Tests: tests/test_leaf_seat.py InstanceBorder (a door on an instance's border: the frame's pass lays its seat course; fails without
  seat_way()), CededLine. NEEDS BAKE. No pictures.

## Capture

Capture rooms: 8044, 96845, 113317
Look from the east at 8044, and from the north at the other two, at the door.
## State 2026-12-17 (old bugs batch 20)

Code complete on main 708a8646f0: the owner bake/side_pieces/side_pieces.py face_walls(), the one writer way_records.set_walls()
(WALLS_BY), side_frames.seat_way(), and facts row face.wall with its three forbids (bake writers, way_records.gd/way_object.gd/way_looks
DEPTHS-wall-hinge, way_object.gd THIN and the hinge "a" fallback), every `known` list empty. WayObject.hinge_of() reads leaf.hinge only
and refusal() refuses a leaf row with no seat. tests/leaf_seat_ratchet.json most.unseated 0 (475 -> 11 -> 0), held by the side stage's
extras() at every bake; `python3 -m pytest tests/test_leaf_seat.py` on main: 29 passed (the Ratchet reads the shipped stamped rows).
Wanted before closing: development pictures of today's main for the three ticket examples, from each way's two rooms at eye height in
daylight: 8044 east (8044:east|97059:west, rivendell-2 / dwarven-council), 96845 north and 113317 north. Pass: the leaf stands in a laid
wall or course on its seat face, not alone in open land.

## Independent review 2026-12-23 · 53801977dd · Stabilize evidence review, Sonnet worker list 00

- reviewer: Stabilize evidence review, Sonnet worker list 00
- model: Claude Sonnet
- day: 2026-12-23
- sha: 53801977dd
- verdict: land
- check: test_leaf_seat.py
- source: storage/topics/stabilize-1223/verdicts-00.md; the named tests ran green on 53801977dd on 2026-12-23
- recorded_by: unregistered

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
