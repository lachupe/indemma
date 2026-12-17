---
id: "FIX.768"
kind: "fix"
status: "done"
priority: "P2"
area: "presentation/houses"
renamed_from: []
owner: "unassigned"
landed: "62ba87491e16 2026-12-09"
stage: "shots"
branch: "fix/building-walls-768"
stage_note: "landed 2026-12-09; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.768 — A neighbour house room seen from inside draws its house model inside the room's white walls: the house drawn twice (110566, 110630)
## Goal and scope

Seen 2026-12-01 on main after package 3 (s1130l, the elven street houses), pictures storage/cities-icons/after-elven-1201/out
(ae-110566-orbit.png, ae-110630-orbit.png; also in the branch trial, storage/tmp/no-model-fronts/after-elven/h110566-front.png).
The Grey Havens street's house rooms The Wavecrest Tavern 110566 and Well-kept House 110630 stand side by side. Standing in one, its own
house model hides and the room is drawn cut open (correct), but the other is drawn as a closed room with white walls AND its whole
elven house model (roof and all) standing inside those walls: the house is drawn twice, once as the room's shell and once as the model.

Wanted: one drawing per house room. When a house room carries a house model, the model is its outside; a neighbour seen from inside
draws either its model or its room shell, never both (likely the rule that shows a neighbour's shell from inside does not check
for a house model on that room). Find the cause class first (every house-model room next to another house room), not a 110566 fix.

## Acceptance

- From inside 110566 the neighbour 110630 shows its elven house model or its shell, not both; the same from 110630.
- The same holds for every pair of adjacent house-model rooms (a census or a rule test).

## Validation

A smoke on the rule (a house-model room next to the viewed room draws one thing); tools/quick_gate.sh; captures 110566 and
110630 orbit 180 0.9 25.

## Decisions and evidence

- 2026-12-01 the Cities Icons session, from the after-landing pictures. Not designed; a client drawing rule.

## Handoff / resume

Updated: 2026-12-01 CET
Commit: none
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: nothing
Validation: none
Next action: find the rule that draws a neighbour's shell from inside
Blockers / unverified: none

### Slice lane5a (2026-12-03, branch fix/lane5a-towns): cause found, not fixed here (a bake change inside side_pieces.run())

Not the client's neighbour-shell rule: with the body in 110566 a headless probe shows 110630's room view with every wall shell
hidden (`MapWindow.turf_walled()` true, `EdgeLayer.under_model()`), and no room-wall mesh in its rectangle, only its own
`TurfModel`. The white walls are the bake's kit walls under a building model (side_pieces header `inside_only`, MAPEDIT.971),
drawn by `SideKitDraw` and shown by `InsideOnly.shows()` while the body stands in a room of the wall's list. Those lists are
unions: `side_small.whole_buildings()` joins "any side between two model rooms", and `side_frames.inside_only()` /
`side_small.union_rooms()` join every list that holds two rooms, the party wall 110566|110630 included. Two neighbouring
houses with different models (Elven_House.glb, Elven_Cottage.glb) become one building, so in 110566 all of 110630's kit
walls show round 110630's model, whose lid (its own) is not taken off. The class: every pair of adjacent rooms that carry
different house models.
Proposed fix: one building = the rooms under one model (the model's identity, as MapRoof's lid groups them), never joined
through a shared wall's list; the shared wall itself keeps both rooms (each sees it from inside). `whole_buildings()` is
called inside `bake/side_pieces.py run()` and the change needs a bake: outside lane 5A's limits. To the owner of
side_pieces run() (Cities S3). Evidence: <storage>/wide-1203/lane5a-STATE.md.
Slice 1 (2026-12-04, fix/building-walls-768): the cause was the bake's, not the client's: the header's `inside_only` lists grew each kit wall
under a building model to "its whole building" through every edge between two model rooms (a party wall with no exit too) and again through
any list naming two rooms, so 110566 and 110630 were one building and each house's kit walls stood round the other's standing model.
One owner now, side_small.building_of() (fact building.rooms): a building is the model rooms joined by a WAY (MapBuildings.key_of()'s cluster),
over the whole edge table; union_rooms() takes it, whole_buildings() and the frames' storeys pass it, side_frames.inside_only() joins nothing.
Forbid: union_rooms( without building_of. Rule tests and the header check: tests/test_building_rooms.py.
Measure (side stage on a world copy, release map, base 0c85ac518 vs branch): 983 lists, 123 changed (90 shrink, 33 grow: three buildings whose
rooms a way joins, now one list each); 110566's own walls [110566, 110630] -> [110566], the party wall keeps both; lists reaching into another
building 90 -> 0; T0-T10 0 on both, unproven 4 on both (FIX.799's). Waits for the bake (header inside_only); no capture taken.

## Verification 2026-12-07: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/FIX.768/2026-12-07-110566-play-north.png
- <keep>/finds/after-pictures/FIX.768/2026-12-07-110566-play-south.png
- <keep>/finds/after-pictures/FIX.768/2026-12-07-110566-overview.png
- <keep>/finds/after-pictures/FIX.768/2026-12-07-110566-close.png
- <keep>/finds/after-pictures/FIX.768/2026-12-07-110630-play-north.png
- <keep>/finds/after-pictures/FIX.768/2026-12-07-110630-play-south.png
- <keep>/finds/after-pictures/FIX.768/2026-12-07-110630-overview.png
- <keep>/finds/after-pictures/FIX.768/2026-12-07-110630-close.png

## Acceptance 2026-12-08: broken

The user's words (tools/accept.py, 2026-12-08-2309.json):

> still the same, white, double walls

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (62ba87491e 2026-12-09 Bug hunt 2026-12-09: the tickets the lanes finished); not re-verified by picture.
