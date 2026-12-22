---
id: "MAPEDIT.832"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "ff27be8db84aa9ac655b385a444d246f"
requested_at: "2026-11-15T01:07:03Z"
closed: "2026-11-17"
---

# MAPEDIT.832 — the room south is broken. probably take it out of the instance and place in the world. There is plac

## Request and captured context

```json
{
  "context": {
    "current_room": "12400",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "12400"
  },
  "created_at": "2026-11-15T01:07:03Z",
  "description": "the room south is broken. probably take it out of the instance and place in the world. There is place",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "ff27be8db84aa9ac655b385a444d246f",
  "rooms": [
    {
      "authored": {
        "centre": [
          271,
          -176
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
          271,
          -176,
          0.733483374118805
        ]
      },
      "key": "mume:10215668",
      "map_id": "12400",
      "mmapper_cell": [
        271,
        -176,
        0
      ],
      "name": "Flat Land"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-15T01:07:08.247Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (batch mapedit-1115, 2026-11-15): The rules' instance space:hollow-3 is turned down; Hollow 12495 (south of Flat Land 12400) stands in the world at its cell (271,-177).
Batch: tools/place_by_hand/hand_20261115_flat_land.json (spec hand-20261115-flat-land); undo: drop the rejection. Visual acceptance: pending.
