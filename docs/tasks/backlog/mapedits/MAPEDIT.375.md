---
id: "MAPEDIT.375"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "c9d23511d1f79c1dd6863210d77543e5"
requested_at: "2026-11-07T00:49:35Z"
closed: "2026-11-15"
---

# MAPEDIT.375 — there is a farm to the west, but the entrance is a cottage again and it stands right in the middle o

## Request and captured context

```json
{
  "context": {
    "current_room": "120878",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "120878"
  },
  "created_at": "2026-11-07T00:49:35Z",
  "description": "there is a farm to the west, but the entrance is a cottage again and it stands right in the middle of the room.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "c9d23511d1f79c1dd6863210d77543e5",
  "rooms": [
    {
      "authored": {
        "centre": [
          204,
          -120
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
          204,
          -120,
          3.14538049697876
        ]
      },
      "key": "mume:16736248",
      "map_id": "120878",
      "mmapper_cell": [
        204,
        -120,
        0
      ],
      "name": "Field near a Farm"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T00:49:40.604Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: batch A trial 2026-11-07, Cosy Farmhouse way in moved to the west edge of Field near a Farm, village icon instead of a cottage. Spec tools/place_by_hand/hand_20261107_greenway.json (batch hand-20261107-greenway, trial review storage-notes/mapedit-1107/a/review.html). Undo: drop the line from the spec and re-apply. Visual acceptance: pending the user's look.

Triage 2026-11-07: batch hand-20261107-greenway (docs/tasks/mapedit-batches-2026-11-07.md).
