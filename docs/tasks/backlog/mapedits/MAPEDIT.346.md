---
id: "MAPEDIT.346"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "3a9340d452c2abf5971489cc931a2288"
requested_at: "2026-11-07T00:20:15Z"
closed: "2026-11-15"
---

# MAPEDIT.346 — make this room part of the instance east

## Request and captured context

```json
{
  "context": {
    "current_room": "118026",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "118026"
  },
  "created_at": "2026-11-07T00:20:15Z",
  "description": "make this room part of the instance east",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "3a9340d452c2abf5971489cc931a2288",
  "rooms": [
    {
      "authored": {
        "centre": [
          226,
          -87
        ],
        "frame": "space:a-terrace-on-the-side-of-the-down",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:a-terrace-on-the-side-of-the-down",
        "position": [
          226,
          -87,
          0
        ]
      },
      "key": "mume:10212010",
      "map_id": "118026",
      "mmapper_cell": [
        226,
        -87,
        0
      ],
      "name": "A Terrace on the Side of the Down"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T00:20:21.176Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: batch A trial 2026-11-07, Terrace 118026 now a room of the Deep, Damp Cave instance (way in down from 118020); the terrace's own stair space rejected. Spec tools/place_by_hand/hand_20261107_greenway.json (batch hand-20261107-greenway, trial review storage-notes/mapedit-1107/a/review.html). Undo: drop the line from the spec and re-apply. Visual acceptance: pending the user's look.

Triage 2026-11-07: batch hand-20261107-greenway (docs/tasks/mapedit-batches-2026-11-07.md).
