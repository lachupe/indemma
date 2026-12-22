---
id: "MAPEDIT.898"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "dd9646867ae5e76cdb5c29b355f2499d"
requested_at: "2026-11-16T21:27:28Z"
closed: "2026-11-18"
---

# MAPEDIT.898 — south of this room there is a sudden spike - like a huge mountain. This most likely is NOT in the ro

## Request and captured context

```json
{
  "context": {
    "current_room": "4353",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "4353"
  },
  "created_at": "2026-11-16T21:27:28Z",
  "description": "south of this room there is a sudden spike - like a huge mountain. This most likely is NOT in the room descriptions. REmove it",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "dd9646867ae5e76cdb5c29b355f2499d",
  "rooms": [
    {
      "authored": {
        "centre": [
          227,
          -69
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
          227,
          -69,
          0.17386956512928
        ]
      },
      "key": "mume:879152",
      "map_id": "4353",
      "mmapper_cell": [
        227,
        -69,
        0
      ],
      "name": "Midgewater Marshes"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-16T21:27:35.235Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (2026-11-17, mapedit/batch-875): The spike is the miniature space:hidden-islet (the HILLS mound of 4336 and the shanty) laid in the free cell (227,-71); it is now an instance with a hut icon, 0.6 cell at [227,-71] (spec hand_20261116_hidden_islet.json). Alternative: display hidden. Marsh rocks untouched (MAPEDIT.896/897). Undo: drop the spec. Not seen on a picture: preview bakes were forbidden on 2026-11-17 (the user: "I will test later"); the user tests after the landing. Batch: mapedit/batch-875.
