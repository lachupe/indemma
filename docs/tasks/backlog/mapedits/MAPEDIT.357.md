---
id: "MAPEDIT.357"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "e70c99d35a496cb5b7b8ae5344197252"
requested_at: "2026-11-07T00:35:00Z"
closed: "2026-11-15"
---

# MAPEDIT.357 — this room, room s and room d must be part of the same instance that is east of here. The rooms may t

## Request and captured context

```json
{
  "context": {
    "current_room": "120681",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "120681"
  },
  "created_at": "2026-11-07T00:35:00Z",
  "description": "this room, room s and room d must be part of the same instance that is east of here. The rooms may then be moved 1s",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "e70c99d35a496cb5b7b8ae5344197252",
  "rooms": [
    {
      "authored": {
        "centre": [
          202,
          -96
        ],
        "frame": "space:enclosed-front-porch",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:overgrown-cart-path",
        "position": [
          202,
          -95,
          0
        ]
      },
      "key": "mume:10432460",
      "map_id": "120681",
      "mmapper_cell": [
        202,
        -96,
        0
      ],
      "name": "Enclosed Front Porch"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T00:35:05.898Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: batch A trial 2026-11-07, Porch rooms are rooms of the Overgrown Cart Path instance (nested house space rejected); porch now at 202,-96. Spec tools/place_by_hand/hand_20261107_greenway.json (batch hand-20261107-greenway, trial review storage-notes/mapedit-1107/a/review.html). Undo: drop the line from the spec and re-apply. Visual acceptance: pending the user's look.

Triage 2026-11-07: batch hand-20261107-greenway (docs/tasks/mapedit-batches-2026-11-07.md).
