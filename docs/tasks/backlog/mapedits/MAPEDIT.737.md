---
id: "MAPEDIT.737"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "2738f747cb8587119c443208cf2c1b59"
requested_at: "2026-11-14T16:13:20Z"
closed: "2026-12-12"
---

# MAPEDIT.737 — floor is missing, there pool is missing

## Request and captured context

```json
{
  "context": {
    "current_room": "5406",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5406"
  },
  "created_at": "2026-11-14T16:13:20Z",
  "description": "floor is missing, there pool is missing",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "2738f747cb8587119c443208cf2c1b59",
  "rooms": [
    {
      "authored": {
        "centre": [
          298,
          -82
        ],
        "frame": "space:a-hollow-ridge",
        "size": [
          1,
          1
        ],
        "storey": 1
      },
      "display": {
        "frame": "space:a-hollow-ridge",
        "position": [
          298,
          -82,
          1
        ]
      },
      "key": "mume:6818621",
      "map_id": "5406",
      "mmapper_cell": [
        298,
        -83,
        0
      ],
      "name": "A Hidden Pool"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T16:13:25.799Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Re-check 2026-11-22 (fix/broken-ground worker, current main 52f6d13ec)

Off-screen picture (`storage/tmp/brokenground/a5/f5406.png`): the Hidden Pool is drawn as a pool among rocks. Its
surround shows two huge flat planes (dark blue-grey and olive) beyond the rocks: not traced here.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
