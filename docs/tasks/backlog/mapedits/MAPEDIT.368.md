---
id: "MAPEDIT.368"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "dd8e175bcb2650ba3e2ad2d6e72eb527"
requested_at: "2026-11-07T00:43:27Z"
closed: "2026-11-15"
---

# MAPEDIT.368 — isn't there a room to the east? the minimap suggests so

## Request and captured context

```json
{
  "context": {
    "current_room": "120626",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "120626"
  },
  "created_at": "2026-11-07T00:43:27Z",
  "description": "isn't there a room to the east? the minimap suggests so",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "dd8e175bcb2650ba3e2ad2d6e72eb527",
  "rooms": [
    {
      "authored": {
        "centre": [
          221,
          -113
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
          221,
          -113,
          2.7734375
        ]
      },
      "key": "mume:4158602",
      "map_id": "120626",
      "mmapper_cell": [
        221,
        -113,
        0
      ],
      "name": "Thick Flowery Brambles"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T00:43:32.644Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: batch A trial 2026-11-07, Answered, no hand line: yes, east of the brambles at (222,-113) lies Small Cave 123043, reached by a hidden door east of Field of Small Bushes 120807, not from the brambles. Spec tools/place_by_hand/hand_20261107_greenway.json (batch hand-20261107-greenway, trial review storage-notes/mapedit-1107/a/review.html). Undo: drop the line from the spec and re-apply. Visual acceptance: pending the user's look.

Triage 2026-11-07: batch hand-20261107-greenway (docs/tasks/mapedit-batches-2026-11-07.md).
