---
id: "MAPEDIT.938"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "6dbeb89a23761e6c27fa0bcdb0a76da6"
requested_at: "2026-11-17T15:17:23Z"
closed: "2026-11-20"
---

# MAPEDIT.938 — east also lacks an entrance

## Request and captured context

```json
{
  "context": {
    "current_room": "17900",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "17900"
  },
  "created_at": "2026-11-17T15:17:23Z",
  "description": "east also lacks an entrance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "6dbeb89a23761e6c27fa0bcdb0a76da6",
  "rooms": [
    {
      "authored": {
        "centre": [
          463,
          -53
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
          463,
          -53,
          10.3974180221558
        ]
      },
      "key": "mume:10865468",
      "map_id": "17900",
      "mmapper_cell": [
        463,
        -54,
        0
      ],
      "name": "Bend in the Path"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-17T15:17:29.216Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): space:abandoned-hovel (hidden until now) is an instance entered east from Bend in the Path 17900, drawn as a small hut (0.375) against the Bend's east side. Spec tools/place_by_hand/hand_20261119_lower_pass.json (applied --force over the layout batch's entry). Undo: drop the space entry, apply again. Visual acceptance: pending.
