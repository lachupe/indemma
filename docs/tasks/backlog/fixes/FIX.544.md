---
id: "FIX.544"
kind: "fix"
status: "done"
priority: "P1"
area: "bake/sides"
renamed_from: []
owner: "unassigned"
closed: "2026-11-18"
---

# FIX.544 — Light-green torn-ground ribbons along steep land steps
## Goal and scope

Light-green, torn, twisted sheets of ground ("ribbons") stand up along steep new edges, seen at eye level. Seen at the Scary
valley (MAPEDIT.850, landed m1115az): along Edge of the Valley 2736's south and east sides, between the valley's height steps,
and on 2783's north edge beside its rock band. Pictures: arch storage/ticket-shots/1116-m1115az/MAPEDIT.850/2783-close.png,
2783-play-east.png; storage/tickets/MAPEDIT.850/2736-frontS.png, 2736-frontE.png. Find the cause and fix it at the source.

## Acceptance

- No ribbon at 2736, 2733, 2783 at eye level; none at other steep edges.
- A check that forbids the cause (a rule, not a room).

## Validation

Picture-only previews while iterating (no --verify); quick_gate once at the end.

## Decisions and evidence

Ruled out (2026-11-16, captures in storage/tmp/preview-mume3d-ribbons/capture):
- A general steep-walk artefact: no ribbons at three steep walked steps far from Scary with no hand cliffs
  (4950->4951 Weathertop, 118877->118878 Cleft in the Hills, 13881->13882 Wandering Roots).
- Hand cliff sides as such: none at 113176 (MAPEDIT.234 north cliff) or 118572 (south cliff).
- 2736's own bank band: tools/room_nodes_probe.gd lists no band strip in 2736 (SideKindBands.bank() is the only band that
  makes ground-coloured strips; 2736's sides draw stones and grass only).

