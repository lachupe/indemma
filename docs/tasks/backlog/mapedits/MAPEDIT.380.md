---
id: "MAPEDIT.380"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "a12111b631a634198da73d9342791dbe"
requested_at: "2026-11-07T00:51:04Z"
closed: "2026-11-15"
---

# MAPEDIT.380 — should be an instance

## Request and captured context

```json
{
  "context": {
    "current_room": "122683",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "122683"
  },
  "created_at": "2026-11-07T00:51:04Z",
  "description": "should be an instance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "a12111b631a634198da73d9342791dbe",
  "rooms": [
    {
      "authored": {
        "centre": [
          213,
          -134
        ],
        "frame": "space:inside-an-earthy-hole",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:inside-an-earthy-hole",
        "position": [
          213,
          -134,
          0
        ]
      },
      "key": "mume:790342",
      "map_id": "122683",
      "mmapper_cell": [
        213,
        -134,
        0
      ],
      "name": "Inside an Earthy Hole"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T00:51:09.504Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: batch A trial 2026-11-07, Inside an Earthy Hole drawn as an instance. Spec tools/place_by_hand/hand_20261107_greenway.json (batch hand-20261107-greenway, trial review storage-notes/mapedit-1107/a/review.html). Undo: drop the line from the spec and re-apply. Visual acceptance: pending the user's look.

Triage 2026-11-07: batch hand-20261107-greenway (docs/tasks/mapedit-batches-2026-11-07.md).
