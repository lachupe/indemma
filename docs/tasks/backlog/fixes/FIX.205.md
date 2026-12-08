---
id: "FIX.205"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
legacy_id: "FIX.205"
owner: "unassigned"
landed: "95ac6ad77094 2026-12-04"
asked_user: "2026-12-08 95ac6ad77094 f73647d0fd1e1f08 the user decided 2026-12-08 to skip pictures for these tickets and take them to his acceptance page"
stage: "user"
---

# FIX.205 — Caves placed by rule on steep land stand under the land's surface (Dark Cave +16, cave 13034223 +14, Troll Cave +8)
## Goal and scope

Split out of FIX.86 (findings of 2026-10-07) by night-camera, 2026-10-15. The evening batch's probe found the land's
surface standing well over the floor of three caves placed by rule on steep land: cave:mume:8635837 "Dark Cave"
(+16), cave:mume:13034223 (Goblin-town, +14) and cave:mume:14549253 "Troll Cave" (+8). The probe's log
(storage/captures/combe-miniature/probe/all-miniatures-surface.log) is no longer on this machine. The layout
ledger's audit (archive: tasks/layout-ledger/LEDGER.md (git tag docs-archive-2026-10-21), class k) counts 128 footprint grounds over the land under them
(portals 106, worst 3.18; miniatures 22, worst 12.44 at cave:mume:406831). Whether a cave's floor under the uphill
land shows at all (a cave is drawn as rock with an opening, and its rooms are under rock) is not established.
Likely paths: the cave placement (src/shared/map/layout_placement.gd, the footprint's seat on the land) and the land's
footprint lowering (bake; not to be touched without a bake owner).

## Acceptance

- For each named cave: the land's height over the footprint and the floor's, measured; a verdict whether the
  difference shows (a buried mouth, land through the rock cap) from the default view.
- Where it shows: the cave's mouth stands open on the land, its floor no deeper than the rock it is drawn in.

## Validation

A headless probe over the three caves (and class k's worst, cave:mume:406831); a capture only on the user's request.
Any change to the land's footprints needs the world bake: list it for the integrator.

## Decisions and evidence

A lead only, as in FIX.86: which caves, by how much and whether it shows are not established.

## Handoff / resume

Updated: 2026-10-15 Europe/Berlin
Commit: none (record only)
Implemented: nothing
Validation: none
Next action: daylight shots of 8567, 8437, 8565, 16243 (see "Measured 2026-12-03")
Blockers / unverified: whether it shows
Proposed TODO / changelog text: none yet

## Re-check 2026-11-25 (Cave systems session, cave batch 1)

On main 2c4b988e9 the three caves' fronts (8567 Dried Out Lake, 8437 Trail at a Cave, 8565 End of Trail) show their mouths open in the cliff face at the trail's level, no land over them (rows 8567, 8437, 8565 of storage/tmp/cave-all/batch1-before/sheet.png). Decided: the floor-under-land difference no longer shows from the default or eye view; to shots.

## Verification 2026-11-26: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> All three rooms were shot at night and are almost black, so a cave floor against the land surface cannot be judged. Long yellow line artefacts cross 8437. The ticket has no implementation.

Look at: 8567, 8437, 8565 in daylight from the side; the yellow lines at 8437

Pictures:
- <storage>/ticket-shots/2026-11-26-0419/FIX.205/8567-play-north.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.205/8567-play-south.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.205/8567-overview.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.205/8567-close.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.205/8437-play-north.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.205/8437-play-south.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.205/8437-overview.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.205/8437-close.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.205/8565-play-north.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.205/8565-play-south.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.205/8565-overview.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.205/8565-close.png

Capture rooms: 8567 8437 8565 16243 (the old key named no room)
Capture set-up: #hour 12.5

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (low): handoff says landed/fixed and names main commit 2c4b988e9; BUT stage_note: verification 2026-11-26: failed, se

## Measured 2026-12-03 (Caves lane 4, fix/cave-mouths-wide): does not show; the four are instances

The four caves the probe named are no longer drawn in the world: each is an instance by the user's hand (data/overlays/layout_hand.json),
so none of their rooms stands under the land's surface and no floor can show through it:

- cave:mume:8635837 Dark Cave = space:dark-cave-5, entered north from 8567 Dried Out Lake: an instance (MAPEDIT.60).
- cave:mume:13034223 Goblin-town = space:goblin-town-2 (8438, 8439 beside 8437 Trail at a Cave): the rule's place rejected, its rooms
  added to the instance below it (MAPEDIT.75 round 3).
- cave:mume:14549253 Troll Cave = space:troll-cave, entered from 8565 End of Trail: an instance (no longer a miniature, 2026-10-18).
- cave:mume:406831 = space:a-dank-grotto (16244-16246, west of 16243 A Broad Shelf): an instance (MAPEDIT.55 L7).

What stands on the land is each way in's mouth, and the rule that a mouth's front is not under the land holds for every way in
(tests/entrances_smoke.gd `buried`, `floating`): no recent gate's run lists any of these fronts. The verifier's failure (night shots,
yellow lines at 8437) asked for daylight pictures, not a change: shots of 8567, 8437, 8565 and 16243 in daylight from the side.
No headless numbers were taken (the probe never got a Godot slot); the verdict rests on the hand records above and entrances_smoke.

## Retake 2026-12-07

The verifier could not answer from the pictures (tools/verify_tickets.py apply): no picture shows it: the four 406831 pictures (the worst cave, +12.44) are missing, and 8567/8437 were taken at hour 22, so dark that the land's surface against the cave floor cannot be read (8567-close, 8437-close show only a dark rock mound in a dip)
Missing view: daylight (hour 12): room 406831 play north/south and close; and 8567, 8437 (plus 8565, 16243 as the fix note asks) side view at eye height from the cave mouth looking uphill, showing the land's surface against the cave's floor and rock

## Retake 2026-12-07

The verifier could not answer from the pictures (tools/verify_tickets.py apply): no: unreadable and incomplete. All 8 pictures of 8567 and 8437 are night (the ticket's capture setup is '#hour 22', which overrode noon): uniform dark blue moonlight, no sun, land surface and cave floor/rock cannot be told apart. 406831 (worst miniature, +12.44) has no pictures (the key names no room). No side view at eye height from a cave mouth was taken, which the last retake asked for
Missing view: daylight (hour 12.5, drop the '#hour 22' setup): for Dark Cave (cave:mume:8635837), Goblin-town cave (cave:mume:13034223, rooms 8567/8437) and Troll Cave (cave:mume:14549253): a side view at eye height from outside the cave mouth looking uphill, plus a cross-section side view along the slope, showing the land's surface against the cave's floor and its rock; resolve the room key for cave:mume:406831 and take the same views there

## Retake 2026-12-08

The verifier could not answer from the pictures (tools/verify_tickets.py apply): no picture shows it: the pictures are now daylight and readable, but all 12 are orbit views from above (play/overview/close); the side view at eye height from the cave mouth looking uphill and the cross-section along the slope, asked by both earlier retakes, were not taken (views.txt has no side view for FIX.205), and 406831 and 16243 have no pictures. From above the fronts look open at the trail's level (8567-close: mouth at the cliff foot north of the player; 8437-close: rock-dome mouth on the flat trail; 8565-play-south: mouth in the cliff at the trail's end), but the land's surface against the cave floor uphill cannot be read from overhead
Missing view: daylight (hour 12.5), eye height: 8567 side:north and 8437 side:north (from the trail at the mouth, looking north uphill at the mouth and the slope above it), 8565 side:south (looking south at the mouth in the cliff), plus one cross-slope side view of each (8567/8437 side:east or side:west, 8565 side:east or side:west) showing the land's surface against the cave's floor and rock; resolve the room key for cave:mume:406831 (and 16243, named in the fix note) and take the same eye-height views there
