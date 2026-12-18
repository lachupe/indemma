---
id: "FIX.957"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "gate"
branch: "fix/957-storey-off-land-1217"
assignment: {"session": "bd5b4bb8-3ae3-5b43-b4f3-73012f7f6485", "machine": "archalpha", "started": "2026-12-18T05:03:27Z"}
---

# FIX.957 — Open sides of model-building rooms whose kit pieces stand on another floor (storeys, cellars, towers)
## Goal and scope

Found while building FIX.951 slice B (2026-12-06): `tools/side_closers_census.py` on main's baked files counts 31 open sides of
rooms under a building model. Nearly all are `own_off_line`: the room's own kit pieces exist but stand at another floor than
the room is drawn at (storeys, cellars 6169 and 9175, towers 17767-17769 and 14410); also 18761 S held as `stretch` and 18548 E
partly closed. Not the held-"model"-unseen class FIX.951 removed. Find the one owner of the floor a model room's kit pieces
stand at and make it agree with the room's drawn floor.

Fact and owner: find with `tools/facts.py who` (side pieces' floor vs the room's drawn floor); a new row if none.

## Acceptance

- Every side of a room under a building model is closed at the room's own floor, by a rule the side bake proves (T0-style).

## Validation

Rule test, quick_gate, a coordinator bake, side_closers_census shows no own_off_line on model rooms; views 6169:eyes:0,
9175:eyes:0, 17768:eyes:0, 14410:eyes:0.

## Decisions and evidence

Census notes: <storage>/tmp/951/worker-b.md.

## Handoff / resume

Updated: 2026-12-17 CET
Commit: branch fix/957-storey-off-land-1217 (Refs: FIX.957)
Implemented: the world's part. spaces.off_land() is the one answer to "is this room off the land?" (fact room.off_land): a story
storey, or a drawn floor half a storey or more off its floor (a land room aside). The 27 storey-0 rooms of heights.json drawn a storey
over or under their land (6169, 14411, 17767-17770 among them) are no longer laid by the land pass on height_fine;
side_frames.world_storeys() lays their kit on their own floor (spaces.off_storeys()). The side plan reads the same rule from the
found lifts (dry run: plan and final name the same 120 rooms). The storey-only side_frames.off_storey() is gone.
Validation: rule tests in tests/test_side_frames.py; dry run over heights.json; quick_gate. No bake.
Next action: coordinator bake, side_closers_census (own_off_line on 6169, 14411, 17767-17769), views 6169:eyes:0, 17768:eyes:0,
14411:eyes:0. Then the frame rooms: 9175 and 14410 are not world rooms (no heights.json row), nor 18761 S and 18548 E; their
own_off_line has another cause, not touched here.
Blockers / unverified: the bake and the census; the frame rooms above.
