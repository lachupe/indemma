---
id: "MAPEDIT.1356"
kind: "mapedit"
status: "needs-verification"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "7e61abd0538290a89fedad323affc513"
requested_at: "2026-12-02T23:46:29Z"
landed: "6892878c8527 2026-12-03"
stage: "shots"
stage_note: "landed 2026-12-03; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# MAPEDIT.1356 — riding a horse does not work. i am riding this pack horse

## Request and captured context

```json
{
  "context": {
    "current_room": "3885",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3885"
  },
  "created_at": "2026-12-02T23:46:29Z",
  "description": "riding a horse does not work. i am riding this pack horse",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 202980,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        3120,
        17.46,
        -428.72
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "7e61abd0538290a89fedad323affc513",
  "rooms": [
    {
      "authored": {
        "centre": [
          221,
          -7
        ],
        "frame": "space:fornost-erain",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:fornost-erain",
        "position": [
          221,
          -7,
          0
        ]
      },
      "key": "mume:5444094",
      "map_id": "3885",
      "mmapper_cell": [
        221,
        -7,
        0
      ],
      "name": "Market Square"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-02T23:46:36.766Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.
