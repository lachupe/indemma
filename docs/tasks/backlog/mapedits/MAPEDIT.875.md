---
id: "MAPEDIT.875"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "4647897e03ae9e21b0d437511d631865"
requested_at: "2026-11-16T21:06:50Z"
landed: "65489570f3c4 2026-12-22"
asked_user: "2026-12-24 65489570f3c4 0a818e645fddc7bf the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.875 — why is north some strange model?

## Request and captured context

```json
{
  "context": {
    "current_room": "101336",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "101336"
  },
  "created_at": "2026-11-16T21:06:50Z",
  "description": "why is north some strange model?",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "4647897e03ae9e21b0d437511d631865",
  "rooms": [
    {
      "authored": {
        "centre": [
          388,
          -25
        ],
        "frame": "space:rivendell-2",
        "size": [
          1,
          1
        ],
        "storey": -2
      },
      "display": {
        "frame": "space:rivendell-2",
        "position": [
          388,
          -25,
          -2
        ]
      },
      "key": "mume:1799422",
      "map_id": "101336",
      "mmapper_cell": [
        385,
        -19,
        0
      ],
      "name": "Clearing among the Pine Trees"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-16T21:07:02.724Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (2026-11-17, mapedit/batch-875): Silglin's Laboratory 103028 (a legend home north of 101336) stood as Moss_Cottage.glb, a Mannish cottage, inside a ring of elven kit walls. Its house_model is now res://assets/town/meshy-elven/Rivendell_House.glb (spec hand_20261116_rivendell.json), and LegendHouse.build() no longer lays kit walls round a legend home drawn as a whole house model (src/runtime/rooms/legend_house.gd). Undo: drop the spec's line; the code change is general. Not seen on a picture: preview bakes were forbidden on 2026-11-17 (the user: "I will test later"); the user tests after the landing. Batch: mapedit/batch-875.

## Acceptance 2026-11-17: broken

The user's words (tools/accept.py, 2026-11-17-1543.json):

> Still a model. Because it says laboratory?

Capture rooms: 101336

## Verification 2026-11-27: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> north still shows an ornate building model

Look at: 101336 north, side view

Pictures:
- <storage>/ticket-shots/2026-11-27-sweep3/MAPEDIT.875/101336-play-north.png
- <storage>/ticket-shots/2026-11-27-sweep3/MAPEDIT.875/101336-overview.png
- <storage>/ticket-shots/2026-11-27-sweep3/MAPEDIT.875/101336-close.png

Pipeline 2026-12-01 (ticket cleanup): branch mapedit/batch-875 gone (2026-12-01); back to the open pool.

## Root cause (2026-12-02)

Covered by FIX.797 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Answer

2026-12-11, answered from the repo; no picture was checked unless a line says so.

- Room 101336 "Clearing among the Pine Trees" (Rivendell, FIELD): north exit to 103028 "Silglin's Laboratory", a legend home (a player-built home).
- Outcome above: it stood as a Mannish Moss_Cottage inside elven kit walls; it is now res://assets/town/meshy-elven/Rivendell_House.glb (tools/place_by_hand/hand_20261116_rivendell.json) and legend homes under a whole model get no kit walls (src/runtime/rooms/legend_house.gd).
- Acceptance 2026-11-17: "Still a model. Because it says laboratory?" Reply: no, it is a model because it is a legend home with a hand house_model, not because of the name; the verifier 2026-11-27 saw "an ornate building model", which is that house.
- Kazadoe's Praying Room 101329 north (MAPEDIT.776) is a door only; the lane is inconsistent. One decision for both is in QA-ASK-USER.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
