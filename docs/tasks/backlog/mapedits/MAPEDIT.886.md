---
id: "MAPEDIT.886"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "fbaf1c103c22da4f70625f87c12351c9"
requested_at: "2026-11-16T21:15:03Z"
closed: "2026-11-18"
---

# MAPEDIT.886 — this and 3 western rooms may be placed into the world outside, they fit.

## Request and captured context

```json
{
  "context": {
    "current_room": "17719",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "17719"
  },
  "created_at": "2026-11-16T21:15:03Z",
  "description": "this and 3 western rooms may be placed into the world outside, they fit.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "fbaf1c103c22da4f70625f87c12351c9",
  "rooms": [
    {
      "authored": {
        "centre": [
          186,
          -68
        ],
        "frame": "space:a-tunnel-in-the-hills",
        "size": [
          1,
          1
        ],
        "storey": 1
      },
      "display": {
        "frame": "space:a-tunnel-in-the-hills",
        "position": [
          186,
          -68,
          1
        ]
      },
      "key": "mume:3180603",
      "map_id": "17719",
      "mmapper_cell": [
        194,
        -67,
        0
      ],
      "name": "A Hidden Trail"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-16T21:15:08.342Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (2026-11-17, mapedit/batch-875): A Hidden Trail 17719, 2724, 2722, 2723 taken out of space:a-tunnel-in-the-hills and placed in the world on row -68 at x 185, 184, 183, 182; the tunnel instance is entered from 17719 east (spec hand_20261116_hidden_trail.json; three stale local lines of mume:9291717, 12682641, 16295239 removed first). Undo: drop the spec's lines and restore the space entry. Not seen on a picture: preview bakes were forbidden on 2026-11-17 (the user: "I will test later"); the user tests after the landing. Batch: mapedit/batch-875.
