---
id: "FIX.94"
kind: "fix"
status: "done"
priority: "P2"
area: "bugfix"
legacy_id: "FIX.94"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1440-1444"
landed: "d10b4f147166 2026-12-17"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.94 An angular shard at the elven gate's right jamb

## Current triage

Elven gate shard remains described only; current focused reproduction required.

Evidence: ["TODO.md:1440 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1440–1444

- **FIX.94 An angular shard at the elven gate's right jamb** (F S · U M · I S · C M) *the off-screen pictures of
  2026-10-08 (14-wallkit-elven-e, Inside the Grey Havens 1607, eyes east); not chased*. A pale triangular facet
  stands out of the wall between the gate's right pilaster and the wall beside it. Nothing else stands there: the
  side holds four half walls and the `DoorArch` (assets/wallkits/elven/gate.glb), so the facet is in the gate's own
  mesh (a Meshy model). Lead: look at the model's right jamb in Blender; a stray or flipped triangle.

## Handoff

### 2026-10-15 night-places (branch night/places): the mesh is clean at its ends; diagnosis, no fix

**The mesh (scan of the GLB's triangles, welded by position, without Blender):** in assets/wallkits/elven/gate.glb
(2,410 triangles, mirrored front to back) nothing stray or flipped stands at either end: the end caps at x = +-2.19 are
flat (normals +-x), alike on both jambs; the only fold there is a zero-area pair (triangles 1121, 2324 at 2.19, 3.69,
z 0), which draws nothing. Its 18 fins (triangles hinged by one edge, two edges open) are under 0.013 m2 each and
all inside the opening (|x| < 0.9). gate-open.glb (now used at 1607: the door is open) has 20 fins under 0.04 m2, the
largest at the pilaster heads (|x| 1.1-1.7, y 3.5-4.2), and one loose triangle (597 and its mirror 1399, at 1.3, 4.0),
too small for the record's facet.

**Where it stands (headless build of Inside the Grey Havens 1607, east side, the view's frame):** the gate (DoorArch,
x 7.3..8.7, z -2.2..2.2, 4.4 tall) is 1.4 deep where the elven walls are 1.0 (x 7.5..8.5) and 4.15 tall; the half
walls beside it end at z +-2.0. So at each jamb the gate stands 0.2 proud of the wall's room face, overlaps the half
wall 0.2 along the side and rises 0.25 over it: the gate's end cap and the half wall's end and relief cross inside
each other there. That crossing, seen at a slant with the cap's pale texture, is the likely "angular shard"; it is
not proven without a picture.

**Proposed fix (not made: it changes what is drawn on every elven gate and wants a look first):** fit the gate to the
wall's depth (scale the DoorArch's depth by 1.0/1.4 where the kit's wall is 1.0 deep), or end the half walls at the
gate's end (2.2) rather than 2.0. Next: a picture of 1607 eyes east when the user asks for one (the 2026-10-08 one was
14-wallkit-elven-e), then one of the two.

## Note 2026-11-17 (ticket housekeeping)

Legacy import; needs one look at a picture of the place before closing; pictures are not allowed at present. Status unchanged.

Capture rooms: 1607

## Verification 2026-12-01: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> The elven gate on 1607's east side still stands proud of the wall on the room side, its white jamb ends overlapping the half walls with a stepped sliver at the north jamb; the note says only a diagnosis was made, no fix.

Look at: room 1607, a close view of the east gate's two jambs where they meet the half walls

Pictures:

## Handoff 2026-12-17 (branch fix/94-elven-gate-jamb-1217)

Cause: the side stage (bake/side_pieces/side_kits.py table()) laid every kit doorway piece whose file starts with "gate" at
its own depth (scale 1.0 across), while the kit's walls are laid at FACE_DEPTH a face back to back. The elven gate and
gate-open models are 1.4 deep (z -0.7..0.7) in a wall 1.0 deep (0.5 a face), so the gate stood 0.2 proud of both faces and
its end caps crossed the half walls beside it: the verifier's "stands proud of the wall on the room side ... a stepped
sliver at the jamb". The same held for the dwarven, mannish, numenorean, timber and the cave kits' rock mouth.
Fix: one rule at the owner, side_kits.doorway_depth(): a doorway piece keeps its own depth where it fits, else it is
squeezed to reach no further from the side's line than a face of its kit's wall (its folder's wall, else the cave kits'
template wall). Facts row side.doorway_depth; tests/test_side_kits.py DoorwayDepth (synthetic boxes, and every shipped
kit's doorway model). Needs the side stage's bake; then a close look at 1607's east gate jambs.

### Slice 2 2026-12-17 (review HOLD answered; FIX.1199 merged in)

The review held the squeeze by the larger reach: it crushed off-centre models (troll gate z -2.76..0 went to depth 0.140 and
stood wholly on one face, 0..0.39 local, a notch on the other; dwarven gate-ruined z -0.70..1.99 went to 0.251, reaching
0.18 and 0.50), and the look gates dropped from 1.0 to 0.5. Now side_kits.doorway_fit() owns how the laid doorway piece
stands in depth: (1.0, 0.0) where its box already lies within its wall's span (FACE_DEPTH of the wall's depth each side of
the line); else its box's middle is moved onto the line (shift, laid as the piece's v in way_piece(): the record's x, y the
game already draws) and it is squeezed to the wall's whole depth only where still deeper. Troll gate: depth 0.2806, shift
0.387, laid -0.387..0.387 (its wall is 0.774 deep); gate-ruined: 0.3717, shift -0.240, laid -0.5..0.5; elven 0.7143 as
before; look gates 1.0 as on main. side_kits.reach_of() (fact doorway.reach, FIX.1199) reads the shift, so a hidden door's
cover follows the moved gate. Tests: DoorwayDepth (made-up boxes, every kit's gate model, the laid piece's pose on either
face), test_face_cover reach cases for the troll gate and gate-ruined. Open beside it (ADR 0403's follow-up, not this
ticket): the wall beside a doorway is its owner's half plus a 0.15 lining, so the gate still stands past the lining face.
Needs the side stage's bake; then a close look at 1607's east gate jambs.

