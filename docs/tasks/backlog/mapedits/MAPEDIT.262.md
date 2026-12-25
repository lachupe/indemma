---
id: "MAPEDIT.262"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "b78ee300af669390c993880c3da1551f"
requested_at: "2026-10-31T23:13:03Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.262 — this is rangers home IN A TREE, not a cave. exit is up

## Request and captured context

```json
{
  "context": {
    "current_room": "112597",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "112597"
  },
  "created_at": "2026-10-31T23:13:03Z",
  "description": "this is rangers home IN A TREE, not a cave. exit is up",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "b78ee300af669390c993880c3da1551f",
  "rooms": [
    {
      "authored": {
        "centre": [
          98.0,
          -93.0
        ],
        "frame": "space:ranger-s-home-in-a-large-tree",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:ranger-s-home-in-a-large-tree",
        "position": [
          98.0,
          -93.0,
          0.0
        ]
      },
      "key": "mume:4858946",
      "map_id": "112597",
      "mmapper_cell": [
        98,
        -93,
        0
      ],
      "name": "Ranger's Home in a Large Tree"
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

## Batch 2026-11-01

Not geometry: routed to FEAT.170 (tree rooms); the way in is up. See docs/tasks/mapedit-batch-2026-11-01/README.md.

Triage 2026-11-07 (map-edit coordinator): another track's: FEAT.170.

Epic: FEAT.272 (exits down and up), 2026-11-17

## Map-edit package 2026-12-21

One part belongs to FEAT.170; see its note of 2026-12-21.

## Status 2026-12-23

Checked in the baked data of today: it looks met. space front 1553 up with Treehouse.glb; 112597 roofed, wall_look timber, bed/table/chair; 1553 up -> 112597. Guard: none Owed: a picture after the next bake (look: ranger:1553:orbit:30:0.3:26).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