Found on the way (a real class bug, fixed in this branch's WIP commit, NOT yet proven to be the ribbons' cause):
- tools/side_kinds.py, bake/readings_sides.py, bake/side_facts.py and bake/face_kinds.py loaded rooms with
  room_reading.load(), MMapper's cells: every room the hand layer MOVED had its sides measured at its old place (2736's
  south side read "open/hills, drop 0.0", its old neighbour 2735's, and became a bank). The fix: room_reading.load_drawn()
  (client_spaces() + the drawn cell, MMapper's kept as `mmapper`), used by those four. On the released land of m1115az it
  changes 1297 sides of 1075 rooms (all hand-moved rooms' sides): needs a land bake and a look before it lands.
  Still to add: a test that the side stages stand rooms where drawn (monkeypatch client_spaces), and a forbid check
  (no room_reading.load() in the side stages).

Found (2026-11-16, second worker): the ribbons are the baked earth banks (side_pieces.bin "mound" pieces drawn by
src/runtime/world/bank_mesh.gd, SideDraw's "Side_bank" mesh a tile). A capture with only those meshes hidden showed no ribbon at
2736 or 2783 (storage/tmp/ribbons/nobank2); hiding the client's own bank band (SideKindBands.bank()) changed nothing (nobank).
BankMesh laid the bank on the pieces' own z blended by distance, never on the land: where a run's pieces sat now on a step's top,
now at its foot, the blend stood as a twisted grass-coloured sheet over the foot and through the top. Not cuts.bin: 2736's cliffs
carry no cut at all (the only cuts near are 2616's mouth pocket).

Fix (map-wide, client only, no bake for it): BankMesh.build() takes the land (`land`, SideDraw.bank_land(): GroundHeight.land_at_point,
the triangles the terrain draws) and stands every vertex on it, LAND_SINK (0.2, the bake's mound bury) under it so a bank's look on
level land is as approved; a piece on land steeper than RoomBands.STEEP_BANK (the room bands' own bank rule) has no cap, the chain
tapering to it as to an end. Local frames' tiles (no land field) keep the pieces' estimate. Rule test: tests/earth_bank_smoke.gd
check_step() (a run over level land and on along a steep step: nothing over the land past CAP, nothing under past the skirt,
nothing over steep land); it fails on the old code (6.1 over, 5.8 under). Probe after the fix: every Side_bank vertex round Scary
within 0.42 of the land.

load_drawn: tests/test_side_stages_drawn.py (load_drawn stands a moved room at its drawn cell, MMapper's kept; the four side stages
never call room_reading.load()). Pictures of three moved rooms (8244, 4609, 7538) against the release sides: same but a few more
boulders at 8244 (storage/tmp/ribbons/base vs close3).

Earlier candidate (ruled out): the land's own cut faces (cuts.bin: side 2013, join 426, lip 163, portal 34 in the m1115az bake),
which the client draws as near-vertical faces; a cut line wandering over already-steep ground would stand up as a twisted
sheet. Next: read cuts.bin round 2736/2783 (bake/surface_cuts.py make_cut(), the client's reader in
bake/ground/near_window.gd) and see whether the ribbons sit on cut lines; a preview with the cuts off there
decides it. The pale torn slabs beside the cave mouth at 2616 (2783-close) look like the mouth pocket's cut faces
(bake/mouth_land.py): the entrances work's (FIX.538), unless the cut faces turn out to be the common cause.

## Handoff / resume

Updated: 2026-11-16 CET
Implemented: BankMesh on the land + steep rule (client); room_reading.load_drawn() in the four side stages (bake: sides)
Validation: earth_bank_smoke, test_side_stages_drawn; captures storage/tmp/ribbons/{fix2,close2,close3} (off screen)
Remaining (not this ticket): a bank's grass tone (BankMesh.GRASS, fixed) is paler than the Scary valley's olive land, so a low
bank on gentle land there reads as a pale patch (north of 2736); the 2616 mouth pocket's faces are the entrances work's (FIX.538).

## Verification 2026-11-17: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> The light-green torn sheets are still there: at 2736 a jagged pale-green sheet east of the track and one north of the figure (extra/2736-play.png, 2736-playE.png), at 2733 a pale-green ribbon beside the figure and at the wall (extra/2733-playE.png), and the ticket's own rooms show them too (FIX.544/118878-close.png and 118878-play-south.png, a pale-green strip along the step; 13882-play-north.png). The same pale worm-like sheets stand in extra/118575-playE.png and extra/118877-playE.png. Pictures: storage/ticket-shots/1117-m1115bb.

Pictures:
- <storage>/ticket-shots/1117-m1115bb/FIX.544/4951-play-north.png
- <storage>/ticket-shots/1117-m1115bb/FIX.544/4951-play-south.png
- <storage>/ticket-shots/1117-m1115bb/FIX.544/4951-overview.png
- <storage>/ticket-shots/1117-m1115bb/FIX.544/4951-close.png
- <storage>/ticket-shots/1117-m1115bb/FIX.544/118878-play-north.png
- <storage>/ticket-shots/1117-m1115bb/FIX.544/118878-play-south.png
- <storage>/ticket-shots/1117-m1115bb/FIX.544/118878-overview.png
- <storage>/ticket-shots/1117-m1115bb/FIX.544/118878-close.png
- <storage>/ticket-shots/1117-m1115bb/FIX.544/13882-play-north.png
- <storage>/ticket-shots/1117-m1115bb/FIX.544/13882-play-south.png
- <storage>/ticket-shots/1117-m1115bb/FIX.544/13882-overview.png
- <storage>/ticket-shots/1117-m1115bb/FIX.544/13882-close.png

## Rework 2026-11-17 (branch fix/separators-marsh)

What was left: still the baked earth banks (BankMesh, SideDraw "Side_bank"); a capture with only them hidden shows no sheet at 2736
east of the track (storage/tmp/ribbons/f544z). Their vertices lie on the land now (within 0.42), but the pieces stood on hillsides of
0.2 to 0.6 rise a unit (probe: 2736's east pieces 0.22-0.49, 2733's 0.30-0.47 over 2 units), where a 0.4-0.8 mound in the fixed pale
grass reads as a torn sheet; the 0.7 steep rule (the room bands' STEEP_BANK) let them stand.
Fix: BankMesh.STEEP 0.25 over STEEP_REACH 2.0: a mound piece on land rising 0.25 a unit or more has no cap (a bank is a rise on
near-level land; on a hillside the land is the bank), the chain tapering to it. Rule check: earth_bank_smoke "a bank on a hillside
shows nothing over the land". With FIX.546 on the same branch (no bank from the field, road, scrub or wood tables), the verifier's
views: storage/tmp/ribbons/f544b and f544c (branch) against ticket-shots/1117-m1115bb (landed): the sheets at 2736 (both),
2733, 118878 (close and south) and 13882 are gone; 118575 and 118877 in f544d.
Still there by the rule: a low bank on near-level land (118878 close, upper right, slope about 0.1) lies flat but in BankMesh.GRASS,
paler than this land; if the user counts that too, the next step is the bank's tint from the land's own colour (a new ticket).
