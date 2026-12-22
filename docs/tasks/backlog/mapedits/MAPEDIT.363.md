---
id: "MAPEDIT.363"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "9265a173dac86d8d82753e70e887f6c5"
requested_at: "2026-11-07T00:38:33Z"
closed: "2026-11-15"
---

# MAPEDIT.363 — we need some temple model to the west

## Request and captured context

```json
{
  "context": {
    "current_room": "120738",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "120738"
  },
  "created_at": "2026-11-07T00:38:33Z",
  "description": "we need some temple model to the west",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "9265a173dac86d8d82753e70e887f6c5",
  "rooms": [
    {
      "authored": {
        "centre": [
          203,
          -108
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
          203,
          -108,
          4.1745924949646
        ]
      },
      "key": "mume:2693653",
      "map_id": "120738",
      "mmapper_cell": [
        203,
        -108,
        0
      ],
      "name": "In Front of an Ancient Temple"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T00:38:38.712Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: batch A, 2026-11-07. The temple model (Temple_Ancient_Stone, MAPEDIT models branch) stands west of In Front of an Ancient Temple 120738: the Cluttered Tomb (16 rooms from Entrance of an Ancient Temple 120745) is an instance entered west from 120738, model temple, tower icon, drawn on the land; the ruined catacomb entrance at 120769 down stays a second way. Spec tools/place_by_hand/hand_20261107_greenway.json (space:cluttered-tomb). Undo: drop the space's display, front, icon, model, footing and portals fields and re-apply. Visual acceptance: pending the user's look.