### Slice 3 2026-12-17 (package bake1217p red: preflight sides, Ruin_Doorway_Mannish)

doorway_fit() guessed the wall from the doorway file's folder ("<folder>/wall", else "<folder>/template-wall"), and table()
fitted only files named gate*: the mannish_ruined kit's doorway (props/meshy-desolation-models/Ruin_Doorway_Mannish) lies in
a folder with neither, so reach_of() failed (FileNotFoundError), while table() left it at FACE_DEPTH. Now the wall comes from
who lays the piece: side_kits.doorway_walls() maps each doorway file to the wall of the kit that lays it (files or variants
gate, gate_open, gate_rock; kits by name, the first wins where kits share a file), else of the pack (its template wall for
its way_files), else of the look whose drawn gate it is (look/<look>/wall, LOOK_WALL_DEPTH). side_kits.doorway_piece()
(in that map, or a look's built gate) is the one test table() uses; reach_of() and way_piece() read the same doorway_fit().
kit_face.WALL_FILE folded into wall_kits.PACK_WALL (the mirror of wall_kits.gd WALL_FILE). Fit changes against slice 2: Ruin_Doorway_Mannish depth 0.5 on main
(failing on slice 2) -> 0.7143, shift 0 (z -0.7..0.7 laid -0.5..0.5 in Ruin_Wall_Mannish_Run's 1.0); the timber look's
drawn gate (wallkits/timber/gate) 0.4286 -> 0.5 (its wall is the look's built wall, 0.7, not timber/wall.glb, 0.6). Every
other doorway file unchanged. Shared gate files keep one header depth per mesh: elven/gate-open is fitted to the elven wall
(1.0) also where elven_house (0.6) or elven_house_ruined (0.66) lays it, as before. Tests: DoorwayDepth on kit-laid walls,
DoorwayWallIsItsLayers (a synthetic ruined kit whose doorway sits in a folder with no wall). Open beside it: since ADR 0403
the wall a gate stands in is its owner's half plus a 0.15 lining, not +-half the module depth; that span change is FIX.1195,
not this ticket.

## Retake 2026-12-19

The verifier could not answer from the pictures (tools/verify_tickets.py apply): no picture shows the elven gate or its right jamb: 1607-close, play-north, play-south and overview show only the street and the city wall on the east (with a second wall stretch standing inside it), seen from high above; no gate is in view
Missing view: room 1607, the east gate, close at eye height from inside on the gate's right jamb (and from outside)

## Independent review

Reviewer: a fresh reviewer, third round, 2026-12-17. Judged SHA: 3704ec55af. It contains the landed commit d10b4f1471. Verdict: LAND. Original: <storage>/ticket-analysis-1216/gate-94-r3-review.md.

## Retake 2026-12-24

The verifier could not answer from the pictures (tools/verify_tickets.py apply): No picture shows the elven gate's right jamb close at eye height: 1607-play-north, 1607-play-south, 1607-overview and 1607-close are all high aerial/overhead views of the town, and 1607-close only shows the dark gate/wall from above at the right edge, not the jamb close-up from inside or outside that the previous retake asked for. The angular shard at the elven gate's right jamb cannot be judged from these views.
Missing view: room 1607, the east gate, close at eye height from inside on the gate's right jamb, and the same jamb from outside

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
