---
id: "MAPEDIT.351"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "ccc27f4851014650ab66a8e549661e72"
requested_at: "2026-11-07T00:29:17Z"
closed: "2026-11-15"
---

# MAPEDIT.351 — this is not a multistorey house to the east, but a farm with some hose and some outside rooms

## Request and captured context

```json
{
  "context": {
    "current_room": "120584",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "120584"
  },
  "created_at": "2026-11-07T00:29:17Z",
  "description": "this is not a multistorey house to the east, but a farm with some hose and some outside rooms",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "ccc27f4851014650ab66a8e549661e72",
  "rooms": [
    {
      "authored": {
        "centre": [
          215,
          -105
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
          215,
          -105,
          2.70889949798584
        ]
      },
      "key": "mume:8689817",
      "map_id": "120584",
      "mmapper_cell": [
        215,
        -105,
        0
      ],
      "name": "Hills before a Gate"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T00:29:22.897Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: batch A trial 2026-11-07, Expansive Farmhouse drawn with the village icon (a farm, not one house); a farmstead model is wanted (model request). Spec tools/place_by_hand/hand_20261107_greenway.json (batch hand-20261107-greenway, trial review storage-notes/mapedit-1107/a/review.html). Undo: drop the line from the spec and re-apply. Visual acceptance: pending the user's look.

Triage 2026-11-07: batch hand-20261107-greenway (docs/tasks/mapedit-batches-2026-11-07.md).
