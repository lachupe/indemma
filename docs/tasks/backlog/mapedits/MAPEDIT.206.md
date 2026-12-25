---
id: "MAPEDIT.206"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "421eb835581ad6dfc350887f56856b57"
requested_at: "2026-10-31T12:54:40Z"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
landed: "65489570f3c4 2026-12-22"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.206 — this is a tree-top outpost, i guess similar to that one we created for east of lorien location

## Request and captured context

```json
{
  "context": {
    "current_room": "111024",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "111024"
  },
  "created_at": "2026-10-31T12:54:40Z",
  "description": "this is a tree-top outpost, i guess similar to that one we created for east of lorien location",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "421eb835581ad6dfc350887f56856b57",
  "rooms": [
    {
      "authored": {
        "centre": [
          55.0,
          -54.0
        ],
        "frame": "space:tree-top-outpost",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:tree-top-outpost",
        "position": [
          55.0,
          -54.0,
          0.0
        ]
      },
      "key": "fp:f2a566dca43f",
      "map_id": "111024",
      "mmapper_cell": [
        55,
        -54,
        0
      ],
      "name": "Tree-top Outpost"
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

## Batch 2026-10-31

The model is FEAT.170.

Triage 2026-11-07 (map-edit coordinator): another track's: FEAT.170.

## Map-edit package 2026-12-21

One part belongs to FEAT.170; see its note of 2026-12-21.

## Verification 2026-12-22: failed

The landing 89cca6448a11 names it in a `Fixes:` trailer, but its rooms (111024) printed the same before and after the package (tools/room_changes.py show MAPEDIT.206): an unchanged room cannot pass, so it is open again.

## Status 2026-12-23

Checked in the baked data of today: it looks met. layout.var space:tree-top-outpost front 111023 up, stairwell_model Treehouse.glb, height 11.73. The 12-22 "failed: room unchanged" is a false negative: the model hangs on the space record, drawn from 111023, and only 111024 was fingerprinted. Guard: none for the model Owed: a picture after the next bake (look: tree:111023:orbit:30:0.3:26).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
