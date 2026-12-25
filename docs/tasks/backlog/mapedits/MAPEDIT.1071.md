---
id: "MAPEDIT.1071"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "20d3f081a44613861b4f96e1627d59ce"
requested_at: "2026-11-19T01:06:00Z"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
landed: "65489570f3c4 2026-12-22"
landed_work: "65489570f3c4"
asked_user: "2026-12-24 65489570f3c4 9c7d61235cad83e0 the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1071 — east needs one proper icon, ocish camp icon likely

## Request and captured context

```json
{
  "context": {
    "current_room": "112245",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "112245"
  },
  "created_at": "2026-11-19T01:06:00Z",
  "description": "east needs one proper icon, ocish camp icon likely",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "20d3f081a44613861b4f96e1627d59ce",
  "rooms": [
    {
      "authored": {
        "centre": [
          576,
          -81
        ],
        "frame": "",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          576,
          -81,
          1.39308762550354
        ]
      },
      "key": "mume:1712698",
      "map_id": "112245",
      "mmapper_cell": [
        576,
        -81,
        0
      ],
      "name": "Shrouded Forest"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-19T01:06:05.398Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): The way east from Shrouded Forest 112245 into the orc outpost (space:orkish-outpost, its hidden door through the Garbage Pile 112244) is drawn as the orcs' skull gate (model Entrance_Skull_Gate, meshy-entrances, installed). Spec hand_20261119_mirkwood_east.json. Undo: drop the orkish-outpost line. Visual acceptance: pending.

## Acceptance 2026-11-20: broken

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> There are just two nice gates, but no camp icon or so in the room to the east!

Capture rooms: 112245, 1071

## Verification 2026-11-27: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> 112245 east shows only the two gates and no orc camp icon.

Look at: 112245 east room, close on the icon

Pictures:
- <storage>/ticket-shots/2026-11-27-sweep3/MAPEDIT.1071/112245-play-east.png
- <storage>/ticket-shots/2026-11-27-sweep3/MAPEDIT.1071/112245-overview.png
- <storage>/ticket-shots/2026-11-27-sweep3/MAPEDIT.1071/112245-close.png

Pipeline 2026-12-01 (ticket cleanup): branch feat/gems-global gone (2026-12-01); back to the open pool.

## Root cause (2026-12-02)

Covered by FIX.797 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Acceptance 2026-12-17: broken

The user's words (tools/accept.py, 2026-12-17-2239.json):

> It has to be a camp. This specifically is a wooden gate. Or the eastern one

## Verification 2026-12-20: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> The east-facing and overview views of 112245 show gates and an open clearing. The close view shows a skull gate. The requested orc camp icon is absent.

Look at: Room 112245 east toward Garbage Pile 112244. Capture room 1071 is absent from the baked map.

Pictures:
- <storage>/ticket-shots/coordinator-2536faa25670/MAPEDIT.1071/112245-play-east.png
- <storage>/ticket-shots/coordinator-2536faa25670/MAPEDIT.1071/112245-side-east.png
- <storage>/ticket-shots/coordinator-2536faa25670/MAPEDIT.1071/112245-overview.png
- <storage>/ticket-shots/coordinator-2536faa25670/MAPEDIT.1071/112245-close.png
- <storage>/ticket-shots/coordinator-2536faa25670/MAPEDIT.1071/1071-play-east.png
- <storage>/ticket-shots/coordinator-2536faa25670/MAPEDIT.1071/1071-side-east.png
- <storage>/ticket-shots/coordinator-2536faa25670/MAPEDIT.1071/1071-overview.png
- <storage>/ticket-shots/coordinator-2536faa25670/MAPEDIT.1071/1071-close.png

## Map-edit package 2026-12-21

A cause outside the map data is filed as FIX.1391 (The gates of a building model used at a second place never open).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
