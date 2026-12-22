---
id: "MAPEDIT.376"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "db3fceb7960c2da1353269023845f93f"
requested_at: "2026-11-07T00:49:42Z"
closed: "2026-11-15"
---

# MAPEDIT.376 — should be an instance

## Request and captured context

```json
{
  "context": {
    "current_room": "120947",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "120947"
  },
  "created_at": "2026-11-07T00:49:42Z",
  "description": "should be an instance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "db3fceb7960c2da1353269023845f93f",
  "rooms": [
    {
      "authored": {
        "centre": [
          202,
          -121
        ],
        "frame": "space:crumbling-hallway",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:crumbling-hallway",
        "position": [
          202,
          -121,
          0
        ]
      },
      "key": "mume:11148967",
      "map_id": "120947",
      "mmapper_cell": [
        202,
        -121,
        0
      ],
      "name": "Crumbling Hallway"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T00:49:47.544Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: batch A trial 2026-11-07, Crumbling Hallway drawn as an instance (catacomb model kept). Spec tools/place_by_hand/hand_20261107_greenway.json (batch hand-20261107-greenway, trial review storage-notes/mapedit-1107/a/review.html). Undo: drop the line from the spec and re-apply. Visual acceptance: pending the user's look.

Triage 2026-11-07: batch hand-20261107-greenway (docs/tasks/mapedit-batches-2026-11-07.md).
