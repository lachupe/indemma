---
id: "MAPEDIT.577"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "0705a8d288501073fe50bd78887555f9"
requested_at: "2026-11-13T16:15:04Z"
closed: "2026-12-12"
---

# MAPEDIT.577 — this room got to be higher, likely even just above the southern room. May be 50% above the southern 

## Request and captured context

```json
{
  "context": {
    "current_room": "13452",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "13452"
  },
  "created_at": "2026-11-13T16:15:04Z",
  "description": "this room got to be higher, likely even just above the southern room. May be 50% above the southern room. It's a landing, so sort of a pier",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "0705a8d288501073fe50bd78887555f9",
  "rooms": [
    {
      "authored": {
        "centre": [
          331.0,
          -185.75
        ],
        "frame": "",
        "size": [
          1.0,
          0.5
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          331.0,
          -186.0,
          2.21637225151062
        ]
      },
      "key": "mume:12795739",
      "map_id": "13452",
      "mmapper_cell": [
        334,
        -186,
        0
      ],
      "name": "Wooden Landing"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Outcome 2026-11-13 (batch 1113)

Outcome 2026-11-13 (batch 1113, branch mapedit/batch-1113): Wooden Landing 13452 is stated higher: HS.641 in data/overlays/heights_hand.json, `above` [13452, 13448] by at least 5.25. The landing stands in the north half of the cell it shares with The River Glanduin 13448 (water, the southern room; floor 10.5 in the bake of 2026-11-13, the landing 14.02, 3.5 over it): the user's 50% above the southern room read as half as high again over the river (5.25); the room's own words say the landing is raised almost ten feet (about 3) from the water. Check after the next bake: heights.json statements HS.641 (held false / unmet would show that the north way to Ancient Settlement 13453, floor 12.66, becomes a step of about 3 that needs a ramp or stair). Undo: drop the statement HS.641 and bake again. Visual acceptance: pending (no preview bake or captures made; the lead batches the bake).

## Acceptance 2026-11-14: broken

The user's words (tools/accept.py, 2026-11-14-1951.json):

> Not fixed, at all. The landing room is still in the water, it should be ABOVE the water. It should be same height as room north, or rather room norther should be lowered by about half, then landing be about same height. Wooden pier or wooden pier on solid ground. And room below landing has an entrance into this solid ground beneath it. As rocky entrance or something

## Outcome 2026-11-15 (me1115c, branch mapedit/me1115c)

Why it was still in the water: Wooden Landing is a dock by its name, so bake/water_bake.py (DOCK_OVER) stands its deck 0.5 over the water (water.json decks[13452] 11.0) whatever floor the solve gives it; HS.641 (5.25 over the river) never moved the planks. HS.641 dropped; the bank room north, Ancient Settlement 13453 (13.57, 2.6 over the deck), is set to 11.6 by HS.672 (`at`), the user's "room norther lowered ... then landing about same height". Preview bake: 13453 floor 11.60; the pier and bank now meet nearly level (picture 13452-play). Not done: a raised pier with solid ground and a rocky entrance under it (the entrance piece is the entrance worker's; a deck standing higher than the dock rule needs code or the room in a hand space). Undo: drop HS.672, restore HS.641 from git. Visual: preview capture only, user's look pending.

## Request again 2026-11-17

The user's mrequest 5b5916832c81b3e1672259d621774fee (2026-11-17T22:04Z, Wooden Landing 13452), filed here as a follow-up:

> in this room, raise the dock by quite a lot and underneeth it place the smallest possible entrance. Right now the cave entrance sits right on top of the dock

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): the entrance: spec tools/place_by_hand/hand_20261113_old_pantry.json gives space:old-pantry a portal for the river's hidden door north (13448 north into the Caved-in Corridor 105039): its mouth moved from (331,-186.25), where it stood on the deck's row in the water, to (331,-185.6) in the bank under the landing deck by Ancient Settlement 13453, a quarter cell at most (the trial batch shows it as the rules' small waymark there, size 0); if the picture still shows it on the deck, the mouth's height is the dock rule's. Left 2026-11-19: needs code: "raise the dock by quite a lot": the dock rule (bake/water_bake.py DOCK_OVER) stands every deck 0.5 over its water whatever the hand says; FIX.481 (decks above their water from the words) owns it; 13448's words: "Near the bank the landing is elevated almost ten feet from the water surface". Undo: drop the portal from the spec and apply again. Visual acceptance: pending.

## Acceptance 2026-11-20: broken

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> Does not work. Lets split the room. Landing (13452) takes eastern part and squeezes into the room with its lower part (13488). They are naturally separated, have ok height. 13488 then has a normal cave entrance to the north, small sized.

Capture rooms: 13452

## Verification 2026-11-27: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Landing is under a large rubble boulder at the river edge; no split east landing with separate north cave entrance seen

Look at: 13452 and 13488 side/low view

Pictures:
- <storage>/ticket-shots/2026-11-27-sweep3/MAPEDIT.577/13452-play-south.png
- <storage>/ticket-shots/2026-11-27-sweep3/MAPEDIT.577/13452-overview.png
- <storage>/ticket-shots/2026-11-27-sweep3/MAPEDIT.577/13452-close.png

Pipeline 2026-12-01 (ticket cleanup): branch mapedit/pack-1119 gone (2026-12-01); back to the open pool.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
