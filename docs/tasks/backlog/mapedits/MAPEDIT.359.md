---
id: "MAPEDIT.359"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "1e468b0549366d9069b1470e20a2e82c"
requested_at: "2026-11-07T00:36:14Z"
closed: "2026-11-15"
---

# MAPEDIT.359 — this room also, must be part of the instance

## Request and captured context

```json
{
  "context": {
    "current_room": "120684",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "120684"
  },
  "created_at": "2026-11-07T00:36:14Z",
  "description": "this room also, must be part of the instance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "1e468b0549366d9069b1470e20a2e82c",
  "rooms": [
    {
      "authored": {
        "centre": [
          205,
          -96
        ],
        "frame": "space:long-canvas-tent",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:overgrown-cart-path",
        "position": [
          205,
          -96,
          0
        ]
      },
      "key": "mume:6249894",
      "map_id": "120684",
      "mmapper_cell": [
        205,
        -96,
        0
      ],
      "name": "Long Canvas Tent"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T00:36:19.915Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: batch A trial 2026-11-07, Tent rooms are rooms of the cart path instance. Spec tools/place_by_hand/hand_20261107_greenway.json (batch hand-20261107-greenway, trial review storage-notes/mapedit-1107/a/review.html). Undo: drop the line from the spec and re-apply. Visual acceptance: pending the user's look.

Triage 2026-11-07: batch hand-20261107-greenway (docs/tasks/mapedit-batches-2026-11-07.md).
