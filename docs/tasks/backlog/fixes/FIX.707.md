---
id: "FIX.707"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "d1adfe1fc6bb 2026-12-04"
stage: "fixing"
branch: "fix/cave-hand-ways-wide"
stage_note: "verification 2026-12-07: failed, see the record"
---

# FIX.707 — Hand portals with no model: escape-passage 107213 east, jasper-s-tavern 11964 west (entrances_smoke on main)
## Goal and scope

Two hand portals draw no model at their way in: space:escape-passage 107213 east (hand) and space:jasper-s-tavern 11964 west
(hand). entrances_smoke: `Every portal entrance has a model`.

## Acceptance

- Both ways draw their entrance (the hand's model, or the rule's when the hand names none).
- entrances_smoke passes with the row removed from its known list.

## Validation

tools/quick_gate.sh entrances_smoke on a baked world.

## Decisions and evidence

entrances_smoke on origin/main 2026-11-29 and on the s1129j bake: the same two; not from caves/b3-seats. Reported, not failed (BARE_KNOWN_TICKETS) until fixed.

## Handoff / resume

Updated: 2026-12-03 (CET)
Commit: branch fix/cave-hand-ways-wide (its FIX.707 commit)
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: Cause: both ways are `with` rows of ADR 0163 one_house(). 107213 E (hand icon only) is rightly a door of the hut at 107213 N; 11964 W names its own hand model (the stables, MAPEDIT.412) and was dropped, against ADR 0216. Fix: building_fronts.house_of(space, own model) the one key of one house (one_house, lay_all, house_faults front_spaces `double`), hand_model_of() the one reader of a way's own model. entrances_smoke counts a `with` door drawn only where its named front stands a model and the way has no model of its own. Facts row building.one_house.
Validation: test_building_fronts (new test); entrances_smoke in the branch's quick_gate (11964 W NEEDS BAKE).
Next action: land with the package; the land stage (building fronts) must run so 11964 W stands its stables.
Blockers / unverified: 11964 W unverified until the bake; the stables' seat (along the tavern's land) not seen in a picture.

## Verification 2026-12-07: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no for 107213 east: no model stands at the escape passage's way in. The east side of 107213 shows only giant tree trunks, a cobweb and the low stone wall (107213-side-east, 107213-close, 107213-play-east), and the flat brown square east of the wall is a ground patch, not a model. The only hut stands north-west of the room. 11964 west is right: the stables stand at the way in (11964-side-west).

Look at: room 107213, the east side at eye height in daylight: a model must stand at the escape passage's way in

Pictures:
- <storage>/ticket-shots/shots1207-r0/FIX.707/107213-play-east.png
- <storage>/ticket-shots/shots1207-r0/FIX.707/107213-play-west.png
- <storage>/ticket-shots/shots1207-r0/FIX.707/107213-side-east.png
- <storage>/ticket-shots/shots1207-r0/FIX.707/107213-side-west.png
- <storage>/ticket-shots/shots1207-r0/FIX.707/107213-overview.png
- <storage>/ticket-shots/shots1207-r0/FIX.707/107213-close.png
- <storage>/ticket-shots/shots1207-r0/FIX.707/11964-play-east.png
- <storage>/ticket-shots/shots1207-r0/FIX.707/11964-play-west.png
- <storage>/ticket-shots/shots1207-r0/FIX.707/11964-side-east.png
- <storage>/ticket-shots/shots1207-r0/FIX.707/11964-side-west.png
- <storage>/ticket-shots/shots1207-r0/FIX.707/11964-overview.png
- <storage>/ticket-shots/shots1207-r0/FIX.707/11964-close.png
