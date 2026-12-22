---
id: "FIX.896"
kind: "fix"
status: "superseded"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
superseded_by: "FIX.1241"
closed: "2026-12-21"
---

# FIX.896 — A lone stone arch at Bree 117667 north (a portal into the Grand Hall of Eriador): a way's frame drawn where its side does not close
## Goal and scope

The laptop's view of 117667 (Bree, 117667 N | 119463 S; storage/dev-1204/fix833/) shows a lone stone arch where no wall closes the side.
Cities found that the side stage lays nothing there: no pieces and no entrance row, on main and on wide2/cities. The rule wanted is "a way's
frame stands only where its side closes". Cities applied it in the side stage; the client needs the same rule at its one owner.

What the records say (main 570a0b780): the edge is a portal (way_kind portal) into space:grand-hall-of-eriador, entrance_model "inn",
piece "window", portal.front "". It carries `doorway` {piece "gate", kit mannish}, and both faces' `wall` is "kit". The sides row has
frame kit_gate (WaySides.frame_of(), from edge.doorway) and drawer "model:space:grand-hall-of-eriador", so WayObject should draw nothing there.
Not the client's PlaceFronts (portal.front is empty) and not RoomArches (edge.arch is null). Still to name: the client code that stands the
kit's gate piece on this side (a kit wall's doorway in the room's wall build, from face wall "kit"), or the entrance model's own frame.

Fact and owner: way.side (WaySides.frame_of / drawer_of); the side's closing is the side stage's (Cities)

## Acceptance

- A way's frame (kit gate, arch) stands only where the side closes (a wall or face the side stage laid); an open side shows none.
- One owner reads "the side closes" for the client's frame; a contract check forbids a frame on an open side.

## Validation

A headless probe of 117667's view: no gate piece under its north side; town_sides_smoke or a new check.

## Decisions and evidence

Coordinator relay from Cities, 2026-12-04. Caves read the records; filed for round 3 (not in wide2/caves: the drawing owner is not yet named).

2026-12-20, regenerated prototype only. First trial showed a working leaf in a low wall with a gap to the upper storey. c2274ff553 replaces this course from the plan and the recorded door window. Compare storage/bree-tap1/hall.png to storage/bree-fit1/hall.png and hallback.png. Closed and open commands worked both ways. Check the arch outline against its rectangular lintel.

## Handoff / resume

Updated: 2026-12-04 (Europe)
Commit: none
Implemented: nothing yet
Validation: none
Next action: probe 117667's built view (one Godot) for the node that holds the arch and its builder; then put the closing rule at that owner
Blockers / unverified: which code draws the arch

## State 2026-12-17 (old bugs batch 19): the arch is the words' archway prop, not a way's frame

Probe of today's main (5db47d5c9; tools/room_nodes_probe.gd --room=117667, headless; log <storage>/ticket-analysis-1216/probe-896.log):
the north side (beside 119463, the portal into space:grand-hall-of-eriador) holds no gate, arch or frame piece; the room's only
arch is `Props/archway` (kind archway, procedural, 2.38 x 3.4 x 0.7) at (-4.7, 0.25, 4.7) turned 180, the south-west quarter by
the road south (Hill Road Passage 117666). It is the word rule `archway-desc` (data/props/rules.json): the room's words are
"A large wooden archway marks the entrance to the Westhill". So the lone arch of the 12-04 picture was the room's own archway
prop, placed along a way (`along_way`, `place: quadrant`), not a way's frame on an open side; and since 2026-12-09 ("Sides: a
city's walls, gates and entrances are the bake's as any side") the side stage is the one drawer of city sides.
Still to see: one picture of today's main at 117667 from above, facing north (the whole room and its four sides): no frame on the
north side; where the archway stands. Two look questions the picture may raise, outside this ticket's class: the words say
"wooden" while the `worked` appearance draws stone (the archway kind has no timber appearance), and the archway stands in a
corner rather than over the entrance it "marks". If the picture shows no frame on an open side, close FIX.896 as not this bug
and file the archway's look as its own ticket if wanted.

## Superseded 2026-12-21 by FIX.1241

The lone arch at 117667 is the archway-desc prop that the never-a-single-archway rule covers. Audit 2026-12-21, reviewed by Fable.
