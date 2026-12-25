---
id: "MAPEDIT.792"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "24b62a8a817b51bc3e6f1574505c68fb"
requested_at: "2026-11-14T23:58:00Z"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
landed: "65489570f3c4 2026-12-22"
landed_work: "65489570f3c4"
asked_user: "2026-12-24 65489570f3c4 b20be8dcee382047 the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.792 — there is this massive trees line in the south, which makes it completelly impossivle to see where th

## Request and captured context

```json
{
  "context": {
    "current_room": "8343",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "8343"
  },
  "created_at": "2026-11-14T23:58:00Z",
  "description": "there is this massive trees line in the south, which makes it completelly impossivle to see where the character is. Everythis is covered.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "24b62a8a817b51bc3e6f1574505c68fb",
  "rooms": [
    {
      "authored": {
        "centre": [
          462,
          -57.25
        ],
        "frame": "",
        "size": [
          1,
          0.5
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          462,
          -57,
          13.277853012085
        ]
      },
      "key": "mume:2297987",
      "map_id": "8343",
      "mmapper_cell": [
        462,
        -60,
        0
      ],
      "name": "Animal Pen"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T23:58:05.548Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Worker note (batch mapedit-1115, 2026-11-15): Not done: the tree line is not a prop of the Animal Pen (its props are a fence, trough and hay); which neighbour's vegetation it is cannot be told without a capture of the baked terrain (the cells south are Narrow Gap, In a Valley, Road through the Lower Pass). Candidate fix: `vegetation` 0 on that room.

## Request again 2026-11-17

The user's mrequest 2dfa086898d7da73076b9d5054e0ce4a (2026-11-17T20:21Z, Animal Pen 8343), filed here as a duplicate:

> why is there this row of trees in the first place? Desc of this room says - only granite

Also the user's acceptance of MAPEDIT.877 (2026-11-17-2237, broken): "Fading works. But why are there trees in the first place?"

Worker 2026-12-01 (branch mapedit/land-rest-1201): left open: the tree line is not the pen's own (its sides are granite cliffs by readings.json, MAPEDIT.91); it is a neighbour's dressing south of the pen's half cell, which a picture must name before a hand line (that room's `vegetation` 0) can drop it.

## Map-edit package 2026-12-21

A cause outside the map data is filed as FIX.1372 (What a reading says about a side does not reach the side's pieces).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
