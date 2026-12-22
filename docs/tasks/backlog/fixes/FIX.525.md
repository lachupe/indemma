---
id: "FIX.525"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-28"
---

# FIX.525 — Bridges flicker again: the deck and the bake's bridge strip at one height (1196 On a Small Bridge)
## Goal and scope

The user, 2026-11-15, on On a Small Bridge 1196 (two logs over a river, the Lhun valley), with a picture: "Never ending issue -
why is this bridge flickering ALL THE TIME". Picture: `keep/finds/user-pictures/2026-11-15-small-bridge-1196-flicker.webp`
(in keep/, beside the repo).

The same complaint, ticket after ticket: MAPEDIT.214 ("this bridge is flaking all the time"), MAPEDIT.413 ("drawn twice or
something"), FIX.378 (Mighty Tree Bridge drawn twice), FIX.293 (bridges flake where the deck meets the ground; done), FIX.491
(one owner per bridge: a model or the generic deck). Each was fixed per case or per drawer, and the user finds the next one. By
AGENTS.md principle 1 this ticket removes the class.

What the picture shows: the deck's whole top is mottled in two tones (plank brown and a lighter ground tone) in large patches
that move with the camera. That is two surfaces at one height fighting (z-fighting), not a texture. The panel says "Drawn: read
from the room's words: a log · log bridge · bridge" and "Missing: two medium sized logs tied together". So the room is read as
several bridge things, and none of them is the two tied logs the words describe.

Lead to check first (not verified): the bake makes a bridge room a surface "strip" (bake/surface_plates.py, `bridges`, kind
"bridge"), and the client builds a deck (src/runtime/rooms/bridge_model.gd / ObjectBridges.build_bridge()) whose top is the walk.
If the strip's top is also at the walk, the two fight across the whole deck. FIX.293 lowered only the land beside the deck, not
the strip under it.

## Acceptance

- Exactly one surface is drawn at a bridge's walk height. Every other surface under the deck (the strip, plates or land) is at
  least a fixed clearance lower, or not drawn. One owner per bridge's walking surface, as FIX.491 did for models.
- A rule test over every shipped bridge and deck room: no two drawn surfaces within the clearance of each other under the deck,
  in bake and client. Count the bridges that break it before and after; the after count is 0, held as a ratchet at 0.
- 1196 is drawn as its words say: two logs tied together over the river (a log-bridge look), not a flat plank slab. If no such
  look exists, that is a model or look row, separate from the flicker.
- MAPEDIT.214, MAPEDIT.413 and FIX.378 are closed by this class fix, or say why not.

## Validation

The rule test and count; quick_gate. After landing, tools/verify_tickets.py capture of 1196, the rooms of MAPEDIT.214 and 413,
and a few other bridges, with two camera angles each (flicker shows only as patches that differ between angles).

## Decisions and evidence

Filed from the user's picture; the strip-under-deck lead was wrong. Measured 2026-11-20 (main 37ac64b8d) with
`tools/deck_surfaces_probe.gd` (every face turned up lying within 0.03 of another over the same point, every view near the room):

- The cause of the whole-deck mottling: the deck's OWN look. 1196, 116166 (FIX.378 / MAPEDIT.413) and 902 (MAPEDIT.214) are all drawn as
  the one-trunk stand-in (`trunk`, ObjectBridges.build_trunk()): its bark's section was clamped flat at the walk (y 0) and its worn walk
  box laid its top at y 0 too: 176 faces of two materials (bark, worn wood) at one height, the two tones of the user's picture. No bake
  strip or plate is drawn under a deck (the bake's `bridges` plate is a land-shaping record only); the land under 1196's middle is 3 to
  5 under the walk.
- The same class in other looks (tests/deck_one_walk_smoke.gd, every look and deck kind built as the game builds it, straight and turned):
  11 of 71 decks broke it on main: trunk, stone_piers (end piers' tops at the slab's), web and web turned (strands crossing at one height),
  drawbridge and its rotten look (iron straps 0.016 over the planks), and the waterfront looks turned (pier, elven_pier, jetty,
  pier_ruined, ship_deck: build_turn() built 12- and 16-wide arms at the bridge's 7 apart, overlapping at the corner).
- The land at the walked ends: the bake's ramp (water_verdict._ramp(), bridges_under._envelope() and rest_ends()) brought the land up to
  the deck's very top on the cell's rim: land at the walk under the deck's last unit or two at each end, 67 of the 74 bridges of the
  shipped bake (and FIX.293's own test expected it).

The rule: a deck has one walking surface. Every other face of the deck lies at least ObjectBridges.WALK_CLEAR (0.02) under its walk
(pieces placed UNDER_WALK, twice that), and the land under it at least water_verdict.WALK_CLEAR (the same 0.02): the ramp at the walked
ends now meets the deck WALK_CLEAR under its top, never at it; clear_under_decks() lets land down to the envelope (not to DECK_CLEAR,
which would ditch the cell's rim). A look that covers the whole cell (ship_deck, ferry_hull) never turns; build_turn() builds each arm as
wide as its look. 0.02 is enough: two faces fight only where they nearly coincide (the depth buffer is reversed float); the clearance is
hidden under the deck.

Not this rule (found by the census over the 144 deck rooms, `../storage/fix525/census-client.txt`): in 8 rooms a way's top piece meets
the deck at its walk (4 faces or fewer: a rope ladder's or a ladder's top, a stone of a path: 7014, 8088, 12156, 12637, 116166 with its
neighbour 11372, 116180, 118069), drawn by GroundWayBuilder from GroundWays' end points on the deck (src/shared: bake and game). Left for
a follow-up (small spots at a way's head, not the deck's face). The rooms round 105219 (MAPEDIT.860) hold no bridge: props flush with the
floor fight it there, filed as FIX.571.

1196's look ("two medium sized logs tied together"): a model row, `prop:bridge-two-logs-lashed` in docs/model-requests.md.

## Handoff / resume

Updated: 2026-11-20
Commit: branch fix/525-bridge-flicker (SHA in the stage line)
Implemented: ObjectBridges one walk (trunk, end piers, web, turns, whole-cell decks), drawbridge straps (ObjectVariety); the bake's deck
ramp under the top by WALK_CLEAR (bake/water_verdict.py, bake/bridges_under.py); tests/deck_one_walk_smoke.gd (71 decks: 11 -> 0);
tests/test_water_verdict.py's end strip; tools/deck_surfaces_probe.gd (the census).
Validation: preview bake (land, from fine_field) of the branch: bridges with land within WALK_CLEAR of the walk 67 -> 0 of 74 (verify's
deck_ground_faults() is the bake's rule check: it holds every bake to it); captures `../storage/fix525/after/` (1196, 116166, 902: the
deck's top one tone); quick_gate.
Next action: the landing package bakes (planes stage on); after it, verify_tickets captures of 1196, 902, 116166 from two angles
Blockers / unverified: a still cannot show a flicker: the stills show the decks in one tone, the test shows no coplanar faces; the user's
eye after landing is the proof. The way heads flush with 8 decks (above) are not fixed.

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> No two-tone mottling on 1196 in the stills, but the deck is now a bare untextured brown slab, not the two tied logs the words describe, and a raised cut block of land with a small fall sits in the river just north of it.

Look at: 1196-close: the deck and the block north of it

Pictures:
- <storage>/tmp/shots-ef78-b1/FIX.525/1196-play-north.png
- <storage>/tmp/shots-ef78-b1/FIX.525/1196-play-south.png
- <storage>/tmp/shots-ef78-b1/FIX.525/1196-overview.png
- <storage>/tmp/shots-ef78-b1/FIX.525/1196-close.png

## Fix 2026-11-22 (branch fix/ground-2, hand-over; the user's look pending)

1196 was the fallen-trunk placeholder: one trunk with a flat untextured walk slab on top, on masonry abutments. Its catalogue says
"two logs": now two round logs in the fallen-log model's bark (Log_Fallen_Small.glb, loaded by its file), lashed with rope at three places (TwoLogBridge),
and the banks under logs get rock legs, not masonry boxes (BridgeAbutment). Pictures (arch): storage/tmp/brokenground/g2g/e1196.png,
z1196.png. Left: the translucent bluish box beside the bridge is the water bake's fall between two reaches (WaterReaches
Water_53_32/Falls, 5.6 x 1.7 x 4 under the bridge's north side): bake data, not changed here; the grey box north of the logs is the
cave frame of space:a-flooded-tunnel (Portal_cave/Frame), not the bridge.

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> The deck is now two lashed logs, but the west third of both logs still shows a mottled two-tone patch with a hard seam a third along, and a translucent pale box (the water's fall) hangs over the river right beside the deck's north edge; a still cannot clear the flicker.

Look at: 1196-close: the logs' west third and the pale box north of the deck

Pictures:
- <storage>/tmp/shots-4b17-b1/FIX.525/1196-play-north.png
- <storage>/tmp/shots-4b17-b1/FIX.525/1196-play-south.png
- <storage>/tmp/shots-4b17-b1/FIX.525/1196-overview.png
- <storage>/tmp/shots-4b17-b1/FIX.525/1196-close.png
## Diagnosis 2026-11-22 (branch fix/visual-3; NOT fixed, WIP note)

The pale pane north of 1196 is the reach sheet itself (WaterReaches Water_53_32/Sheets: it goes with Sheets hidden, ZZ_HIDE=Sheets diag
capture), not Falls or the crash. Ruled out by captures: the lip quads (quads with a corner of the upper reach 2267, dropped: pane stays)
and the bank quads sloping to another sheet's level (dropped: pane stays). Data round the lip (fine rows 2053-2064, cols 3431-3441): the
pool reach 2272 (level 0.969, bed -0.63) fills rows 2058-2073 cols 3434-3438 under the bridge (1196's middle is fine (3435.5, 2059.5));
the dry corners beside it (fine 1.47-2.35) take the bake's sheet 0.969. So the pane is the pool's own sheet, cell 1196, standing pale
and see-through: the shader's depth there (land_under() from the near window) reads thin water, while the drawn ground under it is much
lower. Next: compare the near window's land (GroundHeight.near, what water_reach.gdshader's land_under() reads) with the drawn ground in
1196's cell (bridge deck cell, land_under_deck()); the pane's straight east and west edges are the sheet's one-quad overhang past the
water. Diag tools used (not committed): a chunk vertex dump and capture switches in water_reaches.gd.

Capture rooms: 1196
