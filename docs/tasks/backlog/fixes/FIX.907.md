---
id: "FIX.907"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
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

## Decisions and evidence

- Fable, 2026-12-04 (user away): (A) keep the door and give it a seat; not (B) "no leaf where open": a shut door stops the player in MUME.
- Cities, 2026-12-04: the count above. Fable's reading "leaf on the wrong face at depth 0" does not hold for the three examples: their
  rows say kit at 0.6 on every face. The core is one owner for a face's wall; the seat rule goes on top (Coordinator).
- Related round-3 call, the user (verbatim, via the Coordinator, 2026-12-04): "open side, arrow and random exit fog for randoms" for the
  ways to rooms not across. Coordinator's reading (marked as such): such an exit opens its own side's window; where another room's wall
  stands on the very same line, that wall stays and the way is its marker (call A). A door's seat follows the same line rule.

## Handoff / resume

Updated: 2026-12-04 (Cities)
Commit: none
Implemented: nothing; ticket only.
Validation: count only (read on landed main's world).
Next action: name the face.wall owner (Fable with Caves), then slice the side stage (Cities) and the rows plus WayObject (Caves).
Blockers / unverified: the seat per room is read from pictures and code, not probed.
