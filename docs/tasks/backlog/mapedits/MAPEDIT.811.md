---
id: "MAPEDIT.811"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "430cf993dec56e9f27a5e919e02d50c0"
requested_at: "2026-11-15T00:47:27Z"
closed: "2026-11-17"
---

# MAPEDIT.811 — make it ONE instance, this room and room 1n

## Request and captured context

```json
{
  "context": {
    "current_room": "121459",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "121459"
  },
  "created_at": "2026-11-15T00:47:27Z",
  "description": "make it ONE instance, this room and room 1n",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "430cf993dec56e9f27a5e919e02d50c0",
  "rooms": [
    {
      "authored": {
        "centre": [
          209,
          -114
        ],
        "frame": "space:inside-a-rotten-tree",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:inside-a-rotten-tree",
        "position": [
          209,
          -114,
          0
        ]
      },
      "key": "mume:4119350",
      "map_id": "121459",
      "mmapper_cell": [
        209,
        -114,
        0
      ],
      "name": "Inside a Tree"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-15T00:47:32.443Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (batch mapedit-1115, 2026-11-15): Inside a Tree 121459 and Hole in a Tree 121460 are one instance with the Hole in the cell north of the tree (209,-113); it was drawn seven cells west.
Batch: tools/place_by_hand/hand_20261115_inside_a_tree.json (spec hand-20261115-inside-a-tree); undo: drop its line. Visual acceptance: pending.
