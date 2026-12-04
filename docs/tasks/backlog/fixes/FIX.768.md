---
id: "FIX.768"
kind: "fix"
status: "open"
priority: "P2"
area: "presentation/houses"
renamed_from: []
owner: "unassigned"
stage: "gate"
branch: "fix/building-walls-768"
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

Slice 1 (2026-12-04, fix/building-walls-768): the cause was the bake's, not the client's: the header's `inside_only` lists grew each kit wall
under a building model to "its whole building" through every edge between two model rooms (a party wall with no exit too) and again through
any list naming two rooms, so 110566 and 110630 were one building and each house's kit walls stood round the other's standing model.
One owner now, side_small.building_of() (fact building.rooms): a building is the model rooms joined by a WAY (MapBuildings.key_of()'s cluster),
over the whole edge table; union_rooms() takes it, whole_buildings() and the frames' storeys pass it, side_frames.inside_only() joins nothing.
Forbid: union_rooms( without building_of. Rule tests and the header check: tests/test_building_rooms.py.
Measure (side stage on a world copy, release map, base 0c85ac518 vs branch): 983 lists, 123 changed (90 shrink, 33 grow: three buildings whose
rooms a way joins, now one list each); 110566's own walls [110566, 110630] -> [110566], the party wall keeps both; lists reaching into another
building 90 -> 0; T0-T10 0 on both, unproven 4 on both (FIX.799's). Waits for the bake (header inside_only); no capture taken.
