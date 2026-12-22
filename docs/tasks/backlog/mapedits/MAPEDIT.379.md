---
id: "MAPEDIT.379"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "7718e6474f543f1ec9293fa91bce9542"
requested_at: "2026-11-07T00:50:46Z"
closed: "2026-11-15"
---

# MAPEDIT.379 — should be an instance

## Request and captured context

```json
{
  "context": {
    "current_room": "121448",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "121448"
  },
  "created_at": "2026-11-07T00:50:46Z",
  "description": "should be an instance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "7718e6474f543f1ec9293fa91bce9542",
  "rooms": [
    {
      "authored": {
        "centre": [
          202,
          -133
        ],
        "frame": "space:jagged-crevice",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:jagged-crevice",
        "position": [
          202,
          -133,
          0
        ]
      },
      "key": "mume:8530247",
      "map_id": "121448",
      "mmapper_cell": [
        202,
        -133,
        0
      ],
      "name": "Jagged Crevice"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T00:50:51.400Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: batch A trial 2026-11-07, Jagged Crevice drawn as an instance with a cave icon. Spec tools/place_by_hand/hand_20261107_greenway.json (batch hand-20261107-greenway, trial review storage-notes/mapedit-1107/a/review.html). Undo: drop the line from the spec and re-apply. Visual acceptance: pending the user's look.

Triage 2026-11-07: batch hand-20261107-greenway (docs/tasks/mapedit-batches-2026-11-07.md).
