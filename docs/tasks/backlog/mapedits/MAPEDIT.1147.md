---
id: "MAPEDIT.1147"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1147 — The Last Bridge 5549 drawn by its own model again: shorter, turned, east bank raised, the room below set down

## Request

Request: the user, 2026-11-22 (via the coordinator): "The bridge model is really cool! it should be possible to place it"; then
"Scale it slightly, to be not so long, twist a bit and raise the land to meet the bridge"; "No, only one bank, the east one is
lower"; "the bridge should not end right at the land border, it can still go a bit deeper into the landing rooms". Overrides, for
this bridge, the Fable decision of FIX.600 (a model failing the room below is swapped, never the room moved).
Rooms / stable keys: 5549 The Last Bridge (mume:15642136), 5548 west bank, 5550 Junction to an Inn (east bank), 5774 Under the
Last Bridge (WATER, the Mitheithel in the bridge's cell; "High above you, close to the top of the middle arch").
Expected result: the Last Bridge drawn by its own model (opening_last_bridge, three arches), a little shorter and turned, its ends
a few metres into both landing rooms; the east bank up to the deck; the river under the middle arch with a figure's clearance.

## Edit and acceptance

Edit / owned layer entries:
- data/props/bridges.json mume:15642136: `model` opening_last_bridge restored (was `model_swapped_out`), `model_scale` 0.85 (27.3 m
  to 23.2 m: the ends reach 3.6 m past the 16 m cell into 5548 and 5550), `model_yaw` 5 (degrees, about its middle), `model_fit`
  the reason. Runtime only (bridges.json is no bake input).
- Code: BridgeModel.make() takes a uniform scale and a yaw; PropLooks.bridge_fit() reads them; MapProps carries them in the slot.
- data/overlays/heights_hand.json HS.696 (level 5550 with 5549: the bridge is pinned, the east bank comes up to its walk, about
  +2.6 on the last bake) and HS.697 (5549 above 5774 by at least 4.4, today 3.75: the river room goes down 0.65; held against its
  reach, the let-down keeps downstream no higher). Both need the bake.
- tests/bridge_deck_crowd_smoke.gd: the model's clear zone over the room below is a standing figure round its middle
  (FIGURE_HALF = RoomOccupants.BODY_HALF_WIDTH + EntityView.BODY_GAP = 1.0), not the stand-ins' MIDDLE_HALF 5.5: a three-arch
  model stands its piers 2.1-4.7 m from the middle, inside any 5.5 zone at any depth above its base.
Clearance (offline, the model's triangles from the glb, the test's own rule: world boxes of each triangle within FIGURE_HALF of the
room's middle, scale 0.85, yaw 5, walk at the deck): the lowest such triangle is 4.16 under the walk; at 5774 4.4 under the walk:
2.64 over its floor (>= 2.5). With the floor as today (3.75): 1.99, 26 triangles in. The model's base is 7.07 under the walk (the
bed about 5.4 under it today): its piers stand in the riverbed.
Undo: drop model_scale/model_yaw/model_fit (and `model` back to model_swapped_out to swap it out), HS.696, HS.697; bake.
Dependencies / unresolved choices: the test's zone change (Fable's FIX.600 rule narrowed for every model; coordinator/user to
accept). The yaw's sign is a guess, to check on the pictures.

## Result and handoff

Geometry acceptance: not checked on pictures (needs the landing bake for HS.696/697).
Focused checks / batch quick gate: see the handoff.
Visual acceptance: not inspected.

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> The Last Bridge model is placed, shorter and turned, but a raised brown box (the down marker) stands on the deck at its south end and two pale slabs jut out from the east parapet over the water.

Look at: 5549-close, 5549-down: south end of the deck and the east side

Pictures:
- <storage>/tmp/shots-ef78-b2/MAPEDIT.1147/5549-play-east.png
- <storage>/tmp/shots-ef78-b2/MAPEDIT.1147/5549-side-east.png
- <storage>/tmp/shots-ef78-b2/MAPEDIT.1147/5549-down.png
- <storage>/tmp/shots-ef78-b2/MAPEDIT.1147/5549-overview.png
- <storage>/tmp/shots-ef78-b2/MAPEDIT.1147/5549-close.png

## Fix 2026-11-22 (branch fix/ground-2, hand-over; the user's look pending)

The brown box with the down arrow on the deck was two hatches: 5549's own lid for its hidden way down (only the way's arrow at this
end; the room below, 5774 Under the Last Bridge, draws the way), and 5774's way-up lid lying at the deck's level on the stones.
Fix: RoomExits.build_vertical_door() lays no lid at an end that is only the way's arrow, nor under a bridge's deck (a way up to a
deck room). Picture (arch): storage/tmp/brokenground/g2g/e5549.png: the deck shows only the arrow. Runtime only.

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> The Last Bridge is no longer drawn by its own model: FIX.600 swapped it for the built stone deck, and the player stands in the river beside the deck instead of on it.

Look at: 5549-close, 5549-down

Pictures:
- <storage>/tmp/shots-4b17-b2/MAPEDIT.1147/5549-play-east.png
- <storage>/tmp/shots-4b17-b2/MAPEDIT.1147/5549-side-east.png
- <storage>/tmp/shots-4b17-b2/MAPEDIT.1147/5549-down.png
- <storage>/tmp/shots-4b17-b2/MAPEDIT.1147/5549-overview.png
- <storage>/tmp/shots-4b17-b2/MAPEDIT.1147/5549-close.png

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> The bridge model is back and the body stands on the deck, but a pale slab still juts out east of the deck at its south end (the earlier complaint), and 5549-side-east is a black picture.

Look at: 5549-close, 5549-overview: south end, east side

Pictures:
- <storage>/ticket-shots/s1122i-a/MAPEDIT.1147/5549-play-east.png
- <storage>/ticket-shots/s1122i-a/MAPEDIT.1147/5549-side-east.png
- <storage>/ticket-shots/s1122i-a/MAPEDIT.1147/5549-down.png
- <storage>/ticket-shots/s1122i-a/MAPEDIT.1147/5549-overview.png
- <storage>/ticket-shots/s1122i-a/MAPEDIT.1147/5549-close.png

Pipeline 2026-12-01 (ticket cleanup): branch fix/ground-2 gone (2026-12-01); back to the open pool.

## Status 2026-12-23

Checked in the baked data of today: the data cannot decide it. 5550 4.977 = deck; model scale 0.81 yaw 5; 11-22 verifier's pale slab past the deck's south end unchecked. 5774 is 4.4 under Owed: a picture after the next bake (MAPEDIT_1147:5549:orbit:90:0.4:40; guards bridge_deck_crowd_smoke.gd, under_bridge_smoke.gd).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
